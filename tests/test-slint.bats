#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/slint"
}

@test "Slint discovers the newest build in the newest major version tree" {
	web_pipe() {
		case "$1" in
			'https://slackware.uk/slint/x86_64/')
				printf '%s\n' \
					'<a href="slint-14.2.1/">slint-14.2.1/</a>' \
					'<a href="slint-15.0/">slint-15.0/</a>' ;;
			'https://slackware.uk/slint/x86_64/slint-15.0/iso/')
				printf '%s\n' \
					'<a href="slint64-15.0-9.iso">slint64-15.0-9.iso</a>' \
					'<a href="slint64-15.0-12.iso">slint64-15.0-12.iso</a>' \
					'<a href="slint64-15.0-12.iso.sha256">slint64-15.0-12.iso.sha256</a>' ;;
			*) return 1 ;;
		esac
	}
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = "15.0-12 15.0-9" ]
}

@test "Slint returns the selected ISO with the hash from its .sha256 sidecar" {
	checksum() {
		[[ "$1" == 'https://slackware.uk/slint/x86_64/slint-15.0/iso/slint64-15.0-12.iso.sha256' ]] || return 1
		[[ "$fixture_checksum" == ok ]] && printf '%064d  slint64-15.0-12.iso\n' 3 || printf '%s\n' "$fixture_checksum"
	}

	web_pipe() { checksum "$@"; }
	fixture_checksum=ok
	RELEASE=15.0-12 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://slackware.uk/slint/x86_64/slint-15.0/iso/slint64-15.0-12.iso $(printf '%064d' 3)" ]

	for bad in 'not-a-checksum  slint64-15.0-12.iso' "$(printf '%064d' 4)  slint64-15.0-9.iso"; do
		fixture_checksum="$bad"
		RELEASE=15.0-12 run get_
		[ "$status" -ne 0 ]
		[ -z "$output" ]
	done

	web_pipe() { return 1; }
	RELEASE=15.0-12 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
