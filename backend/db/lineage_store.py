"""
Lineage graph store — Neo4j-backed, async driver.

All entities share the :LineageNode label; node_type property distinguishes them:
  mysql_db / kafka_topic / flink_job / sr_table / sr_view / spark_job / hive_table

Edges: (:LineageNode)-[:FLOWS_TO {edge_type, label}]->(:LineageNode)

Node ID conventions:
  mysql_db    →  mysql:{db_name}
  kafka_topic →  kafka:{topic_name}
  flink_job   →  flink:{task_name}
  sr_table    →  sr:{schema}.{table}
"""
from __future__ import annotations

import logging
from typing import List, Optional, Tuple

from neo4j import AsyncGraphDatabase, AsyncDriver

from backend.config import get_settings

logger = logging.getLogger(__name__)


class LineageStore:
    def __init__(self) -> None:
        settings = get_settings()
        self._uri = settings.neo4j_uri
        self._user = settings.neo4j_user
        self._password = settings.neo4j_password
        self._driver: Optional[AsyncDriver] = None

    async def init(self) -> None:
        self._driver = AsyncGraphDatabase.driver(
            self._uri,
            auth=(self._user, self._password),
        )
        await self._driver.verify_connectivity()
        async with self._driver.session() as s:
            await s.run("CREATE INDEX lineage_node_id IF NOT EXISTS FOR (n:LineageNode) ON (n.id)")
            await s.run("CREATE INDEX lineage_node_name IF NOT EXISTS FOR (n:LineageNode) ON (n.name)")
            await s.run("CREATE INDEX lineage_node_type IF NOT EXISTS FOR (n:LineageNode) ON (n.node_type)")
        logger.info("LineageStore (Neo4j) initialized at %s", self._uri)

    async def close(self) -> None:
        if self._driver:
            await self._driver.close()
            self._driver = None

    # ── Write ──────────────────────────────────────────────────────────────────

    async def upsert_node(
        self,
        node_id: str,
        node_type: str,
        name: str,
        layer: Optional[str] = None,
        description: Optional[str] = None,
        meta_json: Optional[str] = None,
    ) -> None:
        async with self._driver.session() as s:
            await s.run(
                """
                MERGE (n:LineageNode {id: $id})
                SET n.node_type = $node_type,
                    n.name      = $name,
                    n.layer     = $layer,
                    n.description = $description,
                    n.meta_json = $meta_json
                """,
                id=node_id, node_type=node_type, name=name,
                layer=layer, description=description, meta_json=meta_json,
            )

    async def upsert_edge(
        self,
        source_id: str,
        target_id: str,
        edge_type: Optional[str] = None,
        label: Optional[str] = None,
    ) -> None:
        async with self._driver.session() as s:
            await s.run(
                """
                MATCH (s:LineageNode {id: $source_id})
                MATCH (t:LineageNode {id: $target_id})
                MERGE (s)-[r:FLOWS_TO]->(t)
                SET r.edge_type = $edge_type, r.label = $label
                """,
                source_id=source_id, target_id=target_id,
                edge_type=edge_type, label=label,
            )

    async def bulk_upsert_nodes(self, nodes: List[dict]) -> int:
        async with self._driver.session() as s:
            result = await s.run(
                """
                UNWIND $nodes AS n
                MERGE (node:LineageNode {id: n.id})
                SET node.node_type   = n.node_type,
                    node.name        = n.name,
                    node.layer       = n.layer,
                    node.description = n.description,
                    node.meta_json   = n.meta_json
                RETURN count(*) AS cnt
                """,
                nodes=nodes,
            )
            record = await result.single()
            return record["cnt"] if record else 0

    async def bulk_upsert_edges(self, edges: List[dict]) -> int:
        async with self._driver.session() as s:
            result = await s.run(
                """
                UNWIND $edges AS e
                MATCH (s:LineageNode {id: e.source_id})
                MATCH (t:LineageNode {id: e.target_id})
                MERGE (s)-[r:FLOWS_TO]->(t)
                SET r.edge_type = e.edge_type, r.label = e.label
                RETURN count(*) AS cnt
                """,
                edges=edges,
            )
            record = await result.single()
            return record["cnt"] if record else 0

    async def bulk_upsert_colmap(self, colmaps: List[dict]) -> int:
        """Create nodes/edges if missing, then set col_map on the edge.

        colmaps: [{source_id, target_id, col_map: JSON string}]
        col_map format (v2): {"target_col": {"source": "src_col", "type": "IDENTITY|AGGREGATION|TRANSFORMATION"}}
        col_map format (v1, legacy): {"target_col": "src_col"}
        """
        async with self._driver.session() as s:
            result = await s.run(
                """
                UNWIND $colmaps AS c
                MERGE (src:LineageNode {id: c.source_id})
                  ON CREATE SET src.name     = split(c.source_id, ':')[1],
                                src.node_type = 'sr_table',
                                src.layer    = split(split(c.source_id, ':')[1], '.')[0]
                MERGE (tgt:LineageNode {id: c.target_id})
                  ON CREATE SET tgt.name     = split(c.target_id, ':')[1],
                                tgt.node_type = 'sr_table',
                                tgt.layer    = split(split(c.target_id, ':')[1], '.')[0]
                MERGE (src)-[r:FLOWS_TO]->(tgt)
                SET r.col_map = c.col_map
                RETURN count(*) AS cnt
                """,
                colmaps=colmaps,
            )
            record = await result.single()
            return record["cnt"] if record else 0

    # ── Read ───────────────────────────────────────────────────────────────────

    async def get_node(self, node_id: str) -> Optional[dict]:
        async with self._driver.session() as s:
            result = await s.run(
                "MATCH (n:LineageNode {id: $id}) RETURN n",
                id=node_id,
            )
            record = await result.single()
            return self._neo4j_node_to_dict(record["n"]) if record else None

    async def search_nodes(self, query: str, limit: int = 500) -> List[dict]:
        async with self._driver.session() as s:
            result = await s.run(
                """
                MATCH (n:LineageNode)
                WHERE toLower(n.name) CONTAINS toLower($q)
                   OR toLower(n.id)   CONTAINS toLower($q)
                RETURN n LIMIT $limit
                """,
                q=query, limit=limit,
            )
            records = await result.data()
            return [self._neo4j_node_to_dict(r["n"]) for r in records]

    async def get_full_lineage(
        self, node_id: str, depth: int = 6
    ) -> Tuple[List[dict], List[dict]]:
        """Bidirectional BFS: collect all nodes within `depth` hops, then return all edges between them."""
        async with self._driver.session() as s:
            # Step 1: fetch center node
            center_result = await s.run(
                "MATCH (n:LineageNode {id: $id}) RETURN n",
                id=node_id,
            )
            center_record = await center_result.single()
            if not center_record:
                return [], []

            all_nodes: dict[str, dict] = {
                node_id: self._neo4j_node_to_dict(center_record["n"])
            }

            # Step 2: collect all reachable nodes (undirected, 1..depth hops)
            connected_result = await s.run(
                f"""
                MATCH (center:LineageNode {{id: $id}})-[:FLOWS_TO*1..{depth}]-(n)
                RETURN DISTINCT n
                """,
                id=node_id,
            )
            connected_records = await connected_result.data()
            for r in connected_records:
                node = r["n"]
                nid = node["id"]
                if nid not in all_nodes:
                    all_nodes[nid] = self._neo4j_node_to_dict(node)

            node_ids = list(all_nodes.keys())

            # Step 3: fetch all directed edges between collected nodes
            edge_result = await s.run(
                """
                MATCH (s:LineageNode)-[r:FLOWS_TO]->(t:LineageNode)
                WHERE s.id IN $ids AND t.id IN $ids
                RETURN s.id AS source_id, t.id AS target_id,
                       r.edge_type AS edge_type, r.label AS label
                """,
                ids=node_ids,
            )
            edge_records = await edge_result.data()
            all_edges = {
                f"{r['source_id']}→{r['target_id']}": {
                    "source_id": r["source_id"],
                    "target_id": r["target_id"],
                    "edge_type": r["edge_type"],
                    "label": r["label"],
                }
                for r in edge_records
            }

            return list(all_nodes.values()), list(all_edges.values())

    async def get_upstream_lineage(
        self, node_id: str, depth: int = 6
    ) -> Tuple[List[dict], List[dict]]:
        """Get center + all upstream nodes (nodes that flow INTO node_id)."""
        async with self._driver.session() as s:
            center_result = await s.run(
                "MATCH (n:LineageNode {id: $id}) RETURN n", id=node_id
            )
            center_record = await center_result.single()
            if not center_record:
                return [], []

            all_nodes: dict[str, dict] = {
                node_id: self._neo4j_node_to_dict(center_record["n"])
            }

            upstream_result = await s.run(
                f"""
                MATCH (n)-[:FLOWS_TO*1..{depth}]->(center:LineageNode {{id: $id}})
                RETURN DISTINCT n
                """,
                id=node_id,
            )
            for r in await upstream_result.data():
                node = r["n"]
                nid = node["id"]
                if nid not in all_nodes:
                    all_nodes[nid] = self._neo4j_node_to_dict(node)

            node_ids = list(all_nodes.keys())

            edge_result = await s.run(
                """
                MATCH (s:LineageNode)-[r:FLOWS_TO]->(t:LineageNode)
                WHERE s.id IN $ids AND t.id IN $ids
                RETURN s.id AS source_id, t.id AS target_id,
                       r.edge_type AS edge_type, r.label AS label
                """,
                ids=node_ids,
            )
            all_edges = {
                f"{r['source_id']}→{r['target_id']}": {
                    "source_id": r["source_id"],
                    "target_id": r["target_id"],
                    "edge_type": r["edge_type"],
                    "label": r["label"],
                }
                for r in await edge_result.data()
            }

            return list(all_nodes.values()), list(all_edges.values())

    async def get_column_graph(
        self, node_id: str, depth: int = 3
    ) -> dict:
        """
        Field-level lineage graph for a given table node.

        Returns:
          center_node_id: str
          tables: list of table node dicts (center + upstream)
          raw_col_edges: list of {source_table, source_col, target_table, target_col, transform_type}
        """
        import json as _json

        nodes, _ = await self.get_upstream_lineage(node_id, depth=depth)
        if not nodes:
            return {}

        node_ids = [n["id"] for n in nodes]

        async with self._driver.session() as s:
            result = await s.run(
                """
                MATCH (s:LineageNode)-[r:FLOWS_TO]->(t:LineageNode)
                WHERE s.id IN $ids AND t.id IN $ids
                  AND r.col_map IS NOT NULL
                RETURN s.id AS source_id, t.id AS target_id, r.col_map AS col_map
                """,
                ids=node_ids,
            )
            edge_records = await result.data()

        raw_col_edges = []
        for rec in edge_records:
            try:
                col_map = _json.loads(rec["col_map"])
            except Exception as exc:
                logger.debug("Skipping edge with unparseable col_map: %s", exc)
                continue
            for target_col, val in col_map.items():
                if isinstance(val, dict):
                    source_col = val.get("source", "")
                    transform_type = val.get("type", "IDENTITY")
                else:
                    source_col = val
                    transform_type = "IDENTITY"
                if source_col:
                    raw_col_edges.append({
                        "source_table": rec["source_id"],
                        "source_col": source_col,
                        "target_table": rec["target_id"],
                        "target_col": target_col,
                        "transform_type": transform_type,
                    })

        # Only include tables that actually appear in col_edges, plus the center.
        # Upstream tables with no col_map data just add layout noise.
        participating: set[str] = {node_id}
        for e in raw_col_edges:
            participating.add(e["source_table"])
            participating.add(e["target_table"])
        filtered_nodes = [n for n in nodes if n["id"] in participating]

        return {
            "center_node_id": node_id,
            "tables": filtered_nodes,
            "raw_col_edges": raw_col_edges,
        }

    async def get_direct_downstream(self, node_id: str) -> List[dict]:
        """Get 1-hop downstream nodes (nodes that node_id directly flows into)."""
        async with self._driver.session() as s:
            result = await s.run(
                "MATCH (center:LineageNode {id: $id})-[:FLOWS_TO]->(n) RETURN n",
                id=node_id,
            )
            records = await result.data()
            return [self._neo4j_node_to_dict(r["n"]) for r in records]

    async def get_downstream_lineage(
        self, node_id: str, depth: int = 1
    ) -> Tuple[List[dict], List[dict]]:
        """Get center + all downstream nodes up to `depth` hops."""
        async with self._driver.session() as s:
            center_result = await s.run(
                "MATCH (n:LineageNode {id: $id}) RETURN n", id=node_id
            )
            center_record = await center_result.single()
            if not center_record:
                return [], []

            all_nodes: dict[str, dict] = {
                node_id: self._neo4j_node_to_dict(center_record["n"])
            }

            downstream_result = await s.run(
                f"""
                MATCH (center:LineageNode {{id: $id}})-[:FLOWS_TO*1..{depth}]->(n)
                RETURN DISTINCT n
                """,
                id=node_id,
            )
            for r in await downstream_result.data():
                node = r["n"]
                nid = node["id"]
                if nid not in all_nodes:
                    all_nodes[nid] = self._neo4j_node_to_dict(node)

            node_ids = list(all_nodes.keys())

            edge_result = await s.run(
                """
                MATCH (s:LineageNode)-[r:FLOWS_TO]->(t:LineageNode)
                WHERE s.id IN $ids AND t.id IN $ids
                RETURN s.id AS source_id, t.id AS target_id,
                       r.edge_type AS edge_type, r.label AS label
                """,
                ids=node_ids,
            )
            all_edges = {
                f"{r['source_id']}→{r['target_id']}": {
                    "source_id": r["source_id"],
                    "target_id": r["target_id"],
                    "edge_type": r["edge_type"],
                    "label": r["label"],
                }
                for r in await edge_result.data()
            }

            return list(all_nodes.values()), list(all_edges.values())

    async def get_column_lineage(
        self,
        node_id: str,
        col_name: str,
        direction: str = "upstream",
        max_depth: int = 10,
    ) -> List[dict]:
        """
        BFS through col_map edges to trace a column's full lineage chain.

        Returns a list of steps ordered from the starting node to the root source:
        [{table_id, table_name, node_type, layer, col, terminal, reason}]
        """
        import json as _json

        chain: List[dict] = []
        visited: set[str] = set()

        async with self._driver.session() as s:
            # Fetch starting node info
            start_res = await s.run("MATCH (n:LineageNode {id: $id}) RETURN n", id=node_id)
            start_rec = await start_res.single()
            if not start_rec:
                return []
            start_node = self._neo4j_node_to_dict(start_rec["n"])

            chain.append({
                "table_id":      node_id,
                "table_name":    start_node["name"],
                "node_type":     start_node["node_type"],
                "layer":         start_node.get("layer"),
                "col":           col_name,
                "transform_type": None,   # origin — no incoming transformation
                "terminal":      False,
                "reason":        None,
            })
            visited.add(node_id)

            current_node_id = node_id
            current_col     = col_name

            for _ in range(max_depth):
                if direction == "upstream":
                    # Find incoming edges (sources of current node)
                    res = await s.run(
                        """
                        MATCH (src:LineageNode)-[r:FLOWS_TO]->(tgt:LineageNode {id: $id})
                        WHERE r.col_map IS NOT NULL
                        RETURN src, r.col_map AS col_map
                        """,
                        id=current_node_id,
                    )
                else:
                    # Find outgoing edges (targets of current node)
                    res = await s.run(
                        """
                        MATCH (src:LineageNode {id: $id})-[r:FLOWS_TO]->(tgt:LineageNode)
                        WHERE r.col_map IS NOT NULL
                        RETURN tgt AS src, r.col_map AS col_map
                        """,
                        id=current_node_id,
                    )
                records = await res.data()

                # Find which source edge carries the current column
                found = False
                for rec in records:
                    try:
                        col_map: dict = _json.loads(rec["col_map"])
                    except Exception as exc:
                        logger.debug("Skipping record with unparseable col_map: %s", exc)
                        continue

                    def _parse_col_entry(val):
                        if isinstance(val, dict):
                            return val.get("source", ""), val.get("type", "IDENTITY")
                        return val, "IDENTITY"

                    if direction == "upstream":
                        if current_col not in col_map:
                            continue
                        source_col, transform_type = _parse_col_entry(col_map[current_col])
                        src_node = self._neo4j_node_to_dict(rec["src"])
                    else:
                        matched_target = next(
                            (k for k, v in col_map.items() if _parse_col_entry(v)[0] == current_col),
                            None,
                        )
                        if matched_target is None:
                            continue
                        source_col = matched_target
                        _, transform_type = _parse_col_entry(col_map[matched_target])
                        src_node = self._neo4j_node_to_dict(rec["src"])

                    src_id = src_node["id"]
                    if src_id in visited:
                        continue

                    visited.add(src_id)
                    chain.append({
                        "table_id":      src_id,
                        "table_name":    src_node["name"],
                        "node_type":     src_node["node_type"],
                        "layer":         src_node.get("layer"),
                        "col":           source_col,
                        "transform_type": transform_type,
                        "terminal":      False,
                        "reason":        None,
                    })
                    current_node_id = src_id
                    current_col     = source_col
                    found = True
                    break

                if not found:
                    # Mark last step as terminal, explain why
                    if chain:
                        last = chain[-1]
                        node_type = last["node_type"]
                        if node_type in ("mysql_db", "kafka_topic"):
                            last["terminal"] = True
                            last["reason"] = "CDC 数据源终点"
                        elif node_type == "flink_job":
                            last["terminal"] = True
                            last["reason"] = "Flink 实时写入"
                        elif node_type in ("sr_table", "hive_table"):
                            # Check if there are any incoming edges at all
                            last["terminal"] = True
                            last["reason"] = "数据源终点（无上游 SQL 血缘）"
                        else:
                            last["terminal"] = True
                            last["reason"] = "追溯终止"
                    break

        return chain

    # ── Helpers ────────────────────────────────────────────────────────────────

    @staticmethod
    def _neo4j_node_to_dict(node) -> dict:
        return {
            "id": node["id"],
            "node_type": node.get("node_type") or "",
            "name": node.get("name") or "",
            "layer": node.get("layer"),
            "description": node.get("description"),
            "meta_json": node.get("meta_json"),
        }


# ── Singleton ──────────────────────────────────────────────────────────────────

_lineage_store: Optional[LineageStore] = None


def get_lineage_store() -> LineageStore:
    global _lineage_store
    if _lineage_store is None:
        _lineage_store = LineageStore()
    return _lineage_store
