#!/bin/bash
set -e

# Default values
: ${MINIO_ROOT_USER:="minio-root-user"}
: ${MINIO_ROOT_PASSWORD:="minio-root-password"}
: ${MINIO_API_PORT_NUMBER:="9000"}
: ${MINIO_CONSOLE_PORT_NUMBER:="9001"}
: ${MINIO_SCHEME:="http"}
: ${MINIO_DEFAULT_BUCKETS:=""}

# Export MinIO environment variables
export MINIO_ROOT_USER
export MINIO_ROOT_PASSWORD

# Function to wait for MinIO to be healthy
wait_for_minio_health() {
    echo "Waiting for MinIO to be healthy..."
    local max_attempts=30
    local attempt=1
    
    while [ $attempt -le $max_attempts ]; do
        if curl -f -s "${MINIO_SCHEME}://localhost:${MINIO_API_PORT_NUMBER}/minio/health/live" > /dev/null 2>&1; then
            echo "MinIO is healthy"
            return 0
        else
            echo "Attempt $attempt/$max_attempts: MinIO not ready yet, waiting..."
            sleep 2
            attempt=$((attempt + 1))
        fi
    done
    
    echo "MinIO did not become healthy in time"
    return 1
}

# Function to create default buckets
create_default_buckets() {
    if [ -n "$MINIO_DEFAULT_BUCKETS" ]; then
        echo "Setting up MinIO client alias..."
        /usr/bin/mc alias set local "${MINIO_SCHEME}://localhost:${MINIO_API_PORT_NUMBER}" "$MINIO_ROOT_USER" "$MINIO_ROOT_PASSWORD"
        
        echo "Creating default buckets: $MINIO_DEFAULT_BUCKETS"
        IFS=',' read -ra BUCKETS <<< "$MINIO_DEFAULT_BUCKETS"
        for bucket in "${BUCKETS[@]}"; do
            # Trim whitespace using pure bash
            bucket="${bucket#"${bucket%%[![:space:]]*}"}"   # remove leading whitespace
            bucket="${bucket%"${bucket##*[![:space:]]}"}"   # remove trailing whitespace
            if [ -n "$bucket" ]; then
                echo "Creating bucket: $bucket"
                /usr/bin/mc mb "local/$bucket" || echo "Bucket $bucket might already exist"
            fi
        done
    fi
}

# Function to start MinIO in background and setup buckets
start_minio_with_setup() {
    echo "Starting MinIO server..."
    echo "API Port: $MINIO_API_PORT_NUMBER"
    echo "Console Port: $MINIO_CONSOLE_PORT_NUMBER"
    echo "Root User: $MINIO_ROOT_USER"
    
    # Start MinIO server in background
    minio server --console-address ":${MINIO_CONSOLE_PORT_NUMBER}" --address ":${MINIO_API_PORT_NUMBER}" /data &
    MINIO_PID=$!
    
    # Wait for MinIO to be healthy
    if wait_for_minio_health; then
        # Create default buckets
        create_default_buckets
        echo "MinIO setup completed successfully"
    else
        echo "Failed to setup MinIO"
        kill $MINIO_PID 2>/dev/null || true
        exit 1
    fi
    
    # Wait for MinIO process
    wait $MINIO_PID
}

# Check if we're running the default MinIO command
if [ "$1" = "minio" ] && [ "$2" = "server" ]; then
    start_minio_with_setup
else
    # Execute the original command
    exec "$@"
fi