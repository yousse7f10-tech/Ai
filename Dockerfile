# Claude Code self-hosted runner image
# Docs: https://code.claude.com/docs/en/self-hosted-environments-deploy.md
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl git python3 gnupg \
    && rm -rf /var/lib/apt/lists/*

# Node 20 (runtime for the Claude Code npm package)
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - \
    && apt-get install -y --no-install-recommends nodejs \
    && rm -rf /var/lib/apt/lists/*

# Claude Code v2.1.224+ includes the self-hosted-runner subcommand
RUN npm install -g @anthropic-ai/claude-code \
    && claude --version

WORKDIR /workspace

ENTRYPOINT ["claude", "self-hosted-runner"]
CMD ["--environment-secret-file", "/run/secrets/environment-secret", "--base-dir", "/workspace"]
