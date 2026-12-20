#!/usr/bin/env bash
set -eu

# A registry can briefly fail while serving a manifest or layer. Retry only
# downloads so a failing health check or one-shot service stays visible.
for attempt in 1 2 3; do
  if docker compose "$@" pull; then
    break
  else
    status=$?
  fi
  if (( attempt == 3 )); then
    exit "$status"
  fi
  delay=$((attempt * 5))
  echo "Image pull failed. Retrying in ${delay}s." >&2
  sleep "$delay"
done

docker compose "$@" up --pull never -d --wait --wait-timeout 600
