# Enterprise CI/CD Platform

This repository is a working CI/CD reference for a containerized service running on AWS EKS. It includes both Jenkins and GitHub Actions because many enterprise teams still use Jenkins for internal release control while moving PR checks and branch automation into GitHub.

The sample app is intentionally small. Its job is to prove the pipeline, Docker build, Helm chart, health checks, and monitoring path before the same structure is pointed at a real service.

## Repository Layout

```text
.
|-- .github/workflows/enterprise-ci-cd.yml
|-- Jenkinsfile
|-- Dockerfile
|-- Makefile
|-- package.json
|-- sonar-project.properties
|-- src/
|-- test/
|-- scripts/
|   |-- dependency-check.sh
|   |-- deploy-helm.sh
|   |-- promote-blue-green.sh
|   |-- promote-canary.sh
|   |-- publish-artifacts.sh
|   |-- run-integration-tests.sh
|   |-- run-unit-tests.sh
|   |-- send-email.py
|   |-- send-slack.sh
|   `-- trivy-scan.sh
|-- helm/enterprise-app/
|   |-- Chart.yaml
|   |-- values.yaml
|   |-- environments/
|   `-- templates/
|-- monitoring/
|   |-- grafana/cicd-platform-dashboard.json
|   `-- prometheus/prometheus-rules.yaml
`-- docs/
```

## What Is Covered

- Checkout code
- Unit and integration tests
- SonarQube quality checks
- Trivy filesystem and container image scans
- OWASP Dependency Check
- Docker image build
- Image publish to AWS ECR
- Helm deployment to AWS EKS
- Rolling, blue/green, and canary deployments
- Automatic rollback through Helm atomic upgrades
- Slack and email notifications
- Production approval gates
- Optional report and chart archival in JFrog Artifactory
- Grafana dashboard and Prometheus alert rules

## First Run Locally

Run these before wiring external services. They catch most local mistakes in the app, image build, and chart.

```bash
npm install
npm test
docker build -t enterprise-app:local .
helm lint helm/enterprise-app --values helm/enterprise-app/environments/dev.yaml
helm template enterprise-app helm/enterprise-app --values helm/enterprise-app/environments/dev.yaml
```

To deploy from a machine that already has access to the target EKS cluster:

```bash
bash scripts/deploy-helm.sh rolling \
  111122223333.dkr.ecr.us-east-1.amazonaws.com/enterprise-app:abc123 \
  dev \
  enterprise-app \
  enterprise-app
```

## CI Entry Points

- Use [`.github/workflows/enterprise-ci-cd.yml`](.github/workflows/enterprise-ci-cd.yml) when GitHub Actions owns the pipeline.
- Use [`Jenkinsfile`](Jenkinsfile) when Jenkins owns the release job.

Both pipelines call the same scripts under `scripts/`, so the deployment behavior stays consistent.

## Environment Setup

Before using this in a real account, replace the placeholder values for:

- AWS account, region, ECR repository, and EKS cluster names
- SonarQube URL, token, and project key
- Slack webhook or Jenkins Slack channel
- SMTP settings for email notifications
- Artifactory URL, token, and repository name
- Ingress hosts in the Helm environment files

Production approval is handled through GitHub Environments in GitHub Actions and through an `input` step in Jenkins.

## Notes For Adapting This

For a real service, replace `src/` and `test/`, then update the following files:

- `Dockerfile`
- `scripts/run-unit-tests.sh`
- `scripts/run-integration-tests.sh`
- `sonar-project.properties`
- `helm/enterprise-app/values.yaml`
- Environment values in `helm/enterprise-app/environments/`

The pipeline contract should stay the same: build only after tests and scans pass, push only after the image scan passes, and deploy only after the image is in ECR.

## More Detail

- [Architecture](docs/architecture.md)
- [Setup Guide](docs/setup.md)
- [Pipeline Stages](docs/pipeline.md)
- [Deployment Strategies](docs/deployment-strategies.md)
- [Rollback](docs/rollback.md)
- [Security Controls](docs/security.md)
- [Notifications](docs/notifications.md)
- [Monitoring](docs/monitoring.md)
