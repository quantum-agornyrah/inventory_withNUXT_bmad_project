#!/usr/bin/env bash
# verify-s2.sh — I/O matrix checks for the story "A secretary finds and fixes a member".
#
# Prereqs: database migrated + seeded (npm run db:migrate && npm run db:seed)
# and the dev server running (npm run dev, default port 3000).
#
# Idempotent: fixture names/phones carry a per-run token, membership numbers
# are asserted relative to the current max, and filters are asserted as
# "only matching rows" so rerunning the script passes.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PORT="${PORT:-3000}"
BASE="http://127.0.0.1:${PORT}"

get_env() { sed -n "s/^[[:space:]]*$1=//p" "$ROOT/.env" | head -1; }
DB_URL="$(get_env DATABASE_URL)"
SECRETARY_1_NAME="$(get_env SECRETARY_1_NAME)"
SECRETARY_1_PASSWORD="$(get_env SECRETARY_1_PASSWORD)"

if [ -z "$DB_URL" ] || [ -z "$SECRETARY_1_NAME" ] || [ -z "$SECRETARY_1_PASSWORD" ]; then
  echo "ERROR: $ROOT/.env is missing (DATABASE_URL / SECRETARY_1_NAME / SECRETARY_1_PASSWORD)." >&2
  exit 2
fi

if [ -d /tmp/opencode ]; then
  TMP="$(mktemp -d /tmp/opencode/verify-s2.XXXXXX)"
else
  TMP="$(mktemp -d)"
fi
JAR="$TMP/jar.txt"
trap 'rm -rf "$TMP"' EXIT

# Per-run token: fixture names embed it in full, phones as 9<token><n>, so
# searches never collide with fixtures from earlier runs.
RUN="$(date +%s)$((RANDOM % 90000 + 10000))"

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

# List assertions on a saved /api/members response: file, then member ids.
has_ids() { # file id... -> 0 when all listed ids are present
  python3 - "$@" <<'PYEOF'
import json, sys
rows = json.load(open(sys.argv[1], encoding="utf-8"))
ids = {r["id"] for r in rows}
sys.exit(0 if all(int(a) in ids for a in sys.argv[2:]) else 1)
PYEOF
}
lacks_ids() { # file id... -> 0 when none of the listed ids are present
  python3 - "$@" <<'PYEOF'
import json, sys
rows = json.load(open(sys.argv[1], encoding="utf-8"))
ids = {r["id"] for r in rows}
sys.exit(0 if not any(int(a) in ids for a in sys.argv[2:]) else 1)
PYEOF
}
row_count() { # file -> count
  python3 -c 'import json,sys; print(len(json.load(open(sys.argv[1], encoding="utf-8"))))' "$1"
}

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

echo "== INV-5 — unauthenticated search / edit / delete / restore =="
req GET "$BASE/api/members?q=verifytwo&status=deleted"
check "unauthenticated filtered list is 401 with no member data" \
  $([ "$CODE" = "401" ] && ! grep -q 'full_name' <<< "$BODY" && echo 0 || echo 1)

req PATCH "$BASE/api/members/1" -H 'Content-Type: application/json' \
  -d '{"full_name":"x","section":"Quiz","declared_by":"x"}'
check "unauthenticated PATCH /api/members/1 is 401" $([ "$CODE" = "401" ] && echo 0 || echo 1)

req DELETE "$BASE/api/members/1"
check "unauthenticated DELETE /api/members/1 is 401" $([ "$CODE" = "401" ] && echo 0 || echo 1)

req POST "$BASE/api/members/1/restore"
check "unauthenticated POST /api/members/1/restore is 401" $([ "$CODE" = "401" ] && echo 0 || echo 1)

req POST "$BASE/api/auth/login" -c "$JAR" -H 'Content-Type: application/json' \
  -d "{\"name\":\"$SECRETARY_1_NAME\",\"password\":\"$SECRETARY_1_PASSWORD\"}"
check "secretary 1 signs in" $([ "$CODE" = "200" ] && grep -q 'cyo_session' "$JAR" && echo 0 || echo 1)

echo "== fixtures =="
python3 - "$TMP/alpha.json" "$RUN" <<'PYEOF'
import json, sys
json.dump({
  "full_name": f"Verifytwo Alpha {sys.argv[2]}",
  "preferred_name": "Alpha",
  "dob": "2013-03-04",
  "age": 13,
  "gender": "Female",
  "section": "Young Apostles (12\u201317)",
  "member_phone": f"024{sys.argv[2]}1",
  "guardian_name": "Guardian Alpha",
  "guardian_phone": f"024{sys.argv[2]}3",
  "activities": ["Quiz", "Other"],
  "other_text": "Pottery",
  "photo_consent": "agree",
  "declared_by": "Guardian Alpha",
  "declaration_date": "2026-12-10"
}, open(sys.argv[1], "w"), ensure_ascii=False)
PYEOF
req POST "$BASE/api/members" -b "$JAR" -H 'Content-Type: application/json' --data-binary @"$TMP/alpha.json"
ALPHA_ID="$(json_get id <<< "$BODY")"
ALPHA_NUM="$(json_get number <<< "$BODY")"

python3 - "$TMP/beta.json" "$RUN" <<'PYEOF'
import json, sys
json.dump({
  "full_name": f"Verifytwo Beta {sys.argv[2]}",
  "section": "Infant Jesus (6\u201311)",
  "guardian_phone": f"024{sys.argv[2]}4",
  "declared_by": "Guardian Beta",
  "declaration_date": "2026-12-10"
}, open(sys.argv[1], "w"), ensure_ascii=False)
PYEOF
req POST "$BASE/api/members" -b "$JAR" -H 'Content-Type: application/json' --data-binary @"$TMP/beta.json"
BETA_ID="$(json_get id <<< "$BODY")"
BETA_NUM="$(json_get number <<< "$BODY")"

FIXTURES_OK=1
if [ -n "$ALPHA_ID" ] && [ -n "$BETA_ID" ] && [ "$ALPHA_ID" != "$BETA_ID" ]; then FIXTURES_OK=0; fi
check "two search fixtures saved (ids $ALPHA_ID, $BETA_ID)" "$FIXTURES_OK"

echo "== E01-REQ-06 — name and phone search =="
req GET "$BASE/api/members" -G --data-urlencode "q=VERIFYTWO ALPHA" -b "$JAR"
printf '%s' "$BODY" > "$TMP/l1.json"
R=1
if [ "$CODE" = "200" ] && has_ids "$TMP/l1.json" "$ALPHA_ID" && lacks_ids "$TMP/l1.json" "$BETA_ID"; then
  python3 - "$TMP/l1.json" <<'PYEOF' && R=0 || R=1
import json, sys
rows = json.load(open(sys.argv[1], encoding="utf-8"))
sys.exit(0 if rows and all("verifytwo alpha" in r["name"].lower() for r in rows) else 1)
PYEOF
fi
check "case-insensitive partial name search returns only name matches" "$R"

req GET "$BASE/api/members" -b "$JAR" --get --data-urlencode "q=alpha"
printf '%s' "$BODY" > "$TMP/l2.json"
R=1
if [ "$CODE" = "200" ] && has_ids "$TMP/l2.json" "$ALPHA_ID" && lacks_ids "$TMP/l2.json" "$BETA_ID"; then
  python3 - "$TMP/l2.json" <<'PYEOF' && R=0 || R=1
import json, sys
rows = json.load(open(sys.argv[1], encoding="utf-8"))
sys.exit(0 if rows and all("alpha" in r["name"].lower() for r in rows) else 1)
PYEOF
fi
check "lowercase partial name search finds the fixture, excludes others" "$R"

req GET "$BASE/api/members" -b "$JAR" --get --data-urlencode "q=024${RUN}1"
printf '%s' "$BODY" > "$TMP/l3.json"
R=1
if [ "$CODE" = "200" ] && [ "$(row_count "$TMP/l3.json")" = "1" ] && has_ids "$TMP/l3.json" "$ALPHA_ID"; then R=0; fi
check "member-phone digits search matches exactly the member" "$R"

req GET "$BASE/api/members" -b "$JAR" --get --data-urlencode "q=${RUN}4"
printf '%s' "$BODY" > "$TMP/l4.json"
R=1
if [ "$CODE" = "200" ] && [ "$(row_count "$TMP/l4.json")" = "1" ] && has_ids "$TMP/l4.json" "$BETA_ID"; then R=0; fi
check "guardian-phone digits search matches exactly the member" "$R"

req GET "$BASE/api/members" -b "$JAR" --get --data-urlencode "q=024-$RUN-1"
printf '%s' "$BODY" > "$TMP/l4b.json"
R=1
if [ "$CODE" = "200" ] && has_ids "$TMP/l4b.json" "$ALPHA_ID"; then R=0; fi
check "phone digits match even when the query has separators" "$R"

echo "== E01-REQ-07 — section / activity / status filters, each and combined =="
req GET "$BASE/api/members" -b "$JAR" --get --data-urlencode "section=Infant Jesus (6–11)"
printf '%s' "$BODY" > "$TMP/s1.json"
R=1
if [ "$CODE" = "200" ] && has_ids "$TMP/s1.json" "$BETA_ID"; then
  python3 - "$TMP/s1.json" <<'PYEOF' && R=0 || R=1
import json, sys
rows = json.load(open(sys.argv[1], encoding="utf-8"))
sys.exit(0 if all(r["section"] == "Infant Jesus (6\u201311)" for r in rows) else 1)
PYEOF
fi
check "section filter shows only that section" "$R"

req GET "$BASE/api/members" -b "$JAR" --get --data-urlencode "activity=Quiz"
printf '%s' "$BODY" > "$TMP/s2.json"
R=1
if [ "$CODE" = "200" ] && has_ids "$TMP/s2.json" "$ALPHA_ID" && lacks_ids "$TMP/s2.json" "$BETA_ID"; then R=0; fi
check "activity filter keeps members with the activity, drops the rest" "$R"

req GET "$BASE/api/members" -b "$JAR" --get --data-urlencode "q=verifytwo $RUN" --get --data-urlencode "section=Infant Jesus (6–11)"
printf '%s' "$BODY" > "$TMP/s3.json"
R=1
if [ "$CODE" = "200" ] && has_ids "$TMP/s3.json" "$BETA_ID" && lacks_ids "$TMP/s3.json" "$ALPHA_ID"; then R=0; fi
check "section combined with q narrows to the matches" "$R"

req GET "$BASE/api/members" -b "$JAR" --get --data-urlencode "q=verifytwo $RUN" --get --data-urlencode "activity=Quiz"
printf '%s' "$BODY" > "$TMP/s4.json"
R=1
if [ "$CODE" = "200" ] && [ "$(row_count "$TMP/s4.json")" = "1" ] && has_ids "$TMP/s4.json" "$ALPHA_ID"; then R=0; fi
check "activity combined with q narrows to the matches" "$R"

req GET "$BASE/api/members" -b "$JAR" --get --data-urlencode "status=deleted" --get --data-urlencode "q=verifytwo $RUN"
printf '%s' "$BODY" > "$TMP/s5.json"
R=1
if [ "$CODE" = "200" ] && lacks_ids "$TMP/s5.json" "$ALPHA_ID" "$BETA_ID"; then R=0; fi
check "status=deleted excludes the active fixtures" "$R"

echo "== E01-REQ-15 — no matches =="
req GET "$BASE/api/members" -b "$JAR" --get --data-urlencode "q=zzqqxxnomatchmember"
printf '%s' "$BODY" > "$TMP/e1.json"
check "query matching nothing is an empty 200, not an error" \
  $([ "$CODE" = "200" ] && [ "$(row_count "$TMP/e1.json")" = "0" ] && echo 0 || echo 1)

echo "== page renders =="
req GET "$BASE/" -b "$JAR"
check "list page renders the search/filter toolbar" \
  $([ "$CODE" = "200" ] && grep -q 'f-q' <<< "$BODY" && grep -q 'f-section' <<< "$BODY" && grep -q 'f-activity' <<< "$BODY" && grep -q 'f-status' <<< "$BODY" && echo 0 || echo 1)

req GET "$BASE/members/$ALPHA_ID/edit" -b "$JAR"
check "edit page renders the form pre-filled with Save changes" \
  $([ "$CODE" = "200" ] && grep -q 'Save changes' <<< "$BODY" && grep -q "Verifytwo Alpha $RUN" <<< "$BODY" && echo 0 || echo 1)

echo "== E01-REQ-04 — edit =="
NUM_BEFORE="$(psqlq "SELECT number FROM members WHERE id = $ALPHA_ID")"
CREATED_BEFORE="$(psqlq "SELECT created_at FROM members WHERE id = $ALPHA_ID")"
SERIES_BEFORE="$(psqlq "SELECT next FROM number_series WHERE id = 1")"

python3 - "$TMP/edit1.json" "$RUN" <<'PYEOF'
import json, sys
json.dump({
  "full_name": f"Verifytwo Alpha {sys.argv[2]} Fixed",
  "preferred_name": "Alfie",
  "dob": "2013-03-04",
  "age": 14,
  "gender": "Female",
  "section": "Christian Soldiers (18+)",
  "member_phone": f"024{sys.argv[2]}1",
  "guardian_name": "Guardian Alpha",
  "guardian_phone": f"024{sys.argv[2]}3",
  "activities": ["Quiz"],
  "photo_consent": "disagree",
  "declared_by": "Alfie herself",
  "declaration_date": "2026-12-11"
}, open(sys.argv[1], "w"), ensure_ascii=False)
PYEOF
req PATCH "$BASE/api/members/$ALPHA_ID" -b "$JAR" -H 'Content-Type: application/json' --data-binary @"$TMP/edit1.json"
check "edit saves (200) keeping the same number" \
  $([ "$CODE" = "200" ] && [ "$(json_get number <<< "$BODY")" = "$ALPHA_NUM" ] && echo 0 || echo 1)

sleep 0.1
R=1
psqlq "SELECT (
  full_name = 'Verifytwo Alpha $RUN Fixed'
  AND preferred_name = 'Alfie'
  AND age = 14
  AND section = 'Christian Soldiers (18+)'
  AND photo_consent = 'disagree'
  AND declared_by = 'Alfie herself'
  AND declaration_date = DATE '2026-12-11'
  AND number = $ALPHA_NUM
  AND created_at = TIMESTAMPTZ '$CREATED_BEFORE'
) FROM members WHERE id = $ALPHA_ID" | grep -q '^t$' && R=0
check "changed fields persist; number and created_at unchanged (psql)" "$R"

ACTS="$(psqlq "SELECT string_agg(a.name, ',' ORDER BY a.name) FROM member_activities ma JOIN activities a ON a.id = ma.activity_id WHERE ma.member_id = $ALPHA_ID")"
check "activity links replaced (Other dropped, Quiz kept)" $([ "$ACTS" = "Quiz" ] && echo 0 || echo 1)
check "number series untouched by the edit (no new number)" \
  $([ "$(psqlq "SELECT next FROM number_series WHERE id = 1")" = "$SERIES_BEFORE" ] && echo 0 || echo 1)

req GET "$BASE/api/members/$ALPHA_ID" -b "$JAR"
check "detail shows the edited values" \
  $([ "$CODE" = "200" ] && grep -q '"preferred_name": *"Alfie"' <<< "$BODY" && echo 0 || echo 1)

req PATCH "$BASE/api/members/$ALPHA_ID" -b "$JAR" -H 'Content-Type: application/json' \
  -d '{"full_name":"","section":"Nope","declared_by":"X","activities":["Fencing"],"preferred_name":"BLANKED"}'
check "invalid edit is 400 with per-field errors" \
  $([ "$CODE" = "400" ] \
    && [ -n "$(json_get 'data.errors.full_name' <<< "$BODY")" ] \
    && [ -n "$(json_get 'data.errors.section' <<< "$BODY")" ] \
    && [ -n "$(json_get 'data.errors.activities' <<< "$BODY")" ] \
    && echo 0 || echo 1)
PREF_AFTER_BAD="$(psqlq "SELECT preferred_name FROM members WHERE id = $ALPHA_ID")"
check "invalid edit saved nothing" $([ "$PREF_AFTER_BAD" = "Alfie" ] && echo 0 || echo 1)

# valid body isolates the unknown-id case (not a validation 400):
req PATCH "$BASE/api/members/999999" -b "$JAR" -H 'Content-Type: application/json' \
  -d '{"full_name":"Ghost","section":"Young Apostles (12–17)","declared_by":"Ghost"}'
check "edit of an unknown member is 404" $([ "$CODE" = "404" ] && echo 0 || echo 1)

echo "== E01-REQ-09 — soft delete =="
MAX_BEFORE_DEL="$(psqlq "SELECT COALESCE(MAX(number), 0) FROM members")"
EXP_NEXT=$((MAX_BEFORE_DEL + 1))

req DELETE "$BASE/api/members/$BETA_ID" -b "$JAR"
check "delete an active member (200)" $([ "$CODE" = "200" ] && echo 0 || echo 1)
check "deleted_at stamped (psql)" \
  $([ "$(psqlq "SELECT deleted_at IS NOT NULL FROM members WHERE id = $BETA_ID")" = "t" ] && echo 0 || echo 1)

req GET "$BASE/api/members" -b "$JAR"
printf '%s' "$BODY" > "$TMP/d1.json"
check "deleted member hidden from the active list" \
  $([ "$CODE" = "200" ] && lacks_ids "$TMP/d1.json" "$BETA_ID" && echo 0 || echo 1)

req GET "$BASE/api/members" -b "$JAR" --get --data-urlencode "status=deleted" --get --data-urlencode "q=verifytwo $RUN"
printf '%s' "$BODY" > "$TMP/d2.json"
R=1
if [ "$CODE" = "200" ] && has_ids "$TMP/d2.json" "$BETA_ID"; then
  python3 - "$TMP/d2.json" <<'PYEOF' && R=0 || R=1
import json, sys
rows = json.load(open(sys.argv[1], encoding="utf-8"))
sys.exit(0 if rows and all(r["deleted"] is True for r in rows) else 1)
PYEOF
fi
check "status=deleted shows the member, badged deleted" "$R"

check "number kept on the deleted row (psql, INV-3)" \
  $([ "$(psqlq "SELECT number FROM members WHERE id = $BETA_ID")" = "$BETA_NUM" ] && echo 0 || echo 1)

python3 - "$TMP/delta.json" "$RUN" <<'PYEOF'
import json, sys
json.dump({
  "full_name": f"Verifytwo Delta {sys.argv[2]}",
  "section": "Christian Soldiers (18+)",
  "member_phone": f"024{sys.argv[2]}5",
  "declared_by": "Delta",
  "declaration_date": "2026-12-10"
}, open(sys.argv[1], "w"), ensure_ascii=False)
PYEOF
req POST "$BASE/api/members" -b "$JAR" -H 'Content-Type: application/json' --data-binary @"$TMP/delta.json"
DELTA_ID="$(json_get id <<< "$BODY")"
check "add after a delete takes the next unused number CYO-$(printf '%04d' "$EXP_NEXT"), never the deleted one's" \
  $([ "$CODE" = "201" ] && [ "$(json_get number <<< "$BODY")" = "$EXP_NEXT" ] && echo 0 || echo 1)

req DELETE "$BASE/api/members/$BETA_ID" -b "$JAR"
check "deleting an already-deleted member is 404" $([ "$CODE" = "404" ] && echo 0 || echo 1)

req GET "$BASE/api/members/$BETA_ID" -b "$JAR"
check "detail opens a deleted member with deleted: true" \
  $([ "$CODE" = "200" ] && [ "$(json_get deleted <<< "$BODY")" = "True" ] && echo 0 || echo 1)

req PATCH "$BASE/api/members/$BETA_ID" -b "$JAR" -H 'Content-Type: application/json' --data-binary @"$TMP/beta.json"
check "edit of a deleted member is 404 (restore first)" $([ "$CODE" = "404" ] && echo 0 || echo 1)

echo "== E01-REQ-10 — restore =="
req POST "$BASE/api/members/$BETA_ID/restore" -b "$JAR"
check "restore a deleted member (200)" $([ "$CODE" = "200" ] && echo 0 || echo 1)
check "deleted_at cleared (psql)" \
  $([ "$(psqlq "SELECT deleted_at IS NULL FROM members WHERE id = $BETA_ID")" = "t" ] && echo 0 || echo 1)

req GET "$BASE/api/members" -b "$JAR" --get --data-urlencode "q=verifytwo $RUN"
printf '%s' "$BODY" > "$TMP/r1.json"
R=1
if [ "$CODE" = "200" ] && has_ids "$TMP/r1.json" "$BETA_ID" "$ALPHA_ID" "$DELTA_ID"; then R=0; fi
R2=1
req GET "$BASE/api/members/$BETA_ID" -b "$JAR"
[ "$CODE" = "200" ] && [ "$(json_get number <<< "$BODY")" = "$BETA_NUM" ] && [ "$(json_get deleted <<< "$BODY")" = "False" ] && R2=0
check "restored member is back in the active list with its original number" \
  $( [ "$R" -eq 0 ] && [ "$R2" -eq 0 ] && echo 0 || echo 1)

req POST "$BASE/api/members/$BETA_ID/restore" -b "$JAR"
check "restoring an active member is 404" $([ "$CODE" = "404" ] && echo 0 || echo 1)

req POST "$BASE/api/members/999999/restore" -b "$JAR"
check "restoring an unknown member is 404" $([ "$CODE" = "404" ] && echo 0 || echo 1)

echo "== INV-3 — gapless series across deletes (KR-2.2 check unchanged) =="
req GET "$BASE/api/numbers/check" -b "$JAR"
OK_CHK="$(json_get ok <<< "$BODY")"
REUSED_N="$(json_get 'reusedNumbers.length' <<< "$BODY")"
MISSING_N="$(json_get 'missingNumbers.length' <<< "$BODY")"
check "numbers/check still reports a gapless series with deleted members present" \
  $([ "$CODE" = "200" ] && [ "$OK_CHK" = "True" ] && [ "$REUSED_N" = "0" ] && [ "$MISSING_N" = "0" ] && echo 0 || echo 1)

GAPS="$(psqlq "SELECT COUNT(*) FROM generate_series(1, (SELECT COALESCE(MAX(number), 0) FROM members)) n WHERE n NOT IN (SELECT number FROM members)")"
DUPS="$(psqlq "SELECT COUNT(*) FROM (SELECT number FROM members GROUP BY number HAVING COUNT(*) > 1) d")"
check "psql cross-check: no gaps, no duplicates after delete/restore" \
  $([ "$GAPS" = "0" ] && [ "$DUPS" = "0" ] && echo 0 || echo 1)

echo
echo "== $PASS passed, $FAIL failed =="
[ "$FAIL" -eq 0 ]
