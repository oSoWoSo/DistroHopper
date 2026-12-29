#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/hamsteros"
}

@test "HamsterOS lists the 77.27 release and its three PC floppy editions" {
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = "77.27" ]

	run editions_
	[ "$status" -eq 0 ]
	[ "$output" = "vga cga-720k cga-360k" ]
}

@test "HamsterOS returns the agreed download URL and no checksum for each edition" {
	local edition image
	for edition in vga cga-720k cga-360k; do
		case "$edition" in
			vga) image="hamster.img" ;;
			cga-720k) image="hamster-cga-720k.img" ;;
			cga-360k) image="hamster-cga-360k.img" ;;
		esac
		RELEASE=77.27
		EDITION="$edition"
		run get_
		[ "$status" -eq 0 ]
		[ "$output" = "https://meanhamster.com/downloads/hamsteros/file/${image}?agree=hamsteros-free-use-v1 " ]
	done
}

@test "HamsterOS rejects unknown releases and editions" {
	RELEASE=0.1
	EDITION=vga
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]

	RELEASE=77.27
	EDITION=arm64
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "HamsterOS config boots the edition image as a legacy floppy under TCG" {
	CONF_FILE="$(mktemp)"
	VM_PATH="/tmp/vm"
	EDITION="cga-720k"
	config_
	run cat "${CONF_FILE}"
	rm -f "${CONF_FILE}"

	[ "$status" -eq 0 ]
	[[ "$output" == *'boot="legacy"'* ]]
	[[ "$output" == *'arch="i386"'* ]]
	[[ "$output" == *'floppy="/tmp/vm/hamster-cga-720k.img"'* ]]
	[[ "$output" == *'img="/tmp/vm/hamster-cga-720k.img"'* ]]
}
