# Runner image for self-hosted GitHub Actions runners (Actions Runner Controller).
# GitHub's official runner image plus the build tools listed in README.md. No secrets, no source code.
FROM ghcr.io/actions/actions-runner:2.339.0

USER root
# gh comes from GitHub's own apt repository (Ubuntu's archive copy is years behind).
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl gnupg \
 && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
      -o /usr/share/keyrings/githubcli-archive-keyring.gpg \
 && echo "deb [arch=amd64 signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
      > /etc/apt/sources.list.d/github-cli.list \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
      gh git jq unzip zstd python3 \
      build-essential pkg-config \
      libgtk-3-dev libwebkit2gtk-4.1-dev \
 && rm -rf /var/lib/apt/lists/*
USER runner
