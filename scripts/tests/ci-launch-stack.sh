#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/../.."

# Run the launcher with deterministic pull and startup failures.
docker() {
  echo "$*"
  if [[ ${!#} == pull ]]; then
    pulls=$((pulls + 1))
    if (( pulls <= failures )); then return 17; fi
  else
    return "$startup"
  fi
}
sleep() { echo "sleep $1"; }
export -f docker sleep

check() {
  export pulls=0 failures=$1 startup=$2
  local expected_status=$3 expected_calls=$4 status=0 calls
  shift 4
  calls=$(bash scripts/ci-launch-stack.sh "$@") || status=$?
  if [[ $status != "$expected_status" || $calls != "$expected_calls" ]]; then
    printf 'Unexpected exit %s with calls:\n%s\n' "$status" "$calls" >&2
    exit 1
  fi
}

up='up --pull never -d --wait --wait-timeout 600'
check 0 0 0 "compose pull
compose $up"
check 1 0 0 "compose -f base -f override pull
sleep 5
compose -f base -f override pull
compose -f base -f override $up" -f base -f override
check 3 0 17 "compose pull
sleep 5
compose pull
sleep 10
compose pull"
check 0 23 23 "compose pull
compose $up"
