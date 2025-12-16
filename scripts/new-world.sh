#!/usr/bin/env bash
set -euo pipefail

# Create a new Luanti/Minetest server instance from template + a minetest.<type>.conf.tmpl
#
# Example:
#   ./scripts/new-world.sh --port 30002 --type random --name "Abenteuerwelt" --desc "Zufällige Welt" --announce false
#
# Assumes project layout:
#   template/docker-compose.yml.tmpl
#   template/luanti-start.sh
#   template/minetest.<type>.conf.tmpl
#   template/world/ (empty or .keep)
#   servers/<port>/
#
# Placeholders expected:
#   docker-compose.yml.tmpl: ${HOST_PORT}, ${CONTAINER_NAME}
#   minetest.<type>.conf.tmpl: ${SERVER_NAME}, ${SERVER_DESCRIPTION}, ${SERVER_ANNOUNCE}

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMPLATE_DIR="${ROOT_DIR}/template"
SERVERS_DIR="${ROOT_DIR}/servers"
mkdir -p "$SERVERS_DIR"

usage() {
  cat <<'EOF'
Usage:
  scripts/new-world.sh --port <PORT> --type <TYPE> [--name <NAME>] [--desc <DESC>] [--announce true|false] [--keep-world]

Options:
  --port       Host UDP port (e.g. 30002)
  --type       World type / template name (e.g. random, flatbuild, w2mt)
  --name       server_name (default: "<type> <port>")
  --desc       server_description (default: "Generated from template")
  --announce   server_announce (default: false)
  --keep-world Do not wipe world/ (useful for w2mt or when you pre-populate world)
EOF
}

# Defaults
PORT=""
TYPE=""
SERVER_NAME=""
SERVER_DESCRIPTION="Generated from template"
SERVER_ANNOUNCE="false"
KEEP_WORLD="false"

# Arg parsing
while [[ $# -gt 0 ]]; do
  case "$1" in
    --port) PORT="${2:-}"; shift 2;;
    --type) TYPE="${2:-}"; shift 2;;
    --name) SERVER_NAME="${2:-}"; shift 2;;
    --desc) SERVER_DESCRIPTION="${2:-}"; shift 2;;
    --announce) SERVER_ANNOUNCE="${2:-}"; shift 2;;
    --keep-world) KEEP_WORLD="true"; shift 1;;
    -h|--help) usage; exit 0;;
    *) echo "ERROR: Unknown arg: $1"; usage; exit 1;;
  esac
done

# Validation
if [[ -z "$PORT" || -z "$TYPE" ]]; then
  echo "ERROR: --port and --type are required."
  usage
  exit 1
fi

if ! [[ "$PORT" =~ ^[0-9]+$ ]] || [[ "$PORT" -lt 1024 || "$PORT" -gt 65535 ]]; then
  echo "ERROR: Invalid port: $PORT (must be 1024-65535)."
  exit 1
fi

case "$SERVER_ANNOUNCE" in
  true|false) ;;
  *) echo "ERROR: --announce must be true or false (got '$SERVER_ANNOUNCE')."; exit 1;;
esac

COMPOSE_TMPL="${TEMPLATE_DIR}/docker-compose.yml.tmpl"
MINETEST_TMPL="${TEMPLATE_DIR}/minetest.${TYPE}.conf.tmpl"
START_SH="${TEMPLATE_DIR}/luanti-start.sh"
WORLD_TMPL_DIR="${TEMPLATE_DIR}/world"

if [[ ! -f "$COMPOSE_TMPL" ]]; then
  echo "ERROR: Missing template file: $COMPOSE_TMPL"
  exit 1
fi
if [[ ! -f "$MINETEST_TMPL" ]]; then
  echo "ERROR: Missing world template: $MINETEST_TMPL"
  exit 1
fi
if [[ ! -f "$START_SH" ]]; then
  echo "ERROR: Missing start script: $START_SH"
  exit 1
fi
if [[ ! -d "$WORLD_TMPL_DIR" ]]; then
  echo "ERROR: Missing template world dir: $WORLD_TMPL_DIR"
  exit 1
fi

TARGET_DIR="${SERVERS_DIR}/${PORT}"
if [[ -e "$TARGET_DIR" ]]; then
  echo "ERROR: Target already exists: $TARGET_DIR"
  exit 1
fi

mkdir -p "$TARGET_DIR/world"

# Copy non-rendered files
cp "$START_SH" "${TARGET_DIR}/luanti-start.sh"

# Copy template world dir contents (if any)
# (Usually only .keep)
cp -R "${WORLD_TMPL_DIR}/." "${TARGET_DIR}/world/" 2>/dev/null || true

# Derive defaults
if [[ -z "$SERVER_NAME" ]]; then
  SERVER_NAME="${TYPE} ${PORT}"
fi

# Env for envsubst
export HOST_PORT="$PORT"
export CONTAINER_NAME="minetest_${PORT}"
export SERVER_NAME
export SERVER_DESCRIPTION
export SERVER_ANNOUNCE

# Render docker-compose.yml
if ! command -v envsubst >/dev/null 2>&1; then
  echo "ERROR: envsubst not found. Install gettext (macOS: brew install gettext) and ensure envsubst is in PATH."
  exit 1
fi

envsubst '${HOST_PORT} ${CONTAINER_NAME}' < "$COMPOSE_TMPL" > "${TARGET_DIR}/docker-compose.yml"
envsubst '${SERVER_NAME} ${SERVER_DESCRIPTION} ${SERVER_ANNOUNCE}' < "$MINETEST_TMPL" > "${TARGET_DIR}/minetest.conf"

# Clean macOS artifacts
find "$TARGET_DIR" -name ".DS_Store" -delete >/dev/null 2>&1 || true

# For random/flatbuild etc.: ensure world is empty so a new world is generated on first start
# For w2mt you may want --keep-world
if [[ "$KEEP_WORLD" != "true" ]]; then
  if [[ -d "${TARGET_DIR}/world" ]]; then
    find "${TARGET_DIR}/world" -mindepth 1 -maxdepth 1 ! -name ".keep" -exec rm -rf {} +
  fi
fi

cat <<EOF

✅ Created new server instance:
  ${TARGET_DIR}

Next:
  cd ${TARGET_DIR}
  docker compose up -d
  docker compose logs -f

Connect:
  127.0.0.1:${PORT}

EOF