#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/mxlinux"
	RELEASE=25.4 ARCH=amd64
}

web_pipe() {
	case "$1" in
		'https://downloads.sourceforge.net/project/mx-linux/Final/Xfce/MX-25.4_Xfce_x64.iso.sha256')
			if [ "${bad_hash:-no}" = yes ]; then
				printf 'earlier-other-file  MX-25.4_Xfce_x64.iso\n'
			else
				printf '578e63acfdc1a4bea1499bdc5188039a8fd7c9fc088c28cad72f26a9b142561f  MX-25.4_Xfce_x64.iso\n'
			fi
			;;
		'https://downloads.sourceforge.net/project/mx-linux/Final/KDE/MX-25.4_KDE_x64.iso.sha256')
			printf 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa  MX-25.4_KDE_x64.iso\n'
			;;
		'https://downloads.sourceforge.net/project/mx-linux/Final/Fluxbox/MX-25.4_fluxbox_x64.iso.sha256')
			printf 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb  MX-25.4_fluxbox_x64.iso\n'
			;;
		*) return 1 ;;
	esac
}

@test "MX Xfce uses the published capitalization and direct file URL" {
	EDITION=Xfce
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.sourceforge.net/project/mx-linux/Final/Xfce/MX-25.4_Xfce_x64.iso 578e63acfdc1a4bea1499bdc5188039a8fd7c9fc088c28cad72f26a9b142561f" ]
}

@test "MX KDE and Fluxbox retain their exact published filenames" {
	EDITION=KDE
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.sourceforge.net/project/mx-linux/Final/KDE/MX-25.4_KDE_x64.iso aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" ]
	EDITION=Fluxbox
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.sourceforge.net/project/mx-linux/Final/Fluxbox/MX-25.4_fluxbox_x64.iso bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb" ]
}

@test "MX fails closed when the checksum manifest does not contain a valid hash" {
	bad_hash=yes EDITION=Xfce
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
