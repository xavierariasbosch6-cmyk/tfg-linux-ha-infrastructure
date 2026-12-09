#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")/.." && pwd)
compose=(docker compose -f "$root/deploy/ha/compose.yaml")
vip='10.201.47.20'
url="http://$vip:8080/"
restore_needed=0

restore() {
  if (( restore_needed )); then
    "${compose[@]}" start haproxy1 >/dev/null || true
  fi
}
trap restore EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

addresses() {
  "${compose[@]}" exec -T "$1" ip -o -4 addr show dev eth0
}

has_vip() {
  awk -v vip="$vip/24" '$4 == vip {found=1} END {exit !found}'
}

wait_for_owner() {
  local winner=$1 other=$2 i winner_addresses other_addresses
  for ((i=0; i<30; i++)); do
    if winner_addresses=$(addresses "$winner") && other_addresses=$(addresses "$other") &&
       has_vip <<< "$winner_addresses" && ! has_vip <<< "$other_addresses"; then
      printf '%s owns %s; %s does not\n' "$winner" "$vip" "$other"
      return 0
    fi
    sleep 1
  done
  printf 'VIP did not move to %s exclusively\n' "$winner" >&2
  return 1
}

check_http() {
  local output
  output=$("${compose[@]}" exec -T client wget -q -T 3 -O - "$url")
  if ! grep -Eq 'Infrastructure.*Node[12]' <<< "$output"; then
    printf 'Unexpected response from %s\n' "$url" >&2
    return 1
  fi
  printf 'Expected Nginx page at %s\n' "$url"
}

wait_for_owner lb1 lb2
check_http
restore_needed=1
"${compose[@]}" stop haproxy1
wait_for_owner lb2 lb1
check_http
"${compose[@]}" start haproxy1
wait_for_owner lb1 lb2
check_http
restore_needed=0
printf 'PASS: exclusive VIP ownership, failover, HTTP recovery, and failback.\n'
