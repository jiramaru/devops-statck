#!/usr/bin/env bash
# =============================================================================
# install-docker.sh — Clean Docker CE installation for Ubuntu 22.04 / 24.04
# =============================================================================
# Usage:
#   bash scripts/install-docker.sh
#
# This script will:
#   1. Remove conflicting packages (docker.io, podman, etc.)
#   2. Install Docker CE from the official Docker APT repository
#   3. Start and enable the Docker service
#   4. Add the current user to the 'docker' group
#   5. Run a smoke test with hello-world
# =============================================================================

set -euo pipefail

# ── Colours ──────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m' # No Color

info()    { echo -e "${CYAN}[INFO]${NC}  $*"; }
success() { echo -e "${GREEN}[OK]${NC}    $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC}  $*"; }
error()   { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }
step()    { echo -e "\n${BOLD}${CYAN}▶ $*${NC}"; }

# ── Guards ───────────────────────────────────────────────────────────────────
if [[ $EUID -ne 0 ]]; then
  error "This script must be run as root. Use: sudo bash $0"
fi

OS_ID=$(. /etc/os-release && echo "$ID")
if [[ "$OS_ID" != "ubuntu" ]]; then
  warn "This script is designed for Ubuntu. Detected: $OS_ID — proceeding anyway."
fi

# ── Step 1: Remove conflicting packages ──────────────────────────────────────
step "Removing conflicting packages..."
CONFLICTING_PKGS=(
  docker.io
  docker-compose
  docker-compose-v2
  docker-doc
  podman-docker
  containerd
  runc
)

for pkg in "${CONFLICTING_PKGS[@]}"; do
  if dpkg -l "$pkg" &>/dev/null; then
    info "Removing $pkg..."
    apt-get remove -y "$pkg"
  fi
done

success "Conflicting packages removed."

# ── Step 2: Install prerequisites ────────────────────────────────────────────
step "Installing prerequisites..."
apt-get update -qq
apt-get install -y ca-certificates curl gnupg lsb-release
success "Prerequisites installed."

# ── Step 3: Add Docker's official GPG key ────────────────────────────────────
step "Adding Docker's GPG key..."
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
  -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
success "GPG key added → /etc/apt/keyrings/docker.asc"

# ── Step 4: Add Docker APT repository ────────────────────────────────────────
step "Adding Docker APT repository..."
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] \
  https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
  | tee /etc/apt/sources.list.d/docker.list > /dev/null
success "Docker repo added."

# ── Step 5: Install Docker CE ─────────────────────────────────────────────────
step "Installing Docker CE..."
apt-get update -qq
apt-get install -y \
  docker-ce \
  docker-ce-cli \
  containerd.io \
  docker-buildx-plugin \
  docker-compose-plugin
success "Docker CE installed."

# ── Step 6: Enable and start Docker service ───────────────────────────────────
step "Enabling and starting Docker service..."
systemctl enable docker
systemctl start docker
success "Docker service is running."

# ── Step 7: Add calling user to docker group ──────────────────────────────────
step "Configuring docker group..."
# SUDO_USER is set when the script was invoked with sudo
REAL_USER="${SUDO_USER:-}"
if [[ -n "$REAL_USER" ]]; then
  usermod -aG docker "$REAL_USER"
  success "User '$REAL_USER' added to the 'docker' group."
  warn "You need to log out and back in (or run 'newgrp docker') for this to take effect."
else
  warn "Could not detect the invoking user — add yourself to the docker group manually:"
  echo "   sudo usermod -aG docker \$USER && newgrp docker"
fi

# ── Step 8: Smoke test ────────────────────────────────────────────────────────
step "Running smoke test..."
docker run --rm hello-world && success "Docker is working correctly!" \
  || error "Smoke test failed — check Docker installation."

# ── Done ──────────────────────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}${BOLD}════════════════════════════════════════${NC}"
echo -e "${GREEN}${BOLD}  Docker CE installation complete! 🐳    ${NC}"
echo -e "${GREEN}${BOLD}════════════════════════════════════════${NC}"
echo ""
echo -e "  Docker version : $(docker --version)"
echo -e "  Compose version: $(docker compose version)"
echo ""
echo -e "Next step: ${BOLD}cd /path/to/devops-stack && make up${NC}"
echo ""
