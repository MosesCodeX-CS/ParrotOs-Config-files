#!/usr/bin/env bash
# Number of running containers; prints nothing if the daemon is down or none are running.
command -v docker >/dev/null || exit 0
n=$(timeout 3 docker ps -q 2>/dev/null | wc -l) || exit 0
[ "$n" -gt 0 ] && echo "󰡨 $n"
exit 0
