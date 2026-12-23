#!/usr/bin/env bash

export CW_ID=ak03693
export L1_IP=10.0.2.90
export L3_IP=10.0.2.228


HADOOP=/opt/hadoop-3.4.1/bin
SPARK=/opt/spark/bin

BACKEND_DIR=/home/user/ak03693_backend_files
DATASET=/data/new_data/pp-2021.csv

LOCAL_DIR=$(cd "$(dirname "$0")" && pwd)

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

