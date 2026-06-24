# Codex CLI — Dockerized Code Review

Run [OpenAI Codex CLI](https://github.com/openai/codex) inside a hardened
container to review code without giving the agent access to your host.

## Why a container

The container is the isolation boundary:

- Runs as a **non-root** user (`codex`).
- **All Linux capabilities dropped** + `no-new-privileges`.
- For reviews, your repo is bind-mounted **read-only**, so the agent
  physically cannot modify, create, or delete files on your host — enforced by
  the kernel, not by trusting the model.
- Codex itself runs with `--sandbox danger-full-access` *inside* the box. That
  sounds scary but it only frees the agent within the container; the read-only
  mount and dropped caps still contain it. (This also avoids redundant
  in-container landlock setup that can fail under Docker's seccomp profile.)

Your ChatGPT login is cached in the `codex-home` Docker named volume, so you
authenticate **once**, not per run.

## Prerequisites

- Docker (Desktop on Windows/macOS, Engine on Linux) — see [Installing Docker](#installing-docker) below.
- A ChatGPT plan that includes Codex.

### Installing Docker

**Windows**

1. Install [Docker Desktop](https://www.docker.com/products/docker-desktop/) (requires WSL2; the installer prompts to enable it if needed).
2. Launch Docker Desktop and wait for it to report "Engine running" in the bottom-left status.
3. Verify from PowerShell:

   ```powershell
   docker --version
   docker run hello-world
   ```

**macOS**

1. Install [Docker Desktop](https://www.docker.com/products/docker-desktop/) (Apple Silicon or Intel build), or `brew install --cask docker`.
2. Launch Docker Desktop once from Applications to finish setup.
3. Verify: `docker --version && docker run hello-world`.

**Linux**

1. Install Docker Engine via your distro's package manager or the [official install script](https://docs.docker.com/engine/install/):

   ```bash
   curl -fsSL https://get.docker.com | sh
   ```

2. Add your user to the `docker` group so you don't need `sudo` for every command, then re-login:

   ```bash
   sudo usermod -aG docker "$USER"
   ```

3. Verify: `docker --version && docker run hello-world`.

If `docker run hello-world` prints a success message, you're ready to build the image below.

## Setup

```powershell
# 1. Build the image
.\codex-docker.ps1 build

# 2. Sign in with ChatGPT (one-time; opens a browser via localhost:1455)
.\codex-docker.ps1 login
```

On Linux/macOS or in CI, use `./codex-docker.sh` with the same subcommands.

### About the login flow

`login` publishes `127.0.0.1:1455` and Codex prints a URL. Open it in your host
browser, complete the ChatGPT sign-in, and the callback returns to the
container. The resulting `auth.json` lands in the `codex-home` volume and is
reused by every later `review` / `shell` run.

## Usage

```powershell
# One-shot, read-only security review of a repo -> report printed to the terminal
.\codex-docker.ps1 review C:\path\to\repo

# Same, but steer the review
.\codex-docker.ps1 review C:\path\to\repo "Only audit the payments module"

# Interactive session (repo mounted read-write so Codex can apply fixes)
.\codex-docker.ps1 shell C:\path\to\repo
```

To save a report to a file, redirect on the host:

```powershell
.\codex-docker.ps1 review C:\path\to\repo > review.md
```

The default review instructions live in [review-prompt.md](review-prompt.md).
Edit it and rebuild to change the standing review checklist, or pass a prompt
argument to override it for a single run.

## Files

| File | Purpose |
| --- | --- |
| `Dockerfile` | Builds the Codex image (Node 22 base, non-root user). |
| `entrypoint.sh` | Dispatches `login` / `review` / `shell` inside the container. |
| `review-prompt.md` | Default security-review instructions for `review`. |
| `codex-docker.ps1` | Windows wrapper (primary). |
| `codex-docker.sh` | Bash wrapper for Linux/macOS/CI. |

## Notes & customization

- **Pin the version** for reproducible reviews:
  `docker build --build-arg CODEX_VERSION=0.x.y -t codex-review:latest .`
- **Non-git folders**: Codex prefers a git repo. Reviewing a plain folder still
  works; if Codex complains, `git init` the target first.
- **Network**: the container keeps default networking because Codex needs to
  reach the OpenAI API. The reviewed code never runs, so this is low-risk for
  trusted repos.
- **Resetting auth**: `.\codex-docker.ps1 logout`, or
  `docker volume rm codex-home` to wipe the cached login entirely.
