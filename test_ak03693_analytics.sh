##!/usr/bin/env bash

URL=http://localhost:5055

# test 1 get health

HEALTH_RESPONSE=$(curl -s "$URL/health")

echo "Response is ... "
#echo "$HEALTH_RESPONSE"

echo $HEALTH_RESPONSE | python3 -c '
import json
import sys

response = json.load(sys.stdin)

if response["service_id"] == "ak03693" and response["status"] == "ok":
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

echo "$INVALID_HOUSE_RESPONSE"


