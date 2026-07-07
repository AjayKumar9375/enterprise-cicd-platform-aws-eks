#!/usr/bin/env bash
set -Eeuo pipefail

mkdir -p reports/junit/integration

if [ -f package.json ]; then
  npm run test:integration
elif [ -f pom.xml ]; then
  mvn verify -DskipUnitTests=true
elif [ -f build.gradle ] || [ -f build.gradle.kts ]; then
  ./gradlew integrationTest
elif [ -d tests/integration ]; then
  pytest tests/integration
else
  echo "No supported integration test command found. Add your command to scripts/run-integration-tests.sh."
  exit 1
fi
