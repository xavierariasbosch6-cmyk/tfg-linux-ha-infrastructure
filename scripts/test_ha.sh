#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")/.." && pwd)
compose=(docker compose -f "$root/deploy/ha/compose.yaml")
vip='10.201.47.20'
url="http://$vip:8080/"
restore_needed=0
restore_backend=0

restore() {
  if (( restore_backend )); then
    "${compose[@]}" start node1 >/dev/null || true
  fi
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

fetch_http() {
  "${compose[@]}" exec -T client wget -q -T 3 -O - "$url"
}

check_http() {
  local output
  output=$(fetch_http)
  if ! grep -Eq 'Infrastructure.*Node[12]' <<< "$output"; then
    printf 'Unexpected response from %s\n' "$url" >&2
    return 1
  fi
  printf 'Expected Nginx page at %s\n' "$url"
}

check_two_backends() {
  local output i seen1=0 seen2=0
  for ((i=0; i<15; i++)); do
    if output=$(fetch_http); then
      if grep -Eq 'Infrastructure.*Node1' <<< "$output"; then seen1=1; fi
      if grep -Eq 'Infrastructure.*Node2' <<< "$output"; then seen2=1; fi
      if (( seen1 && seen2 )); then
        printf 'Both Nginx backends responded at the VIP\n'
        return 0
      fi
    fi
    sleep 1
  done
  printf 'Did not see both backend responses\n' >&2
  return 1
}

wait_for_node2_only() {
  local output i consecutive=0
  for ((i=0; i<20; i++)); do
    if output=$(fetch_http) && grep -Eq 'Infrastructure.*Node2' <<< "$output"; then
      consecutive=$((consecutive + 1))
      if (( consecutive == 3 )); then
        printf 'Node2 served three consecutive successful requests with node1 stopped\n'
        return 0
      fi
    else
      consecutive=0
    fi
    sleep 1
  done
  printf 'The surviving backend did not serve three consecutive requests\n' >&2
  return 1
}

wait_for_owner lb1 lb2
check_two_backends
restore_backend=1
"${compose[@]}" stop node1
wait_for_node2_only
wait_for_owner lb1 lb2
"${compose[@]}" start node1
check_two_backends
restore_backend=0

restore_needed=1
"${compose[@]}" stop haproxy1
wait_for_owner lb2 lb1
check_http
"${compose[@]}" start haproxy1
wait_for_owner lb1 lb2
check_http
restore_needed=0
printf 'PASS: backend loss/recovery, exclusive VIP ownership, load-balancer failover and failback.\n'
