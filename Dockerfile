FROM node:22-bookworm-slim

# Utilities Codex commonly shells out to while reviewing a repo.
RUN apt-get update && apt-get install -y --no-install-recommends \
        git \
        ca-certificates \
        ripgrep \
        less \
        jq \
    && rm -rf /var/lib/apt/lists/*

# Pin the Codex CLI version for reproducible reviews.
# Override at build time: --build-arg CODEX_VERSION=0.x.y
ARG CODEX_VERSION=latest
RUN npm install -g @openai/codex@${CODEX_VERSION} \
    && codex --version

# Run the agent unprivileged.
RUN useradd --create-home --shell /bin/bash codex

# Codex stores auth (auth.json) and config (config.toml) under CODEX_HOME.
# Mount a named volume here so the ChatGPT login persists across runs.
ENV CODEX_HOME=/home/codex/.codex

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
COPY review-prompt.md /home/codex/review-prompt.md
# Pre-create CODEX_HOME so a named volume mounted here inherits codex ownership
# (otherwise Docker creates the mountpoint as root and the non-root user cannot
# write auth.json).
RUN mkdir -p "$CODEX_HOME" \
    && chmod +x /usr/local/bin/entrypoint.sh \
    && chown -R codex:codex /home/codex

USER codex
WORKDIR /workspace

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["shell"]
