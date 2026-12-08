#!/usr/bin/env bash
# Upgradable apt packages from the local cache (no sudo, no network); prints nothing when 0.
# The cache refreshes whenever you run "sudo apt update".
n=$(/usr/bin/apt list --upgradable 2>/dev/null | grep -c '\[upgradable from')
[ "$n" -gt 0 ] && echo "󰚰 $n"
exit 0
