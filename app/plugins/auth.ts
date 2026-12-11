/**
 * Universal auth gate (INV-1, E01-REQ-12).
 *
 * Runs during SSR and on the client's initial load: any page other than
 * /login needs a valid session cookie. On the server this produces a 302
 * redirect to /login; on the client it navigates there.
 *
 * Client-side 401s from data APIs (e.g. the session expiring mid-browsing)
 * also send the secretary back to sign-in. ofetch 1.x exposes no global
 * defaults or error hooks, so the shared $fetch instance is wrapped once:
 * every $fetch / useFetch call goes through the guard on the client.
 */
export default defineNuxtPlugin(async () => {
  const auth = useAuthStore()
  const route = useRoute()

  // INV-1 / AD-5 — the app's ONLY public pages, in exactly one place: the
  // secretary sign-in and the public registration form. Every other page
  // needs a valid session.
  if (!['/login', '/join'].includes(route.path)) {
    await auth.fetchMe()
    if (!auth.user) {
      await navigateTo('/login')
    }
  }

  if (import.meta.client) {
    const prev = $fetch
    const guarded = (
      request: Parameters<typeof $fetch>[0],
      options: Parameters<typeof $fetch>[1]
    ) =>
      prev(request, {
        ...options,
        // eslint-disable-next-line @typescript-eslint/no-explicit-any
        onResponseError(context: any) {
          const status: number | undefined = context?.response?.status
          const url: string = String(context?.request?.url ?? context?.request ?? '')
          // The login form shows its own error for a refused sign-in.
          if (status === 401 && !url.includes('/api/auth/login')) {
            auth.user = null
            void navigateTo('/login')
          }
          // Chain any hook the caller provided.
          // eslint-disable-next-line @typescript-eslint/no-explicit-any
          const caller: ((ctx: any) => void | Promise<void>) | undefined =
            typeof options?.onResponseError === 'function' ? options.onResponseError : undefined
          return caller?.(context)
        }
      })
    Object.assign(guarded, { raw: prev.raw, create: prev.create })
    ;(globalThis as { $fetch: unknown }).$fetch = guarded
  }
})
