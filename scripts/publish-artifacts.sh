#!/usr/bin/env bash
set -Eeuo pipefail

: "${ARTIFACTORY_URL:?ARTIFACTORY_URL is required}"
: "${ARTIFACTORY_TOKEN:?ARTIFACTORY_TOKEN is required}"

ARTIFACTORY_REPOSITORY="${ARTIFACTORY_REPOSITORY:-enterprise-cicd}"
BUILD_ID="${BUILD_ID:-${GITHUB_RUN_ID:-${BUILD_NUMBER:-local}}}"
BASE_URL="${ARTIFACTORY_URL%/}/${ARTIFACTORY_REPOSITORY}/${BUILD_ID}"

upload_file() {
  local file="$1"
  local relative="${file#./}"
  curl --fail --silent --show-error \
    -H "Authorization: Bearer ${ARTIFACTORY_TOKEN}" \
    -T "${file}" \
    "${BASE_URL}/${relative}"
}

if [ -d reports ]; then
  find reports -type f -print0 | while IFS= read -r -d '' file; do
    upload_file "${file}"
  done
fi

if [ -d dist ]; then
  find dist -type f -print0 | while IFS= read -r -d '' file; do
    upload_file "${file}"
  done
fi
