ARG BASE_IMAGE=minio/minio:latest
FROM ${BASE_IMAGE}

ARG EXPIRES=2y
LABEL maintainer="Vakamo, Inc." quay.expires-after=${EXPIRES}

# Copy custom entrypoint script
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# Set default environment variables
ENV MINIO_ROOT_USER=minio-root-user
ENV MINIO_ROOT_PASSWORD=minio-root-password
ENV MINIO_API_PORT_NUMBER=9000
ENV MINIO_CONSOLE_PORT_NUMBER=9001
ENV MINIO_SCHEME=http
ENV MINIO_DEFAULT_BUCKETS=""

# Expose ports
EXPOSE 9000 9001

ENTRYPOINT ["/usr/local/bin/entrypoint.sh", "minio", "server", "/data"]
