#!/usr/bin/env bash
# Build step for dPanel: front-end assets, then one Go binary (./app).
# Go and Node.js come from dPanel's runtime modules (go, nodejs), which dPanel puts on PATH for the build,
# whether the build runs on the server or on GitHub Actions.
set -euo pipefail

cd "$(dirname "$0")/../.."

for tool in go npm; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "$tool not found: add the Go and Node.js runtimes to this application in dPanel (modules: go, nodejs)" >&2
        exit 1
    fi
done
go version
node --version

npm ci --no-audit --no-fund
npm run build

# Build for the server dPanel deploys to. A pure-Go build (no C library) runs on any Linux of that architecture.
os="${DPANEL_TARGET_OS:-}"
arch="${DPANEL_TARGET_ARCH:-}"
[ -n "$os" ] && [ "$os" != unknown ] && export GOOS="$os"
[ -n "$arch" ] && [ "$arch" != unknown ] && export GOARCH="$arch"
CGO_ENABLED=0 go build -trimpath -o app .
ls -lh app

# Away from the server (GitHub Actions), the server only needs ./app, public/ and storage/: leave node_modules behind.
if [ -n "${DPANEL_BUILD_ENVIRONMENT:-}" ] && [ "${DPANEL_BUILD_ENVIRONMENT}" != server ]; then
    rm -rf node_modules
fi
