pipeline {
  agent any

  options {
    ansiColor('xterm')
    buildDiscarder(logRotator(numToKeepStr: '30'))
    disableConcurrentBuilds()
    skipDefaultCheckout(true)
    timestamps()
  }

  parameters {
    choice(name: 'ENVIRONMENT', choices: ['dev', 'staging', 'prod'], description: 'Target deployment environment.')
    choice(name: 'DEPLOYMENT_STRATEGY', choices: ['rolling', 'bluegreen', 'canary'], description: 'Kubernetes deployment strategy.')
    booleanParam(name: 'RUN_INTEGRATION_TESTS', defaultValue: true, description: 'Run integration tests before image build.')
    booleanParam(name: 'REQUIRE_PROD_APPROVAL', defaultValue: true, description: 'Require manual approval before production deployment.')
    booleanParam(name: 'AUTO_ROLLBACK', defaultValue: true, description: 'Use Helm atomic rollback on failed deployments.')
    booleanParam(name: 'PUBLISH_TO_ARTIFACTORY', defaultValue: false, description: 'Publish reports and packaged Helm chart to JFrog Artifactory.')
    string(name: 'IMAGE_TAG', defaultValue: '', description: 'Optional image tag override. Defaults to BUILD_NUMBER-shortSHA.')
  }

  environment {
    AWS_REGION = 'us-east-1'
    AWS_ACCOUNT_ID = credentials('aws-account-id')
    ECR_REPOSITORY = 'enterprise-app'
    K8S_NAMESPACE = 'enterprise-app'
    HELM_RELEASE = 'enterprise-app'
    HELM_CHART = 'helm/enterprise-app'
    SONAR_PROJECT_KEY = 'enterprise-app'
    SLACK_CHANNEL = '#cicd-alerts'
    NOTIFICATION_EMAIL = 'devops-team@example.com'
  }

  stages {
    stage('Checkout Code') {
      steps {
        checkout scm
      }
    }

    stage('Initialize') {
      steps {
        script {
          env.GIT_SHA = sh(returnStdout: true, script: 'git rev-parse --short=12 HEAD').trim()
          env.IMAGE_TAG = params.IMAGE_TAG?.trim() ? params.IMAGE_TAG.trim() : "${env.BUILD_NUMBER}-${env.GIT_SHA}"
          env.ECR_REGISTRY = "${env.AWS_ACCOUNT_ID}.dkr.ecr.${env.AWS_REGION}.amazonaws.com"
          env.IMAGE_URI = "${env.ECR_REGISTRY}/${env.ECR_REPOSITORY}:${env.IMAGE_TAG}"
          env.EKS_CLUSTER_NAME = "enterprise-${params.ENVIRONMENT}-eks"
          currentBuild.displayName = "#${env.BUILD_NUMBER} ${params.ENVIRONMENT} ${env.IMAGE_TAG}"
        }
      }
    }

    stage('Run Unit Tests') {
      steps {
        sh 'bash scripts/run-unit-tests.sh'
      }
      post {
        always {
          junit allowEmptyResults: true, testResults: 'reports/junit/unit/**/*.xml'
        }
      }
    }

    stage('Run Integration Tests') {
      when {
        expression { return params.RUN_INTEGRATION_TESTS }
      }
      steps {
        sh 'bash scripts/run-integration-tests.sh'
      }
      post {
        always {
          junit allowEmptyResults: true, testResults: 'reports/junit/integration/**/*.xml'
        }
      }
    }

    stage('Run SonarQube Scan') {
      steps {
        withSonarQubeEnv('sonarqube-enterprise') {
          withCredentials([string(credentialsId: 'sonar-token', variable: 'SONAR_TOKEN')]) {
            sh 'SONAR_QUALITY_GATE_WAIT=false bash scripts/sonarqube-scan.sh'
          }
        }
      }
    }

    stage('SonarQube Quality Gate') {
      steps {
        timeout(time: 10, unit: 'MINUTES') {
          waitForQualityGate abortPipeline: true
        }
      }
    }

    stage('Run OWASP Dependency Check') {
      steps {
        sh 'bash scripts/dependency-check.sh'
      }
      post {
        always {
          dependencyCheckPublisher pattern: 'reports/dependency-check/dependency-check-report.xml'
          archiveArtifacts allowEmptyArchive: true, artifacts: 'reports/dependency-check/**'
        }
      }
    }

    stage('Run Trivy Filesystem Scan') {
      steps {
        sh 'bash scripts/trivy-scan.sh fs'
      }
      post {
        always {
          archiveArtifacts allowEmptyArchive: true, artifacts: 'reports/trivy/**'
        }
      }
    }

    stage('Build Docker Image') {
      steps {
        sh '''
          docker build --pull \
            --label org.opencontainers.image.revision="${GIT_SHA}" \
            --label org.opencontainers.image.source="${GIT_URL}" \
            --tag "${IMAGE_URI}" \
            .
        '''
      }
    }

    stage('Run Trivy Image Scan') {
      steps {
        sh 'bash scripts/trivy-scan.sh image "${IMAGE_URI}"'
      }
      post {
        always {
          archiveArtifacts allowEmptyArchive: true, artifacts: 'reports/trivy/**'
        }
      }
    }

    stage('Push Docker Image to AWS ECR') {
      steps {
        withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: "aws-${params.ENVIRONMENT}-deployer"]]) {
          sh '''
            aws ecr describe-repositories --repository-names "${ECR_REPOSITORY}" --region "${AWS_REGION}" >/dev/null 2>&1 \
              || aws ecr create-repository --repository-name "${ECR_REPOSITORY}" --image-scanning-configuration scanOnPush=true --region "${AWS_REGION}"
            aws ecr get-login-password --region "${AWS_REGION}" \
              | docker login --username AWS --password-stdin "${ECR_REGISTRY}"
            docker push "${IMAGE_URI}"
          '''
        }
      }
    }

    stage('Package Helm Chart') {
      steps {
        sh '''
          helm lint "${HELM_CHART}" --values "${HELM_CHART}/environments/${ENVIRONMENT}.yaml"
          mkdir -p dist
          helm package "${HELM_CHART}" --destination dist
        '''
      }
      post {
        always {
          archiveArtifacts allowEmptyArchive: true, artifacts: 'dist/*.tgz'
        }
      }
    }

    stage('Publish Reports to JFrog Artifactory') {
      when {
        expression { return params.PUBLISH_TO_ARTIFACTORY }
      }
      steps {
        withCredentials([
          string(credentialsId: 'artifactory-url', variable: 'ARTIFACTORY_URL'),
          string(credentialsId: 'artifactory-token', variable: 'ARTIFACTORY_TOKEN')
        ]) {
          sh 'bash scripts/publish-artifacts.sh'
        }
      }
    }

    stage('Approval Gate') {
      when {
        expression { return params.ENVIRONMENT == 'prod' && params.REQUIRE_PROD_APPROVAL }
      }
      steps {
        timeout(time: 1, unit: 'HOURS') {
          input message: "Approve production deployment of ${env.IMAGE_URI}?", ok: 'Deploy'
        }
      }
    }

    stage('Deploy to AWS EKS with Helm') {
      steps {
        withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: "aws-${params.ENVIRONMENT}-deployer"]]) {
          sh '''
            aws eks update-kubeconfig --name "${EKS_CLUSTER_NAME}" --region "${AWS_REGION}"
            AUTO_ROLLBACK="${AUTO_ROLLBACK}" bash scripts/deploy-helm.sh \
              "${DEPLOYMENT_STRATEGY}" \
              "${IMAGE_URI}" \
              "${ENVIRONMENT}" \
              "${K8S_NAMESPACE}" \
              "${HELM_RELEASE}"
          '''
        }
      }
    }
  }

  post {
    always {
      archiveArtifacts allowEmptyArchive: true, artifacts: 'reports/**/*,dist/**/*'
      script {
        def color = currentBuild.currentResult == 'SUCCESS' ? 'good' : 'danger'
        def message = "Enterprise CI/CD ${currentBuild.currentResult}: ${env.JOB_NAME} #${env.BUILD_NUMBER} | env=${params.ENVIRONMENT} | strategy=${params.DEPLOYMENT_STRATEGY} | image=${env.IMAGE_URI}"
        try {
          slackSend(channel: env.SLACK_CHANNEL, color: color, message: message)
        } catch (err) {
          echo "Slack notification skipped: ${err}"
        }
        try {
          emailext(
            to: env.NOTIFICATION_EMAIL,
            subject: "Enterprise CI/CD ${currentBuild.currentResult}: ${env.JOB_NAME} #${env.BUILD_NUMBER}",
            body: "${message}\n\nBuild URL: ${env.BUILD_URL}"
          )
        } catch (err) {
          echo "Email notification skipped: ${err}"
        }
      }
    }
  }
}
