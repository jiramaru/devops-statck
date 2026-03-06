# syntax=docker/dockerfile:1
# =============================================================================
# Jenkins LTS with pre-installed plugins
# =============================================================================
FROM jenkins/jenkins:lts-jdk17

USER root

# Install Docker CLI so Jenkins can run docker commands on the host socket
RUN apt-get update && apt-get install -y --no-install-recommends \
    docker-ce-cli \
    && rm -rf /var/lib/apt/lists/*

USER jenkins

# Copy plugin list and install via the official plugin CLI
COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt
