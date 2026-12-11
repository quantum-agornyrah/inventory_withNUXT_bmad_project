-- 0002_digitization — photographed paper forms (story: "The drive, digitized")
-- Each uploaded scan lives here with its pending state, kept entirely OUT of
-- members so the list/search/export queries (E02-REQ-06) need no new filters:
-- a pending digitization has no members row to be found. Confirming creates the
-- member through the shared registry path and links it back via member_id
-- (INV-4). Scan bytes stay inside Postgres — serverless has no disk and the
-- PRD risk line forbids third-party storage for minors' data.

CREATE TABLE IF NOT EXISTS digitizations (
  id           serial PRIMARY KEY,
  scan         bytea NOT NULL,
  scan_mime    text NOT NULL CHECK (scan_mime IN ('image/jpeg', 'image/png', 'image/webp')),

  -- Review-screen answers, persisted only at confirm (for the record);
  -- {} while pending — there is no resume-a-draft UI in this story.
  form_data    jsonb NOT NULL DEFAULT '{}'::jsonb,

  member_id    integer REFERENCES members (id),
  created_by   integer REFERENCES secretaries (id),
  confirmed_at timestamptz,
  created_at   timestamptz NOT NULL DEFAULT now()
);

-- One member is produced by at most one confirm (double-confirm guard is
-- enforced in the confirm transaction; these indexes serve the joins).
CREATE UNIQUE INDEX IF NOT EXISTS idx_digitizations_member ON digitizations (member_id)
  WHERE member_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_digitizations_pending ON digitizations (created_at)
  WHERE confirmed_at IS NULL;
