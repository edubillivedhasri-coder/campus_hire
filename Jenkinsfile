
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        IMAGE_NAME = 'campushire'
        CONTAINER_NAME = 'campushire-test'
        APP_PORT = '8082'
    }

    stages {

        stage('Checkout') {
            steps {
                echo 'Checking out CampusHire source code'
                checkout scm
            }
        }

        stage('Build') {
            steps {
                echo 'Compiling CampusHire application'
                bat 'call mvnw.cmd -B clean compile'
            }
        }

        stage('Test') {
            steps {
                echo 'Running application tests'
                bat 'call mvnw.cmd -B test'
            }
        }

        stage('Package') {
            steps {
                echo 'Generating executable JAR'
                bat 'call mvnw.cmd -B package -DskipTests'
            }
        }

        stage('Docker Build') {
            steps {
                script {
                    bat 'docker build -t %IMAGE_NAME%:%BUILD_NUMBER% .'
                }
            }
        }

        
stage('Docker Deploy') {
    steps {
        script {
            bat '''
                docker rm -f %CONTAINER_NAME% || echo No previous container found

                docker run -d --restart unless-stopped --name %CONTAINER_NAME% -p %APP_PORT%:8080 -v "C:\\Users\\thota\\OneDrive\\Desktop\\CampusHire\\campushire\\data:/app/data" -e "SPRING_DATASOURCE_URL=jdbc:h2:file:/app/data/campushire;DB_CLOSE_ON_EXIT=FALSE" %IMAGE_NAME%:%BUILD_NUMBER%

                docker ps
            '''
        }
    }
}

    }

    post {
        always {
                 

            archiveArtifacts artifacts: 'target/*.jar',
                             fingerprint: true,
                             allowEmptyArchive: true
        }

        success {
            echo 'CampusHire CI/CD pipeline completed successfully!'
        }

        failure {
            echo 'CampusHire pipeline failed. Check the Console Output.'
        }
    }
}
