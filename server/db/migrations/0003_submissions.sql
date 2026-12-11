-- 0003_submissions — online registrations (story: "A submission becomes a member")
-- Applicants post through the public /join door into this table; secretaries
-- review the queue and approve through the shared registry path. Kept entirely
-- OUT of members so list/search/export need no new filters (E03-REQ-12, AD-3):
-- a pending or rejected submission has no members row to be found.
-- AD-6: form_data is the normalized MemberFormValues written ONCE at submit —
-- the applicant's original record (INV-4); approve writes only the outcome
-- columns (status, member_id, decided_by, decided_at), never form_data.

CREATE TABLE IF NOT EXISTS submissions (
  id           serial PRIMARY KEY,

  -- The applicant's submission, exactly as the shared validator normalized it
  -- at submit time (section empty — the secretary assigns it at approve).
  form_data    jsonb NOT NULL,

  status       text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'approved', 'rejected')),

  member_id    integer REFERENCES members (id),
  decided_by   integer REFERENCES secretaries (id),
  decided_at   timestamptz,

  -- intake + abuse guards only (AD-8); secretaries-only like everything else
  submitted_at timestamptz NOT NULL DEFAULT now(),
  submitted_ip text
);

-- One member is produced by at most one approval (DB-level guard behind the
-- approve transaction's FOR UPDATE check, E03-REQ-08; sibling of
-- idx_digitizations_member).
CREATE UNIQUE INDEX IF NOT EXISTS idx_submissions_member ON submissions (member_id)
  WHERE member_id IS NOT NULL;
-- The review queue.
CREATE INDEX IF NOT EXISTS idx_submissions_pending ON submissions (submitted_at)
  WHERE status = 'pending';
-- The per-IP rate-limit window (AD-8).
CREATE INDEX IF NOT EXISTS idx_submissions_ip ON submissions (submitted_ip, submitted_at);
