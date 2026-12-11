import { createError, deleteCookie, getRequestHeader, getCookie, setCookie, type H3Event } from 'h3'
import { createHmac, randomBytes, scryptSync, timingSafeEqual } from 'node:crypto'
import { db } from './db'

const COOKIE_NAME = 'cyo_session'
const SESSION_MAX_AGE = 12 * 60 * 60 // 12 hours

function secret(): string {
  const s = process.env.SESSION_SECRET
  if (!s) {
    throw createError({
      statusCode: 500,
      statusMessage: 'Server is missing SESSION_SECRET',
      fatal: true
    })
  }
  return s
}

/** scrypt with a per-user salt, stored as "salt:hash" hex. */
export function hashPassword(password: string): string {
  const salt = randomBytes(16).toString('hex')
  const hash = scryptSync(password, salt, 64).toString('hex')
  return `${salt}:${hash}`
}

export function verifyPassword(password: string, stored: string): boolean {
  const [salt, hash] = stored.split(':')
  if (!salt || !hash) return false
  const actual = scryptSync(password, salt, 64)
  const expected = Buffer.from(hash, 'hex')
  return actual.length === expected.length && timingSafeEqual(actual, expected)
}

function sign(payload: string): string {
  return createHmac('sha256', secret()).update(payload).digest('base64url')
}

function safeEqual(a: string, b: string): boolean {
  const ba = Buffer.from(a)
  const bb = Buffer.from(b)
  if (ba.length !== bb.length) return false
  return timingSafeEqual(ba, bb)
}

interface SessionPayload {
  id: number
  exp: number
}

/**
 * HTTPS is derived from `x-forwarded-proto`, which the platform proxy (Vercel)
 * sets on TLS requests; localhost dev never sends it, so plain-HTTP dev keeps
 * working without an env flag. The header is only present — and only trusted —
 * behind the platform proxy.
 */
function isHttps(event: H3Event): boolean {
  const proto = getRequestHeader(event, 'x-forwarded-proto') ?? ''
  return (proto.split(',')[0] ?? '').trim().toLowerCase() === 'https'
}

export function createSessionCookie(event: H3Event, secretaryId: number): void {
  const payload: SessionPayload = { id: secretaryId, exp: Date.now() + SESSION_MAX_AGE * 1000 }
  const encoded = Buffer.from(JSON.stringify(payload)).toString('base64url')
  setCookie(event, COOKIE_NAME, `${encoded}.${sign(encoded)}`, {
    httpOnly: true,
    sameSite: 'lax',
    path: '/',
    maxAge: SESSION_MAX_AGE,
    secure: isHttps(event)
  })
}

export function clearSessionCookie(event: H3Event): void {
  deleteCookie(event, COOKIE_NAME, { path: '/' })
}

export interface SessionUser {
  id: number
  name: string
}

/**
 * Gate for API routes: verify the HMAC-signed session cookie and confirm the
 * secretary still exists. Throws a 401 otherwise (no member data is served — INV-5).
 */
export async function requireAuth(event: H3Event): Promise<SessionUser> {
  const token = getCookie(event, COOKIE_NAME)
  if (!token) {
    throw createError({ statusCode: 401, statusMessage: 'Not authenticated', fatal: true })
  }
  const [encoded, sig] = token.split('.')
  if (!encoded || !sig || !safeEqual(sign(encoded), sig)) {
    throw createError({ statusCode: 401, statusMessage: 'Not authenticated', fatal: true })
  }
  let payload: SessionPayload
  try {
    payload = JSON.parse(Buffer.from(encoded, 'base64url').toString('utf8'))
  } catch {
    throw createError({ statusCode: 401, statusMessage: 'Not authenticated', fatal: true })
  }
  if (typeof payload.id !== 'number' || typeof payload.exp !== 'number' || payload.exp < Date.now()) {
    throw createError({ statusCode: 401, statusMessage: 'Not authenticated', fatal: true })
  }
  const rows = await db().unsafe<{ id: number; name: string }[]>(
    'SELECT id, name FROM secretaries WHERE id = $1',
    [payload.id]
  )
  if (rows.length === 0) {
    throw createError({ statusCode: 401, statusMessage: 'Not authenticated', fatal: true })
  }
  return { id: rows[0].id, name: rows[0].name }
}
