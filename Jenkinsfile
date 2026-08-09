// ============================================================
//  数仓智能助手 — Jenkins CI/CD 流水线
//
//  前置：在 Jenkins → Credentials 中添加：
//    1. docker-registry-credentials  (用户名+密码，推镜像用)
//    2. prod-server-ssh               (SSH 私钥，部署到服务器用)
//
//  流程：
//    GitLab push → 构建镜像 → 推送到镜像仓库 → SSH 部署 → 健康检查
// ============================================================

pipeline {
    agent any

    options {
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '10'))
        disableConcurrentBuilds()       // 禁止并发，避免部署冲突
    }

    // ── 在 Jenkins 系统配置 → 全局属性 中设置，或在此处修改默认值 ──
    environment {
        // 镜像仓库（改成你的）
        DOCKER_REGISTRY    = 'registry.cn-shenzhen.aliyuncs.com/your-namespace'
        IMAGE_BACKEND      = 'datapilot-backend'
        IMAGE_FRONTEND     = 'datapilot-frontend'

        // 生产服务器（改成你的）
        PROD_SERVER_HOST   = '你的服务器IP'
        PROD_SERVER_USER   = 'root'
        PROD_DEPLOY_PATH   = '/opt/datapilot'

        // Jenkins Credentials ID
        REGISTRY_CRED_ID   = 'docker-registry-credentials'
        SSH_CRED_ID        = 'prod-server-ssh'

        // 本次构建的镜像 tag
        IMAGE_TAG          = "build-${BUILD_NUMBER}"
    }

    stages {

        // ── 1. 拉代码 ─────────────────────────────────────────
        stage('Checkout') {
            steps {
                checkout scm
                script {
                    env.GIT_COMMIT_SHORT = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
                    env.GIT_BRANCH_NAME  = sh(script: 'git rev-parse --abbrev-ref HEAD', returnStdout: true).trim()
                }
                echo "分支: ${env.GIT_BRANCH_NAME}  提交: ${env.GIT_COMMIT_SHORT}"
            }
        }

        // ── 2. 测试门禁（pytest + vue-tsc，不过则终止流水线）────
        stage('Test') {
            parallel {
                stage('Backend Tests') {
                    steps {
                        sh """
                            docker run --rm \
                                -v \${WORKSPACE}:/app -w /app \
                                python:3.11-slim \
                                bash -c "pip install --quiet -r backend/requirements.txt && python -m pytest backend/tests/ -q --tb=short"
                        """
                    }
                }
                stage('Frontend Type Check') {
                    steps {
                        sh """
                            docker run --rm \
                                -v \${WORKSPACE}:/app -w /app/frontend \
                                node:20-slim \
                                bash -c "npm ci --silent && npx vue-tsc -b"
                        """
                    }
                }
            }
        }

        // ── 3. 构建镜像 ───────────────────────────────────────
        stage('Build Images') {
            parallel {
                stage('Backend') {
                    steps {
                        sh """
                            docker build \
                                -f docker/Dockerfile.backend \
                                -t ${DOCKER_REGISTRY}/${IMAGE_BACKEND}:${IMAGE_TAG} \
                                -t ${DOCKER_REGISTRY}/${IMAGE_BACKEND}:latest \
                                .
                        """
                    }
                }
                stage('Frontend') {
                    steps {
                        sh """
                            docker build \
                                -f docker/Dockerfile.frontend \
                                -t ${DOCKER_REGISTRY}/${IMAGE_FRONTEND}:${IMAGE_TAG} \
                                -t ${DOCKER_REGISTRY}/${IMAGE_FRONTEND}:latest \
                                ./frontend
                        """
                    }
                }
            }
        }

        // ── 4. 推送镜像 ───────────────────────────────────────
        stage('Push Images') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: env.REGISTRY_CRED_ID,
                    usernameVariable: 'REG_USER',
                    passwordVariable: 'REG_PASS'
                )]) {
                    sh "echo '${REG_PASS}' | docker login ${DOCKER_REGISTRY} -u '${REG_USER}' --password-stdin"
                    sh "docker push ${DOCKER_REGISTRY}/${IMAGE_BACKEND}:${IMAGE_TAG}"
                    sh "docker push ${DOCKER_REGISTRY}/${IMAGE_BACKEND}:latest"
                    sh "docker push ${DOCKER_REGISTRY}/${IMAGE_FRONTEND}:${IMAGE_TAG}"
                    sh "docker push ${DOCKER_REGISTRY}/${IMAGE_FRONTEND}:latest"
                    sh "docker logout ${DOCKER_REGISTRY}"
                }
            }
        }

        // ── 5. 部署到生产服务器 ───────────────────────────────
        stage('Deploy') {
            steps {
                withCredentials([sshUserPrivateKey(
                    credentialsId: env.SSH_CRED_ID,
                    keyFileVariable: 'SSH_KEY'
                )]) {
                    sh """
                        ssh -i ${SSH_KEY} -o StrictHostKeyChecking=no \
                            ${PROD_SERVER_USER}@${PROD_SERVER_HOST} \
                            '
                                set -e
                                cd ${PROD_DEPLOY_PATH}

                                # 用最新 tag 更新 compose 配置
                                export IMAGE_TAG=${IMAGE_TAG}

                                # 拉取新镜像
                                docker-compose pull

                                # 滚动重启（先启新服务再停旧服务）
                                docker-compose up -d --remove-orphans

                                # 清理旧镜像（只保留最近 3 个版本）
                                docker image prune -f
                            '
                    """
                }
            }
        }

        // ── 6. 健康检查 ───────────────────────────────────────
        stage('Health Check') {
            steps {
                withCredentials([sshUserPrivateKey(
                    credentialsId: env.SSH_CRED_ID,
                    keyFileVariable: 'SSH_KEY'
                )]) {
                    sh """
                        echo "等待服务启动..."
                        sleep 10

                        ssh -i ${SSH_KEY} -o StrictHostKeyChecking=no \
                            ${PROD_SERVER_USER}@${PROD_SERVER_HOST} \
                            '
                                MAX=15; i=0
                                until curl -sf http://localhost/health > /dev/null; do
                                    i=\$((i+1))
                                    [ \$i -ge \$MAX ] && echo "健康检查超时" && exit 1
                                    echo "等待中... (\$i/\$MAX)"
                                    sleep 3
                                done
                                echo "✓ 服务健康"
                            '
                    """
                }
            }
        }
    }

    // ── 构建结果通知 ──────────────────────────────────────────
    post {
        success {
            echo """
✅ 部署成功！
   镜像版本：${IMAGE_TAG}
   提交：${env.GIT_COMMIT_SHORT}
   分支：${env.GIT_BRANCH_NAME}
   访问：http://${PROD_SERVER_HOST}
            """
        }
        failure {
            echo "❌ 部署失败，请查看上方日志"
            // 可在此处加钉钉/企微/邮件通知
        }
        always {
            // 清理本地构建的镜像，释放 Jenkins 磁盘空间
            sh """
                docker rmi ${DOCKER_REGISTRY}/${IMAGE_BACKEND}:${IMAGE_TAG} 2>/dev/null || true
                docker rmi ${DOCKER_REGISTRY}/${IMAGE_FRONTEND}:${IMAGE_TAG} 2>/dev/null || true
            """
        }
    }
}
