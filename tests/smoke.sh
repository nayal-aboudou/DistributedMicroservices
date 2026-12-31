#!/usr/bin/env bash
# Creates a product and an order through the gateway, then reads them back.
# Usage: bash tests/smoke.sh http://localhost:5000       (Cassandra)
#        bash tests/smoke.sh http://localhost:5000/sql   (PostgreSQL)
set -euo pipefail
base="${1:-http://localhost:5000}"
name="smoke-$(date +%s)-$RANDOM"

for attempt in $(seq 1 60); do
  [ "$(curl -s -o /dev/null -w '%{http_code}' "$base/products")" = 200 ] &&
    [ "$(curl -s -o /dev/null -w '%{http_code}' "$base/orders")" = 200 ] && break
  [ "$attempt" = 60 ] && { echo "FAIL: the gateway did not answer in time"; exit 1; }
  sleep 2
done

post() { curl -s -w '\n%{http_code}' -H 'Content-Type: application/json' -d "$2" "$base/$1"; }
id_of() { grep -o '"id":"[^"]*"' | head -1 | cut -d'"' -f4; }

created=$(post products "{\"name\":\"$name\",\"price\":12.5}")
[ "$(tail -1 <<<"$created")" = 201 ] || { echo "FAIL: product not created: $created"; exit 1; }
product=$(id_of <<<"$created")
curl -s "$base/products" | grep -q "$name" || { echo "FAIL: product not found"; exit 1; }

created=$(post orders "{\"productId\":\"$product\",\"quantity\":3}")
[ "$(tail -1 <<<"$created")" = 201 ] || { echo "FAIL: order not created: $created"; exit 1; }
order=$(id_of <<<"$created")
curl -s "$base/orders" | grep -q "$order" || { echo "FAIL: order not found"; exit 1; }

echo "OK: product $product and order $order created and read back through $base"
