# onprem-runner

A container image for self-hosted GitHub Actions runners managed by
[Actions Runner Controller](https://github.com/actions/actions-runner-controller).

It is GitHub's official [`actions-runner`](https://github.com/actions/runner/pkgs/container/actions-runner)
image plus a small set of Ubuntu packages, so that jobs which expect common build tools on the runner
work without a setup step:

| Added | For |
|---|---|
| `gh` (from GitHub's apt repository) | GitHub CLI calls in workflow steps |
| `git`, `jq`, `curl`, `unzip`, `python3` | general workflow steps |
| `zstd` | `actions/cache` compression |
| `build-essential` (`gcc`, `g++`, `make`), `pkg-config` | native builds (CGO, `go test -race`) |
| `libgtk-3-dev`, `libwebkit2gtk-4.1-dev` | GTK / WebKitGTK desktop builds |
| Playwright's Chromium libraries and its xvfb and fonts set | `playwright install-deps --dry-run chromium` finds nothing missing, so a job skips apt |
| Python 3.15.3 and Node 26.13.0 in `/opt/hostedtoolcache` | preloaded tools, below |

The image contains no secrets and no source code.

## Preloaded tools

`/opt/hostedtoolcache` (also in `ONPREM_PRELOADED_TOOLS`) holds GitHub's own builds of the versions
`actions/setup-python` and `actions/setup-node` are asked for, in the hosted runners' tool-cache
layout (`<tool>/<version>/x64` plus `x64.complete`), each checked by sha256 at build time.

The image does not set `RUNNER_TOOL_CACHE`. The runner's start script links each
`<tool>/<version>` into the job's own tool cache, so a preloaded version is found in place and any
other version installs where the job's cache lives. On a Kata runner the image's root is a virtio-fs
share, and unpacking a tool there (Go: 14.3 s) is several times slower than on the job's own disk.

When a workflow moves to a new Python or Node version, bump it here too. Until then the job only
downloads it again, as before: slower, never broken.

## Image

`ghcr.io/skumanager/onprem-runner:<commit sha>`, also tagged `latest`. Pin the commit sha in your
runner configuration, not `latest`.

Base image: Ubuntu 24.04 (from `actions-runner`). GitHub-hosted `ubuntu-*` runners may be newer.

## Build and check locally

```
docker build -t onprem-runner:local .
./verify.sh onprem-runner:local
```

Every pull request builds the image and runs `verify.sh`. Pushes to `main` also publish it. Dependabot
keeps the base image and the workflow's actions up to date.
