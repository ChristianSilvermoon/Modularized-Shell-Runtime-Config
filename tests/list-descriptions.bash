#!/usr/bin/env bash
# Run with: bash tests/list-descriptions.bash
set -eo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp" BASH_MSRC_DIR="$tmp/modules"
source "${BASH_SOURCE[0]%/*}/../msrc.bashrc"
COLUMNS=100

printf '%s\n' '# Description: First' '# Description: Second' > "$BASH_MSRC_DIR/01-title.bashrc"
: > "$BASH_MSRC_DIR/02-empty.bashrc"
printf '%s\n' '# Ordinary comment' 'alias example=true' > "$BASH_MSRC_DIR/03-code.bashrc"
printf '%s' 'echo last-line' > "$BASH_MSRC_DIR/04-no-eol.bashrc"
printf '%s' $'#description:\tLiteral \\path *' > "$BASH_MSRC_DIR/05-lower.bashrc"
printf '%s\n' '# Description: ' 'echo not-a-description' > "$BASH_MSRC_DIR/06-blank.bashrc"

# Compare just the rows, ignoring colour, borders and padding.
check_list() {
	local rows
	rows=$(msrc "$@" 2>&1 | sed -E '
		s/\x1b\[[0-9;]*m//g
		s/^║ //; s/ ║/ /g; s/ +$//; s/ +/ /g
		/^[0-9]/!d
	')
	if [[ $rows != "$expected" ]]; then
		printf 'Unexpected rows for msrc %s\n%s\n' "$*" "$rows" >&2
		return 1
	fi
}

expected='01-title First
02-empty
03-code
04-no-eol
05-lower Literal \path *
06-blank'
check_list -l

expected='01-title First
02-empty No Description
03-code No Description
04-no-eol No Description
05-lower Literal \path *
06-blank No Description'
check_list -L
unset COLUMNS
check_list list --fancy

# A long filename must not cause a negative substring length.
printf '%s\n' 'echo hidden' > "$BASH_MSRC_DIR/07-long-file-name.bashrc"
COLUMNS=20
[[ $(msrc -L) == *'07-long-file-name'*'No Description'* ]]
