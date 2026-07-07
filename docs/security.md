# Security Controls

The security checks are placed before image push so the registry is not filled with known-bad build candidates.

## SonarQube

SonarQube runs after tests and before image build. Jenkins waits for the quality gate through `waitForQualityGate`; GitHub Actions uses the scanner's quality gate wait mode when SonarQube secrets are present.

## Trivy

Trivy scans both:

- Filesystem: source, IaC, dependencies, and secrets.
- Image: final Docker image before it is pushed to ECR.

Default enforcement is intentionally strict:

```bash
TRIVY_SEVERITY=CRITICAL,HIGH
TRIVY_EXIT_CODE=1
```

## OWASP Dependency Check

Dependency Check scans the repository and fails on CVSS 7 or higher by default.

```bash
DEPENDENCY_CHECK_FAIL_CVSS=7
```

## Container Hardening

The Dockerfile:

- Uses a small Alpine runtime image.
- Runs as the unprivileged `node` user.
- Includes a container healthcheck.
- Avoids copying tests and CI files into the runtime image.

The Helm chart:

- Runs pods as non-root.
- Drops Linux capabilities.
- Disables privilege escalation.
- Uses read-only root filesystem.
- Supports network policies.

## Report Retention

Security reports are stored as CI artifacts. If Artifactory publishing is enabled, reports and Helm packages are uploaded under:

```text
<ARTIFACTORY_URL>/<ARTIFACTORY_REPOSITORY>/<BUILD_ID>/
```
