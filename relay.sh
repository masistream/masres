#!/bin/bash
set -euo pipefail

# MediaMTX terminates this hook when the incoming stream disappears.
# Keep three independent FFmpeg processes so one destination can fail
# without taking the other destinations down.

PIDS=()
cleanup() {
  trap - INT TERM EXIT
  for pid in "${PIDS[@]:-}"; do
    kill "$pid" 2>/dev/null || true
  done
  wait 2>/dev/null || true
}
trap cleanup INT TERM EXIT

run_relay() {
  local name="$1"
  local url="$2"

  [ -n "$url" ] || return 0

  echo "[relay] starting $name"
  (
    while true; do
      ffmpeg -hide_banner -loglevel warning \
        -rtsp_transport tcp \
        -rw_timeout 15000000 \
        -i "rtsp://127.0.0.1:8554/live/${STREAM_KEY}" \
        -map 0:v:0 -map 0:a:0? \
        -c copy \
        -f flv "$url" || true

      echo "[relay] $name disconnected; retrying in 3s"
      sleep 3
    done
  ) &
  PIDS+=("$!")
}

run_relay "YouTube" "${YOUTUBE_URL:-}"
run_relay "Twitch"  "${TWITCH_URL:-}"
run_relay "Kick"    "${KICK_URL:-}"

# Keep the hook alive while the source is available.
wait
