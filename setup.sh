#!/usr/bin/env bash
set -euo pipefail

# ============================================================================
# Blueprint Setup Script
# Creates a new specs repository from this template.
# ============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_ROOT="/media/psf/z-work-ai-enablement/projects"

# ─── Parse arguments ────────────────────────────────────────────
APP_NAME=""
APP_SLUG=""
APP_IDENTIFIER=""
APP_REPO_DIR=""
SPECS_REPO_DIR=""
IMPL_ID=""

usage() {
  cat <<EOF
Usage: $0 [OPTIONS]

Creates a new specs repository from this blueprint template.

Options:
  --app-name NAME         Human-readable app name (e.g. "My App")
  --app-slug SLUG         Kebab-case slug (e.g. "my-app")
  --app-identifier ID     Underscore identifier (e.g. "my_app_main")
  --app-repo-dir DIR      Application repo directory name (e.g. "my_app-main")
  --specs-repo-dir DIR    Specs repo directory name (e.g. "my-app-specs")
  --impl-id ID            Implementation ID (e.g. "MYAPP_NODEJS_01")
  -h, --help              Show this help message

If options are omitted, you will be prompted interactively.
EOF
  exit 0
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --app-name) APP_NAME="$2"; shift 2 ;;
    --app-slug) APP_SLUG="$2"; shift 2 ;;
    --app-identifier) APP_IDENTIFIER="$2"; shift 2 ;;
    --app-repo-dir) APP_REPO_DIR="$2"; shift 2 ;;
    --specs-repo-dir) SPECS_REPO_DIR="$2"; shift 2 ;;
    --impl-id) IMPL_ID="$2"; shift 2 ;;
    -h|--help) usage ;;
    *) echo "Unknown option: $1"; usage ;;
  esac
done

# ─── Interactive prompts for missing values ─────────────────────
prompt_if_empty() {
  local varname="$1"
  local prompt_text="$2"
  local default_val="${3:-}"
  local current_val="${!varname}"
  if [[ -z "$current_val" ]]; then
    if [[ -n "$default_val" ]]; then
      read -rp "$prompt_text [$default_val]: " current_val
      current_val="${current_val:-$default_val}"
    else
      read -rp "$prompt_text: " current_val
    fi
    eval "$varname=\"$current_val\""
  fi
}

prompt_if_empty APP_NAME "Application name (human-readable)"
prompt_if_empty APP_SLUG "Application slug (kebab-case)" "$(echo "$APP_NAME" | tr '[:upper:]' '[:lower:]' | tr ' ' '-')"
prompt_if_empty APP_IDENTIFIER "Application identifier (underscore)" "$(echo "$APP_SLUG" | tr '-' '_')_main"
prompt_if_empty APP_REPO_DIR "Application repo directory name" "$(echo "$APP_SLUG" | tr '-' '_')-main"
prompt_if_empty SPECS_REPO_DIR "Specs repo directory name" "${APP_SLUG}-specs"
prompt_if_empty IMPL_ID "Implementation ID (e.g. MYAPP_NODEJS_01)" "$(echo "$APP_SLUG" | tr '[:lower:]-' '[:upper:]_')_NODEJS_01"

APP_SLUG_UPPER="$(echo "$APP_SLUG" | tr '[:lower:]-' '[:upper:]_')"
TODAY="$(date +%Y-%m-%d)"

DEST="${WORKSPACE_ROOT}/${SPECS_REPO_DIR}"

echo ""
echo "╔══════════════════════════════════════════════════════════╗"
echo "║  Blueprint Setup                                        ║"
echo "╠══════════════════════════════════════════════════════════╣"
echo "║  App Name:       ${APP_NAME}"
echo "║  App Slug:       ${APP_SLUG}"
echo "║  App Identifier: ${APP_IDENTIFIER}"
echo "║  App Repo Dir:   ${APP_REPO_DIR}"
echo "║  Specs Repo Dir: ${SPECS_REPO_DIR}"
echo "║  Impl ID:        ${IMPL_ID}"
echo "║  Destination:    ${DEST}"
echo "╚══════════════════════════════════════════════════════════╝"
echo ""

if [[ -d "$DEST" ]]; then
  echo "WARNING: Destination already exists: ${DEST}"
  read -rp "Overwrite? (y/N): " confirm
  if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
    echo "Aborted."
    exit 1
  fi
  rm -rf "$DEST"
fi

# ─── Copy template ─────────────────────────────────────────────
echo "Copying template..."
cp -r "$SCRIPT_DIR" "$DEST"

# Remove setup artifacts from the destination
rm -f "${DEST}/setup.sh"

# ─── Replace placeholders in all text files ─────────────────────
echo "Replacing placeholders..."
find "$DEST" -type f \( -name '*.yaml' -o -name '*.yml' -o -name '*.txt' -o -name '*.md' -o -name '*.mdc' -o -name '*.sh' -o -name '*.json' \) | while read -r file; do
  sed -i \
    -e "s|{APP_NAME}|${APP_NAME}|g" \
    -e "s|{APP_SLUG}|${APP_SLUG}|g" \
    -e "s|{APP_SLUG_UPPER}|${APP_SLUG_UPPER}|g" \
    -e "s|{APP_IDENTIFIER}|${APP_IDENTIFIER}|g" \
    -e "s|{APP_REPO_DIR}|${APP_REPO_DIR}|g" \
    -e "s|{SPECS_REPO_DIR}|${SPECS_REPO_DIR}|g" \
    -e "s|{IMPL_ID}|${IMPL_ID}|g" \
    -e "s|{DATE}|${TODAY}|g" \
    "$file"
done

# ─── Rename __IMPL_ID__ directory ────────────────────────────────
echo "Renaming implementation directory..."
IMPL_TEMPLATE_DIR="${DEST}/02-implementation/01-implementations/__IMPL_ID__"
if [[ -d "$IMPL_TEMPLATE_DIR" ]]; then
  IMPL_DEST_DIR="${DEST}/02-implementation/01-implementations/${IMPL_ID}"
  mv "$IMPL_TEMPLATE_DIR" "$IMPL_DEST_DIR"
fi

# ─── Create app manifest in application repo ───────────────────
APP_MANIFEST_DIR="${WORKSPACE_ROOT}/${APP_REPO_DIR}/manifests"
if [[ -d "${WORKSPACE_ROOT}/${APP_REPO_DIR}" ]]; then
  mkdir -p "$APP_MANIFEST_DIR"
  if [[ ! -f "${APP_MANIFEST_DIR}/requirements-manifest.yaml" ]]; then
    cat > "${APP_MANIFEST_DIR}/requirements-manifest.yaml" <<MANIFEST
manifest_version: '1.0'
requirement_set_id: ${APP_SLUG}
app_identifier: ${APP_IDENTIFIER}
implementation_id: ${IMPL_ID}
requirements_version_target: 1.0.0
requirements_version_implemented: 0.0.0
requirement_baseline: []
MANIFEST
    echo "Created app manifest: ${APP_MANIFEST_DIR}/requirements-manifest.yaml"
  else
    echo "App manifest already exists: ${APP_MANIFEST_DIR}/requirements-manifest.yaml"
  fi
else
  echo "NOTE: App repo not found at ${WORKSPACE_ROOT}/${APP_REPO_DIR}"
  echo "      Create it and then copy manifest-template.yaml to"
  echo "      ${APP_REPO_DIR}/manifests/requirements-manifest.yaml"
fi

# ─── Make scripts executable ────────────────────────────────────
chmod +x "${DEST}/scripts/"*.sh 2>/dev/null || true

echo ""
echo "Done! Your specs repo is ready at: ${DEST}"
echo ""
echo "Next steps:"
echo "  1. Fill in .commands/codebase-context.yaml with your project's structure"
echo "  2. Add your first requirement: describe it in natural language and"
echo "     ask the AI to execute .commands/add-or-update-pending-requirement-prompt.txt"
echo "  3. Run: \$AI_DEV_TOOLING_CMD promote -r \"\$AI_DEV_REQ\" --implementation-id ${IMPL_ID}"
