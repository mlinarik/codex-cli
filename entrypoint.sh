#!/usr/bin/env bash
# Thin dispatcher so the same image serves login, one-shot review, and an
# interactive shell. The container itself is the security boundary; for
# reviews the repo is also bind-mounted read-only by the wrapper scripts.
set -euo pipefail

cmd="${1:-shell}"
shift || true

case "$cmd" in
  login)
    # ChatGPT sign-in. Codex starts a local callback server on :1455, so the
    # wrapper publishes that port. Open the printed URL in your host browser.
    exec codex login "$@"
    ;;

  logout)
    exec codex logout "$@"
    ;;

  review)
    # Non-interactive review. danger-full-access skips Codex's in-container
    # landlock setup (which is redundant here) — the read-only bind mount and
    # dropped capabilities are the real boundary, enforced by Docker/kernel.
    if [ "$#" -gt 0 ]; then
      prompt="$*"
    else
      prompt="$(cat /home/codex/review-prompt.md)"
    fi
    exec codex exec \
      --sandbox danger-full-access \
      --ask-for-approval never \
      "$prompt"
    ;;

  shell)
    exec bash
    ;;

  codex)
    # Escape hatch: pass arbitrary args straight to codex.
    exec codex "$@"
    ;;

  *)
    exec codex "$cmd" "$@"
    ;;
esac
