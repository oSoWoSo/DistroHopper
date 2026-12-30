#!/usr/bin/env bats

setup() {
	unset OSNAME
	. "${BATS_TEST_DIRNAME}/../templates/gabeeos"
}

web_pipe() {
	[ "${feed_failure:-no}" != yes ] || return 1
	[ "${empty_feed:-no}" != yes ] || return 0
	printf '%s\n' \
		'<link>https://sourceforge.net/projects/gabeeoslinux/files/Distro/i3-gaps/README.md/download</link>' \
		'<link>https://sourceforge.net/projects/gabeeoslinux/files/Distro/i3-gaps/gabeeOSLinux-i3-void-live-20260821.iso.sha256/download</link>' \
		'<link>https://sourceforge.net/projects/gabeeoslinux/files/Distro/i3-gaps/gabeeOSLinux-i3-void-live-20260821.iso/download</link>' \
		'<link>https://sourceforge.net/projects/gabeeoslinux/files/Distro/i3-gaps-older/gabeeOSLinux-i3-older.iso/download</link>'
}

@test "GabeeOS retains the catalog ID matching its template filename" {
	[ "$OSNAME" = gabeeos ]
}

@test "GabeeOS selects the requested edition's exact ISO, not a sidecar" {
	EDITION=i3-gaps run get_
	[ "$status" -eq 0 ]
	[ "$output" = 'https://downloads.sourceforge.net/project/gabeeoslinux/Distro/i3-gaps/gabeeOSLinux-i3-void-live-20260821.iso' ]
}

@test "GabeeOS lists only edition directories containing IDs" {
	run editions_
	[ "$status" -eq 0 ]
	[ "$output" = 'i3-gaps i3-gaps-older' ]
}

@test "GabeeOS does not invent a download from empty or unavailable feeds" {
	feed_failure=yes EDITION=i3-gaps run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
	empty_feed=yes EDITION=i3-gaps run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
	EDITION=absent run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
