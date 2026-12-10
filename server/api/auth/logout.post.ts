import { clearSessionCookie } from '../../utils/auth'

/** Sign out: clears the session cookie. Idempotent — fine to call when signed out. */
export default defineEventHandler((event) => {
  clearSessionCookie(event)
  return { ok: true }
})
