#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=semver_comparator.sh
source "$(dirname "$0")/semver_comparator.sh"

failures=0

assert_eq() {
    local expected="$1"
    local actual="$2"
    local label="$3"
    if [[ "$expected" == "$actual" ]]; then
        printf 'ok - %s\n' "$label"
    else
        printf 'not ok - %s\n' "$label"
        printf '  expected: %s\n' "$expected"
        printf '  actual:   %s\n' "$actual"
        failures=$(( failures + 1 ))
    fi
}

# semver_compare returns -1, 0, or 1
assert_eq "0" "$(semver_compare "1.0.0" "1.0.0")" "equal versions"
assert_eq "-1" "$(semver_compare "1.0.0" "1.0.1")" "patch difference"
assert_eq "1" "$(semver_compare "1.1.0" "1.0.9")" "minor difference"
assert_eq "-1" "$(semver_compare "1.0.0" "2.0.0")" "major difference"
assert_eq "-1" "$(semver_compare "1.0.0-alpha" "1.0.0")" "prerelease lower than normal"
assert_eq "1" "$(semver_compare "1.0.0" "1.0.0-alpha")" "normal higher than prerelease"
assert_eq "-1" "$(semver_compare "1.0.0-alpha" "1.0.0-beta")" "prerelease lexical order"
assert_eq "-1" "$(semver_compare "1.0.0-alpha.1" "1.0.0-alpha.2")" "prerelease numeric order"
assert_eq "-1" "$(semver_compare "1.0.0-alpha.1" "1.0.0-alpha.beta")" "numeric lower than alphanumeric"
assert_eq "1" "$(semver_compare "1.0.0-alpha.beta" "1.0.0-alpha.1")" "alphanumeric higher than numeric"
assert_eq "-1" "$(semver_compare "1.0.0-alpha" "1.0.0-alpha.1")" "more fields higher precedence"
assert_eq "1" "$(semver_compare "1.0.0-alpha.1" "1.0.0-alpha")" "more fields higher precedence reversed"

# build metadata is ignored
assert_eq "0" "$(semver_compare "1.0.0+build.1" "1.0.0+build.2")" "build metadata ignored"
assert_eq "-1" "$(semver_compare "1.0.0-alpha+build" "1.0.0-alpha.1")" "build metadata ignored with prerelease"

# semver_gt / lt / eq exit statuses
if semver_gt "2.0.0" "1.0.0"; then printf 'ok - gt true\n'; else printf 'not ok - gt true\n'; failures=$(( failures + 1 )); fi
if ! semver_gt "1.0.0" "2.0.0"; then printf 'ok - gt false\n'; else printf 'not ok - gt false\n'; failures=$(( failures + 1 )); fi
if semver_lt "1.0.0" "2.0.0"; then printf 'ok - lt true\n'; else printf 'not ok - lt true\n'; failures=$(( failures + 1 )); fi
if ! semver_lt "2.0.0" "1.0.0"; then printf 'ok - lt false\n'; else printf 'not ok - lt false\n'; failures=$(( failures + 1 )); fi
if semver_eq "1.0.0" "1.0.0"; then printf 'ok - eq true\n'; else printf 'not ok - eq true\n'; failures=$(( failures + 1 )); fi
if ! semver_eq "1.0.0" "1.0.1"; then printf 'ok - eq false\n'; else printf 'not ok - eq false\n'; failures=$(( failures + 1 )); fi

if (( failures > 0 )); then
    printf '\n%d test(s) failed\n' "$failures"
    exit 1
fi

printf '\nAll tests passed\n'
