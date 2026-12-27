pipeline {
    agent any

    environment {
        DOCKERHUB_NAMESPACE = 'your-dockerhub-username'
        DOCKER_CREDENTIALS_ID = 'dockerhub-credentials'
        FRONTEND_IMAGE = "${DOCKERHUB_NAMESPACE}/frontend-angular"
        BACKEND_IMAGE = "${DOCKERHUB_NAMESPACE}/backend-node"
        IMAGE_TAG = "${BUILD_NUMBER}"
    }

    stages {
        stage('Install Dependencies') {
            steps {
                dir('angular-node-java/frontend-angular') {
                    sh 'npm ci'
                }
                dir('angular-node-java/backend-node') {
                    sh 'npm ci'
                }
            }
        }

        stage('Lint Frontend') {
            steps {
                dir('angular-node-java/frontend-angular') {
                    sh 'npm run lint'
                }
            }
        }

        stage('Test Frontend') {
            steps {
                dir('angular-node-java/frontend-angular') {
                    sh 'npm test -- --watch=false --no-progress'
                }
            }
        }

        stage('Lint Backend') {
            steps {
                dir('angular-node-java/backend-node') {
                    sh 'npm run lint'
                }
            }
        }

        stage('Test Backend') {
            steps {
                dir('angular-node-java/backend-node') {
                    sh 'npm test -- --runInBand'
                }
            }
        }

        stage('Build Docker Images') {
            steps {
                sh '''
                    docker build \
                      --tag "$FRONTEND_IMAGE:$IMAGE_TAG" \
                      --tag "$FRONTEND_IMAGE:latest" \
                      angular-node-java/frontend-angular

                    docker build \
                      --tag "$BACKEND_IMAGE:$IMAGE_TAG" \
                      --tag "$BACKEND_IMAGE:latest" \
                      angular-node-java/backend-node
                '''
            }
        }

        stage('Login to Docker Registry') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: env.DOCKER_CREDENTIALS_ID,
                        usernameVariable: 'DOCKER_USERNAME',
                        passwordVariable: 'DOCKER_PASSWORD'
                    )
                ]) {
                    sh '''
                        set +x
                        printf '%s' "$DOCKER_PASSWORD" | docker login \
                          --username "$DOCKER_USERNAME" \
                          --password-stdin
                    '''
                }
            }
        }

        stage('Push Docker Images') {
            steps {
                sh '''
                    docker push "$FRONTEND_IMAGE:$IMAGE_TAG"
                    docker push "$FRONTEND_IMAGE:latest"
                    docker push "$BACKEND_IMAGE:$IMAGE_TAG"
                    docker push "$BACKEND_IMAGE:latest"
                '''
            }
        }
    }

    post {
        always {
            sh 'docker logout || true'
            cleanWs()
        }
    }
}
