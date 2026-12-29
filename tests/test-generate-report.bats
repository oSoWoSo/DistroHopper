#!/usr/bin/env bats

# Exercise the real generator in an isolated checkout layout.
setup() {
	REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
	cd "$BATS_TEST_TMPDIR"
	mkdir templates public TODO
	export PUBLIC_DIR="$PWD/public" TEMPLATES_DIR="$PWD/templates"

	cat >templates/example-long-os-name <<'EOF'
arch_() {
	echo 'amd64 arm64 i686'
}
releases_() {
	[[ "$ARCH" != i686 ]] && echo 12345.67890-RC99
}
get_() {
	echo 'https://example.test/a-really-long-download-url/image.iso?mirror=one|two'
}
EOF
	cat >templates/no-releases <<'EOF'
releases_() {
	return 1
}
EOF
	cat >templates/windows-fixture <<'EOF'
releases_() {
	echo 11
}
languages_() {
	I18NS=('English (United States)' 'Brazilian Portuguese')
}
EOF
	cat >templates/failed <<'EOF'
releases_() {
	echo latest
}
get_() {
	echo https://example.test/failure.iso
}
EOF
	# Only the network probe is stubbed. Fail on any unrecognized request.
	curl() {
		[[ " $* " == *' --head '* ]] || return 2
		case "${@: -1}" in
			'https://example.test/a-really-long-download-url/image.iso?mirror=one|two') return 0 ;;
			https://example.test/failure.iso) return 22 ;;
			*) return 2 ;;
		esac
	}
	export -f curl
}

report_cells() {
	# Compare values, ignoring padding but not empty fields or escaped pipes.
	python3 - TODO/all <<'PY'
import re
import sys
from pathlib import Path

for row in Path(sys.argv[1]).read_text().splitlines():
    if row.startswith('|') and not re.fullmatch(r'[| -]+', row):
        print('\t'.join(cell.strip() for cell in re.split(r'(?<!\\)\|', row)[1:-1]))
PY
}

@test "serial report preserves OS, architecture, blank cells, and exact statuses" {
	run "$REPO_ROOT/generate" -t -a
	[ "$status" -eq 0 ]
	run report_cells
	[ "$status" -eq 0 ]
	[ "$output" = "$(printf '%s\t%s\t%s\t%s\t%s\t%s\n' \
		OS Arch Release Edition URL Status \
		example-long-os-name amd64 12345.67890-RC99 '' 'https://example.test/a-really-long-download-url/image.iso?mirror=one\|two' PASS \
		example-long-os-name arm64 12345.67890-RC99 '' 'https://example.test/a-really-long-download-url/image.iso?mirror=one\|two' PASS \
		example-long-os-name i686 '' '' '' SKIP \
		failed amd64 latest '' https://example.test/failure.iso FAIL \
		no-releases amd64 '' '' '' SKIP \
		windows-fixture amd64 11 'Brazilian Portuguese' '' SKIP \
		windows-fixture amd64 11 'English (United States)' '' SKIP)" ]
}

@test "parallel report and serial report have identical globally aligned columns" {
	run "$REPO_ROOT/generate" -t -a
	[ "$status" -eq 0 ]
	cp TODO/all serial-report
	run "$REPO_ROOT/generate" -t -p
	[ "$status" -eq 0 ]
	diff <(grep '^|' serial-report) <(grep '^|' TODO/all)
	python3 - TODO/all <<'PY'
import re
import sys
from pathlib import Path

rows = [line for line in Path(sys.argv[1]).read_text().splitlines() if line.startswith('|')]
boundaries = [m.start() for m in re.finditer(r'(?<!\\)\|', rows[0])]
assert len(boundaries) == 7
assert len(rows) == 9, rows
for row in rows:
    assert [m.start() for m in re.finditer(r'(?<!\\)\|', row)] == boundaries, row
PY
}

@test "report sorts alphabetically by OS regardless of case, hyphens, or check order" {
	for os in Zorin-test alpine-tools alpinecraft Alpha alpine; do
		cp templates/no-releases "templates/$os"
	done
	run "$REPO_ROOT/generate" -t Zorin-test
	[ "$status" -eq 0 ]
	run "$REPO_ROOT/generate" -t -p
	[ "$status" -eq 0 ]
	run awk -F '|' '/^\| / {gsub(/^ +| +$/, "", $2); if (!seen[$2]++) print $2}' TODO/all
	[ "$status" -eq 0 ]
	[ "$output" = $'OS\nAlpha\nalpine\nalpinecraft\nalpine-tools\nexample-long-os-name\nfailed\nno-releases\nwindows-fixture\nZorin-test' ]
}

@test "a single test refreshes only its results and metadata-only generation leaves the report alone" {
	run "$REPO_ROOT/generate" -t -p
	[ "$status" -eq 0 ]
	cp TODO/all previous-report
	run "$REPO_ROOT/generate" -p
	[ "$status" -eq 0 ]
	cmp previous-report TODO/all
	run "$REPO_ROOT/generate" -a
	[ "$status" -eq 0 ]
	cmp previous-report TODO/all

	# Change one OS's result without disturbing other distros' cached results.
	cat >templates/failed <<'EOF'
releases_() {
	echo new-release
}
get_() {
	echo https://example.test/failure.iso
}
EOF
	run "$REPO_ROOT/generate" -t failed
	[ "$status" -eq 0 ]
	run report_cells
	[[ "$output" == *$'failed\tamd64\tnew-release\t\thttps://example.test/failure.iso\tFAIL'* ]]
	[[ "$output" != *$'failed\tamd64\tlatest'* ]]
	[[ "$output" == *$'example-long-os-name\tarm64\t12345.67890-RC99'* ]]
	[ "$(grep -c '^### ' TODO/all)" -eq 1 ]
}

@test "a failed parallel worker does not overwrite the report or its last results" {
	run "$REPO_ROOT/generate" -t -p
	[ "$status" -eq 0 ]
	cp TODO/all previous-report
	cp public/tmp_failed.check previous-check
	# A directory at the temporary cache path prevents this worker from saving.
	mkdir public/tmp_failed.check.new

	run "$REPO_ROOT/generate" -t -p
	[ "$status" -ne 0 ]
	cmp previous-report TODO/all
	cmp previous-check public/tmp_failed.check
}
