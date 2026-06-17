<script setup lang="ts">
import { computed } from 'vue'
import type { EdgeProps } from '@vue-flow/core'

interface EdgeData {
  color?: string
  dashed?: boolean
  speed?: number
  dots?: number
  opacity?: number
}

const props = defineProps<EdgeProps & { data?: EdgeData }>()

const color   = computed(() => props.data?.color   ?? '#38bdf8')
const dashed  = computed(() => props.data?.dashed  ?? false)
const speed   = computed(() => props.data?.speed   ?? 2.5)
const dots    = computed(() => props.data?.dots    ?? 3)
const opacity = computed(() => props.data?.opacity ?? 0.45)

// Unique IDs per edge (Vue Flow canvas shares one SVG)
const pid = computed(() => `ep-${props.id}`)
const fid = computed(() => `gf-${props.id}`)

// Horizontal-biased cubic bezier
const d = computed(() => {
  const sx = props.sourceX, sy = props.sourceY
  const tx = props.targetX, ty = props.targetY
  const cx = Math.abs(tx - sx) * 0.55
  return `M ${sx} ${sy} C ${sx + cx} ${sy}, ${tx - cx} ${ty}, ${tx} ${ty}`
})

function dotBegin(i: number) {
  // stagger so dots are evenly spaced along the path at any moment
  return `${-(i * speed.value / dots.value).toFixed(2)}s`
}
</script>

<template>
  <g>
    <defs>
      <filter :id="fid" x="-50%" y="-50%" width="200%" height="200%">
        <feGaussianBlur stdDeviation="3" result="blur"/>
        <feMerge><feMergeNode in="blur"/><feMergeNode in="SourceGraphic"/></feMerge>
      </filter>
    </defs>

    <!-- Glow halo -->
    <path :d="d" :stroke="color" stroke-width="10" fill="none" :opacity="opacity * 0.12"/>
    <!-- Main line -->
    <path
      :id="pid" :d="d" fill="none"
      :stroke="color" stroke-width="1.5"
      :stroke-dasharray="dashed ? '6 4' : undefined"
      :opacity="opacity"
    />

    <!-- Flowing particles -->
    <g v-for="i in dots" :key="i" :filter="`url(#${fid})`">
      <!-- Outer glow ring -->
      <circle r="4.5" :fill="color" opacity="0.25">
        <animateMotion :dur="`${speed}s`" :begin="dotBegin(i - 1)" repeatCount="indefinite" rotate="auto">
          <mpath :href="`#${pid}`"/>
        </animateMotion>
      </circle>
      <!-- Bright core -->
      <circle r="2" fill="white" opacity="0.95">
        <animateMotion :dur="`${speed}s`" :begin="dotBegin(i - 1)" repeatCount="indefinite" rotate="auto">
          <mpath :href="`#${pid}`"/>
        </animateMotion>
      </circle>
    </g>
  </g>
</template>
