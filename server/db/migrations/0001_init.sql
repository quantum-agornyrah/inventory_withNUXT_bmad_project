-- 0001_init — CYO membership schema (story: "A secretary adds a member")
-- Follows the PRD ER diagram: members (one column per form field A–H),
-- secretaries, fixed activities set with a link table carrying free-text "Other",
-- and the single-row number_series guarding INV-3 (one gapless CYO-NNNN series).

CREATE TABLE IF NOT EXISTS secretaries (
  id            serial PRIMARY KEY,
  name          text NOT NULL UNIQUE,
  password_hash text NOT NULL
);

CREATE TABLE IF NOT EXISTS members (
  id                      serial PRIMARY KEY,
  number                  integer NOT NULL UNIQUE,

  -- A. Member's Information
  full_name               text NOT NULL,
  preferred_name          text,
  dob                     date,
  age                     integer,
  gender                  text CHECK (gender IS NULL OR gender IN ('Male', 'Female')),
  section                 text NOT NULL
    CHECK (section IN ('Infant Jesus (6–11)', 'Young Apostles (12–17)', 'Christian Soldiers (18+)')),
  class_school            text,
  member_phone            text,
  home_address            text,
  ghana_post_address      text,

  -- B. Parent / Guardian Information
  guardian_name           text,
  guardian_relationship   text,
  guardian_phone          text,
  guardian_alt_phone      text,
  guardian_email          text,

  -- C. Religious Information
  baptized                boolean,
  parish_of_baptism       text,
  first_holy_communion    boolean,
  confirmation            boolean,

  -- D. Emergency Contact
  emergency_name          text,
  emergency_relationship  text,
  emergency_phone         text,

  -- E. Medical Information
  medical_conditions      text,
  allergies               text,

  -- F. Activities of Interest (fixed set lives in activities; "Other" free text in the link)
  special_talent          text,

  -- G. Photo Consent
  photo_consent           text CHECK (photo_consent IS NULL OR photo_consent IN ('agree', 'disagree')),

  -- H. Declaration
  declared_by             text NOT NULL,
  declaration_date        date,

  -- Soft delete (used from story 1.2; number is kept forever — INV-3)
  deleted_at              timestamptz,
  created_at              timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_members_full_name ON members (full_name);
CREATE INDEX IF NOT EXISTS idx_members_section ON members (section);
CREATE INDEX IF NOT EXISTS idx_members_number ON members (number);

CREATE TABLE IF NOT EXISTS activities (
  id   serial PRIMARY KEY,
  name text NOT NULL UNIQUE
);

-- Fixed set from the registration form; "Other" is a link row carrying free text.
INSERT INTO activities (name) VALUES
  ('Choir'),
  ('Dancing'),
  ('Quiz'),
  ('Altar Serving'),
  ('Bible Study'),
  ('Marching / Drill'),
  ('Drama'),
  ('Sports'),
  ('Visits to the Sick & Charity'),
  ('Other')
ON CONFLICT (name) DO NOTHING;

CREATE TABLE IF NOT EXISTS member_activities (
  member_id   integer NOT NULL REFERENCES members (id) ON DELETE CASCADE,
  activity_id integer NOT NULL REFERENCES activities (id) ON DELETE CASCADE,
  other_text  text,
  PRIMARY KEY (member_id, activity_id)
);

-- INV-3: one sequential series; the row is locked FOR UPDATE inside the
-- member-insert transaction so concurrent saves get distinct consecutive numbers.
CREATE TABLE IF NOT EXISTS number_series (
  id   integer PRIMARY KEY CHECK (id = 1),
  next integer NOT NULL CHECK (next >= 1)
);

INSERT INTO number_series (id, next) VALUES (1, 1) ON CONFLICT (id) DO NOTHING;
