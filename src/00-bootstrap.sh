#!/usr/bin/env bash
set -Eeuo pipefail

# 00-bootstrap.sh — constants, managed paths, defaults, and global state.
#
# The release install.sh is generated from src/*.sh by scripts/build-release.sh.
# Edit the modules here, then rebuild the single-file installer.

VERSION="1.2.0"

# Exit codes, loosely following BSD sysexits: 64 for bad usage, then one
# distinct code per failure phase so scripts can tell them apart.

EXIT_USAGE=64
EXIT_PRECHECK=65
EXIT_VERIFY=66
EXIT_ROLLBACK=67

# Every file the installer creates or manages lives at one of these paths.
# Keep this list in sync with safe_managed_path() in 60-backup-rollback.sh,
# which allowlists what rollback/uninstall are permitted to delete.
SERVICE_NAME="fast-webvnc.service"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}"
VNC_BACKEND_SERVICE_NAME="fast-webvnc-x11vnc.service"
VNC_BACKEND_SERVICE_FILE="/etc/systemd/system/${VNC_BACKEND_SERVICE_NAME}"
NGINX_SITE_NAME="fast-webvnc"
NGINX_SITE="/etc/nginx/sites-available/${NGINX_SITE_NAME}"
NGINX_SITE_LINK="/etc/nginx/sites-enabled/${NGINX_SITE_NAME}"
CONFIG_DIR="/etc/fast-webvnc"
PI_WAYVNC_CONFIG_FILE="/etc/wayvnc/config"
PI_REALVNC_CONFIG_FILE="/root/.vnc/config.d/vncserver-x11"
CF_CREDENTIALS_FILE="${CONFIG_DIR}/cf-credentials"
CF_AUTH_HOOK="${CONFIG_DIR}/cf-dns-auth"
CF_CLEANUP_HOOK="${CONFIG_DIR}/cf-dns-cleanup"
CERT_DIR="${CONFIG_DIR}/certs"
CERT_FILE="${CERT_DIR}/fast-webvnc.crt"
KEY_FILE="${CERT_DIR}/fast-webvnc.key"
AUTH_FILE="${CONFIG_DIR}/htpasswd"
STATE_DIR="/var/lib/fast-webvnc"
STATE_FILE="${STATE_DIR}/state.env"
ACME_WEBROOT="${STATE_DIR}/acme-webroot"
CERTBOT_RENEW_HOOK="/etc/letsencrypt/renewal-hooks/deploy/fast-webvnc-reload-nginx"
BACKUP_ROOT="/var/backups/fast-webvnc"
DEFAULT_SERVICE_USER="fast-webvnc"
MIN_PASSWORD_LENGTH=12

# Runtime flags and derived values, filled in by argument parsing and the
# preflight/runtime-detection steps.
ACTION=""
DRY_RUN=0
FORCE=0
NON_INTERACTIVE=0
VERBOSE=0
HOSTNAME_EXPLICIT=0
SERVICE_USER_EXPLICIT=0
ROLLBACK_IN_PROGRESS=0
INSTALL_STARTED=0
CURRENT_ACTION=""
BACKUP_DIR_CURRENT=""
APT_CMD=""
NOVNC_WEB_ROOT=""
NGINX_SERVER_NAMES=""
SAN_LIST=""
ENDPOINT_URL=""
ACTIVE_CERT_FILE="$CERT_FILE"
ACTIVE_KEY_FILE="$KEY_FILE"
LE_CERT_NAME=""
HTTP_REDIRECT_TARGET=""
HTTP_REDIRECT=0
HTTP_REDIRECT_MARKER="# fast-webvnc: HTTP to HTTPS redirect"
PROVIDED_CERT_FILE="${FAST_WEBVNC_CERT_FILE:-}"
PROVIDED_KEY_FILE="${FAST_WEBVNC_KEY_FILE:-}"
CERT_STAGING="${FAST_WEBVNC_CERT_STAGING:-0}"
CERT_STAGING_ENV="${FAST_WEBVNC_CERT_STAGING:-}"
CERT_STAGING_FLAG=0
DNS_AUTH_HOOK="${FAST_WEBVNC_DNS_AUTH_HOOK:-}"
DNS_CLEANUP_HOOK="${FAST_WEBVNC_DNS_CLEANUP_HOOK:-}"
CF_API_TOKEN="${FAST_WEBVNC_CF_API_TOKEN:-}"
CF_ZONE_ID="${FAST_WEBVNC_CF_ZONE_ID:-}"
WEBSOCKIFY_BIN=""
SERVICE_USER_CREATED=0
PASSWORD_FROM_ARG=0
VNC_BACKEND_MANAGED=0
PI_VNC_AUTOMANAGED=0
PI_VNC_DISABLED_UNITS=""

# User-facing settings. Each one can come from (highest precedence first)
# a command-line flag, a FAST_WEBVNC_* environment variable, or the default.
WEB_USER="${FAST_WEBVNC_USER:-}"
WEB_PASSWORD="${FAST_WEBVNC_PASSWORD:-}"
VNC_HOST="${FAST_WEBVNC_VNC_HOST:-127.0.0.1}"
VNC_PORT="${FAST_WEBVNC_VNC_PORT:-5900}"
AUTO_VNC_BACKEND="${FAST_WEBVNC_AUTO_VNC_BACKEND:-1}"
NOVNC_PORT="${FAST_WEBVNC_NOVNC_PORT:-6080}"
HTTPS_PORT="${FAST_WEBVNC_HTTPS_PORT:-443}"
HOSTNAME_VALUE="${FAST_WEBVNC_HOSTNAME:-}"
SERVICE_USER="${FAST_WEBVNC_SERVICE_USER:-}"
CERT_MODE="${FAST_WEBVNC_CERT_MODE:-self-signed}"
LE_EMAIL="${FAST_WEBVNC_EMAIL:-}"

# Supplying a certificate or key implies --cert-mode provided.
if [[ -n "$PROVIDED_CERT_FILE" || -n "$PROVIDED_KEY_FILE" ]]; then
  CERT_MODE="provided"
fi

if [[ -n "$HOSTNAME_VALUE" ]]; then
  HOSTNAME_EXPLICIT=1
fi

if [[ -n "$SERVICE_USER" ]]; then
  SERVICE_USER_EXPLICIT=1
fi
