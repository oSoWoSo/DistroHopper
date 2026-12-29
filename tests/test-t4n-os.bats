#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/t4n-os"
}

t4n_rss() {
	cat <<'RSS'
<link>https://sourceforge.net/projects/t4n-os/files/COSMIC/t4n_os-live-x86_64-20261226-cosmic.iso/download</link>
<link>https://sourceforge.net/projects/t4n-os/files/XFCE/t4n_os-live-x86_64-20261226-xfce.iso/download</link>
<link>https://sourceforge.net/projects/t4n-os/files/BASE/t4n_os-live-x86_64-20261226-base.iso/download</link>
<link>https://sourceforge.net/projects/t4n-os/files/BASE/sha256sum.txt/download</link>
<link>https://sourceforge.net/projects/t4n-os/files/BASE/t4n_os-live-x86_64-20261201-base.iso/download</link>
RSS
}

@test "T4n OS discovers all editions from the folder layout" {
	web_pipe() {
		[[ "$1" == 'https://sourceforge.net/projects/t4n-os/rss?path=/' ]] || return 1
		t4n_rss
	}
	run editions_
	[ "$status" -eq 0 ]
	[ "$output" = $'base\ncosmic\nxfce' ]
}

@test "T4n OS returns the direct ISO URL and its SHA-256 from sha256sum.txt" {
	web_pipe() {
		case "$1" in
			'https://sourceforge.net/projects/t4n-os/rss?path=/')
				t4n_rss ;;
			'https://downloads.sourceforge.net/project/t4n-os/COSMIC/sha256sum.txt')
				printf '%064d  t4n_os-live-x86_64-20261226-cosmic.iso\n' 5 ;;
			*) return 1 ;;
		esac
	}
	EDITION=cosmic run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.sourceforge.net/project/t4n-os/COSMIC/t4n_os-live-x86_64-20261226-cosmic.iso $(printf '%064d' 5)" ]
}

@test "T4n OS rejects unknown editions and missing or malformed checksums" {
	web_pipe() {
		[[ "$1" == 'https://sourceforge.net/projects/t4n-os/rss?path=/' ]] && t4n_rss
	}
	EDITION=gnome run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]

	web_pipe() {
		case "$1" in
			'https://sourceforge.net/projects/t4n-os/rss?path=/')
				t4n_rss ;;
			'https://downloads.sourceforge.net/project/t4n-os/BASE/sha256sum.txt')
				printf '%s\n' 'not-a-hash  t4n_os-live-x86_64-20261226-base.iso' ;;
			*) return 1 ;;
		esac
	}
	EDITION=base run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
