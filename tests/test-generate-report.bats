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
			https://example.test/transient-one.iso|https://example.test/transient-one-new.iso|https://example.test/transient-two.iso) return 0 ;;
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

@test "parallel progress keeps the example columns across counter digit boundaries" {
	for i in {001..106}; do
		cp templates/no-releases "templates/fixture-$i"
	done
	run "$REPO_ROOT/generate" -t -p
	[ "$status" -eq 0 ]
	printf '%s\n' "$output" | awk '
		/^\[/ {
			if (substr($0, 1, 10) != sprintf("[%3d/110] ", ++count) ||
			    substr($0, 37) !~ /^done [0-9]+s$/) {
				print "Misaligned progress: " $0
				exit 1
			}
		}
		END { if (count != 110) exit 1 }
	'
}

@test "parallel progress aligns statuses after the longest template name" {
	cp templates/no-releases templates/an-extra-long-template-name
	run "$REPO_ROOT/generate" -t -p
	[ "$status" -eq 0 ]
	printf '%s\n' "$output" | awk '
		/^\[/ {
			count++
			if (substr($0, 35) !~ /^done [0-9]+s$/) {
				print "Misaligned progress: " $0
				exit 1
			}
		}
		END { if (count != 5) exit 1 }
	'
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

concurrent_checks() {
	cat >templates/windows-fixture <<'EOF'
releases_() {
	echo "$FIXTURE_RELEASE"
}
languages_() {
	I18NS=(English)
}
EOF
	cp templates/windows-fixture templates/windows-other
	# Pause only the first writer, immediately before its real atomic rename.
	mv() {
		if [[ "${@: -1}" == "$PAUSE_MOVE_TO" ]]; then
			touch first-ready
			IFS= read -r -t 10 || return 1
		fi
		command mv "$@"
	}
	export -f mv
	python3 - "$REPO_ROOT/generate" "$1" <<'PY'
import os
import subprocess
import sys
import time
from pathlib import Path

generate, scope = sys.argv[1:]
public = Path(os.environ['PUBLIC_DIR'])
first_os = 'windows-fixture'
second_os = 'windows-other' if scope == 'report' else first_os
pause_at = 'TODO/all' if scope == 'report' else str(public / f'tmp_{first_os}.check')

def start(os_name, release, pause=''):
    return subprocess.Popen([generate, '-t', os_name], stdin=subprocess.PIPE, text=True,
                            env=dict(os.environ, FIXTURE_RELEASE=release, PAUSE_MOVE_TO=pause))

def wait_for(path):
    end = time.monotonic() + 5
    while not path.exists():
        assert time.monotonic() < end, f'timed out waiting for {path}'
        time.sleep(0.02)

first = start(first_os, 'first-release', pause_at)
second = None
try:
    wait_for(Path('first-ready'))
    second = start(second_os, 'second-release')
    if scope == 'report':
        # Different OSes may finish checking while report publication is locked.
        wait_for(public / f'tmp_{second_os}.check')
    try:
        second.wait(timeout=1)
    except subprocess.TimeoutExpired:
        pass
    else:
        raise AssertionError(f'overlapping {scope} writer exited before the first unlocked')
finally:
    first.communicate('\n', timeout=10)
    if second is not None:
        second.communicate(timeout=10)

assert first.returncode == second.returncode == 0
report = Path('TODO/all').read_text()
assert 'second-release' in report
if scope == 'report':
    assert 'first-release' in report
else:
    assert 'first-release' not in report
    assert 'second-release' in (public / f'tmp_{first_os}.check').read_text()
PY
}

@test "overlapping checks for different OSes serialize report publication" {
	concurrent_checks report
}

@test "overlapping checks for the same OS serialize cache and metadata writes" {
	concurrent_checks cache
}

@test "a discovery outage keeps the last successful results and report" {
	cat >templates/transient <<EOF
releases_() {
	[[ -f "${PWD}/available" ]] && echo 1.0
}
get_() {
	echo https://example.test/transient-one.iso
}
EOF
	touch available
	run "$REPO_ROOT/generate" -t transient
	[ "$status" -eq 0 ]
	cp public/tmp_transient.check previous-check
	cp TODO/all previous-report
	[ -s previous-check ]

	rm available
	run "$REPO_ROOT/generate" -t transient
	[ "$status" -ne 0 ]
	cmp previous-check public/tmp_transient.check
	cmp previous-report TODO/all
}

@test "a failed URL lookup preserves that row while refreshing other rows" {
	cat >templates/transient <<EOF
releases_() {
	echo one two
}
get_() {
	case "\${RELEASE}" in
		one)
			if [ -f "${PWD}/new-one" ]; then
				echo https://example.test/transient-one-new.iso
			else
				echo https://example.test/transient-one.iso
			fi
			;;
		two)
			[[ -f "${PWD}/available-two" ]] && echo https://example.test/transient-two.iso
			;;
	esac
}
EOF
	touch available-two
	run "$REPO_ROOT/generate" -t transient
	[ "$status" -eq 0 ]
	grep -F $'https://example.test/transient-one.iso	PASS' public/tmp_transient.check
	grep -F $'https://example.test/transient-two.iso	PASS' public/tmp_transient.check

	touch new-one
	rm available-two
	run "$REPO_ROOT/generate" -t transient
	[ "$status" -eq 0 ]
	grep -F $'https://example.test/transient-one-new.iso	PASS' public/tmp_transient.check
	grep -F $'https://example.test/transient-two.iso	PASS' public/tmp_transient.check
	! grep -F $'transient-one.iso	PASS' public/tmp_transient.check
	grep -F 'https://example.test/transient-one-new.iso' TODO/all
	grep -F 'https://example.test/transient-two.iso' TODO/all
}
