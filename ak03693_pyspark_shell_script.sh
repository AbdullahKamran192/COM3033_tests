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

# Remove previous user_inputs file.
rm -f user_inputs.json

jq -n \
        --argjson house_Value "$house_value" \
        --arg postCode "$postcode" \
        --arg house_Type "$house_type" \
	--arg County "$county" \
        '{house_value:  $house_Value, postcode: $postCode, house_type: $house_Type, county: $County}' > user_inputs.json


HADOOP_HOME=/opt/hadoop-3.4.1
SPARK_HOME=/opt/spark
export PATH="$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$SPARK_HOME/bin:$SPARK_HOME/sbin:$PATH"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SERVICE_ID="$(basename "$SCRIPT_DIR")"
SPARK_APP="$SCRIPT_DIR/local_spark_practise.py"

HDFS_URI="$("$HADOOP_HOME/bin/hdfs" getconf -confKey fs.defaultFS)"
INPUT="$HDFS_URI/data/new_data/pp-2021.csv"
OUTPUT_ROOT="/output/ak03693/$SERVICE_ID"
OUTPUT="$OUTPUT_ROOT/$JOB_ID"
LOG="/tmp/ak03693_spark__${SERVICE_ID}_${JOB_ID}.log"

SPARK_MASTER_IP="$(hostname -I | awk '{print $1}')"
SPARK_MASTER_URL="spark://$SPARK_MASTER_IP:7077"

if ! "$HADOOP_HOME/bin/hdfs" dfs -test -e "$INPUT"; then
    echo "HDFS input file not found: $INPUT" >&2
    exit 3
fi

"$HADOOP_HOME/bin/hdfs" dfs -mkdir -p "$OUTPUT_ROOT"
"$HADOOP_HOME/bin/hdfs" dfs -rm -r -f "$OUTPUT" >/dev/null 2>&1 || true

if ! "$SPARK_HOME/bin/spark-submit" \
    --master "$SPARK_MASTER_URL" \
    "$SPARK_APP" "$INPUT" "user_inputs.json" "$HDFS_URI$OUTPUT" >"$LOG" 2>&1; then
    cat "$LOG" >&2
    exit 1
fi

"$HADOOP_HOME/bin/hdfs" dfs -cat "$OUTPUT"/part-* | sort
