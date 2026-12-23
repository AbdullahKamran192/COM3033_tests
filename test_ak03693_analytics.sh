#!/usr/bin/env bash

URL=http://localhost:5055


# CHECK VARIABLES BEFORE BEGINNING TESTS

if [ -z "$L1_IP" ]; then
	echo "Layer 1 IP not set, please set export L1_IP before testing. example export L1_IP=10.0.2.90"
	exit 1
elif [ -z "$L3_IP" ]; then
	echo "Layer 3 IP not set, please set export L3_IP before testing.example, export L3_IP=10.0.2.228"
	exit 1
elif [ -z "$CW_ID" ]; then
	echo "CW ID not set, please set export CW_ID before testing.example, export CW_ID=ak03693"
	exit 1
fi


echo $L1_IP

# test 1 get health

HEALTH_RESPONSE=$(curl -s "$URL/health")

echo "Response is ... "
#echo "$HEALTH_RESPONSE"

echo $HEALTH_RESPONSE | python3 -c '
import json
import sys
import os

response = json.load(sys.stdin)

if response["service_id"] == os.environ.get("CW_ID") and response["status"] == "ok":
	print("TEST 1: service id and status PASSED")
else:
	print("TEST 1: service id and status FAILED")
'

# test 2 get metadata

METADATA_RESPONSE=$(curl -s "$URL/metadata")

echo "Test 2: Running metadata check..."

echo $METADATA_RESPONSE | python3 -c '
import json
import sys

response = json.load(sys.stdin)

if response.get("service_id") == "ak03693":
	print("TEST 2: Service id PASSED")
else:
	print("TEST 2: Service id FAILED")

if response.get("supported_engines") == ["mapreduce","spark"]:
	print("TEST 2: Supported engines PASSED")
else:
	print("TEST 2: Supported engines FAILED")

'


# test 3 get valid map reduce request

echo "Test 3: Running Mapreduce job...."

START_TIME=$SECONDS

MAPREDUCE_RESPONSE=$(curl -sS -X POST "$URL/predict" \
    -H "Content-Type: application/json" \
    -d '{
	"county": "SURREY",
	"engine": "mapreduce",
	"house_type": "D",
	"house_value": 500000,
	"postcode": "GU1 5RF"
	}'
)

FINISH_TIME=$SECONDS


echo "MAPREDUCE RESPONSE ..."
#echo "$MAPREDUCE_RESPONSE"

# pass the response to python and check if successful
echo $MAPREDUCE_RESPONSE | python3 -c '
import json
import sys

response = json.load(sys.stdin)

if response["status"] == "SUCCEEDED":
	print("TEST 3: status PASSED")
else:
	print("TEST 3: status FAILED")

if response.get("week_count") == len(response.get("results", {})):
        print("TEST 3: week count PASSED")
else:
        print("TEST 3: week count FAILED")
'

echo "Mapreduce job request completed in $((FINISH_TIME - START_TIME)) seconds."

# test 4 pyspark

echo "Test 4: Running pyspark job..."

START_TIME=$SECONDS

SPARK_RESPONSE=$(curl -sS -X POST "$URL/predict" \
    -H "Content-Type: application/json" \
    -d '{
        "county": "SURREY",
        "engine": "spark",
        "house_type": "D",
        "house_value": 500000,
        "postcode": "GU1 5RF"
        }' 
)

FINISH_TIME=$SECONDS

echo "$SPARK_RESPONSE" | python3 -c '
import json
import sys

response = json.load(sys.stdin)

if response.get("status") == "SUCCEEDED":
	print("TEST 4: Spark job status PASSED")
else:
	print("TEST 4: Spark job status FAILED")


if response.get("week_count") == len(response.get("results", {})):
	print("TEST 4: Week count PASSED")
else:
	print("TEST 4: Week count FAILED")

'
echo "PySpark job finished in $((FINISH_TIME - START_TIME)) seconds."


# Test 5, Compare mapreduce and spark results

python3 -c '
import json
import sys

mapreduce = json.loads(sys.argv[1])
spark = json.loads(sys.argv[2])

if (mapreduce.get("results") and mapreduce["results"] == spark.get("results")):
	print("Test 5: map reduce and spark match PASSED")
else:
	print("Test 5: map reduce and spark match FAILED")

' "$MAPREDUCE_RESPONSE" "$SPARK_RESPONSE"


# Test 6, Invalid engine
INVALID_ENGINE_RESPONSE=$(curl -sS -X POST "$URL/predict" \
    -H "Content-Type: application/json" \
    -d '{
        "county":"SURREY",
        "engine":"KDFGJ",
        "house_type": "D",
        "house_value": 500000,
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


# TEST 15: check HDFS job output exists

JOB_ID=$(echo "$MAPREDUCE_RESPONSE" | python3 -c '
import json
import sys

response = json.load(sys.stdin)
print(response["job_id"])
')


OUTPUT_PATH=/output/ak03693/$CW_ID/hadoop/$JOB_ID/results

if ssh user@$L1_IP "/opt/hadoop-3.4.1/bin/hdfs dfs -test -d $OUTPUT_PATH"; then
	echo "TEST 15 PASSED: Job output directory exists in HDFS"
else
	echo "TEST 15 FAILED: Could not verify job output directory"
fi


# TEST 16: Check jobs successful hdfs output


if ssh user@$L1_IP "/opt/hadoop-3.4.1/bin/hdfs dfs -test -f $OUTPUT_PATH/_SUCCESS"; then
	echo "TEST 16 PASSED: HDFS job completed verified"
else
	echo "TEST 16 FAILED: HDFS job completed not verified"
fi
