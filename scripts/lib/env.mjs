import { readFileSync } from 'node:fs'
import { join } from 'node:path'

/**
 * Minimal .env loader: starts from process.env and overlays the project's
 * .env file (untracked, holds real values per repo policy). Missing file is
 * fine — the caller then fails on the missing variable with a clear message.
 */
export function loadEnv(file = join(process.cwd(), '.env')) {
  const out = { ...process.env }
  try {
    const text = readFileSync(file, 'utf8')
    for (const line of text.split('\n')) {
      const m = line.match(/^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)\s*$/)
      if (!m) continue
      let v = m[2]
      if ((v.startsWith('"') && v.endsWith('"')) || (v.startsWith("'") && v.endsWith("'"))) {
        v = v.slice(1, -1)
      }
      out[m[1]] = v
    }
  } catch {
    // no .env file
  }
  return out
}
