<script setup lang="ts">
import { computed } from 'vue'
import { marked } from 'marked'
import DOMPurify from 'dompurify'

const props = defineProps<{ content: string }>()

marked.setOptions({
  breaks: true,   // 单换行 → <br>
  gfm: true,      // GFM: 表格、任务列表、删除线
})

const html = computed(() => {
  if (!props.content) return ''
  const raw = marked.parse(props.content) as string
  return DOMPurify.sanitize(raw, {
    ALLOWED_TAGS: [
      'p', 'br', 'strong', 'em', 'del', 'code', 'pre',
      'h1', 'h2', 'h3', 'h4', 'ul', 'ol', 'li',
      'blockquote', 'table', 'thead', 'tbody', 'tr', 'th', 'td',
      'a', 'hr', 'input', 'span',
    ],
    ALLOWED_ATTR: ['href', 'type', 'checked', 'disabled', 'class'],
  })
})
</script>

<template>
  <div class="md-body" v-html="html" />
</template>
