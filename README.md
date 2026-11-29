# semver-comparator

Compare two semantic version strings and report which is greater, handling pre-release tags.

```bash
source semver_comparator.sh

semver_compare "1.0.0-alpha" "1.0.0"   # prints -1
semver_gt "2.0.0" "1.9.9"              # exit status 0
semver_lt "1.0.0-alpha.1" "1.0.0-alpha.2"  # exit status 0
semver_eq "1.0.0+build.1" "1.0.0+build.2"  # exit status 0
```

## Why this exists

Shell scripts often need to sort or gate on version strings, but `sort -V` is not portable and
`test` cannot order versions. This library implements SemVer 2.0.0 precedence rules directly in
Bash, using only builtins and coreutils. The trade-off is strictness: it assumes the inputs are
valid semantic versions and does not attempt to repair malformed strings. That keeps the code
small and the comparison fast, at the cost of failing on garbage input.

## API

- `semver_compare <a> <b>` — prints `-1`, `0`, or `1`.
- `semver_gt <a> <b>` — exit status 0 if `a > b`, 1 otherwise.
- `semver_lt <a> <b>` — exit status 0 if `a < b`, 1 otherwise.
- `semver_eq <a> <b>` — exit status 0 if `a == b`, 1 otherwise.

Build metadata (everything after `+`) is ignored, as the specification requires. Pre-release
versions have lower precedence than the associated normal version.

## Edge case

Numeric pre-release identifiers are compared numerically, while alphanumeric identifiers are
compared lexically in ASCII order. A numeric identifier always has lower precedence than an
alphanumeric one, so `1.0.0-alpha.1` is less than `1.0.0-alpha.beta`. This is the rule that
trips up most hand-rolled comparators; the test suite covers it explicitly.
