#!/bin/bash
PKG=${1:-all}
COUNT=${2:-5}
PASS="openlinkadmin"
API="http://127.0.0.1:7891"
COOKIE="/tmp/openlink_cookie.txt"

curl -s -c "$COOKIE" -X POST "$API/admin/login" \
  -H "Content-Type: application/json" \
  -d "{\"password\":\"$PASS\"}" > /dev/null

create_batch() {
  local name="$1"
  local mins="$2"
  local price="$3"
  local mb="$4"
  echo "=== Generating $COUNT x $name (UGX $price | ${mins} mins | ${mb} MB) ==="
  for ((i=1; i<=COUNT; i++)); do
    RES=$(curl -s -b "$COOKIE" -X POST "$API/admin/add" \
      -H "Content-Type: application/json" \
      -d "{\"name\":\"$name\",\"duration\":$mins,\"price\":$price,\"data_limit\":$mb}")
    CODE=$(echo "$RES" | grep -o '"code":"[^"]*"' | cut -d'"' -f4)
    echo "  [$i] $CODE  ->  $name (UGX $price)"
  done
}

case "$PKG" in
  1) create_batch "Quick Connect (6h)" 360 250 500 ;;
  2) create_batch "Half Day (12h)" 720 500 1024 ;;
  3) create_batch "Full Day (18h)" 1080 750 1536 ;;
  4) create_batch "Premium Day (24h)" 1440 1000 2048 ;;
  5) create_batch "Marathon (30h)" 1800 1250 3072 ;;
  6) create_batch "Weekend Pass (48h)" 2880 1800 4096 ;;
  7) create_batch "Monthly Pro (30d)" 43200 20000 30720 ;;
  all)
    create_batch "Quick Connect (6h)" 360 250 500
    create_batch "Half Day (12h)" 720 500 1024
    create_batch "Full Day (18h)" 1080 750 1536
    create_batch "Premium Day (24h)" 1440 1000 2048
    create_batch "Marathon (30h)" 1800 1250 3072
    create_batch "Weekend Pass (48h)" 2880 1800 4096
    create_batch "Monthly Pro (30d)" 43200 20000 30720
    ;;
  *)
    echo "Invalid package. Use 1-7 or 'all'."
    exit 1
    ;;
esac

rm -f "$COOKIE"
