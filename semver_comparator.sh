#!/usr/bin/env bash
# semver_comparator.sh -- compare semantic version strings
#
# Implements SemVer 2.0.0 precedence rules, including pre-release tags.
# Build metadata is ignored for comparison, as the specification requires.
#
# Exports:
#   semver_compare <a> <b>  -> prints -1, 0, or 1
#   semver_gt <a> <b>       -> exit status 0 if a > b, 1 otherwise
#   semver_lt <a> <b>       -> exit status 0 if a < b, 1 otherwise
#   semver_eq <a> <b>       -> exit status 0 if a == b, 1 otherwise

set -euo pipefail

# Strip build metadata: everything from the first '+' onward.
_semver_strip_build() {
    local v="$1"
    printf '%s' "${v%%+*}"
}

# Compare two numeric identifiers. Both must be non-negative integers.
# Prints -1, 0, or 1.
_semver_compare_numeric() {
    local a="$1" b="$2"
    if (( a < b )); then
        printf '%s' -1
    elif (( a > b )); then
        printf '%s' 1
    else
        printf '%s' 0
    fi
}

# Compare two dot-separated pre-release identifier lists per SemVer 2.0.0:
# numeric identifiers always have lower precedence than alphanumeric ones;
# numeric identifiers are compared numerically; alphanumeric identifiers are
# compared lexically in ASCII sort order; a larger set of fields has higher
# precedence when all preceding identifiers are equal.
# Prints -1, 0, or 1.
_semver_compare_prerelease() {
    local a="$1" b="$2"
    local -a a_parts b_parts
    local IFS='.'
    read -r -a a_parts <<< "$a"
    read -r -a b_parts <<< "$b"

    local i=0
    local len_a=${#a_parts[@]}
    local len_b=${#b_parts[@]}
    local min_len=$(( len_a < len_b ? len_a : len_b ))

    while (( i < min_len )); do
        local x="${a_parts[i]}"
        local y="${b_parts[i]}"
        local x_is_num=0 y_is_num=0
        [[ "$x" =~ ^[0-9]+$ ]] && x_is_num=1
        [[ "$y" =~ ^[0-9]+$ ]] && y_is_num=1

        if (( x_is_num && y_is_num )); then
            local cmp
            cmp=$(_semver_compare_numeric "$x" "$y")
            if (( cmp != 0 )); then
                printf '%s' "$cmp"
                return 0
            fi
        elif (( x_is_num )); then
            # numeric < alphanumeric
            printf '%s' -1
            return 0
        elif (( y_is_num )); then
            printf '%s' 1
            return 0
        else
            # both alphanumeric: ASCII lexical order
            if [[ "$x" < "$y" ]]; then
                printf '%s' -1
                return 0
            elif [[ "$x" > "$y" ]]; then
                printf '%s' 1
                return 0
            fi
        fi
        (( i++ ))
    done

    if (( len_a < len_b )); then
        printf '%s' -1
    elif (( len_a > len_b )); then
        printf '%s' 1
    else
        printf '%s' 0
    fi
}

# Compare two semantic version strings.
# Prints -1 if a < b, 0 if a == b, 1 if a > b.
# Build metadata is ignored. Pre-release versions have lower precedence than
# the associated normal version.
semver_compare() {
    local a b
    a=$(_semver_strip_build "$1")
    b=$(_semver_strip_build "$2")

    local a_core a_pre b_core b_pre
    if [[ "$a" == *-* ]]; then
        a_core="${a%%-*}"
        a_pre="${a#*-}"
    else
        a_core="$a"
        a_pre=""
    fi
    if [[ "$b" == *-* ]]; then
        b_core="${b%%-*}"
        b_pre="${b#*-}"
    else
        b_core="$b"
        b_pre=""
    fi

    local -a a_nums b_nums
    local IFS='.'
    read -r -a a_nums <<< "$a_core"
    read -r -a b_nums <<< "$b_core"

    local i
    for i in 0 1 2; do
        local av="${a_nums[i]:-0}"
        local bv="${b_nums[i]:-0}"
        local cmp
        cmp=$(_semver_compare_numeric "$av" "$bv")
        if (( cmp != 0 )); then
            printf '%s' "$cmp"
            return 0
        fi
    done

    if [[ -z "$a_pre" && -z "$b_pre" ]]; then
        printf '%s' 0
    elif [[ -z "$a_pre" ]]; then
        # a is a normal version, b has a pre-release -> a > b
        printf '%s' 1
    elif [[ -z "$b_pre" ]]; then
        printf '%s' -1
    else
        _semver_compare_prerelease "$a_pre" "$b_pre"
    fi
}

# Exit 0 if a > b, 1 otherwise.
semver_gt() {
    local cmp
    cmp=$(semver_compare "$1" "$2")
    [[ "$cmp" == 1 ]]
}

# Exit 0 if a < b, 1 otherwise.
semver_lt() {
    local cmp
    cmp=$(semver_compare "$1" "$2")
    [[ "$cmp" == -1 ]]
}

# Exit 0 if a == b, 1 otherwise.
semver_eq() {
    local cmp
    cmp=$(semver_compare "$1" "$2")
    [[ "$cmp" == 0 ]]
}
