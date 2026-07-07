#!/usr/bin/env bash
set -Eeuo pipefail

mkdir -p reports/junit/unit

if [ -f package.json ]; then
  npm run test:unit
elif [ -f pom.xml ]; then
  mvn test
elif [ -f build.gradle ] || [ -f build.gradle.kts ]; then
  ./gradlew test
elif [ -f pyproject.toml ] || [ -f pytest.ini ]; then
  pytest tests/unit
else
  echo "No supported unit test command found. Add your command to scripts/run-unit-tests.sh."
  exit 1
fi
