#!/usr/bin/env bash
set -euo pipefail


JOB_ID="${1:-}"
if [[ ! "$JOB_ID" =~ ^[A-Za-z0-9._-]+$ ]]; then
    echo "Invalid or missing job ID" >&2
    exit 2
fi

shift

while getopts "v:p:t:c:" option
do
	case "${option}"
		in
		v)house_value=${OPTARG};;
		p)postcode=${OPTARG};;
		t)house_type=${OPTARG};;
		c)county=${OPTARG};;
	esac
done

#echo "house_value : $house_value"
#echo "postcode : $postcode"
#echo "house_type: $house_type"
#echo "county: $county"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

cd "$SCRIPT_DIR"

# Remove previous user_inputs file.
rm -f user_inputs_hadoop.json

jq -n \
        --argjson house_Value "$house_value" \
        --arg postCode "$postcode" \
        --arg house_Type "$house_type" \
	--arg County "$county" \
        '{house_value:  $house_Value, postcode: $postCode, house_type: $house_Type, county: $County}' > user_inputs_hadoop.json


HADOOP_HOME=/opt/hadoop-3.4.1
export PATH="$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PATH"

SERVICE_ID="$(basename "$SCRIPT_DIR")"

HDFS_URI="$("$HADOOP_HOME/bin/hdfs" getconf -confKey fs.defaultFS)"
INPUT="$HDFS_URI/data/new_data/pp-2021.csv"
OUTPUT_ROOT="/output/ak03693/$SERVICE_ID/hadoop"
JOB_ROOT="$OUTPUT_ROOT/$JOB_ID"
WEIGHTS_OUTPUT="$JOB_ROOT/weights"
OUTPUT="$JOB_ROOT/results"
LOG="/tmp/ak03693_hadoop__${SERVICE_ID}_${JOB_ID}.log"

if ! "$HADOOP_HOME/bin/hdfs" dfs -test -e "$INPUT"; then
    echo "HDFS input file not found: $INPUT" >&2
    exit 3
fi

"$HADOOP_HOME/bin/hdfs" dfs -mkdir -p "$JOB_ROOT"
"$HADOOP_HOME/bin/hdfs" dfs -rm -r -f "$JOB_ROOT" >/dev/null 2>&1 || true

STREAMING_JAR="$HADOOP_HOME/share/hadoop/tools/lib/hadoop-streaming-3.4.1.jar"

hadoop jar "$STREAMING_JAR" \
    -D mapreduce.job.reduces=1 \
    -files weights_mapper.py,weights_reducer.py,user_inputs_hadoop.json \
    -input "$INPUT" \
    -output "$WEIGHTS_OUTPUT" \
    -mapper "python3 weights_mapper.py" \
    -reducer "python3 weights_reducer.py" > "$LOG" 2>&1


hdfs dfs -cat "$WEIGHTS_OUTPUT/part-*" > weights.json

hadoop jar "$STREAMING_JAR" \
    -D mapreduce.job.reduces=1 \
    -files mapper.py,reducer.py,user_inputs_hadoop.json,weights.json \
    -input "$INPUT" \
    -output "$OUTPUT" \
    -mapper "python3 mapper.py" \
    -reducer "python3 reducer.py" >> "$LOG" 2>&1

    
"$HADOOP_HOME/bin/hdfs" dfs -cat "$OUTPUT"/part-*
