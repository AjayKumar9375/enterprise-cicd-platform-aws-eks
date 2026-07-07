#!/usr/bin/env bash
set -Eeuo pipefail

MODE="${1:-fs}"
TARGET="${2:-.}"
TRIVY_IMAGE="${TRIVY_IMAGE:-aquasec/trivy:latest}"
TRIVY_SEVERITY="${TRIVY_SEVERITY:-CRITICAL,HIGH}"
TRIVY_EXIT_CODE="${TRIVY_EXIT_CODE:-1}"

mkdir -p reports/trivy .cache/trivy

run_local() {
  trivy "$@"
}

run_container_fs() {
  docker run --rm \
    -v "${PWD}:/workspace" \
    -v "${PWD}/.cache/trivy:/root/.cache" \
    "${TRIVY_IMAGE}" "$@"
}

run_container_image() {
  docker run --rm \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v "${PWD}/.cache/trivy:/root/.cache" \
    -v "${PWD}/reports/trivy:/reports" \
    "${TRIVY_IMAGE}" "$@"
}

if [ "${MODE}" = "fs" ]; then
  if command -v trivy >/dev/null 2>&1; then
    run_local fs --format json --output reports/trivy/trivy-fs.json "${TARGET}"
    run_local fs --format sarif --output reports/trivy/trivy-fs.sarif "${TARGET}"
    run_local fs --severity "${TRIVY_SEVERITY}" --exit-code "${TRIVY_EXIT_CODE}" "${TARGET}"
  else
    run_container_fs fs --format json --output /workspace/reports/trivy/trivy-fs.json /workspace
    run_container_fs fs --format sarif --output /workspace/reports/trivy/trivy-fs.sarif /workspace
    run_container_fs fs --severity "${TRIVY_SEVERITY}" --exit-code "${TRIVY_EXIT_CODE}" /workspace
  fi
elif [ "${MODE}" = "image" ]; then
  : "${TARGET:?Image target is required for image scan}"
  if command -v trivy >/dev/null 2>&1; then
    run_local image --format json --output reports/trivy/trivy-image.json "${TARGET}"
    run_local image --format sarif --output reports/trivy/trivy-image.sarif "${TARGET}"
    run_local image --severity "${TRIVY_SEVERITY}" --exit-code "${TRIVY_EXIT_CODE}" "${TARGET}"
  else
    run_container_image image --format json --output /reports/trivy-image.json "${TARGET}"
    run_container_image image --format sarif --output /reports/trivy-image.sarif "${TARGET}"
    run_container_image image --severity "${TRIVY_SEVERITY}" --exit-code "${TRIVY_EXIT_CODE}" "${TARGET}"
  fi
else
  echo "Usage: $0 fs [path] | image <image-uri>"
  exit 2
fi
