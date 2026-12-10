import { requireAuth } from '../../utils/auth'

/** E01-REQ-11 — who am I. Feeds the client auth store; 401 when no valid session (INV-5). */
export default defineEventHandler(async (event) => {
  const user = await requireAuth(event)
  return { name: user.name }
})
