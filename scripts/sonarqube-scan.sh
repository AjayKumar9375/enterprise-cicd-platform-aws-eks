#!/usr/bin/env bash
set -Eeuo pipefail

: "${SONAR_HOST_URL:?SONAR_HOST_URL is required}"
: "${SONAR_TOKEN:?SONAR_TOKEN is required}"

SONAR_PROJECT_KEY="${SONAR_PROJECT_KEY:-enterprise-app}"
SONAR_SCANNER_IMAGE="${SONAR_SCANNER_IMAGE:-sonarsource/sonar-scanner-cli:latest}"
SONAR_QUALITY_GATE_WAIT="${SONAR_QUALITY_GATE_WAIT:-true}"

mkdir -p reports/sonarqube

if command -v sonar-scanner >/dev/null 2>&1; then
  sonar-scanner \
    -Dsonar.host.url="${SONAR_HOST_URL}" \
    -Dsonar.token="${SONAR_TOKEN}" \
    -Dsonar.projectKey="${SONAR_PROJECT_KEY}" \
    -Dsonar.qualitygate.wait="${SONAR_QUALITY_GATE_WAIT}"
else
  docker run --rm \
    -e SONAR_HOST_URL="${SONAR_HOST_URL}" \
    -e SONAR_TOKEN="${SONAR_TOKEN}" \
    -v "${PWD}:/usr/src" \
    "${SONAR_SCANNER_IMAGE}" \
    -Dsonar.projectKey="${SONAR_PROJECT_KEY}" \
    -Dsonar.qualitygate.wait="${SONAR_QUALITY_GATE_WAIT}"
fi
