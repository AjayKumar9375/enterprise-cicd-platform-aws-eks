.PHONY: install test test-unit test-integration docker-build helm-lint clean

install:
	npm install

test: test-unit test-integration

test-unit:
	bash scripts/run-unit-tests.sh

test-integration:
	bash scripts/run-integration-tests.sh

docker-build:
	docker build -t enterprise-app:local .

helm-lint:
	helm lint helm/enterprise-app --values helm/enterprise-app/environments/dev.yaml

clean:
	rm -rf dist reports node_modules
