#!/usr/bin/env bash
# Prove a runner image has the tools and libraries listed in README.md.
# Usage: verify.sh <image>. Exits non-zero, naming each missing tool or library.
set -euo pipefail
image=${1:?usage: verify.sh <image>}

# Commands jobs call directly, without a setup-* action.
commands=(git gh jq curl unzip zstd gcc g++ make pkg-config python3 sudo)
# Libraries for GTK / WebKitGTK desktop builds.
pkgconfig=(gtk+-3.0 webkit2gtk-4.1)
# What `playwright install-deps chromium` installs on Ubuntu 24.04 (Playwright 1.65): chromium's
# libraries, then its "tools" set.
browser_libs=(libasound2t64 libatk-bridge2.0-0t64 libatk1.0-0t64 libatspi2.0-0t64 libcairo2 libcups2t64
  libdbus-1-3 libdrm2 libgbm1 libglib2.0-0t64 libnspr4 libnss3 libpango-1.0-0 libx11-6 libxcb1
  libxcomposite1 libxdamage1 libxext6 libxfixes3 libxkbcommon0 libxrandr2
  xvfb fonts-noto-color-emoji fonts-unifont libfontconfig1 libfreetype6 xfonts-cyrillic xfonts-scalable
  fonts-liberation fonts-ipafont-gothic fonts-wqy-zenhei fonts-tlwg-loma-otf fonts-freefont-ttf)
# Preloaded entries setup-python and setup-node must find once linked: <tool>/<version>, and the
# command that must print that version. The layout and the .complete marker are what they look for.
toolcache=("Python/3.15.3:bin/python3 --version:Python 3.15.3" "node/26.13.0:bin/node --version:v26.13.0")

docker run --rm --entrypoint bash "$image" -c '
  missing=0
  for c in '"${commands[*]}"'; do command -v "$c" >/dev/null || { echo "missing command: $c"; missing=1; }; done
  for p in '"${pkgconfig[*]}"'; do pkg-config --exists "$p" 2>/dev/null || { echo "missing library: $p"; missing=1; }; done
  for p in '"${browser_libs[*]}"'; do
    dpkg-query -W -f="\${Status}" "$p" 2>/dev/null | grep -q "install ok installed" || { echo "missing browser library: $p"; missing=1; }
  done
  sudo -n true 2>/dev/null || { echo "runner user cannot sudo without a password"; missing=1; }
  [ "${ONPREM_PRELOADED_TOOLS:-}" = /opt/hostedtoolcache ] || { echo "ONPREM_PRELOADED_TOOLS is \"${ONPREM_PRELOADED_TOOLS:-}\", not /opt/hostedtoolcache"; missing=1; }
  [ -z "${RUNNER_TOOL_CACHE:-}" ] || { echo "RUNNER_TOOL_CACHE is set (\"$RUNNER_TOOL_CACHE\"): the job tool cache must stay the runner default"; missing=1; }
  for entry in '"$(printf '"%s" ' "${toolcache[@]}")"'; do
    dir=${entry%%:*}; rest=${entry#*:}; cmd=${rest%%:*}; want=${rest#*:}
    base=/opt/hostedtoolcache/$dir
    [ -f "$base/x64.complete" ] || { echo "tool cache: no $base/x64.complete"; missing=1; continue; }
    got=$("$base/x64/"$cmd 2>&1) || true
    [ "$got" = "$want" ] || { echo "tool cache: $base/x64/$cmd printed \"$got\", want \"$want\""; missing=1; }
  done
  [ "$missing" = 0 ] && echo "runner image OK"
  exit "$missing"
'
