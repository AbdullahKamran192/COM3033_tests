#!/usr/bin/env bash


# CHECK VARIABLES BEFORE BEGINNING CHECKING FRONTEND

if [ -z "$FRONTEND_CONTAINER_NAME" ]; then
        echo "FRONTEND CONTAINER NAME not set, please set export FRONTEND_CONTAINER_NAME before testing. example export FRONTEND_CONTAINER_NAME=com3033-group-integration"
        exit 1
elif [ -z "$L3_IP" ]; then
        echo "Layer 3 IP not set, please set export L3_IP before testing.example, export L3_IP=10.0.2.228"
        exit 1
elif [ -z "$CW_ID" ]; then
        echo "CW ID not set, please set export CW_ID before testing.example, export CW_ID=ak03693"
        exit 1
fi




# Check the frontend container is running

if ssh user@$L3_IP "docker inspect -f '{{.State.Status}}' $FRONTEND_CONTAINER_NAME" | grep -qx "running"; then
	echo "PASS: Frontend container is running"
else
	echo "FAIL: frontend container is not runnign"
	exit 1
fi

# Check ak03693 service exists on frontend docker container

if ssh user@$L3_IP "docker exec $FRONTEND_CONTAINER_NAME test -f /app/services/$CW_ID.json"; then
	echo "PASS: Registration file exists"
else
	echo "FAIL: Registration file is missing"
	exit 1
fi

# Check if  frontend API is reachable

if ssh user@$L3_IP "curl -f http://localhost:6060/health"; then
	echo "PASS: FRONTEND API IS REACHABLE"
else
	echo "FAIL: FRONTEND API IS NOT REACHABLE"
	exit 1
fi
