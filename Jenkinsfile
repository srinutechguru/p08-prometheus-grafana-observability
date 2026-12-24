pipeline {
  agent any

  options {
    buildDiscarder(logRotator(numToKeepStr: '10'))
    disableConcurrentBuilds()
    timestamps()
  }

  environment {
    GIT_REPO      = 'https://github.com/srinutechguru/p08-prometheus-grafana-observability.git'
    SLACK_CHANNEL = '#srinutechguru-cicd'
  }

  stages {
    stage('1. Checkout') {
      steps {
        git branch: 'main', url: "${GIT_REPO}"
      }
    }

    stage('2. Validate Prometheus Config (promtool)') {
      steps {
        sh '''
          docker run --rm \
            -v "$PWD/prometheus:/etc/prometheus:ro" \
            --entrypoint promtool \
            prom/prometheus:latest \
            check config /etc/prometheus/prometheus.yml
        '''
      }
    }

    stage('3. Validate Alertmanager Config (amtool)') {
      steps {
        sh '''
          docker run --rm \
            -v "$PWD/alertmanager:/etc/alertmanager:ro" \
            --entrypoint amtool \
            prom/alertmanager:latest \
            check-config /etc/alertmanager/alertmanager.yml
        '''
      }
    }

    stage('4. Validate Docker Compose & Kustomize Overlays') {
      steps {
        sh 'docker compose config > /dev/null'
        sh '''
          for env in dev qa perf uat pre-prod prod; do
            kubectl kustomize "k8s/overlays/${env}" > /dev/null
            echo "[OK] k8s/overlays/${env}"
          done
        '''
      }
    }

    stage('5. Deploy Local Observability Stack (Docker Compose)') {
      steps {
        sh 'cp -n .env.example .env || true'
        sh 'docker compose up -d'
      }
    }

    stage('6. Deploy to KinD dev') {
      steps {
        withCredentials([file(credentialsId: 'kind-cka-kubeconfig', variable: 'KUBECONFIG')]) {
          sh 'kubectl create namespace p08-dev --dry-run=client -o yaml | kubectl apply -f -'
          sh 'kubectl apply -k k8s/overlays/dev'
          sh 'kubectl rollout status deployment/prometheus -n p08-dev --timeout=120s'
          sh 'kubectl rollout status deployment/grafana -n p08-dev --timeout=120s'
        }
      }
    }

    stage('7. Promote to qa') {
      steps {
        input message: 'Approve promotion of p08-observability to QA (p08-qa)?', ok: 'Promote to QA'
        withCredentials([file(credentialsId: 'kind-cka-kubeconfig', variable: 'KUBECONFIG')]) {
          sh 'kubectl create namespace p08-qa --dry-run=client -o yaml | kubectl apply -f -'
          sh 'kubectl apply -k k8s/overlays/qa'
          sh 'kubectl rollout status deployment/prometheus -n p08-qa --timeout=120s'
        }
      }
    }

    stage('8. Promote to perf') {
      steps {
        input message: 'Approve promotion of p08-observability to PERF (p08-perf)?', ok: 'Promote to PERF'
        withCredentials([file(credentialsId: 'kind-cka-kubeconfig', variable: 'KUBECONFIG')]) {
          sh 'kubectl create namespace p08-perf --dry-run=client -o yaml | kubectl apply -f -'
          sh 'kubectl apply -k k8s/overlays/perf'
          sh 'kubectl rollout status deployment/prometheus -n p08-perf --timeout=120s'
        }
      }
    }

    stage('9. Promote to uat') {
      steps {
        input message: 'Approve promotion of p08-observability to UAT (p08-uat)?', ok: 'Promote to UAT'
        withCredentials([file(credentialsId: 'kind-cka-kubeconfig', variable: 'KUBECONFIG')]) {
          sh 'kubectl create namespace p08-uat --dry-run=client -o yaml | kubectl apply -f -'
          sh 'kubectl apply -k k8s/overlays/uat'
          sh 'kubectl rollout status deployment/prometheus -n p08-uat --timeout=120s'
        }
      }
    }

    stage('10. Promote to pre-prod') {
      steps {
        input message: 'Approve promotion of p08-observability to PRE-PROD (p08-pre-prod)?', ok: 'Promote to PRE-PROD'
        withCredentials([file(credentialsId: 'kind-cka-kubeconfig', variable: 'KUBECONFIG')]) {
          sh 'kubectl create namespace p08-pre-prod --dry-run=client -o yaml | kubectl apply -f -'
          sh 'kubectl apply -k k8s/overlays/pre-prod'
          sh 'kubectl rollout status deployment/prometheus -n p08-pre-prod --timeout=120s'
        }
      }
    }

    stage('11. Promote to prod') {
      steps {
        input message: 'Approve FINAL promotion of p08-observability to PROD (p08-prod)?', ok: 'Deploy PROD'
        withCredentials([file(credentialsId: 'kind-cka-kubeconfig', variable: 'KUBECONFIG')]) {
          sh 'kubectl create namespace p08-prod --dry-run=client -o yaml | kubectl apply -f -'
          sh 'kubectl apply -k k8s/overlays/prod'
          sh 'kubectl rollout status deployment/prometheus -n p08-prod --timeout=120s'
          sh 'kubectl rollout status deployment/grafana -n p08-prod --timeout=120s'
        }
      }
    }
  }

  post {
    success {
      withCredentials([string(credentialsId: 'slack-webhook-url', variable: 'SLACK_WEBHOOK')]) {
        sh """
          curl -sf -X POST -H 'Content-type: application/json' \
            --data '{"text":"✅ [SUCCESS] p08-observability pipeline completed (#${BUILD_NUMBER})"}' \
            "\$SLACK_WEBHOOK" || true
        """
      }
    }
    failure {
      withCredentials([string(credentialsId: 'slack-webhook-url', variable: 'SLACK_WEBHOOK')]) {
        sh """
          curl -sf -X POST -H 'Content-type: application/json' \
            --data '{"text":"🚨 [FAILED] p08-observability failed at build #${BUILD_NUMBER} — check Jenkins logs."}' \
            "\$SLACK_WEBHOOK" || true
        """
      }
    }
    always {
      cleanWs()
    }
  }
}
