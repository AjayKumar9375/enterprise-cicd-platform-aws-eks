# Enterprise CI/CD Platform

A practical CI/CD setup for a containerized service on AWS EKS. It keeps Jenkins and GitHub Actions side by side because that is how many teams migrate: pull request checks move to GitHub first, while release jobs may stay in Jenkins for a while.

The app in `src/` is deliberately small. It gives the pipeline something real to test, build, scan, deploy, and monitor without hiding the DevOps work behind application code.

## Repository Layout

- `.github/workflows/enterprise-ci-cd.yml`: GitHub Actions pipeline.
- `Jenkinsfile`: Jenkins release pipeline.
- `scripts/`: shared commands used by both pipelines.
- `helm/enterprise-app/`: Helm chart and environment values.
- `monitoring/`: Grafana dashboard and Prometheus alert rules.
- `src/` and `test/`: small service used to exercise the delivery flow.

## What Is Covered

- Unit and integration tests before image build
- SonarQube, Trivy, and OWASP Dependency Check gates
- Docker image build and publish to AWS ECR
- Helm deployment to AWS EKS
- Rolling, blue/green, and canary deployments
- Helm rollback support
- Slack and email release notifications
- Production approval gates
- Optional Artifactory upload for reports and chart packages
- Grafana dashboard and Prometheus rules

## First Run Locally

Run these before connecting AWS, SonarQube, or Artifactory.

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

Both pipelines call the same scripts under `scripts/`. That keeps test, scan, and deployment behavior consistent.

## Environment Setup

Before using this in a real account, set your own values for:

- AWS account, region, ECR repository, and EKS cluster names
- SonarQube URL, token, and project key
- Slack webhook or Jenkins Slack channel
- SMTP settings for email notifications
- Artifactory URL, token, and repository name
- Ingress hosts in the Helm environment files

Production approval is handled through GitHub Environments in GitHub Actions and through an `input` step in Jenkins.

## Notes For Adapting This

For another service, replace `src/` and `test/`, then update:

- `Dockerfile`
- `scripts/run-unit-tests.sh`
- `scripts/run-integration-tests.sh`
- `sonar-project.properties`
- `helm/enterprise-app/values.yaml`
- Environment values in `helm/enterprise-app/environments/`

Keep the release order strict: test first, scan before publish, deploy only after the image is in ECR.

## More Detail

- [Architecture](docs/architecture.md)
- [Setup Guide](docs/setup.md)
- [Pipeline Stages](docs/pipeline.md)
- [Deployment Strategies](docs/deployment-strategies.md)
- [Operations Runbook](docs/operations.md)
