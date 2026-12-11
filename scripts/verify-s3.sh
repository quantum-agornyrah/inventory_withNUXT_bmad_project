#!/usr/bin/env bash
# verify-s3.sh — I/O matrix checks for the story "The roster, exported and live".
#
# Prereqs: database migrated + seeded (npm run db:migrate && npm run db:seed)
# and the dev server running (npm run dev, default port 3000).
#
# Idempotent: fixture names embed a per-run token; the empty-list check
# soft-deletes every active member and restores exactly the ones that were
# active, so rerunning the script passes. An EXIT trap restores them even if
# the script dies mid-check.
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
  TMP="$(mktemp -d /tmp/opencode/verify-s3.XXXXXX)"
else
  TMP="$(mktemp -d)"
fi
JAR="$TMP/jar.txt"
WIPE_RESTORE_IDS=""
cleanup() {
  if [ -n "$WIPE_RESTORE_IDS" ]; then
    psqlq "UPDATE members SET deleted_at = NULL WHERE id = ANY(ARRAY[$WIPE_RESTORE_IDS])" >/dev/null
  fi
  rm -rf "$TMP"
}
trap cleanup EXIT

# Per-run token: fixture names embed it in full, phones as 024<token><n>.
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

# Binary GET: body -> file, headers -> .hdr file; echoes the status code.
req_file() { # url jar-file out-file [extra curl args...]
  local url="$1" jar="$2" out="$3"
  shift 3
  curl -s --max-time 30 -o "$out" -D "$out.hdr" -w '%{http_code}' -b "$jar" "$@" "$url"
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

# Extract text from a PDF: inflate every stream and decode the text-showing
# operands. pdfkit emits WinAnsi hex strings split by kerning adjustments
# ([<4359> 70 <4f20...> ] TJ), so hex strings are concatenated in order;
# literal (…) strings are decoded as a fallback. latin-1 keeps WinAnsi bytes.
# pdf_extract FILE NEEDLE -> 0 when the needle is in the reconstructed text.
pdf_extract() {
  python3 - "$1" "$2" <<'PYEOF'
import re, sys, zlib

data = open(sys.argv[1], "rb").read()
parts = []
for m in re.finditer(rb"stream\r?\n(.*?)endstream", data, re.S):
    raw = m.group(1)
    try:
        raw = zlib.decompress(raw)
    except zlib.error:
        pass
    text = raw.decode("latin-1", "replace")
    for h in re.finditer(r"<([0-9A-Fa-f]+)>", text):
        hx = h.group(1)
        if len(hx) % 2:
            hx += "0"
        parts.append(bytes.fromhex(hx).decode("latin-1", "replace"))
    for l in re.finditer(r"\((?:[^()\\]|\\.)*\)", text):
        s = l.group(0)[1:-1]
        s = re.sub(r"\\([nrtbf()\\])", lambda x: {"n": "\n", "r": "\r", "t": "\t",
             "b": "\b", "f": "\f"}.get(x.group(1), x.group(1)), s)
        s = re.sub(r"\\([0-7]{1,3})", lambda x: chr(int(x.group(1), 8)), s)
        parts.append(s)

joined = "".join(parts)
sys.exit(0 if sys.argv[2] in joined else 1)
PYEOF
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

echo "== INV-1 — unauthenticated export =="
CODE="$(req_file "$BASE/api/members/export" /dev/null "$TMP/noauth.pdf")"
check "unauthenticated export is 401" $([ "$CODE" = "401" ] && echo 0 || echo 1)
check "unauthenticated export serves no PDF" \
  $(! head -c 5 "$TMP/noauth.pdf" 2>/dev/null | grep -q '%PDF' && echo 0 || echo 1)

req POST "$BASE/api/auth/login" -c "$JAR" -H 'Content-Type: application/json' \
  -d "{\"name\":\"$SECRETARY_1_NAME\",\"password\":\"$SECRETARY_1_PASSWORD\"}"
check "secretary 1 signs in" $([ "$CODE" = "200" ] && grep -q 'cyo_session' "$JAR" && echo 0 || echo 1)

echo "== fixtures =="
python3 - "$TMP/alpha.json" "$RUN" <<'PYEOF'
import json, sys
json.dump({
  "full_name": f"Verifythree Alpha {sys.argv[2]}",
  "section": "Young Apostles (12\u201317)",
  "member_phone": f"024{sys.argv[2]}1",
  "guardian_name": f"Guardian Alpha {sys.argv[2]}",
  "guardian_relationship": "Mother",
  "guardian_phone": f"024{sys.argv[2]}3",
  "activities": ["Quiz", "Other"],
  "other_text": "Pottery",
  "photo_consent": "agree",
  "declared_by": "Guardian Alpha",
  "declaration_date": "2026-12-11"
}, open(sys.argv[1], "w"), ensure_ascii=False)
PYEOF
req POST "$BASE/api/members" -b "$JAR" -H 'Content-Type: application/json' --data-binary @"$TMP/alpha.json"
ALPHA_ID="$(json_get id <<< "$BODY")"

python3 - "$TMP/beta.json" "$RUN" <<'PYEOF'
import json, sys
json.dump({
  "full_name": f"Verifythree Beta {sys.argv[2]}",
  "section": "Infant Jesus (6\u201311)",
  "guardian_name": f"Guardian Beta {sys.argv[2]}",
  "guardian_phone": f"024{sys.argv[2]}4",
  "declared_by": "Guardian Beta",
  "declaration_date": "2026-12-11"
}, open(sys.argv[1], "w"), ensure_ascii=False)
PYEOF
req POST "$BASE/api/members" -b "$JAR" -H 'Content-Type: application/json' --data-binary @"$TMP/beta.json"
BETA_ID="$(json_get id <<< "$BODY")"

FIXTURES_OK=1
if [ -n "$ALPHA_ID" ] && [ -n "$BETA_ID" ] && [ "$ALPHA_ID" != "$BETA_ID" ]; then FIXTURES_OK=0; fi
check "two export fixtures saved (ids $ALPHA_ID, $BETA_ID)" "$FIXTURES_OK"

echo "== page renders =="
req GET "$BASE/" -b "$JAR"
check "list page shows the Export PDF link" \
  $([ "$CODE" = "200" ] && grep -q 'Export PDF' <<< "$BODY" && grep -q '/api/members/export' <<< "$BODY" && echo 0 || echo 1)

echo "== E01-REQ-13 — export the populated roster =="
SERIES_BEFORE="$(psqlq "SELECT next FROM number_series WHERE id = 1")"

CODE="$(req_file "$BASE/api/members/export" "$JAR" "$TMP/export.pdf")"
HDR="$TMP/export.pdf.hdr"
check "authenticated export is 200" $([ "$CODE" = "200" ] && echo 0 || echo 1)
check "response is application/pdf" $(grep -qi 'content-type: *application/pdf' "$HDR" && echo 0 || echo 1)
check "body starts with the %PDF magic" $(head -c 5 "$TMP/export.pdf" | grep -q '%PDF' && echo 0 || echo 1)
# Filename carries the date (UTC day; tolerate ±1 day around midnight).
FNAME_OK=1
grep -qi 'content-disposition: *attachment; *filename="cyo-member-list-[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]\.pdf"' "$HDR" &&
  for d in "$(date -u +%F)" "$(date -u -d 'yesterday' +%F)" "$(date -u -d 'tomorrow' +%F)"; do
    grep -qi "filename=\"cyo-member-list-$d.pdf\"" "$HDR" && FNAME_OK=0 && break
  done
check "attachment filename is cyo-member-list-YYYY-MM-DD.pdf" "$FNAME_OK"

R1=1; pdf_extract "$TMP/export.pdf" "Verifythree Alpha $RUN" && R1=0
check "PDF body lists the member fixture by name" "$R1"
R2=1; pdf_extract "$TMP/export.pdf" "Guardian Alpha $RUN" && R2=0
check "PDF body carries the guardian name" "$R2"
R3=1; pdf_extract "$TMP/export.pdf" "024${RUN}1" && R3=0
check "PDF body carries the member phone" "$R3"
R4=1; pdf_extract "$TMP/export.pdf" "024${RUN}4" && R4=0
check "PDF body carries the guardian-only fixture's phone" "$R4"
R5=1; pdf_extract "$TMP/export.pdf" "CYO Membership List" && R5=0
check "PDF has the title header" "$R5"
req GET "$BASE/api/members/$ALPHA_ID" -b "$JAR"
ALPHA_NUM="$(json_get number <<< "$BODY")"
R6=1; pdf_extract "$TMP/export.pdf" "$(printf 'CYO-%04d' "$ALPHA_NUM")" && R6=0
check "PDF shows the fixture's CYO number" "$R6"

echo "== INV-3 — the export consumes nothing =="
CODE="$(req_file "$BASE/api/members/export" "$JAR" "$TMP/export2.pdf")"
check "second export is 200 (export is a repeatable read)" $([ "$CODE" = "200" ] && echo 0 || echo 1)
check "number series next unchanged before/after exports (psql)" \
  $([ "$(psqlq "SELECT next FROM number_series WHERE id = 1")" = "$SERIES_BEFORE" ] && echo 0 || echo 1)

req GET "$BASE/api/numbers/check" -b "$JAR"
check "numbers/check reports the series still gapless" \
  $([ "$CODE" = "200" ] && [ "$(json_get ok <<< "$BODY")" = "True" ] \
    && [ "$(json_get 'reusedNumbers.length' <<< "$BODY")" = "0" ] \
    && [ "$(json_get 'missingNumbers.length' <<< "$BODY")" = "0" ] && echo 0 || echo 1)

echo "== deleted members are absent from the export =="
req DELETE "$BASE/api/members/$BETA_ID" -b "$JAR"
check "fixture deleted (200)" $([ "$CODE" = "200" ] && echo 0 || echo 1)
CODE="$(req_file "$BASE/api/members/export" "$JAR" "$TMP/export3.pdf")"
R1=1; pdf_extract "$TMP/export3.pdf" "Verifythree Beta $RUN" || R1=0
check "deleted fixture absent from the export" "$R1"
R2=1; pdf_extract "$TMP/export3.pdf" "Verifythree Alpha $RUN" && R2=0
check "active fixture still present in the same export" "$R2"
req POST "$BASE/api/members/$BETA_ID/restore" -b "$JAR"
check "fixture restored (200)" $([ "$CODE" = "200" ] && echo 0 || echo 1)

echo "== E01-REQ-13 — export with zero active members =="
ACTIVE_BEFORE="$(psqlq "SELECT COALESCE(string_agg(id::text, ','), '') FROM members WHERE deleted_at IS NULL")"
if [ -n "$ACTIVE_BEFORE" ]; then
  WIPE_RESTORE_IDS="$ACTIVE_BEFORE"
  psqlq "UPDATE members SET deleted_at = now() WHERE deleted_at IS NULL" >/dev/null
fi
CODE="$(req_file "$BASE/api/members/export" "$JAR" "$TMP/export-empty.pdf")"
R1=1
if [ "$CODE" = "200" ]; then
  pdf_extract "$TMP/export-empty.pdf" "No members." && R1=0
fi
check "empty-list export is a 200 PDF with a 'No members.' line" "$R1"
R2=1; pdf_extract "$TMP/export-empty.pdf" "CYO Membership List" && R2=0
check "empty-list export still carries the title header" "$R2"
if [ -n "$WIPE_RESTORE_IDS" ]; then
  psqlq "UPDATE members SET deleted_at = NULL WHERE id = ANY(ARRAY[$WIPE_RESTORE_IDS])" >/dev/null
  WIPE_RESTORE_IDS=""
  check "previous active members restored (psql)" \
    $([ "$(psqlq "SELECT COUNT(*) FROM members WHERE id = ANY(ARRAY[$ACTIVE_BEFORE]) AND deleted_at IS NULL")" \
       = "$(psqlq "SELECT array_length(ARRAY[$ACTIVE_BEFORE], 1)")" ] && echo 0 || echo 1)
fi

echo "== INV-1 — Secure cookie only over the proxied HTTPS protocol =="
HDRS="$(curl -s --max-time 30 -D - -o /dev/null -X POST "$BASE/api/auth/login" \
  -H 'Content-Type: application/json' -H 'X-Forwarded-Proto: https' \
  -d "{\"name\":\"$SECRETARY_1_NAME\",\"password\":\"$SECRETARY_1_PASSWORD\"}")"
check "login through a proxied HTTPS request sets a Secure session cookie" \
  $(grep -i 'set-cookie: *cyo_session' <<< "$HDRS" | grep -qi 'Secure' && echo 0 || echo 1)

HDRS="$(curl -s --max-time 30 -D - -o /dev/null -X POST "$BASE/api/auth/login" \
  -H 'Content-Type: application/json' \
  -d "{\"name\":\"$SECRETARY_1_NAME\",\"password\":\"$SECRETARY_1_PASSWORD\"}")"
check "localhost plain-HTTP login cookie stays usable (no Secure flag)" \
  $(grep -i 'set-cookie: *cyo_session' <<< "$HDRS" | grep -qi 'cyo_session=.*HttpOnly' &&
    ! grep -i 'set-cookie: *cyo_session' <<< "$HDRS" | grep -qi 'Secure' && echo 0 || echo 1)

echo
echo "== $PASS passed, $FAIL failed =="
[ "$FAIL" -eq 0 ]
