/**
 * Shiki SQL syntax highlighter — lazy-loaded singleton.
 * Call highlightSQL(code) to get an HTML string with classes.
 */
import { createHighlighter, type Highlighter } from 'shiki'

let highlighter: Highlighter | null = null
let loading: Promise<Highlighter> | null = null

async function getHighlighter(): Promise<Highlighter> {
  if (highlighter) return highlighter
  if (loading) return loading
  loading = createHighlighter({
    themes: ['one-dark-pro'],
    langs: ['sql'],
  })
  highlighter = await loading
  return highlighter
}

export async function highlightSQL(code: string): Promise<string> {
  const hl = await getHighlighter()
  return hl.codeToHtml(code, {
    lang: 'sql',
    theme: 'one-dark-pro',
  })
}
