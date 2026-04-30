#!/bin/bash

# ====== DEFAULTS ======
PATH_ARG=""
COOKIE=""
INPUT_FILE=""
SCREEN_DIR="./shots"
OUTPUT_JSON="results.json"

# ====== PARSE ARGS ======
while getopts "d:i:p:c:o:s:" opt; do
  case $opt in
    d) TARGET_DOMAIN="$OPTARG" ;;
    i) INPUT_FILE="$OPTARG" ;;
    p) PATH_ARG="$OPTARG" ;;
    c) COOKIE="$OPTARG" ;;
    o) OUTPUT_JSON="$OPTARG" ;;
    s) SCREEN_DIR="$OPTARG" ;;
    *) echo "Usage: $0 -d domain -i ip_list [-p path] [-c cookie]"; exit 1 ;;
  esac
done

# ====== VALIDATION ======
if [ -z "$TARGET_DOMAIN" ] || [ -z "$INPUT_FILE" ]; then
  echo "[!] Required: -d domain -i ip_list"
  exit 1
fi

FULL_PATH="$TARGET_DOMAIN$PATH_ARG"

echo "[*] Target: $TARGET_DOMAIN"
echo "[*] Path: ${PATH_ARG:-/}"
echo "[*] Cookie: ${COOKIE:-none}"

# ====== BASELINE ======
echo "[*] Getting baseline via httpx..."

HTTPX_BASE_CMD="httpx -u \"https://$TARGET_DOMAIN$PATH_ARG\" -status-code -content-length -title -web-server -silent -json"

if [ -n "$COOKIE" ]; then
  HTTPX_BASE_CMD="$HTTPX_BASE_CMD -H \"Cookie: $COOKIE\""
fi

BASELINE_JSON=$(eval $HTTPX_BASE_CMD 2>/dev/null)


BASE_STATUS=$(echo "$BASELINE_JSON" | jq -r '.status_code // "0"' 2>/dev/null || echo "0")
BASE_LENGTH=$(echo "$BASELINE_JSON" | jq -r '.content_length // "0"' 2>/dev/null || echo "0")

BASE_TITLE=$(echo "$BASELINE_JSON" | jq -r '(.title // "-") | .[0:38]' 2>/dev/null || echo "-")
BASE_SERVER=$(echo "$BASELINE_JSON" | jq -r '.webserver // "-"' 2>/dev/null || echo "-")

echo "[+] Baseline status: $BASE_STATUS"
echo "[+] Baseline length: $BASE_LENGTH"
echo "[+] Baseline title:  $BASE_TITLE"
echo "[+] Baseline server: $BASE_SERVER"

# ====== PROBE ======
echo "[*] Running httpx for probe..."

HTTPX_CMD="httpx -l $INPUT_FILE -H \"Host: $TARGET_DOMAIN\" -status-code -content-length -title -web-server -silent -json"

if [ -n "$PATH_ARG" ]; then
  HTTPX_CMD="$HTTPX_CMD -path \"$PATH_ARG\""
fi

if [ -n "$COOKIE" ]; then
  HTTPX_CMD="$HTTPX_CMD -H \"Cookie: $COOKIE\""
fi

eval $HTTPX_CMD > "$OUTPUT_JSON"

# ====== VISUAL ======
echo "[*] Running gowitness..."

if [ -n "$COOKIE" ]; then
  jq -r '.url' "$OUTPUT_JSON" \
  | gowitness scan file -f - \
    --chrome-header "Cookie: $COOKIE" \
    --screenshot-path "$SCREEN_DIR"
else
  jq -r '.url' "$OUTPUT_JSON" \
  | gowitness scan file -f - \
    --screenshot-path "$SCREEN_DIR"
fi

# ====== TABLE ======
echo "[*] Generating table..."

(
printf "\n"

printf "%-35s %-6s %-7s %-40s %-18s %-8s %s\n" "HOST" "STAT" "LEN" "TITLE" "SERVER" "MATCH" "SCREEN"
printf '%.124s\n' "----------------------------------------------------------------------------------------------------------------------------"


C_RED="\033[1;31m"
C_GREEN="\033[1;32m"
C_YELLOW="\033[1;33m"
C_BLUE="\033[1;34m"
C_RESET="\033[0m"


printf "%-35.35s %-6.6s %-7.7s %-40.40s %-18.18s %b%-8s%b %s\n" \
  "$TARGET_DOMAIN" "$BASE_STATUS" "$BASE_LENGTH" "$BASE_TITLE" "$BASE_SERVER" \
  "$C_BLUE" " ORIGIN" "$C_RESET" "-"


if [ -s "$OUTPUT_JSON" ]; then
  jq -r --arg bs "$BASE_STATUS" --arg bl "$BASE_LENGTH" --arg sd "$SCREEN_DIR" '
  [
    (.url | gsub("https?://";"") | .[0:34]),
    (.status_code|tostring),
    ((.content_length // 0)|tostring),
    ((.title // "-") | .[0:38]),
    ((.webserver // "-") | .[0:16]),
    (
      if ((.status_code|tostring == $bs) and ((.content_length // 0)|tostring == $bl) and ($bs != "0")) then "EXACT"
      elif (.status_code|tostring == $bs and (.content_length // 0) > 3000 and ($bs != "0")) then "CLOSE"
      else "NO"
      end
    ),
    ($sd + "/" + (.url | gsub("https?://";"") | gsub("[/:]";"_")) + ".jpeg")
  ] | @tsv
  ' "$OUTPUT_JSON" | while IFS=$'\t' read -r host stat len title server match screen; do

   
    if [ "$match" = "EXACT" ]; then
      color_code="$C_GREEN"
    elif [ "$match" = "CLOSE" ]; then
      color_code="$C_YELLOW"
    else
      color_code="$C_RED"
    fi

    
    printf "%-35.35s %-6.6s %-7.7s %-40.40s %-18.18s %b%-8s%b %s\n" \
      "$host" "$stat" "$len" "$title" "$server" "$color_code" "$match" "$C_RESET" "$screen"

  done
fi
echo ""
)
