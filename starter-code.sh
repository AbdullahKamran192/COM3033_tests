#!/usr/bin/env bash

# CHECK VARIABLES BEFORE BEGINNING STARTER CODE CHECKS

if [ -z "$L1_IP" ]; then
        echo "Layer 1 IP not set, please set export L1_IP. example export L1_IP=10.0.2.90"
        exit 1
elif [ -z "$L3_IP" ]; then
        echo "Layer 3 IP not set, please set export L3_IP.example, export L3_IP=10.0.2.228"
        exit 1
elif [ -z "$CW_ID" ]; then
        echo "CW ID not set, please set export CW_ID.example, export CW_ID=ak03693"
        exit 1
fi



HADOOP=/opt/hadoop-3.4.1/bin
SPARK=/opt/spark/bin

BACKEND_DIR="/home/user/com3033-week7-analytics/$CW_ID"
DATASET=/data/new_data/pp-2021.csv

LOCAL_DIR=$(cd "$(dirname "$0")" && pwd)

CONTAINER_NAME=com3033-analytics
IMAGE_NAME=com3033-analytics:integration-ready

# Make the backend dir, if not exist
ssh user@$L1_IP "mkdir -p $BACKEND_DIR"


# TEST: Layer 1 first

echo "Checking layer 1..."

if ssh -o BatchMode=yes user@$L1_IP "echo Connected"; then
	echo "Layer 1 connection successful"
else
	echo "ERROR: can not connect to layer 1"
	exit 1
fi

# TEST : Check hadoop, hdfs, yarn and spark
ssh user@$L1_IP "jps"

ssh user@$L1_IP "$HADOOP/hdfs dfs -ls /"

ssh user@$L1_IP "$HADOOP/yarn node -list"

ssh user@$L1_IP "$SPARK/spark-submit --version"

# TEST: check dataset exist in hadoop hdfs

if ssh user@$L1_IP "$HADOOP/hdfs dfs -test -f $DATASET"; then
	echo "PASS: Dataset exists in HDFS"
else
	echo "ERROR: Dataset missing from hdfs"
	exit 1
fi


# TEST : Check backend analytics files...."

if ssh user@$L1_IP "test -f $BACKEND_DIR/mapper.py"; then
	echo "PASS: mapper.py exists"
else
	echo "mapper.py is missing. Attemping to copy..."
	
	if scp "$LOCAL_DIR/mapper.py" user@$L1_IP:$BACKEND_DIR/; then
		echo "mapper.py successfully copied"
	else
		echo "ERROR: Could not copy mapper.py to backend dir"
		exit 1
	fi
fi


if ssh user@$L1_IP "test -f $BACKEND_DIR/reducer.py"; then
        echo "PASS: reducer.py exists"
else
        echo "reducer.py is missing. Attemping to copy..."
           
        if scp "$LOCAL_DIR/reducer.py" user@$L1_IP:$BACKEND_DIR/; then
                echo "reducer.py successfully copied"
        else
                echo "ERROR: Could not copy reducer.py to backend dir"
                exit 1
        fi
fi

if ssh user@$L1_IP "test -f $BACKEND_DIR/weights_mapper.py"; then
        echo "PASS: weights_mapper.py exists"
else
        echo "weights_mapper.py is missing. Attemping to copy..."

        if scp "$LOCAL_DIR/weights_mapper.py" user@$L1_IP:$BACKEND_DIR/; then
                echo "weights_mapper.py successfully copied"
        else
                echo "ERROR: Could not copy weights_mapper.py to backend dir"
                exit 1
        fi
fi

if ssh user@$L1_IP "test -f $BACKEND_DIR/weights_reducer.py"; then
        echo "PASS: weights_reducer.py exists"
else
        echo "weights_reducer.py is missing. Attemping to copy..."

        if scp "$LOCAL_DIR/weights_reducer.py" user@$L1_IP:$BACKEND_DIR/; then
                echo "weights_reducer.py successfully copied"
        else
                echo "ERROR: Could not copy weights_reducer.py to backend dir"
                exit 1
        fi
fi


if ssh user@$L1_IP "test -f $BACKEND_DIR/local_spark_practise.py"; then
        echo "PASS: local_spark_practise.py exists"
else
        echo "local_spark_practise.py is missing. Attemping to copy..."

        if scp "$LOCAL_DIR/local_spark_practise.py" user@$L1_IP:$BACKEND_DIR/; then
                echo "local_spark_practise.py successfully copied"
        else
                echo "ERROR: Could not copy local_spark_practise.py to backend dir"
                exit 1
        fi
fi


if ssh user@$L1_IP "test -f $BACKEND_DIR/ak03693_hadoop_shell_script.sh"; then
        echo "PASS: ak03693_hadoop_shell_script.sh exists"
else
        echo "ak03693_hadoop_shell_script.sh is missing. Attemping to copy..."

        if scp "$LOCAL_DIR/ak03693_hadoop_shell_script.sh" user@$L1_IP:$BACKEND_DIR/; then
                echo "ak03693_hadoop_shell_script.sh successfully copied"
        else
                echo "ERROR: Could not copy ak03693_hadoop_shell_script.sh to backend dir"
                exit 1
        fi
fi

if ssh user@$L1_IP "test -f $BACKEND_DIR/ak03693_pyspark_shell_script.sh"; then
        echo "PASS: ak03693_pyspark_shell_script.sh exists"
else
        echo "ak03693_pyspark_shell_script.sh is missing. Attemping to copy..."

        if scp "$LOCAL_DIR/ak03693_pyspark_shell_script.sh" user@$L1_IP:$BACKEND_DIR/; then
                echo "ak03693_pyspark_shell_script.sh successfully copied"
        else
                echo "ERROR: Could not copy ak03693_pyspark_shell_script.sh to backend dir"
                exit 1
        fi
fi

# Make the wrappers executable
ssh user@$L1_IP "chmod +x $BACKEND_DIR/ak03693_hadoop_shell_script.sh $BACKEND_DIR/ak03693_pyspark_shell_script.sh"

# Check if Docker container exists and running otherwise create

if docker container inspect "$CONTAINER_NAME" > /dev/null 2>&1; then
	echo "Container exists"
	
	# Check if container is running
	if docker inspect -f '{{.State.Status}}' "$CONTAINER_NAME" | grep -q "running"; then
		echo "PASS: The container $CONTAINER_NAME is running."
	else
		echo "The container $CONTAINER_NAME is not running."

		echo "Starting container..."
		
		if docker start "$CONTAINER_NAME"; then
			echo "PASSED: container started successfully."
		else
			echo "ERROR: container could not be started."
			exit 1
		fi
	fi
else
	echo "Container does not exist. Creating container called $CONTAINER_NAME"

	if docker run -d \
		--name "$CONTAINER_NAME" \
		-p 5055:5055 \
		-e SERVICE_ID="$CW_ID" \
		-e BACKEND_IP="$L1_IP" \
		-e BACKEND_USER=user \
		-e BACKEND_WRAPPER="$BACKEND_DIR/ak03693_hadoop_shell_script.sh" \
		-e BACKEND_SPARK_WRAPPER="$BACKEND_DIR/ak03693_pyspark_shell_script.sh" \
		-v "$HOME/.ssh:/root/.ssh:ro" \
		"$IMAGE_NAME"; then
		
		echo "PASS: Container created and started"
	else
		echo "ERROR: Container could not be created or started"
		exit 1
	fi

	
fi

