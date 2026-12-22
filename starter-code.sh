#!/usr/bin/env bash

export CW_ID=ak03693
export L1_IP=10.0.2.90
export L3_IP=10.0.2.228

echo "$L3_IP"


# Check Layer 1 first

ssh "user@$L1_IP" '
	jps
	/opt/hadoop-3.4.1/bin/hdfs dfs -ls /
'

echo "Back to layer 2"


ls -l ~/com3033-week7-analytics/$CW_ID/run_mean_job.sh

docker ps -a --filter name=com3033-analytics
