# DevOps Stack Tutorial: From Zero to Deployment 🚀

Welcome to your new DevOps Stack! This guide explains what each component does, how they work together, and provides step-by-step examples of deploying real applications (Express, FastAPI, React, Next.js).

---

## 1. How the Stack Works Together

Your server now runs a professional-grade DevOps infrastructure. Here is the life cycle of your code:

1. **You push code** to GitHub/GitLab.
2. **GitHub webhook** triggers a build in **Jenkins**.
3. **Jenkins** pulls the code, builds the Docker image, and runs **SonarQube** scans to check for bugs/vulnerabilities.
4. If tests pass, Jenkins pushes the image to Docker Hub (or a private registry).
5. Jenkins then triggers a deployment on your VPS (either by pushing a `docker-compose.yml` update or running deployment commands via SSH/Docker contexts).
6. **Traefik** immediately notices the new container, automatically generates a Let's Encrypt SSL certificate, and routes traffic to it (`https://yourapp.example.com`).
7. Once running, **cAdvisor** (containers) and **Node Exporter** (host OS) feed metrics to **Prometheus**, which you can visualise in **Grafana**.

### The Services Explained

| Service | Why is it here? |
|---|---|
| **Traefik** | The "Front Door". It listens on ports 80/443, handles SSL certificates automatically, and routes traffic base on labels you put on your app's Docker container. |
| **Jenkins** | The "Worker". It automates testing, building, and deploying your code. |
| **SonarQube** | The "Inspector". It scans your code for bugs, security vulnerabilities, and code blocks that are too complex. |
| **Portainer** | The "Remote Control". A web UI to directly view, start, stop, and inspect Docker containers on your server. |
| **Prometheus** | The "Database". A time-series database that constantly scrapes metrics (CPU, RAM, HTTP requests) every 15 seconds. |
| **Grafana** | The "Dashboard". Connects to Prometheus to show you beautiful visual graphs of your server and app health. |

---

## 2. Deploying Applications: The Traefik Magic

To deploy *any* web app to this stack, you simply need to add your app's service to the `proxy` network and add Traefik labels. You can do this in the main `docker-compose.yml` or in a separate one!

Example structure for a new app's `docker-compose.yml`:
```yaml
networks:
  proxy:
    external: true # Connects to the existing devops-stack network

services:
  app:
    image: my-app:latest
    networks:
      - proxy
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.myapp.rule=Host(`app.example.com`)"
      - "traefik.http.routers.myapp.entrypoints=websecure"
      - "traefik.http.routers.myapp.tls.certresolver=letsencrypt"
```

---

## 3. Deployment Examples

Below are three typical deployment scenarios. You can write these as `docker-compose.yml` files, which your Jenkins pipeline would execute.

### App 1: Express API + Postgres (Todo App)

In this example, we keep the database hidden from the internet but expose the API.

```yaml
version: '3.8'

networks:
  proxy:
    external: true
  db_net: # Private network just for API and DB

volumes:
  todo_data:

services:
  todo-api:
    image: your-dockerhub/todo-api:v1.0.0
    restart: unless-stopped
    networks:
      - proxy
      - db_net
    environment:
      - DATABASE_URL=postgres://todo_user:secret@todo-db:5432/todos
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.todoapi.rule=Host(`api.example.com`)"
      - "traefik.http.routers.todoapi.entrypoints=websecure"
      - "traefik.http.routers.todoapi.tls.certresolver=letsencrypt"

  todo-db:
    image: postgres:15-alpine
    restart: unless-stopped
    networks:
      - db_net # DB is NOT on the proxy network! (Secure)
    environment:
      - POSTGRES_USER=todo_user
      - POSTGRES_PASSWORD=secret
      - POSTGRES_DB=todos
    volumes:
      - todo_data:/var/lib/postgresql/data
```

### App 2: Next.js + FastAPI Backend (AI SaaS)

Here we deploy a full-stack dual-container app. The frontend handles users, the backend handles heavy AI logic. We map them to different subdomains or paths.

```yaml
version: '3.8'

networks:
  proxy:
    external: true
  internal:

services:
  # Next.js Frontend exposed at https://ai-app.example.com
  frontend:
    image: your-dockerhub/ai-next:latest
    restart: unless-stopped
    networks:
      - proxy
      - internal
    environment:
      - NEXT_PUBLIC_API_URL=https://api.ai-app.example.com
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.ainext.rule=Host(`ai-app.example.com`)"
      - "traefik.http.routers.ainext.entrypoints=websecure"
      - "traefik.http.routers.ainext.tls.certresolver=letsencrypt"

  # FastAPI Backend exposed at https://api.ai-app.example.com
  backend:
    image: your-dockerhub/ai-fastapi:latest
    restart: unless-stopped
    networks:
      - proxy
      - internal
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.aifastapi.rule=Host(`api.ai-app.example.com`)"
      - "traefik.http.routers.aifastapi.entrypoints=websecure"
      - "traefik.http.routers.aifastapi.tls.certresolver=letsencrypt"
```

### App 3: Static React Single Page App (Landing Page)

For a pure React/Vite/HTML site, use Nginx under the hood to serve the built static files.

```yaml
version: '3.8'

networks:
  proxy:
    external: true

services:
  landing-page:
    # A lightweight Nginx image that copies your built React 'dist' folder
    # into /usr/share/nginx/html inside your CI/CD Dockerfile
    image: your-dockerhub/react-landing:v2
    restart: unless-stopped
    networks:
      - proxy
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.landing.rule=Host(`www.yourcompany.com`)"
      - "traefik.http.routers.landing.entrypoints=websecure"
      - "traefik.http.routers.landing.tls.certresolver=letsencrypt"
```

## 4. Setting up CI/CD with Jenkins

To automate these deployments:

1. **Write a `Jenkinsfile`** in your app's GitHub repository:
   ```groovy
   pipeline {
       agent any
       stages {
           stage('Build Docker Image') {
               steps {
                   sh 'docker build -t your-username/myapp:latest .'
               }
           }
           stage('SonarQube Static Analysis') {
               steps {
                   // Run Sonar scanner against your code
                   sh 'sonar-scanner ...'
               }
           }
           stage('Push to Registry') {
               steps {
                   withCredentials([usernamePassword(credentialsId: 'dockerhub', usernameVariable: 'USER', passwordVariable: 'PASS')]) {
                       sh 'echo $PASS | docker login -u $USER --password-stdin'
                       sh 'docker push your-username/myapp:latest'
                   }
               }
           }
           stage('Deploy to Prod') {
               steps {
                   // Updates the running container to the latest image
                   sh 'docker compose -f docker-compose.prod.yml pull'
                   sh 'docker compose -f docker-compose.prod.yml up -d'
               }
           }
       }
   }
   ```
2. Log into Jenkins, create a "Pipeline" or "Multibranch Pipeline" project.
3. Point it at your GitHub repository.
4. Enable "GitHub hook trigger for GITScm polling" so Jenkins runs whenever you push code!
