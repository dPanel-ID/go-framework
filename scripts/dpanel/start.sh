#!/usr/bin/env bash
# Runtime command for dPanel: run migrations, then serve on the port dPanel assigned.
set -euo pipefail

cd "$(dirname "$0")/../.."

# dPanel's database helper can write DB_* variables; Laravel Go reads DATABASE_URL.
if [ -z "${DATABASE_URL:-}" ] && [ -n "${DB_HOST:-}" ]; then
    DATABASE_URL="$(python3 -c 'import os, urllib.parse as u
q = lambda k: u.quote(os.environ.get(k, ""), safe="")
print("postgres://%s:%s@%s:%s/%s" % (q("DB_USERNAME"), q("DB_PASSWORD"), os.environ["DB_HOST"], os.environ.get("DB_PORT", "5432"), q("DB_DATABASE")))')"
    export DATABASE_URL
fi

# Keep one APP_KEY per server when none is set: generated once on the server, never typed or shown.
if [ -z "${APP_KEY:-}" ]; then
    key_file="${XDG_CONFIG_HOME:-$HOME/.config}/laravel-go/app_key"
    if [ ! -s "$key_file" ]; then
        mkdir -p "$(dirname "$key_file")"
        (umask 077 && ./app key:generate --show 2>/dev/null | grep -o 'base64:[A-Za-z0-9+/=]*' > "$key_file") || true
        [ -s "$key_file" ] || (umask 077 && printf 'base64:%s\n' "$(openssl rand -base64 32)" > "$key_file")
    fi
    APP_KEY="$(cat "$key_file")"
    export APP_KEY
fi

export SERVER_HOST="${SERVER_HOST:-0.0.0.0}"
export SERVER_PORT="${PORT:-${SERVER_PORT:-8000}}"

./app migrate --force
exec ./app
