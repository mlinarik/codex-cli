#!/usr/bin/env bash
# Run the Codex CLI inside a hardened Docker container for code reviews.
# The container is the isolation boundary; reviews mount the repo read-only.
#
# Usage:
#   ./codex-docker.sh build
#   ./codex-docker.sh login
#   ./codex-docker.sh review [repo_path] [extra prompt...]
#   ./codex-docker.sh shell  [repo_path]
set -euo pipefail

IMAGE="codex-review:latest"
AUTH_VOLUME="codex-home"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

HARDENING=(--cap-drop ALL --security-opt no-new-privileges)

cmd="${1:-shell}"
shift || true

case "$cmd" in
  build)
    docker build -t "$IMAGE" "$SCRIPT_DIR"
    ;;

  login)
    docker run --rm -it "${HARDENING[@]}" \
      -p 127.0.0.1:1455:1455 \
      -v "${AUTH_VOLUME}:/home/codex/.codex" \
      "$IMAGE" login
    ;;

  logout)
    docker run --rm -it \
      -v "${AUTH_VOLUME}:/home/codex/.codex" \
      "$IMAGE" logout
    ;;

  review)
    repo="$(cd "${1:-$PWD}" && pwd)"; shift || true
    docker run --rm -it "${HARDENING[@]}" \
      -v "${AUTH_VOLUME}:/home/codex/.codex" \
      -v "${repo}:/workspace:ro" \
      "$IMAGE" review "$@"
    ;;

  shell)
    repo="$(cd "${1:-$PWD}" && pwd)"
    docker run --rm -it "${HARDENING[@]}" \
      -v "${AUTH_VOLUME}:/home/codex/.codex" \
      -v "${repo}:/workspace" \
      "$IMAGE" shell
    ;;

  *)
    echo "Unknown command: $cmd" >&2
    echo "Use one of: build | login | logout | review | shell" >&2
    exit 1
    ;;
esac
