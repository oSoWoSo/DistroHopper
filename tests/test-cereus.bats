#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/cereus"
	RELEASE=latest ARCH=amd64
	fixture_iso=cereus-beta-live-x86_64-base-2023.02.17.iso
}

web_pipe() {
	case "$1" in
		'https://sourceforge.net/projects/cereus-linux/rss?path=/isos/beta')
			printf '%s\n' \
				'<title><![CDATA[/isos/beta/2023.02.19/base/cereus-beta-live-x86_64-musl-base-2023.02.17.iso]]></title>' \
				'<title><![CDATA[/isos/beta/2023.02.19/base/cereus-beta-live-x86_64-base-2023.02.17.iso]]></title>' \
				'<title><![CDATA[/isos/beta/2023.02.19/base/cereus-beta-live-i686-base-2023.02.17.iso]]></title>' \
				'<title><![CDATA[/isos/beta/2023.02.19/xfce/SHA256]]></title>' \
				'<title><![CDATA[/isos/beta/2023.02.19/xfce/cereus-beta-live-x86_64-xfce-2023.02.17.iso]]></title>' \
				'<title><![CDATA[/isos/beta/2023.02.19/lxqt/SHA256]]></title>' \
				'<title><![CDATA[/isos/beta/2022.09.24/lxqt/cereus-live-x86_64-2022.09.24-lxqt.iso]]></title>'
			;;
		'https://downloads.sourceforge.net/project/cereus-linux/isos/beta/2023.02.19/base/SHA256SUM')
			if [ "${bad_hash:-no}" = yes ]; then
				printf 'not-a-digest  %s\n' "$fixture_iso"
			else
				printf 'c77b212a7559d579fd5da538cd719aca77f720bea4d532deee2c13f86a91b495  cereus-beta-live-i686-base-2023.02.17.iso\n630314ebf5640f285f6f7196f51a5f27ace76d2bade5acb82a2d2691eaa3c25a  %s\ndb087deb08dfc5d91a5b17184fa0139a9810e6d70a1550e20ddd5b0eb7d780de  cereus-beta-live-x86_64-musl-base-2023.02.17.iso\n' "$fixture_iso"
			fi
			;;
		'https://downloads.sourceforge.net/project/cereus-linux/isos/beta/2023.02.19/xfce/SHA256')
			printf '3891c0fa1b6fe28fcadbf70d276a7fe4b720f3efce5228ad9ceaa9f0080281d6  cereus-beta-live-i686-xfce-2023.02.17.iso\n860d47776bb655505b7a0722e74e25543697b1efeb3a839ff2ae9142cd508991  cereus-beta-live-x86_64-musl-xfce-2023.02.17.iso\nb1e3e76f69c31ca223857a7a9355b83392662daa906b01245eb3bd02e25060e6  cereus-beta-live-x86_64-xfce-2023.02.17.iso\n'
			;;
		*) return 1 ;;
	esac
}

@test "Cereus base selects the non-musl image instead of matching musl-base as a substring" {
	EDITION=base
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.sourceforge.net/project/cereus-linux/isos/beta/2023.02.19/base/$fixture_iso 630314ebf5640f285f6f7196f51a5f27ace76d2bade5acb82a2d2691eaa3c25a" ]
}

@test "Cereus honors an edition passed positionally by download code" {
	EDITION=base
	run get_ musl-base
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.sourceforge.net/project/cereus-linux/isos/beta/2023.02.19/base/cereus-beta-live-x86_64-musl-base-2023.02.17.iso db087deb08dfc5d91a5b17184fa0139a9810e6d70a1550e20ddd5b0eb7d780de" ]
}

@test "Cereus xfce selects the exact edition from its own folder and SHA256 manifest" {
	EDITION=xfce
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.sourceforge.net/project/cereus-linux/isos/beta/2023.02.19/xfce/cereus-beta-live-x86_64-xfce-2023.02.17.iso b1e3e76f69c31ca223857a7a9355b83392662daa906b01245eb3bd02e25060e6" ]
}

@test "Cereus fails closed for an edition with no matching RSS ISO" {
	EDITION=gnome
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Cereus fails closed when the exact image hash is malformed" {
	bad_hash=yes EDITION=base
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
