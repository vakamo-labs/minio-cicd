# CI/CD Image for MinIO

A custom MinIO Docker image designed for CI/CD environments with automatic bucket creation and flexible configuration via environment variables.

**🎯 Problem Solved**: Eliminates the need for complex GitHub Actions workflows with manual MinIO setup, health checking, and bucket creation steps.

This hopefully becomes obsolete once either:
- [MinIO fixes its image](https://github.com/minio/minio/issues/21506)
- [GitHub Actions suck](https://github.com/orgs/community/discussions/52675) [less](https://github.com/orgs/community/discussions/52675)

## Features

- **Environment-based Configuration**: Configure MinIO entirely through environment variables
- **Automatic Bucket Creation**: Automatically creates specified S3 buckets on startup
- **Health Check Integration**: Built-in health checking and wait mechanisms
- **Flexible Port Configuration**: Configurable API and console ports
- **CI/CD Optimized**: Designed specifically for automated testing environments

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `MINIO_ROOT_USER` | `minio-root-user` | MinIO root username |
| `MINIO_ROOT_PASSWORD` | `minio-root-password` | MinIO root password |
| `MINIO_API_PORT_NUMBER` | `9000` | Port for MinIO S3 API |
| `MINIO_CONSOLE_PORT_NUMBER` | `9001` | Port for MinIO web console |
| `MINIO_SCHEME` | `http` | Protocol scheme (http/https) |
| `MINIO_DEFAULT_BUCKETS` | `""` | Comma-separated list of buckets to create on startup |

## Usage

### Basic Usage

```bash
docker run -d --name minio \
  -p 9000:9000 \
  -p 9001:9001 \
  quay.io/vakamo/minio-cicd:latest
```

### Custom Configuration

```bash
docker run -d --name minio \
  -p 31489:31489 \
  -p 31490:31490 \
  -e MINIO_ROOT_USER=s3-user \
  -e MINIO_ROOT_PASSWORD=s3-password \
  -e MINIO_API_PORT_NUMBER=31489 \
  -e MINIO_CONSOLE_PORT_NUMBER=31490 \
  -e MINIO_SCHEME=http \
  -e MINIO_DEFAULT_BUCKETS=tests,data,backup \
  quay.io/vakamo/minio-cicd:latest
```

### GitHub Actions Example

```yaml
jobs:
  test:
    runs-on: ubuntu-latest
    
    services:
      minio:
        image: quay.io/vakamo/minio-cicd:latest
        ports:
          - 9000:9000
          - 9001:9001
        env:
          MINIO_ROOT_USER: s3-user
          MINIO_ROOT_PASSWORD: s3-password
          MINIO_DEFAULT_BUCKETS: tests,data
        options: >-
          --health-cmd "curl -f http://localhost:9000/minio/health/live"
          --health-interval 30s
          --health-timeout 10s
          --health-retries 3
    
    steps:
      - name: Test S3 Connection
        run: |
          # MinIO is automatically configured and buckets are created
          # You can immediately start using the S3 API
          echo "MinIO is ready with buckets: tests, data"
```

### Docker Compose Example

```yaml
version: '3.8'

services:
  minio:
    image: quay.io/vakamo/minio-cicd:latest
    ports:
      - "9000:9000"
      - "9001:9001"
    environment:
      MINIO_ROOT_USER: s3-user
      MINIO_ROOT_PASSWORD: s3-password
      MINIO_DEFAULT_BUCKETS: tests,data,backup
    volumes:
      - minio_data:/data
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:9000/minio/health/live"]
      interval: 30s
      timeout: 10s
      retries: 3

volumes:
  minio_data:
```

## Image Information

The image is automatically built and published to:
- **Registry**: `quay.io/vakamo/minio-cicd`
- **Tags**: `latest`, `amd`, `arm`, and date-tagged versions (e.g., `2025-10-01`)
- **Multi-architecture**: Supports both `linux/amd64` and `linux/arm64`

### Building Locally (Optional)

```bash
cd minio-cicd/images
docker build -f minio-cicd.Dockerfile -t minio-cicd:latest .
```

## How It Works

1. **Startup**: The custom entrypoint script starts MinIO server in the background
2. **Health Check**: Waits for MinIO to become healthy using the health endpoint
3. **Bucket Creation**: Automatically creates any buckets specified in `MINIO_DEFAULT_BUCKETS`
4. **Ready**: MinIO is ready to accept S3 API requests with all buckets pre-created

## Troubleshooting

### Common Issues

1. **Connection Refused**: Ensure the ports are properly mapped and exposed
2. **Bucket Creation Failed**: Check that `MINIO_ROOT_USER` and `MINIO_ROOT_PASSWORD` are correctly set
3. **Health Check Timeout**: MinIO might need more time to start; increase health check intervals

### Logs

To view detailed logs:
```bash
docker logs minio
```

### Manual Bucket Creation

If automatic bucket creation fails, you can create buckets manually:
```bash
docker exec minio /usr/bin/mc alias set local http://localhost:9000 s3-user s3-password
docker exec minio /usr/bin/mc mb local/my-bucket
```

