#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/biglinux"
}

biglinux_listing() {
	cat <<'HTML'
<a href="https://iso.biglinux.com.br/biglinux_2026-10-03_k612.iso">iso</a>
<a href="https://iso.biglinux.com.br/biglinux_2026-10-03_k618.iso">iso</a>
<a href="https://iso.biglinux.com.br/BigLinux_2026-12-16_k73.iso">iso</a>
<a href="https://iso.biglinux.com.br/BigLinux_2026-12-19_k73.iso">iso</a>
HTML
}

@test "BigLinux lists the newest release and editions across both filename casings" {
	web_pipe() {
		[[ "$1" == 'https://iso.biglinux.com.br' ]] || return 1
		biglinux_listing
	}
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = "2026-12-19" ]

	run editions_
	[ "$status" -eq 0 ]
	[ "$output" = "k73" ]
}

@test "BigLinux preserves the exact upstream filename case in the download URL" {
	web_pipe() {
		case "$1" in
			'https://iso.biglinux.com.br')
				biglinux_listing ;;
			'https://iso.biglinux.com.br/BigLinux_2026-12-19_k73.iso.md5')
				return 1 ;;
			*) return 1 ;;
		esac
	}
	RELEASE=2026-12-19 EDITION=k73 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://iso.biglinux.com.br/BigLinux_2026-12-19_k73.iso " ]
}

@test "BigLinux keeps legacy lowercase ISOs working and extracts their md5" {
	web_pipe() {
		case "$1" in
			'https://iso.biglinux.com.br')
				biglinux_listing ;;
			'https://iso.biglinux.com.br/biglinux_2026-10-03_k612.iso.md5')
				printf '%s\n' '0123456789abcdef0123456789abcdef  biglinux_2026-10-03_k612.iso' ;;
			*) return 1 ;;
		esac
	}
	RELEASE=2026-10-03 EDITION=k612 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://iso.biglinux.com.br/biglinux_2026-10-03_k612.iso 0123456789abcdef0123456789abcdef" ]

	RELEASE=2026-12-19 EDITION=k612 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
