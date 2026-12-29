#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/lazylinux"
}

@test "LazyLinux discovers editions from the current ISO naming scheme" {
	web_pipe() {
		[[ "$1" == 'https://sourceforge.net/projects/lazylinux/rss?path=/iso' ]] || return 1
		cat <<'RSS'
<link>https://sourceforge.net/projects/lazylinux/files/iso/lazylinux-xlibre-x86_64-20261228.iso/download</link>
<link>https://sourceforge.net/projects/lazylinux/files/iso/lazylinux-oxwm-xlibre-x86_64-20261201.iso/download</link>
<link>https://sourceforge.net/projects/lazylinux/files/iso/lazylinux-live-x86_64-20260403-xfce.iso/download</link>
<link>https://sourceforge.net/projects/lazylinux/files/iso/sha256sum.txt/download</link>
RSS
	}
	run editions_
	[ "$status" -eq 0 ]
	[ "$output" = $'oxwm-xlibre\nxlibre' ]
}

@test "LazyLinux returns the newest ISO for the edition with its published SHA-256" {
	web_pipe() {
		case "$1" in
			'https://sourceforge.net/projects/lazylinux/rss?path=/iso')
				cat <<'RSS'
<link>https://sourceforge.net/projects/lazylinux/files/iso/lazylinux-xlibre-x86_64-20261201.iso/download</link>
<link>https://sourceforge.net/projects/lazylinux/files/iso/lazylinux-xlibre-x86_64-20261228.iso/download</link>
RSS
				;;
			'https://downloads.sourceforge.net/project/lazylinux/iso/sha256sum.txt')
				printf '%064d  lazylinux-xlibre-x86_64-20261201.iso\n' 1
				printf '%064d  lazylinux-xlibre-x86_64-20261228.iso\n' 2
				;;
			*) return 1 ;;
		esac
	}
	EDITION=xlibre run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.sourceforge.net/project/lazylinux/iso/lazylinux-xlibre-x86_64-20261228.iso $(printf '%064d' 2)" ]
}

@test "LazyLinux rejects a missing edition and a missing or malformed checksum" {
	web_pipe() { return 1; }
	EDITION=xfce run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]

	web_pipe() {
		case "$1" in
			'https://sourceforge.net/projects/lazylinux/rss?path=/iso')
				printf '%s\n' '<link>https://sourceforge.net/projects/lazylinux/files/iso/lazylinux-xlibre-x86_64-20261228.iso/download</link>' ;;
			'https://downloads.sourceforge.net/project/lazylinux/iso/sha256sum.txt')
				printf '%s\n' "not-a-hash  lazylinux-xlibre-x86_64-20261228.iso" ;;
			*) return 1 ;;
		esac
	}
	EDITION=xlibre run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
