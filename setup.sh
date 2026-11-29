#!/usr/bin/env bash
# =============================================================
# Claude Code Self-Hosted Runner - one-shot setup (Ubuntu/Debian)
# Docs: https://code.claude.com/docs/en/self-hosted-environments
# Usage: sudo bash setup.sh
# =============================================================
set -euo pipefail

SECRET_FILE="/etc/claude/environment-secret"
BASE_DIR="/var/lib/claude-runner"
SERVICE_NAME="claude-runner"

echo "==> Checking prerequisites..."
if [ "$(id -u)" -ne 0 ]; then
  echo "ERROR: run this script as root:  sudo bash setup.sh"
  exit 1
fi
if ! command -v apt-get >/dev/null 2>&1; then
  echo "ERROR: this script targets Ubuntu/Debian."
  echo "On other distros: install git + python3 manually, then follow"
  echo "the manual steps or the Docker method in README.md."
  exit 1
fi

echo "==> [1/6] Installing system packages (git, python3, curl)..."
apt-get update -y
apt-get install -y git curl python3 ca-certificates

echo "==> [2/6] Installing Claude Code..."
export PATH="$HOME/.local/bin:$PATH"
if ! command -v claude >/dev/null 2>&1; then
  curl -fsSL https://claude.ai/install.sh | bash
fi

echo "==> [3/6] Verifying runner support..."
echo "Claude Code version: $(claude --version)"
if ! claude self-hosted-runner --help >/dev/null 2>&1; then
  echo "ERROR: 'self-hosted-runner' is not available on this version."
  echo "Claude Code must be v2.1.224 or newer. Update it and re-run."
  exit 1
fi

echo "==> [4/6] Environment secret..."
mkdir -p "$(dirname "$SECRET_FILE")"
if [ -s "$SECRET_FILE" ]; then
  echo "Secret already exists at $SECRET_FILE - keeping it."
else
  echo "Paste the environment secret (copied from claude.ai admin settings),"
  echo "then press Enter and Ctrl-D:"
  (umask 077 && cat > "$SECRET_FILE")
  echo "Secret saved to $SECRET_FILE (permissions 600)."
fi

echo "==> [5/6] Creating base directory $BASE_DIR ..."
mkdir -p "$BASE_DIR"
chmod 700 "$BASE_DIR"

echo "==> [6/6] Installing systemd service..."
CLAUDE_BIN="$(command -v claude)"
cat > "/etc/systemd/system/${SERVICE_NAME}.service" <<EOF
[Unit]
Description=Claude Code self-hosted runner
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
User=root
Environment=HOME=/root
ExecStart=${CLAUDE_BIN} self-hosted-runner --environment-secret-file ${SECRET_FILE} --base-dir ${BASE_DIR}
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now "${SERVICE_NAME}"
systemctl --no-pager status "${SERVICE_NAME}" || true

echo ""
echo "=================================================="
echo " Setup complete!"
echo ""
echo " Service status : systemctl status ${SERVICE_NAME}"
echo " Live logs      : journalctl -u ${SERVICE_NAME} -f"
echo " Success signal : Registered: runner_id=..."
echo ""
echo " Next: start a session at https://claude.ai/code"
echo " and pick your environment from the picker."
echo "=================================================="
