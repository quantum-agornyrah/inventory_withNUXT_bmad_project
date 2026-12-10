# Deferred Work — CYO Membership Initiative

- source_plan: `_bmad-output/initiative-cyo-membership/tickets/epic-foundation-member-registry/tickets/story-a-secretary-adds-a-member-plan.md`
  summary: Add `secure: true` to the session cookie set by `createSessionCookie` in `server/utils/auth.ts` when the app is deployed behind HTTPS (httpOnly + lax today, never secure).
  evidence: Confirmed at the cited code location; the HTTPS exposure only exists on the eventual hosted deployment, which this story's frozen intent excludes (Never: hosting/deployment — 1.3/OQ-3), and localhost dev needs the cookie over plain HTTP. Belongs to the hosting story.
- source_plan: `_bmad-output/initiative-cyo-membership/tickets/epic-foundation-member-registry/tickets/story-a-secretary-adds-a-member-plan.md`
  summary: Refresh the `bmad-project-context` managed block in AGENTS.md — replace the stale "No commands exist yet — TODO" with the real invocations (`npm run dev|build|db:migrate|db:seed`, `bash scripts/verify-s1.sh`, `npx nuxi typecheck`) and the local Postgres startup line.
  evidence: The commands now exist and the block is stale; the fix edits an agent-context file, which the triage rules route to a `bmad-project-context` refresh. Postgres details (user-owned PG 18 cluster at `~/.pg/cyo/data`, role `cyo`, port 5433, db `cyo_membership`, `pg_ctl` start line) are in the plan's `## Implementation Notes`.
