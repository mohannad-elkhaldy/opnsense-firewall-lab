#!/usr/bin/env bash
# Checks what the attacker can see through the firewall, and saves the result.
# Run on Kali once per experiment:  ./scan-from-kali.sh 10.0.50.4 1-default
set -euo pipefail

target=${1:-} label=${2:-}
if [[ -z $target || ! $label =~ ^[A-Za-z0-9_-]+$ ]]; then
    echo "Usage: $0 <firewall WAN address> <short name for this run>" >&2
    exit 2
fi
if [[ ! $target =~ ^10\.0\.50\.[0-9]{1,3}$ ]]; then
    echo "This script only scans the lab network 10.0.50.x. Scanning other people's systems is illegal." >&2
    exit 2
fi

mkdir -p results
out="results/$label.txt"
{
    echo "Run: $label   $(date -Is)"
    nmap -Pn --reason -p 22,23,80,443,3389,8080 "$target"
    echo
    echo "Web page on port 8080:"
    curl --silent --show-error --max-time 5 --output /dev/null --write-out 'HTTP %{http_code}\n' \
        "http://$target:8080/" 2>&1 || true
} | tee "$out"
echo "Saved to $out"
