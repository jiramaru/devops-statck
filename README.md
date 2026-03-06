# DevOps Stack 🚀

A self-hostable DevOps stack you can spin up on any VPS with a single command.
Fork this repo, fill in your `.env`, and you're running a full CI/CD platform in minutes.

## Included Services

💡 **New to this stack?** Read the [Deployment Tutorial (tuto.md)](./tuto.md) to understand how the services interact and how to deploy your own Express, Next.js, or React apps!


| Service | Role | Default URL |
|---|---|---|
| [Traefik v3](https://traefik.io/) | Reverse proxy + automatic HTTPS | `https://traefik.yourdomain.com` |
| [Jenkins LTS](https://www.jenkins.io/) | CI/CD pipelines | `https://jenkins.yourdomain.com` |
| [Grafana](https://grafana.com/) | Metrics Dashboards | `https://grafana.yourdomain.com` |
| [Prometheus](https://prometheus.io/) | Time-series metrics | Internal only |
| [SonarQube](https://www.sonarsource.com/products/sonarqube/) | Code quality | `https://sonar.yourdomain.com` |
| [Portainer CE](https://www.portainer.io/) | Docker management UI | `https://portainer.yourdomain.com` |
| Node Exporter | Host hardware metrics | Internal only |
| cAdvisor | Docker container metrics | Internal only |
| PostgreSQL 16 | Database (SonarQube) | Internal only |

---

## Prerequisites

- A fresh Ubuntu 22.04 or 24.04 VPS
- A domain name with **DNS A records** pointing to your VPS IP for each subdomain
- Root or sudo access

---

## 1 — Install Docker

SSH into your VPS and run the clean-install script:

```bash
git clone https://github.com/YOUR_USERNAME/devops-stack.git
cd devops-stack
sudo bash scripts/install-docker.sh
```

This will remove any conflicting packages (`docker.io`, `podman`, etc.) and install the official Docker CE with the Compose plugin.

After installation, **log out and back in** (or run `newgrp docker`) so your user can run Docker without `sudo`.

---

## 2 — Configure Environment

```bash
make setup      # copies .env.example → .env
nano .env       # fill in your domain names and secrets
```

Key variables to set:

| Variable | Description |
|---|---|
| `BASE_DOMAIN` | e.g. `example.com` |
| `ACME_EMAIL` | Email for Let's Encrypt certificate |
| `TRAEFIK_DASHBOARD_DOMAIN` | e.g. `traefik.example.com` |
| `JENKINS_DOMAIN` | e.g. `jenkins.example.com` |
| `GRAFANA_DOMAIN` | e.g. `grafana.example.com` |
| `SONARQUBE_DOMAIN` | e.g. `sonar.example.com` |
| `PORTAINER_DOMAIN` | e.g. `portainer.example.com` |
| `GRAFANA_PASSWORD` | Strong password for Grafana |
| `*_DB_PASSWORD` | Strong, unique passwords for each DB user |

> **Tip:** Generate secrets with: `openssl rand -hex 32`

---

## 3 — Kernel Tuning (required for SonarQube)

SonarQube needs specific kernel settings:

```bash
make sysctl
```

To make the settings permanent across reboots:

```bash
echo "vm.max_map_count=524288" | sudo tee -a /etc/sysctl.conf
echo "fs.file-max=131072"      | sudo tee -a /etc/sysctl.conf
```

---

## 4 — Launch the Stack

```bash
make build    # builds the Jenkins image with pre-installed plugins
make up       # starts all services in the background
make ps       # verify all containers are running
```

SSL certificates are provisioned automatically by Traefik via Let's Encrypt on first request.

---

## 5 — Secure the Traefik Dashboard

The Traefik dashboard is protected by HTTP Basic Auth. Generate a hashed password:

```bash
# Install htpasswd if needed: sudo apt-get install apache2-utils
echo $(htpasswd -nB admin) | sed -e 's/\$/\$\$/g'
```

Copy the output and replace the placeholder in `docker-compose.yml` under the `traefik-auth` middleware label.

---

## Common Commands

```bash
make logs          # follow all service logs
make jenkins-logs  # follow Jenkins logs only
make grafana-logs  # follow Grafana logs only
make sonar-logs    # follow SonarQube logs only
make down          # stop everything (keeps data)
make restart       # restart all containers
make reset         # ⚠ WIPES ALL DATA — full reset
```

---

## Directory Structure

```
devops-stack/
├── scripts/
│   └── install-docker.sh       # Docker CE clean installer
├── services/
│   ├── jenkins/
│   │   ├── Dockerfile          # Jenkins + Docker CLI + plugins
│   │   └── plugins.txt         # Pre-installed Jenkins plugins
│   ├── traefik/
│   │   └── traefik.yml         # Traefik static config
│   └── postgres/
│       └── init.sql            # Creates Gitea & SonarQube DBs
├── docker-compose.yml
├── .env.example                # Copy to .env and fill in
├── Makefile                    # Helper commands
└── README.md
```

---

## Updating Services

To pull new image versions:

```bash
make pull    # pull latest images
make build   # rebuild Jenkins image
make up      # recreate any updated containers
```

---

## License

MIT
