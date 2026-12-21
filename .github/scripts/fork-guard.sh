#!/usr/bin/env bash
# fails when licence gating or calls to openpanel.com come back, run it after every upstream merge
set -u
cd "${1:-.}" || exit 2
fail=0
bad() { echo "::error::$1"; echo "$2"; fail=1; }

src=(--include=*.go --include=*.html --include=*.js --include=*.sh --exclude=*_test.go --exclude-dir=vendor --exclude-dir=node_modules)
hosts='(api|ip|preview|license|licensing|update|updates|dl|get|stats|telemetry|cdn)\.openpanel\.(com|org)|openpanel\.com/(llms|api/|enterprise/index)'

out=$(grep -rnE "$hosts" "${src[@]}" openpanel PODMAN_INSTALL.sh 2>/dev/null)
[ -n "$out" ] && bad "calls to openpanel.com hosts (the fork must not phone home)" "$out"

out=$(grep -rnE 'HasPrefix\([^)]*"(enterprise|noc|lifetime)"' "${src[@]}" openpanel 2>/dev/null)
[ -n "$out" ] && bad "licence key prefix checks are back" "$out"

out=$(grep -rn 'LicenseKey' --include=*.go --exclude=*_test.go openpanel 2>/dev/null | grep -v 'internal/app/app.go')
[ -n "$out" ] && bad "LicenseKey is used outside app.go, gating may be back" "$out"

out=$(grep -rnE 'checkLicenseStartup|LicenseValid' --include=*.go --exclude=*_test.go openpanel 2>/dev/null)
[ -n "$out" ] && bad "the licence server check is back" "$out"

if ! grep -A3 'func (a \*App) IsEnterprise() bool' openpanel/internal/app/license.go 2>/dev/null | grep -q 'return true'; then
  bad "IsEnterprise() must return true" "see openpanel/internal/app/license.go"
fi

[ "$fail" -eq 0 ] && echo "fork guard: ok"
exit "$fail"
