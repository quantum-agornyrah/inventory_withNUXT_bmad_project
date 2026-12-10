#!/usr/bin/env bash
# verify-s1.sh — I/O matrix checks for the story "A secretary adds a member".
#
# Prereqs: database migrated + seeded (npm run db:migrate && npm run db:seed)
# and the dev server running (npm run dev, default port 3000).
#
# Idempotent: membership numbers are asserted relative to the current max,
# so rerunning the script passes.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PORT="${PORT:-3000}"
BASE="http://127.0.0.1:${PORT}"

get_env() { sed -n "s/^[[:space:]]*$1=//p" "$ROOT/.env" | head -1; }
DB_URL="$(get_env DATABASE_URL)"
SECRETARY_1_NAME="$(get_env SECRETARY_1_NAME)"
SECRETARY_1_PASSWORD="$(get_env SECRETARY_1_PASSWORD)"
SECRETARY_2_NAME="$(get_env SECRETARY_2_NAME)"
SECRETARY_2_PASSWORD="$(get_env SECRETARY_2_PASSWORD)"

if [ -z "$DB_URL" ] || [ -z "$SECRETARY_1_NAME" ] || [ -z "$SECRETARY_1_PASSWORD" ]; then
  echo "ERROR: $ROOT/.env is missing (DATABASE_URL / SECRETARY_1_NAME / SECRETARY_1_PASSWORD)." >&2
  exit 2
fi

if [ -d /tmp/opencode ]; then
  TMP="$(mktemp -d /tmp/opencode/verify-s1.XXXXXX)"
else
  TMP="$(mktemp -d)"
fi
JAR1="$TMP/jar1.txt"
JAR2="$TMP/jar2.txt"
trap 'rm -rf "$TMP"' EXIT

PASS=0
FAIL=0
check() { # name, 0=pass
  if [ "$2" -eq 0 ]; then PASS=$((PASS + 1)); echo "PASS  $1"
  else FAIL=$((FAIL + 1)); echo "FAIL  $1"; fi
}

# HTTP request helper: req METHOD URL [extra curl args...]  -> sets CODE and BODY
req() {
  local method="$1" url="$2"
  shift 2
  local out
  out="$(curl -s --max-time 30 -X "$method" -w $'\n%{http_code}' "$@" "$url")"
  CODE="${out##*$'\n'}"
  BODY="${out%$'\n'*}"
}

# JSON dotted-path getter from stdin; exit 3 = missing/unparseable
json_get() {
  python3 -c '
import sys, json
try:
    d = json.load(sys.stdin)
    for k in sys.argv[1].split("."):
        if isinstance(d, list):
            d = len(d) if k == "length" else d[int(k)]
        else:
            d = d[k]
except Exception:
    sys.exit(3)
if d is None:
    sys.exit(4)
print(d)
' "$1"
}

psqlq() { psql -v ON_ERROR_STOP=1 -X -tAc "$1" "$DB_URL" 2>/dev/null; }

# Wait for the dev server to come up.
for _ in $(seq 1 60); do
  if curl -s -o /dev/null --max-time 2 "$BASE/login"; then break; fi
  sleep 1
done
req GET "$BASE/login"
if [ "$CODE" != "200" ]; then
  echo "ERROR: dev server not reachable at $BASE (is 'npm run dev' running?)" >&2
  exit 2
fi

echo "== E01-REQ-12 — unauthenticated access =="
req GET "$BASE/"
check "unauthenticated / redirects to sign-in (302 -> /login)" \
  $([ "$CODE" = "302" ] && curl -s -o /dev/null -w '%{redirect_url}' "$BASE/" | grep -q '/login' && echo 0 || echo 1)

req GET "$BASE/members/1"
check "unauthenticated member page redirects to sign-in" \
  $([ "$CODE" = "302" ] && echo 0 || echo 1)

req GET "$BASE/api/members"
check "unauthenticated /api/members returns 401 with no member data" \
  $([ "$CODE" = "401" ] && ! grep -q 'full_name' <<< "$BODY" && echo 0 || echo 1)

req GET "$BASE/api/members/1"
check "unauthenticated /api/members/1 returns 401" \
  $([ "$CODE" = "401" ] && echo 0 || echo 1)

req GET "$BASE/api/numbers/check"
check "unauthenticated /api/numbers/check returns 401" \
  $([ "$CODE" = "401" ] && echo 0 || echo 1)

req GET "$BASE/login"
check "login page is reachable without a session" \
  $([ "$CODE" = "200" ] && echo 0 || echo 1)

echo "== E01-REQ-16 — bad sign-in =="
req POST "$BASE/api/auth/login" -H 'Content-Type: application/json' \
  -d '{"name":"no-such-person","password":"wrong-pass"}'
CODE_UNKNOWN="$CODE"
MSG_UNKNOWN="$(json_get statusMessage <<< "$BODY")"

req POST "$BASE/api/auth/login" -H 'Content-Type: application/json' \
  -d "{\"name\":\"$(get_env SECRETARY_1_NAME)\",\"password\":\"wrong-pass\"}"
CODE_WRONGPASS="$CODE"
MSG_WRONGPASS="$(json_get statusMessage <<< "$BODY")"

check "unknown user is refused with a generic error" \
  $([ "$CODE_UNKNOWN" = "401" ] && [ -n "$MSG_UNKNOWN" ] && ! grep -qi 'member' <<< "$BODY" && echo 0 || echo 1)

check "wrong password is refused with the same generic error (no enumeration)" \
  $([ "$CODE_WRONGPASS" = "401" ] && [ "$MSG_WRONGPASS" = "$MSG_UNKNOWN" ] && [ -n "$MSG_WRONGPASS" ] && echo 0 || echo 1)

echo "== E01-REQ-11 — valid sign-in =="
req POST "$BASE/api/auth/login" -c "$JAR1" -H 'Content-Type: application/json' \
  -d "{\"name\":\"$SECRETARY_1_NAME\",\"password\":\"$SECRETARY_1_PASSWORD\"}"
check "secretary 1 signs in (200 + session cookie set)" \
  $([ "$CODE" = "200" ] && grep -q 'cyo_session' "$JAR1" && echo 0 || echo 1)

req GET "$BASE/api/auth/me" -b "$JAR1"
ME_NAME="$(json_get name <<< "$BODY")"
check "/api/auth/me returns the signed-in secretary" \
  $([ "$ME_NAME" = "$SECRETARY_1_NAME" ] && echo 0 || echo 1)

req GET "$BASE/api/members" -b "$JAR1"
check "member list opens for a signed-in secretary (200)" \
  $([ "$CODE" = "200" ] && echo 0 || echo 1)

req GET "$BASE/" -b "$JAR1"
check "member list page renders for a signed-in secretary" \
  $([ "$CODE" = "200" ] && grep -q 'New member' <<< "$BODY" && echo 0 || echo 1)

req POST "$BASE/api/auth/login" -c "$JAR2" -H 'Content-Type: application/json' \
  -d "{\"name\":\"$SECRETARY_2_NAME\",\"password\":\"$SECRETARY_2_PASSWORD\"}"
check "secretary 2 (the second seeded account) signs in" \
  $([ "$CODE" = "200" ] && grep -q 'cyo_session' "$JAR2" && echo 0 || echo 1)

echo "== E01-REQ-02 / E01-REQ-03 — add members, numbering =="
MAX_BEFORE="$(psqlq 'SELECT COALESCE(MAX(number), 0) FROM members')"
EXP1=$((MAX_BEFORE + 1))
EXP2=$((MAX_BEFORE + 2))
EXP3=$((MAX_BEFORE + 3))

python3 - "$TMP/m1.json" <<'PYEOF'
import json, sys
json.dump({
  "full_name": "Ama Serwaa Nartey",
  "preferred_name": "Ama",
  "dob": "2012-05-14",
  "age": 14,
  "gender": "Female",
  "section": "Young Apostles (12–17)",
  "class_school": "JHS 2 — St. John's SHS",
  "member_phone": "0244000111",
  "home_address": "Kasoa, Akwaley",
  "ghana_post_address": "AKW GP 45",
  "guardian_name": "Kofi Nartey",
  "guardian_relationship": "Father",
  "guardian_phone": "0244222333",
  "guardian_alt_phone": "0209111222",
  "guardian_email": "kofi.nartey@example.com",
  "baptized": True,
  "parish_of_baptism": "St. John the Baptist",
  "first_holy_communion": True,
  "confirmation": False,
  "emergency_name": "Abena Nartey",
  "emergency_relationship": "Aunt",
  "emergency_phone": "0209876543",
  "medical_conditions": "Asthma",
  "allergies": "Peanuts",
  "activities": ["Choir", "Dancing", "Other"],
  "other_text": "Painting",
  "special_talent": "Drawing",
  "photo_consent": "agree",
  "declared_by": "Kofi Nartey",
  "declaration_date": "2026-12-10"
}, open(sys.argv[1], "w"), ensure_ascii=False)
PYEOF

req POST "$BASE/api/members" -b "$JAR1" -H 'Content-Type: application/json' \
  --data-binary @"$TMP/m1.json"
ID1="$(json_get id <<< "$BODY")"
NUM1="$(json_get number <<< "$BODY")"
DISP1="$(json_get displayNumber <<< "$BODY")"
check "full form saves (201) with the next number CYO-$(printf '%04d' "$EXP1")" \
  $([ "$CODE" = "201" ] && [ "$NUM1" = "$EXP1" ] && [ "$DISP1" = "CYO-$(printf '%04d' "$EXP1")" ] && echo 0 || echo 1)

python3 - "$TMP/m2.json" <<'PYEOF'
import json, sys
json.dump({
  "full_name": "Yaw Owusu",
  "section": "Christian Soldiers (18+)",
  "class_school": "Teacher — Kasoa SHS",
  "member_phone": "0551234567",
  "declared_by": "Yaw Owusu",
  "declaration_date": "2026-12-10"
}, open(sys.argv[1], "w"), ensure_ascii=False)
PYEOF

req POST "$BASE/api/members" -b "$JAR1" -H 'Content-Type: application/json' \
  --data-binary @"$TMP/m2.json"
ID2="$(json_get id <<< "$BODY")"
NUM2="$(json_get number <<< "$BODY")"
check "second save gets the consecutive number CYO-$(printf '%04d' "$EXP2")" \
  $([ "$CODE" = "201" ] && [ "$NUM2" = "$EXP2" ] && echo 0 || echo 1)

python3 - "$TMP/m3.json" <<'PYEOF'
import json, sys
json.dump({
  "full_name": "Esi Adjeley",
  "section": "Infant Jesus (6–11)",
  "dob": "2016-01-02",
  "age": 10,
  "gender": "Female",
  "guardian_name": "Akosua Adjeley",
  "guardian_relationship": "Mother",
  "declared_by": "Akosua Adjeley"
}, open(sys.argv[1], "w"), ensure_ascii=False)
PYEOF

req POST "$BASE/api/members" -b "$JAR1" -H 'Content-Type: application/json' \
  --data-binary @"$TMP/m3.json"
ID3="$(json_get id <<< "$BODY")"
NUM3="$(json_get number <<< "$BODY")"
check "third save gets the consecutive number CYO-$(printf '%04d' "$EXP3")" \
  $([ "$CODE" = "201" ] && [ "$NUM3" = "$EXP3" ] && echo 0 || echo 1)

req POST "$BASE/api/members" -b "$JAR1" -H 'Content-Type: application/json' \
  -d '{"section": "Young Apostles (12–17)", "declared_by": "Someone"}'
check "invalid form is refused with validation errors, nothing saved" \
  $([ "$CODE" = "400" ] && [ "$(json_get 'data.errors.full_name' <<< "$BODY")" != "" ] \
    && [ "$(psqlq 'SELECT COALESCE(MAX(number), 0) FROM members')" = "$EXP3" ] && echo 0 || echo 1)

req GET "$BASE/api/members" -b "$JAR1"
printf '%s' "$BODY" > "$TMP/members.json"
python3 - "$ID1" "$ID2" "$ID3" "$TMP/members.json" <<'PYEOF' && R=0 || R=1
import json, sys
lst = json.load(open(sys.argv[4], encoding='utf-8'))
id1, id2, id3 = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3])
rows = {r["id"]: r for r in lst}
ok = id1 in rows and id2 in rows and id3 in rows
ok = ok and rows[id1]["name"] == "Ama Serwaa Nartey"
ok = ok and rows[id1]["section"] == "Young Apostles (12–17)"
ok = ok and rows[id1]["missingContact"] is False
ok = ok and rows[id2]["missingContact"] is False
ok = ok and rows[id3]["missingContact"] is True
sys.exit(0 if ok else 1)
PYEOF
check "list shows the new members (name, section, number) with correct missing-contact flags" "$R"

echo "== E01-REQ-08 / E01-REQ-17 — detail page data =="
req GET "$BASE/api/members/$ID1" -b "$JAR1"
printf '%s' "$BODY" > "$TMP/detail.json"
python3 - "$TMP/detail.json" <<'PYEOF' && R=0 || R=1
import json, sys
d = json.load(open(sys.argv[1], encoding='utf-8'))
checks = {
  "full_name": "Ama Serwaa Nartey",
  "preferred_name": "Ama",
  "gender": "Female",
  "section": "Young Apostles (12–17)",
  "class_school": "JHS 2 — St. John's SHS",
  "member_phone": "0244000111",
  "home_address": "Kasoa, Akwaley",
  "ghana_post_address": "AKW GP 45",
  "guardian_name": "Kofi Nartey",
  "guardian_relationship": "Father",
  "guardian_phone": "0244222333",
  "guardian_alt_phone": "0209111222",
  "guardian_email": "kofi.nartey@example.com",
  "baptized": True,
  "parish_of_baptism": "St. John the Baptist",
  "first_holy_communion": True,
  "confirmation": False,
  "emergency_name": "Abena Nartey",
  "emergency_relationship": "Aunt",
  "emergency_phone": "0209876543",
  "medical_conditions": "Asthma",
  "allergies": "Peanuts",
  "special_talent": "Drawing",
  "photo_consent": "agree",
  "declared_by": "Kofi Nartey",
  "missingContact": False,
}
bad = [k for k, v in checks.items() if d.get(k) != v]
for field, prefix in (("dob", "2012-05-14"), ("declaration_date", "2026-12-10")):
    if not str(d.get(field, "")).startswith(prefix):
        bad.append(field)
if d.get("age") != 14:
    bad.append("age")
acts = {a["name"]: a.get("otherText") for a in d.get("activities", [])}
if acts.get("Other") != "Painting":
    bad.append("other-activity")
if "Choir" not in acts or "Dancing" not in acts:
    bad.append("activities")
sys.exit(1 if bad else 0)
PYEOF
check "detail carries every A–H field incl. guardian, medical, activities, consent, declaration" "$R"

echo "== E01-REQ-19 (KR-2.2) — number-series check =="
req GET "$BASE/api/numbers/check" -b "$JAR1"
OK_CHK="$(json_get ok <<< "$BODY")"
REUSED_N="$(json_get 'reusedNumbers.length' <<< "$BODY")"
MISSING_N="$(json_get 'missingNumbers.length' <<< "$BODY")"
check "in-app check reports a gapless series, zero reused or missing numbers" \
  $([ "$CODE" = "200" ] && [ "$OK_CHK" = "True" ] && [ "$REUSED_N" = "0" ] && [ "$MISSING_N" = "0" ] && echo 0 || echo 1)

GAPS="$(psqlq 'SELECT COUNT(*) FROM generate_series(1, (SELECT COALESCE(MAX(number), 0) FROM members)) n WHERE n NOT IN (SELECT number FROM members)')"
DUPS="$(psqlq 'SELECT COUNT(*) FROM (SELECT number FROM members GROUP BY number HAVING COUNT(*) > 1) d')"
SERIES_NEXT="$(psqlq 'SELECT next FROM number_series WHERE id = 1')"
MAX_NOW="$(psqlq 'SELECT COALESCE(MAX(number), 0) FROM members')"
check "psql cross-check: no gaps, no duplicates, series in step" \
  $([ "$GAPS" = "0" ] && [ "$DUPS" = "0" ] && [ "$SERIES_NEXT" = "$((MAX_NOW + 1))" ] && echo 0 || echo 1)

echo "== INV-3 — concurrent adds =="
MAX_CC="$(psqlq 'SELECT COALESCE(MAX(number), 0) FROM members')"
python3 - "$TMP/cc1.json" "$TMP/cc2.json" <<'PYEOF'
import json, sys
json.dump({"full_name": "Concurrent One", "section": "Young Apostles (12–17)", "declared_by": "Witness"}, open(sys.argv[1], "w"), ensure_ascii=False)
json.dump({"full_name": "Concurrent Two", "section": "Young Apostles (12–17)", "declared_by": "Witness"}, open(sys.argv[2], "w"), ensure_ascii=False)
PYEOF
curl -s -X POST -b "$JAR1" -H 'Content-Type: application/json' --data-binary @"$TMP/cc1.json" \
  "$BASE/api/members" -o "$TMP/cc1.out" &
P1=$!
curl -s -X POST -b "$JAR1" -H 'Content-Type: application/json' --data-binary @"$TMP/cc2.json" \
  "$BASE/api/members" -o "$TMP/cc2.out" &
P2=$!
wait "$P1" "$P2"
N1="$(json_get number < "$TMP/cc1.out")"
N2="$(json_get number < "$TMP/cc2.out")"
CC_OK=1
if [ "$N1" != "$N2" ]; then
  if { [ "$N1" = "$((MAX_CC + 1))" ] && [ "$N2" = "$((MAX_CC + 2))" ]; } ||
     { [ "$N1" = "$((MAX_CC + 2))" ] && [ "$N2" = "$((MAX_CC + 1))" ]; }; then
    CC_OK=0
  fi
fi
check "two simultaneous saves get two distinct consecutive numbers (no gap, no reuse)" "$CC_OK"

echo "== sign-out =="
req POST "$BASE/api/auth/logout" -b "$JAR1" -c "$JAR1"
check "logout clears the session (subsequent /me is 401)" \
  $([ "$CODE" = "200" ] && curl -s -o /dev/null -w '%{http_code}' -b "$JAR1" "$BASE/api/auth/me" | grep -q '^401$' && echo 0 || echo 1)

echo
echo "== $PASS passed, $FAIL failed =="
[ "$FAIL" -eq 0 ]
