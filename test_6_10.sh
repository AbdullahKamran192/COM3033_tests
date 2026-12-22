##!/usr/bin/env bash

URL=http://localhost:5055

# Test 6, Invalid engine



# Test 7, invalid house value

INVALID_HOUSE_RESPONSE=$(curl -sS -X POST "$URL/predict" \
    -H "Content-Type: application/json" \
    -d '{
	"county":"SURREY",
	"engine":"mapreduce",
	"house_type": "D",
	"house_value": "fsdf",
	"postcode": "GU1 5RF"
	}'
)

# error house value must be positive integer , status "FAILED"

echo "$INVALID_HOUSE_RESPONSE" | python3 -c '
import json
import sys

response = json.load(sys.stdin)

if response.get("status") == "FAILED":
	print(f"TEST 7 PASSED: Reason: {response.get("error")}")
else:
	print("TEST 7: Invalid house value FAILED")

'

# Test 8, Invalid house_type


INVALID_HOUSE_TYPE_RESPONSE=$(curl -sS -X POST "$URL/predict" \
    -H "Content-Type: application/json" \
    -d '{
        "county":"SURREY",
        "engine":"mapreduce",
        "house_type": "Z",
        "house_value": "500000",
        "postcode": "GU1 5RF"
        }'
)

echo "$INVALID_HOUSE_TYPE_RESPONSE" | python3 -c '
import json
import sys

response = json.load(sys.stdin)

if response.get("status") == "FAILED":
	print(f"TEST 8 PASSED: Reason: {response.get("error")}")
else:
	print("TEST 8: Invalid house type FAILED")
'

