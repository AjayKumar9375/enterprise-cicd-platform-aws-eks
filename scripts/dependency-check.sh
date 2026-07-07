#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_NAME="${PROJECT_NAME:-enterprise-app}"
DEPENDENCY_CHECK_IMAGE="${DEPENDENCY_CHECK_IMAGE:-owasp/dependency-check:latest}"
DEPENDENCY_CHECK_FAIL_CVSS="${DEPENDENCY_CHECK_FAIL_CVSS:-7}"

mkdir -p reports/dependency-check .cache/dependency-check

if command -v dependency-check.sh >/dev/null 2>&1; then
  dependency-check.sh \
    --project "${PROJECT_NAME}" \
    --scan . \
    --format ALL \
    --out reports/dependency-check \
    --exclude "**/.git/**" \
    --exclude "**/node_modules/**" \
    --exclude "**/reports/**" \
    --failOnCVSS "${DEPENDENCY_CHECK_FAIL_CVSS}"
else
  docker run --rm \
    -v "${PWD}:/src" \
    -v "${PWD}/reports/dependency-check:/report" \
    -v "${PWD}/.cache/dependency-check:/usr/share/dependency-check/data" \
    "${DEPENDENCY_CHECK_IMAGE}" \
    --project "${PROJECT_NAME}" \
    --scan /src \
    --format ALL \
    --out /report \
    --exclude "**/.git/**" \
    --exclude "**/node_modules/**" \
    --exclude "**/reports/**" \
    --failOnCVSS "${DEPENDENCY_CHECK_FAIL_CVSS}"
fi
