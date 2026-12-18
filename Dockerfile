# Runner image for self-hosted GitHub Actions runners (Actions Runner Controller).
# GitHub's official runner image plus the build tools listed in README.md. No secrets, no source code.
FROM ghcr.io/actions/actions-runner:2.339.0

USER root
# gh comes from GitHub's own apt repository (Ubuntu's archive copy is years behind).
# The block after the desktop libraries is what `playwright install-deps chromium` installs on
# Ubuntu 24.04 (Playwright 1.65): its chromium libraries, then its "tools" set (xvfb, fonts). With
# all of them present a job's `install-deps --dry-run` finds nothing missing and skips apt.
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
      libasound2t64 libatk-bridge2.0-0t64 libatk1.0-0t64 libatspi2.0-0t64 libcairo2 libcups2t64 \
      libdbus-1-3 libdrm2 libgbm1 libglib2.0-0t64 libnspr4 libnss3 libpango-1.0-0 libx11-6 libxcb1 \
      libxcomposite1 libxdamage1 libxext6 libxfixes3 libxkbcommon0 libxrandr2 \
      xvfb fonts-noto-color-emoji fonts-unifont libfontconfig1 libfreetype6 xfonts-cyrillic \
      xfonts-scalable fonts-liberation fonts-ipafont-gothic fonts-wqy-zenhei fonts-tlwg-loma-otf \
      fonts-freefont-ttf \
 && rm -rf /var/lib/apt/lists/*

# setup-python's and setup-node's own builds of the versions our jobs ask for (actions/python-versions,
# actions/node-versions, checked by sha256), in the hosted runners' tool-cache layout, so a job need
# not download and unpack them. The image does NOT point RUNNER_TOOL_CACHE here: the runner's start
# script links each <tool>/<version> into the job's own tool cache, so other versions still install
# wherever the job's cache lives (README.md, "Preloaded tools").
ENV ONPREM_PRELOADED_TOOLS=/opt/hostedtoolcache
ARG PYTHON_URL=https://github.com/actions/python-versions/releases/download/3.15.3-48195386273/python-3.15.3-linux-24.04-x64.tar.gz
ARG PYTHON_SHA256=8a3c072dac09429d2fb119d6444cb1bc337c8eb616ddac9777cb668af09464db
ARG NODE_VERSION=26.13.0
ARG NODE_URL=https://github.com/actions/node-versions/releases/download/26.13.0-41378513395/node-26.13.0-linux-x64.tar.gz
ARG NODE_SHA256=a7511cc4a13d9812d011c6a2315dabf4623f6288654085ace80167fb8c7f614b
RUN set -eu \
 && mkdir -p "$ONPREM_PRELOADED_TOOLS" /tmp/py \
 && curl -fsSL "$PYTHON_URL" -o /tmp/py.tgz \
 && echo "$PYTHON_SHA256  /tmp/py.tgz" | sha256sum -c - \
 && tar -xzf /tmp/py.tgz -C /tmp/py \
 && (cd /tmp/py && RUNNER_TOOL_CACHE="$ONPREM_PRELOADED_TOOLS" bash ./setup.sh) \
 && curl -fsSL "$NODE_URL" -o /tmp/node.tgz \
 && echo "$NODE_SHA256  /tmp/node.tgz" | sha256sum -c - \
 && mkdir -p "$ONPREM_PRELOADED_TOOLS/node/$NODE_VERSION/x64" \
 && tar -xzf /tmp/node.tgz -C "$ONPREM_PRELOADED_TOOLS/node/$NODE_VERSION/x64" \
 && touch "$ONPREM_PRELOADED_TOOLS/node/$NODE_VERSION/x64.complete" \
 && rm -rf /tmp/py /tmp/py.tgz /tmp/node.tgz /root/.cache
USER runner
