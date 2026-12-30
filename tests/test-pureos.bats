#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/pureos"
	gnome='https://storage.puri.sm/pureos/images/crimson/2026.05/gnome/pureos-11-gnome-live-20260515_amd64.iso'
	plasma='https://storage.puri.sm/pureos/images/crimson/2026.06/plasma/pureos-11-plasma-live-20260601_amd64.iso'
	next='https://storage.puri.sm/pureos/images/next/2027.01/gnome/pureos-12-gnome-live-20270101_amd64.iso'
	expected_hash=$(printf '%064d' 2)
}

web_pipe() {
	case "$1" in
		https://www.pureos.net/download/)
			printf "<a href='%s'>Download</a>\n" "${gnome}.zsync" "$gnome" "$plasma" "$next" ;;
		"${plasma%.iso}.checksums_sha256.txt")
			printf '%064d  ./other-image.iso\n' 1
			printf '%064d  ./%s backup\n' 1 "${plasma##*/}"
			[ "${wrong_hash:-no}" != yes ] || return 0
			printf '%s  ./%s\n' "$expected_hash" "${plasma##*/}" ;;
		*) return 1 ;;
	esac
}

@test "PureOS uses the listed ISO for the selected release and edition" {
	RELEASE=11 EDITION=plasma run get_
	[ "$status" -eq 0 ]
	[ "$output" = "$plasma $expected_hash" ]
}

@test "PureOS lists only editions of the selected release" {
	RELEASE=12 run editions_
	[ "$status" -eq 0 ]
	[ "$output" = 'gnome' ]
}

@test "PureOS does not substitute a different release for an absent edition" {
	RELEASE=12 EDITION=plasma run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "PureOS does not accept a checksum for another ISO" {
	RELEASE=11 EDITION=plasma wrong_hash=yes run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
