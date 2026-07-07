# Setup Guide

This repo will run locally without AWS, SonarQube, or Artifactory, but a full pipeline needs the services below. Set these up once per organization or environment, then reuse the same pattern for each service.

## Required Tools

- GitHub repository with GitHub Actions enabled.
- Jenkins controller with Linux agents.
- Docker on CI runners or Jenkins agents.
- AWS account with ECR and EKS.
- Helm 3 and kubectl.
- SonarQube server and project token.
- Trivy and OWASP Dependency Check, either installed directly or run as containers.
- JFrog Artifactory for report and chart archive storage.
- Slack incoming webhook.
- SMTP relay for email notifications.

## GitHub Actions

Add these repository variables:

- `AWS_REGION`: AWS region, for example `us-east-1`.
- `ECR_REPOSITORY`: ECR repository name, for example `enterprise-app`.
- `EKS_CLUSTER_NAME`: Optional fixed EKS cluster name. If unset, the workflow uses `enterprise-<environment>-eks`.
- `K8S_NAMESPACE`: Kubernetes namespace, for example `enterprise-app`.
- `HELM_RELEASE`: Helm release name, for example `enterprise-app`.
- `SONAR_PROJECT_KEY`: SonarQube project key.

Add these repository secrets:

- `AWS_GITHUB_ACTIONS_ROLE`: AWS IAM role ARN trusted by GitHub OIDC.
- `SONAR_HOST_URL`
- `SONAR_TOKEN`
- `SLACK_WEBHOOK_URL`
- `SMTP_HOST`
- `SMTP_PORT`
- `SMTP_USERNAME`
- `SMTP_PASSWORD`
- `SMTP_FROM`
- `SMTP_TO`
- `ARTIFACTORY_URL`
- `ARTIFACTORY_TOKEN`

Create GitHub Environments named `dev`, `staging`, and `prod`. Add required reviewers to `prod` so production deploys stop for approval.

## Jenkins

Install or configure:

- Pipeline
- AnsiColor
- Docker Pipeline
- AWS Credentials
- SonarQube Scanner for Jenkins
- OWASP Dependency-Check
- Slack Notification
- Email Extension

Create these Jenkins credentials:

- `aws-account-id`: Secret text with the AWS account ID.
- `aws-dev-deployer`: AWS credential for dev EKS/ECR deployment.
- `aws-staging-deployer`: AWS credential for staging EKS/ECR deployment.
- `aws-prod-deployer`: AWS credential for prod EKS/ECR deployment.
- `sonar-token`: Secret text.
- `artifactory-url`: Secret text.
- `artifactory-token`: Secret text.

Create a Jenkins SonarQube installation named `sonarqube-enterprise`.

Configure the SonarQube webhook back to Jenkins so `waitForQualityGate` can receive quality gate results.

## AWS

Create one ECR repository per service or let the pipeline create it on first push:

```bash
aws ecr create-repository \
  --repository-name enterprise-app \
  --image-scanning-configuration scanOnPush=true \
  --region us-east-1
```

Make sure CI identities can:

- Authenticate to ECR.
- Push images to ECR.
- Call `eks:DescribeCluster`.
- Deploy to the EKS cluster through Kubernetes RBAC.

For GitHub Actions, prefer OIDC and an assumable AWS role instead of long-lived access keys.

## Local Validation

```bash
npm install
npm test
docker build -t enterprise-app:local .
helm lint helm/enterprise-app --values helm/enterprise-app/environments/dev.yaml
helm template enterprise-app helm/enterprise-app --values helm/enterprise-app/environments/dev.yaml
```
