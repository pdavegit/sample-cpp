node('') {
    checkout scm
    stage('submodules') {
        sh 'git submodule update --init --recursive'
    }
    stage('build-ubuntu') {
        dir('src') {
            docker.build('prashantdave/ubuntu-cpp-env:24.04', '-f Dockerfile-ubuntu-cpp-env.build .')
            docker.build('prashantdave/ubuntu-cpp-fcgi-env:24.04', '-f Dockerfile-ubuntu-cpp-fcgi-env.build .')
            docker.build('prashantdave/ubuntu-cpp-fcgi-app:latest', '-f Dockerfile-ubuntu-cpp-fcgi-app.build .')
        }
    }
}
