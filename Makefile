# =============================================================================
# Makefile — DevOps Stack Helper Commands
# =============================================================================
.DEFAULT_GOAL := help
.PHONY: help install setup up down restart logs ps pull build clean reset

COMPOSE = docker compose

# ── Help ──────────────────────────────────────────────────────────────────────
help: ## Show this help message
	@echo ""
	@echo "  DevOps Stack — Available Commands"
	@echo "  ─────────────────────────────────"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
		| awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'
	@echo ""

# ── Setup ─────────────────────────────────────────────────────────────────────
install: ## Run the Docker CE clean-install script (requires sudo)
	@echo "→ Installing Docker CE..."
	sudo bash scripts/install-docker.sh

setup: ## Copy .env.example to .env if .env doesn't exist
	@if [ ! -f .env ]; then \
		cp .env.example .env; \
		echo "✔  .env created — open it and fill in your values before running 'make up'"; \
	else \
		echo "⚠  .env already exists — skipping"; \
	fi

sysctl: ## Apply required kernel settings for SonarQube (must be run as root)
	@echo "→ Applying kernel settings for SonarQube..."
	sudo sysctl -w vm.max_map_count=524288
	sudo sysctl -w fs.file-max=131072
	@echo "  To make these permanent, add to /etc/sysctl.conf"

# ── Compose ───────────────────────────────────────────────────────────────────
build: ## Build custom images (Jenkins)
	$(COMPOSE) build

up: ## Start all services in detached mode
	$(COMPOSE) up -d

down: ## Stop and remove containers (keeps volumes)
	$(COMPOSE) down

restart: ## Restart all services
	$(COMPOSE) restart

logs: ## Follow logs for all services (Ctrl+C to exit)
	$(COMPOSE) logs -f

ps: ## Show running containers and their status
	$(COMPOSE) ps

pull: ## Pull latest images (does not rebuild custom images)
	$(COMPOSE) pull

# ── Maintenance ───────────────────────────────────────────────────────────────
clean: ## Remove stopped containers and dangling images
	docker system prune -f

reset: ## ⚠  DESTRUCTIVE — Remove ALL containers AND volumes (wipes data)
	@echo ""
	@echo "  ⚠  WARNING: This will delete ALL persistent data (volumes)!"
	@echo "  Press Ctrl+C to cancel, or Enter to continue..."
	@read _confirm
	$(COMPOSE) down -v --remove-orphans
	@echo "✔  Stack reset complete."

# ── Individual service shortcuts ──────────────────────────────────────────────
jenkins-logs: ## Follow Jenkins logs only
	$(COMPOSE) logs -f jenkins

grafana-logs: ## Follow Grafana logs only
	$(COMPOSE) logs -f grafana

sonar-logs: ## Follow SonarQube logs only
	$(COMPOSE) logs -f sonarqube

traefik-logs: ## Follow Traefik logs only
	$(COMPOSE) logs -f traefik
