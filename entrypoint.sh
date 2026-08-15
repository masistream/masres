#!/bin/sh
set -eu

: "${STREAM_KEY:?STREAM_KEY is required}"

if [ -z "${YOUTUBE_URL:-}" ] && [ -z "${TWITCH_URL:-}" ] && [ -z "${KICK_URL:-}" ]; then
  echo "ERROR: Set at least one of YOUTUBE_URL, TWITCH_URL, KICK_URL"
  exit 1
fi

# Generate a path containing the secret stream key.
# This prevents an arbitrary Internet user from publishing to the relay.
python3 - "$STREAM_KEY" <<'PY'
import sys
from pathlib import Path
key = sys.argv[1]
if any(c in key for c in "\n\r ':/"):
    raise SystemExit("STREAM_KEY contains an unsupported character")
text = Path('/mediamtx.yml.template').read_text()
text = text.replace('live_PLACEHOLDER', 'live/' + key)
Path('/mediamtx.yml').write_text(text)
PY

exec /usr/local/bin/mediamtx /mediamtx.yml
