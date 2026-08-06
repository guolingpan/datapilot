import dagre from '@dagrejs/dagre'
import type { UnifiedLineageNode, UnifiedLineageEdge } from '@/components/lineage/lineageTypes'

export interface PositionedLineageNode extends UnifiedLineageNode {
  position: { x: number; y: number }
}

export function pruneLineage(
  nodes: UnifiedLineageNode[], edges: UnifiedLineageEdge[], targetId: string | undefined,
  depth: number, direction: 'upstream' | 'downstream' | 'both',
): { nodes: UnifiedLineageNode[]; edges: UnifiedLineageEdge[] } {
  if (!targetId) return { nodes, edges }
  const incoming = new Map<string, string[]>()
  const outgoing = new Map<string, string[]>()
  for (const edge of edges) {
    incoming.set(edge.targetId, [...(incoming.get(edge.targetId) ?? []), edge.sourceId])
    outgoing.set(edge.sourceId, [...(outgoing.get(edge.sourceId) ?? []), edge.targetId])
  }
  const visited = new Set([targetId])
  let frontier = new Set([targetId])
  for (let level = 0; level < depth; level++) {
    const next = new Set<string>()
    for (const id of frontier) {
      const neighbors = [
        ...(direction !== 'downstream' ? incoming.get(id) ?? [] : []),
        ...(direction !== 'upstream' ? outgoing.get(id) ?? [] : []),
      ]
      for (const neighbor of neighbors) if (!visited.has(neighbor)) {
        visited.add(neighbor)
        next.add(neighbor)
      }
    }
    frontier = next
  }
  return {
    nodes: nodes.filter(node => visited.has(node.id)),
    edges: edges.filter(edge => visited.has(edge.sourceId) && visited.has(edge.targetId)),
  }
}

export function layoutLineage(
  nodes: UnifiedLineageNode[], edges: UnifiedLineageEdge[], compact = false,
): PositionedLineageNode[] {
  const width = compact ? 190 : 220
  const height = compact ? 54 : 64
  const graph = new dagre.graphlib.Graph()
  graph.setGraph({ rankdir: 'LR', nodesep: compact ? 24 : 50, ranksep: compact ? 90 : 160, marginx: 24, marginy: 24 })
  graph.setDefaultEdgeLabel(() => ({}))
  nodes.forEach(node => graph.setNode(node.id, { width, height }))
  edges.forEach(edge => graph.setEdge(edge.sourceId, edge.targetId))
  dagre.layout(graph)
  return nodes.map(node => {
    const pos = graph.node(node.id)
    return { ...node, position: { x: pos.x - width / 2, y: pos.y - height / 2 } }
  })
}
