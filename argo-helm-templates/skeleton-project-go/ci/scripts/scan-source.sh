#!/bin/sh
# Scans the Go dependencies and the Dockerfile. Fails on HIGH or CRITICAL findings;
# vulnerabilities count only when a fix exists. Accepted findings go in .trivyignore.
set -eu

report=reports/trivy-source.json
mkdir -p reports

trivy fs --quiet --scanners vuln,misconfig --severity HIGH,CRITICAL --ignore-unfixed \
  --format json --output "$report" .
trivy convert --quiet --format table --exit-code 1 "$report"
echo "scan-source: no findings"
