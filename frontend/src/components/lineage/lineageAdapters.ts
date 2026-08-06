import type { LineageEvent } from '@/types'
import type { GraphNode, GraphEdge, UnifiedLineageNode, UnifiedLineageEdge } from './lineageTypes'

function normalizeId(id: string): string {
  return id.includes(':') ? id.split(':').slice(1).join(':') : id
}

export function fromSSELineage(event: LineageEvent): {
  nodes: UnifiedLineageNode[]
  edges: UnifiedLineageEdge[]
  targetId?: string
} {
  const target = event.target_table?.toLowerCase()
  const nodes = event.nodes.map(node => {
    const normalized = normalizeId(node.id)
    const isTarget = !!target && (normalized.toLowerCase() === target || node.label?.toLowerCase() === target)
    return {
      id: node.id,
      name: node.label ?? normalized,
      nodeType: node.node_type ?? 'table',
      layer: node.layer,
      isTarget,
    }
  })
  return {
    nodes,
    edges: event.edges.map(edge => ({ sourceId: edge.source, targetId: edge.target, label: edge.label })),
    targetId: nodes.find(node => node.isTarget)?.id,
  }
}

export function fromPersistentLineage(
  nodes: GraphNode[], edges: GraphEdge[], targetId: string,
): { nodes: UnifiedLineageNode[]; edges: UnifiedLineageEdge[]; targetId: string } {
  return {
    nodes: nodes.map(node => ({
      id: node.id,
      name: node.name,
      nodeType: node.node_type,
      layer: node.layer,
      description: node.description,
      isTarget: node.id === targetId,
    })),
    edges: edges.map(edge => ({
      sourceId: edge.source_id,
      targetId: edge.target_id,
      label: edge.label,
      edgeType: edge.edge_type,
    })),
    targetId,
  }
}
