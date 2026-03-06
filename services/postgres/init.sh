#!/usr/bin/env bash
# =============================================================================
# init.sh — Postgres initialisation script
# Mounted as /docker-entrypoint-initdb.d/init.sh (must be executable)
# Runs once when the container is first created via the official entrypoint.
# Creates isolated databases and users for Gitea and SonarQube.
# Passwords are sourced from the container environment (set in docker-compose.yml).
# =============================================================================
set -euo pipefail

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
  -- ── SonarQube ──────────────────────────────────────────────────────────────
  CREATE USER sonarqube WITH ENCRYPTED PASSWORD '${SONARQUBE_DB_PASSWORD}';
  CREATE DATABASE sonarqube OWNER sonarqube;
  GRANT ALL PRIVILEGES ON DATABASE sonarqube TO sonarqube;
EOSQL
