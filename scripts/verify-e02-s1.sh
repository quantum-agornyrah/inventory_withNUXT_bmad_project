#!/usr/bin/env bash
# verify-e02-s1.sh — I/O matrix checks for the story "The drive, digitized".
#
# Prereqs: database migrated + seeded (npm run db:migrate && npm run db:seed)
# and the dev server running (npm run dev, default port 3000).
#
# Rerun-safe: fixture names embed a per-run token, and every digitization the
# script creates is removed by the EXIT trap (the member it confirmed too), so
# the series and the digitizations table return to their previous state.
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
  TMP="$(mktemp -d /tmp/opencode/verify-e02-s1.XXXXXX)"
else
  TMP="$(mktemp -d)"
fi
JAR="$TMP/jar.txt"
# Created digitizations / confirmed member ids, torn down on exit.
DIG_IDS=""
CONFIRMED_MEMBER_ID=""
cleanup() {
  # digitizations reference the confirmed member — drop them first.
  if [ -n "$DIG_IDS" ]; then
    psqlq "DELETE FROM digitizations WHERE id = ANY(ARRAY[$DIG_IDS])" >/dev/null
  fi
  if [ -n "$CONFIRMED_MEMBER_ID" ]; then
    # Hard-deleting the fixture would punch a hole in the series and break the
    # gapless checks of the other verify scripts — rewind the series to sit
    # right behind the highest surviving number.
    psqlq "DELETE FROM member_activities WHERE member_id = $CONFIRMED_MEMBER_ID;
           DELETE FROM members WHERE id = $CONFIRMED_MEMBER_ID;
           UPDATE number_series SET next = (SELECT COALESCE(MAX(number), 0) + 1 FROM members)
           WHERE id = 1 AND next > (SELECT COALESCE(MAX(number), 0) + 1 FROM members)" >/dev/null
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
  out="$(curl -s --max-time 60 -X "$method" -w $'\n%{http_code}' "$@" "$url")"
  CODE="${out##*$'\n'}"
  BODY="${out%$'\n'*}"
}

# Binary GET: body -> file, headers -> .hdr file; echoes the status code.
req_file() { # url jar-file out-file [extra curl args...]
  local url="$1" jar="$2" out="$3"
  shift 3
  curl -s --max-time 60 -o "$out" -D "$out.hdr" -w '%{http_code}' -b "$jar" "$@" "$url"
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

# Extract text from a PDF (same reconstruction as verify-s3.sh): inflate every
# stream and decode the text-showing operands.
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

# Multipart upload helper: upload_scan FILE MIME -> sets CODE and BODY.
upload_scan() {
  req POST "$BASE/api/digitizations" -b "$JAR" \
    -F "scan=@$1;type=$2;filename=form-photo"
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

# A tiny but real JPEG (SOI + EOI markers) — the server stores bytes verbatim.
python3 -c "open('$TMP/scan.jpg','wb').write(bytes.fromhex('ffd8ffdb004300ffffffffffffff' + 'ff'*256 + 'ffd9'))"
printf 'not an image at all' > "$TMP/scan.txt"
head -c 5242880 /dev/urandom > "$TMP/big.bin"

echo "== INV-1 — unauthenticated digitization routes are 401 =="
req POST "$BASE/api/digitizations" -F "scan=@$TMP/scan.jpg;type=image/jpeg;filename=form-photo"
check "unauthenticated upload is 401" $([ "$CODE" = "401" ] && echo 0 || echo 1)
req GET "$BASE/api/digitizations"
check "unauthenticated pending list is 401" $([ "$CODE" = "401" ] && echo 0 || echo 1)
req GET "$BASE/api/digitizations/1"
check "unauthenticated digitization metadata is 401" $([ "$CODE" = "401" ] && echo 0 || echo 1)
CODE="$(req_file "$BASE/api/digitizations/1/scan" /dev/null "$TMP/noauth.jpg")"
check "unauthenticated scan fetch is 401" $([ "$CODE" = "401" ] && echo 0 || echo 1)
req POST "$BASE/api/digitizations/1/confirm" -H 'Content-Type: application/json' -d '{}'
check "unauthenticated confirm is 401" $([ "$CODE" = "401" ] && echo 0 || echo 1)

req POST "$BASE/api/auth/login" -c "$JAR" -H 'Content-Type: application/json' \
  -d "{\"name\":\"$SECRETARY_1_NAME\",\"password\":\"$SECRETARY_1_PASSWORD\"}"
check "secretary 1 signs in" $([ "$CODE" = "200" ] && grep -q 'cyo_session' "$JAR" && echo 0 || echo 1)

echo "== E02-REQ-01 — upload the photographed form =="
LIST_BEFORE="$(req GET "$BASE/api/members" -b "$JAR"; json_get 'length' <<< "$BODY")"
COUNT_BEFORE="$(req GET "$BASE/api/digitizations" -b "$JAR"; json_get confirmedCount <<< "$BODY")"
SERIES_START="$(psqlq "SELECT next FROM number_series WHERE id = 1")"

upload_scan "$TMP/scan.jpg" image/jpeg
DIG_ID="$(json_get id <<< "$BODY")"
[ -n "$DIG_ID" ] && DIG_IDS="$DIG_ID"
check "upload is 201 {id} (digitization $DIG_ID)" $([ "$CODE" = "201" ] && [ -n "$DIG_ID" ] && echo 0 || echo 1)
check "pending row stored with scan bytes (psql)" \
  $([ "$(psqlq "SELECT confirmed_at IS NULL AND octet_length(scan) > 0 AND scan_mime = 'image/jpeg' FROM digitizations WHERE id = $DIG_ID")" = "t" ] \
    && echo 0 || echo 1)

echo "== E02-REQ-01 — bad payloads rejected, nothing stored =="
DIG_COUNT_BEFORE="$(psqlq "SELECT COUNT(*) FROM digitizations")"
upload_scan "$TMP/scan.txt" text/plain
check "non-image MIME is 400 with a field error" \
  $([ "$CODE" = "400" ] && json_get 'data.errors.scan' <<< "$BODY" >/dev/null 2>&1 && echo 0 || echo 1)
upload_scan "$TMP/big.bin" image/jpeg
check "decoded size > 4 MB is 400 with a field error" \
  $([ "$CODE" = "400" ] && json_get 'data.errors.scan' <<< "$BODY" >/dev/null 2>&1 && echo 0 || echo 1)
check "rejected uploads stored nothing (psql)" \
  $([ "$(psqlq "SELECT COUNT(*) FROM digitizations")" = "$DIG_COUNT_BEFORE" ] && echo 0 || echo 1)

echo "== E02-REQ-06 — the pending upload is invisible to list/search/export =="
LIST_AFTER="$(req GET "$BASE/api/members" -b "$JAR"; json_get 'length' <<< "$BODY")"
check "member list unchanged while pending" $([ "$LIST_AFTER" = "$LIST_BEFORE" ] && echo 0 || echo 1)
req GET "$BASE/api/members?q=$RUN" -b "$JAR"
check "search finds no trace of the pending upload" \
  $([ "$(json_get 'length' <<< "$BODY")" = "0" ] && echo 0 || echo 1)
CODE="$(req_file "$BASE/api/members/export" "$JAR" "$TMP/export-pending.pdf")"
R1=1; pdf_extract "$TMP/export-pending.pdf" "digitiz" && R1=0 || true
check "export PDF carries no trace of digitizations" $([ "$CODE" = "200" ] && [ "$R1" = "1" ] && echo 0 || echo 1)
check "number series untouched by the upload" \
  $([ "$(psqlq "SELECT next FROM number_series WHERE id = 1")" = "$SERIES_START" ] && echo 0 || echo 1)
check "pending appears in the digitize queue, not members" \
  $([ "$(req GET "$BASE/api/digitizations" -b "$JAR"; json_get 'pending.0.id' <<< "$BODY")" = "$DIG_ID" ] && echo 0 || echo 1)

echo "== E02-REQ-07 / INV-5 — the scan is served to the secretary only =="
CODE="$(req_file "$BASE/api/digitizations/$DIG_ID/scan" "$JAR" "$TMP/served.jpg")"
check "authenticated scan fetch is 200" $([ "$CODE" = "200" ] && echo 0 || echo 1)
check "scan served with the stored MIME" \
  $(grep -qi 'content-type: *image/jpeg' "$TMP/served.jpg.hdr" && echo 0 || echo 1)
check "served bytes are the stored bytes" $(cmp -s "$TMP/scan.jpg" "$TMP/served.jpg" && echo 0 || echo 1)
req GET "$BASE/api/digitizations/$DIG_ID" -b "$JAR"
check "metadata: pending, blank draft (form_data {})" \
  $([ "$CODE" = "200" ] && [ "$(json_get confirmed <<< "$BODY")" = "False" ] \
    && [ "$(json_get form_data <<< "$BODY")" = "{}" ] && echo 0 || echo 1)

echo "== E02-REQ-02 — the digitize page and review screen render =="
req GET "$BASE/digitize" -b "$JAR"
check "digitize page shows the queue and the confirmed count" \
  $([ "$CODE" = "200" ] && grep -q "$COUNT_BEFORE digitized" <<< "$BODY" && grep -q "/digitize/$DIG_ID" <<< "$BODY" && echo 0 || echo 1)
req GET "$BASE/digitize/$DIG_ID" -b "$JAR"
check "review screen renders the blank A–H form and the scan" \
  $([ "$CODE" = "200" ] && grep -q 'Confirm digitization' <<< "$BODY" && grep -q "/api/digitizations/$DIG_ID/scan" <<< "$BODY" \
    && grep -q "A. Member's Information" <<< "$BODY" && grep -q "H. Declaration" <<< "$BODY" && echo 0 || echo 1)

echo "== INV-2 — invalid confirm: nothing is created, row stays pending =="
python3 - "$TMP/bad.json" "$RUN" <<'PYEOF'
import json, sys
json.dump({"preferred_name": f"E02 Smoke {sys.argv[2]}"}, open(sys.argv[1], "w"))
PYEOF
req POST "$BASE/api/digitizations/$DIG_ID/confirm" -b "$JAR" -H 'Content-Type: application/json' --data-binary @"$TMP/bad.json"
check "invalid confirm is 400 with data.errors" \
  $([ "$CODE" = "400" ] && json_get 'data.errors.full_name' <<< "$BODY" >/dev/null 2>&1 && echo 0 || echo 1)
check "no member created by the invalid confirm (psql)" \
  $([ "$(psqlq "SELECT COUNT(*) FROM members WHERE full_name LIKE 'E02 Smoke $RUN%'")" = "0" ] && echo 0 || echo 1)
check "digitization stays pending after the invalid confirm" \
  $([ "$(psqlq "SELECT confirmed_at IS NULL FROM digitizations WHERE id = $DIG_ID")" = "t" ] && echo 0 || echo 1)
check "no number burned by the invalid confirm" \
  $([ "$(psqlq "SELECT next FROM number_series WHERE id = 1")" = "$SERIES_START" ] && echo 0 || echo 1)

echo "== E02-REQ-05 — confirm creates the numbered member (shared registry) =="
python3 - "$TMP/form.json" "$RUN" <<'PYEOF'
import json, sys
json.dump({
  "full_name": f"E02 Smoke {sys.argv[2]}",
  "section": "Young Apostles (12\u201317)",
  "member_phone": f"024{sys.argv[2]}1",
  "guardian_name": f"Guardian Smoke {sys.argv[2]}",
  "guardian_relationship": "Mother",
  "guardian_phone": f"024{sys.argv[2]}3",
  "activities": ["Quiz", "Other"],
  "other_text": "Pottery",
  "photo_consent": "agree",
  "declared_by": "Guardian Smoke",
  "declaration_date": "2026-12-11"
}, open(sys.argv[1], "w"), ensure_ascii=False)
PYEOF
req POST "$BASE/api/digitizations/$DIG_ID/confirm" -b "$JAR" -H 'Content-Type: application/json' --data-binary @"$TMP/form.json"
MEMBER_ID="$(json_get memberId <<< "$BODY")"
MEMBER_NUM="$(json_get number <<< "$BODY")"
[ -n "$MEMBER_ID" ] && CONFIRMED_MEMBER_ID="$MEMBER_ID"
check "confirm is 201 {memberId, number}" \
  $([ "$CODE" = "201" ] && [ -n "$MEMBER_ID" ] && [ -n "$MEMBER_NUM" ] && echo 0 || echo 1)
check "member took the next number of the single series" $([ "$MEMBER_NUM" = "$SERIES_START" ] && echo 0 || echo 1)
check "series advanced by exactly one" \
  $([ "$(psqlq "SELECT next FROM number_series WHERE id = 1")" = "$((SERIES_START + 1))" ] && echo 0 || echo 1)
check "digitization confirmed and linked to the member (psql)" \
  $([ "$(psqlq "SELECT member_id = $MEMBER_ID AND confirmed_at IS NOT NULL AND form_data ? 'full_name' FROM digitizations WHERE id = $DIG_ID")" = "t" ] \
    && echo 0 || echo 1)

echo "== INV-2/INV-3 — double confirm: 409, no second member, no number burned =="
req POST "$BASE/api/digitizations/$DIG_ID/confirm" -b "$JAR" -H 'Content-Type: application/json' --data-binary @"$TMP/form.json"
check "second confirm is 409" $([ "$CODE" = "409" ] && echo 0 || echo 1)
check "still exactly one member from the fixture (psql)" \
  $([ "$(psqlq "SELECT COUNT(*) FROM members WHERE full_name LIKE 'E02 Smoke $RUN%'")" = "1" ] && echo 0 || echo 1)
check "no number burned by the double confirm" \
  $([ "$(psqlq "SELECT next FROM number_series WHERE id = 1")" = "$((SERIES_START + 1))" ] && echo 0 || echo 1)

echo "== E02-REQ-06 — after confirm the member IS in list/search/export =="
req GET "$BASE/api/members?q=$RUN" -b "$JAR"
check "search finds the confirmed member" \
  $([ "$(json_get 'length' <<< "$BODY")" = "1" ] && [ "$(json_get '0.id' <<< "$BODY")" = "$MEMBER_ID" ] && echo 0 || echo 1)
CODE="$(req_file "$BASE/api/members/export" "$JAR" "$TMP/export-confirmed.pdf")"
R1=1; pdf_extract "$TMP/export-confirmed.pdf" "E02 Smoke $RUN" && R1=0
check "confirmed member appears in the export PDF" "$R1"

echo "== INV-4 — member detail links the scan back =="
req GET "$BASE/api/members/$MEMBER_ID" -b "$JAR"
check "member detail carries digitizationId" \
  $([ "$CODE" = "200" ] && [ "$(json_get digitizationId <<< "$BODY")" = "$DIG_ID" ] && echo 0 || echo 1)
req GET "$BASE/members/$MEMBER_ID" -b "$JAR"
check "member detail page shows the View scan link" \
  $([ "$CODE" = "200" ] && grep -q 'View scan' <<< "$BODY" && grep -q "/api/digitizations/$DIG_ID/scan" <<< "$BODY" && echo 0 || echo 1)

echo "== E02-REQ-08 — the reported confirmed count grew by exactly one =="
COUNT_AFTER="$(req GET "$BASE/api/digitizations" -b "$JAR"; json_get confirmedCount <<< "$BODY")"
check "confirmed count +1 after the confirm" $([ "$COUNT_AFTER" = "$((COUNT_BEFORE + 1))" ] && echo 0 || echo 1)

echo
echo "== $PASS passed, $FAIL failed =="
[ "$FAIL" -eq 0 ]
