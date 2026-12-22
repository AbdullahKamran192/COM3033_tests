#!/usr/bin/env bash

URL=http://localhost:5055

# Test 6, Invalid engine
INVALID_ENGINE_RESPONSE=$(curl -sS -X POST "$URL/predict" \
    -H "Content-Type: application/json" \
    -d '{
        "county":"SURREY",
        "engine":"KDFGJ",
        "house_type": "D",
        "house_value": "500000",
        "postcode": "GU1 1QT"
        }'
)

echo "$INVALID_ENGINE_RESPONSE" | python3 -c '
import json
import sys

response = json.load(sys.stdin)

if response.get("status") == "FAILED" and "engine must be" in response.get("error", ""):
	print("TEST 6 PASSED: Invalid engine rejected")
else:
	print("TEST 6 FAILED: Invalid engine not correctly handled")

'

# Test 7, invalid house value

INVALID_HOUSE_RESPONSE=$(curl -sS -X POST "$URL/predict" \
    -H "Content-Type: application/json" \
    -d '{
	"county":"SURREY",
	"engine":"mapreduce",
	"house_type": "D",
	"house_value": "dsfg",
	"postcode": "GU1 1QT"
	}'
)

# error house value must be positive integer , status "FAILED"

echo "$INVALID_HOUSE_RESPONSE" | python3 -c '
import json
import sys

response = json.load(sys.stdin)

if response.get("status") == "FAILED":
	print(f"TEST 7 PASSED: Flask API message: {response.get("error")}")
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
        "house_value": 500000,
        "postcode": "GU1 1QT"
        }'
)

echo "$INVALID_HOUSE_TYPE_RESPONSE" | python3 -c '
import json
import sys

response = json.load(sys.stdin)

if response.get("status") == "FAILED":
	print(f"TEST 8 PASSED: Flask API message: {response.get("error")}")
else:
	print("TEST 8: Invalid house type FAILED")
'

# Test 9, Invalid county

INVALID_COUNTY_RESPONSE=$(curl -sS -X POST "$URL/predict" \
    -H "Content-Type: application/json" \
    -d '{
        "county":"DORRBY",
        "engine":"mapreduce",
        "house_type": "D",
        "house_value": 500000,
        "postcode": "GU1 1QT"
        }'
)

echo "$INVALID_COUNTY_RESPONSE" | python3 -c '
import json
import sys

response = json.load(sys.stdin)

if response.get("status") == "FAILED" and response.get("error") == "Invalid county":
	print("TEST 9 PASSED: Program caught the incorrect county")
else:
	print("TEST 9 FAILED: Program did not correctly validate county.")

'

# Test 10, empty county

EMPTY_COUNTY_RESPONSE=$(curl -sS -X POST "$URL/predict" \
    -H "Content-Type: application/json" \
    -d '{
        "county":"",
        "engine":"mapreduce",
        "house_type": "D",
        "house_value": 500000,
        "postcode": "GU1 1QT"
        }'
)

echo "$EMPTY_COUNTY_RESPONSE" | python3 -c '

import json
import sys

response = json.load(sys.stdin)

if response.get("error") and response.get("status") == "FAILED":
	print(f"TEST 10 PASSED: Flask Message: {response.get("error")}")
else:
	print("TEST 10 FAILED")

'

# Test 11, empty request

EMPTY_REQUEST_RESPONSE=$(curl -sS -X POST "$URL/predict" \
    -H "Content-Type: application/json" \
    -d '{}'
)

echo "$EMPTY_REQUEST_RESPONSE" | python3 -c '
import json
import sys

response = json.load(sys.stdin)

if response.get("error") and response.get("status") == "FAILED":
	print(f"TEST 11 PASSED: Flask Message: {response.get("error")}")
else:
	print("TEST 11 FAILED: program did not catch empty input")

'


# Test 12, lower case house type "d" (similar for lowercase county, etc)

LOWER_CASE_INPUT_RESPONSE=$(curl -sS -X POST "$URL/predict" \
    -H "Content-Type: application/json" \
    -d '{
        "county":"SURREY",
        "engine":"mapreduce",
        "house_type": "d",
        "house_value": 500000,
        "postcode": "GU1 1QT"
        }'
)

echo "$LOWER_CASE_INPUT_RESPONSE" | python3 -c '
import json
import sys

response = json.load(sys.stdin)

if response.get("status") == "SUCCEEDED":
	print("TEST 12 PASSED: program dealt with lowercase")
else:
	print("TEST 12 FAILED: program did not correct the input")

'

# TEST 13, Repeating identical request, program should be deterministic

IDENTICAL_RESPONSE_ONE=$(curl -sS -X POST "$URL/predict" \
    -H "Content-Type: application/json" \
    -d '{
        "county":"SURREY",
        "engine":"mapreduce",
        "house_type": "D",
        "house_value": 500000,
        "postcode": "GU1 1QT"
        }'
)

IDENTICAL_RESPONSE_TWO=$(curl -sS -X POST "$URL/predict" \
    -H "Content-Type: application/json" \
    -d '{
        "county":"SURREY",
        "engine":"mapreduce",
        "house_type": "D",
        "house_value": 500000,
        "postcode": "GU1 1QT"
        }'
)

python3 -c '
import json
import sys


response_one = json.loads(sys.argv[1]) 
response_two = json.loads(sys.argv[2])

if response_one.get("results") and response_one.get("results") == response_two.get("results"):
	print("TEST 13 PASSED: Results are deterministic")
else:
	print("TEST 13 FAILED: Results did not match")

if response_one.get("job_id") and response_two.get("job_id") and response_one.get("job_id") != response_two.get("job_id"):
	print("TEST 13 PASSED: Same inputs but different job IDs")
else:
	print("TEST 13 FAILED")
' "$IDENTICAL_RESPONSE_ONE" "$IDENTICAL_RESPONSE_TWO"


# TEST 14, Incorrect address. valid individual inputs but overall address does not exist.


INCORRECT_ADDRESS_RESPONSE=$(curl -sS -X POST "$URL/predict" \
    -H "Content-Type: application/json" \
    -d '{
        "county":"SOMERSET",
        "engine":"mapreduce",
        "house_type": "D",
        "house_value": 500000,
        "postcode": "GU1 1QT"
        }'
)

echo "$INCORRECT_ADDRESS_RESPONSE" | python3 -c '
import json
import sys

response = json.load(sys.stdin)

if response.get("status") == "FAILED":
	print("TEST 14 PASSED: program should not process incorrect address.")
else:
	print("TEST 14 FAILED: program accepted an incorrect address, results could be misleading.") 

'



