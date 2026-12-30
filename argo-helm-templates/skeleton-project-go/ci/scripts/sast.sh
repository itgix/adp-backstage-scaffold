#!/bin/sh
# Static security analysis. Fails on a finding of high severity.
# Accept a finding in the code: // #nosec G404 -- reason
set -eu

# .cache holds third-party modules in CI.
gosec -severity high -exclude-dir .cache ./...
