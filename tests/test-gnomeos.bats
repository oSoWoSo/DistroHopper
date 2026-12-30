#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/gnomeos"
	CDN='https://1270333429.rsc.cdn77.org'
}

web_pipe() {
	case "$1" in
		'https://download.gnome.org/gnomeos/') printf '%s\n' '<html>Old directory index</html>' ;;
		'https://os.gnome.org/') printf '%s\n' \
			'<a href="https://os.gnome.org/download/stable/51/gnome_os_x86_64.iso">Download</a>' \
			'<a href="https://os.gnome.org/download/stable/51/gnome_os_x86_64.iso">Download</a>' \
			'<a href="https://os.gnome.org/download/stable/51/gnome_os_aarch64.iso">Download (ARM)</a>' \
			'<a href="https://os.gnome.org/download/latest/gnome_os_nightly_x86_64.iso">Nightly</a>' ;;
		*) return 1 ;;
	esac
}

web_redirect() {
	case "$1" in
		'https://os.gnome.org/download/stable/51/gnome_os_x86_64.iso') printf '%s\n' "$CDN/tag/51.2/gnome_os_51.2-x86_64.iso" ;;
		'https://os.gnome.org/download/latest/gnome_os_nightly_x86_64.iso') printf '%s\n' "$CDN/iso/nightly.20261230.0/gnome_os_nightly.20261230.0-x86_64.iso" ;;
		*) return 1 ;;
	esac
}

@test "GNOME OS offers the stable release alongside nightly from the official site" {
	ARCH=amd64 run releases_
	[ "$status" -eq 0 ]
	[ "$output" = 'nightly 51' ]
}

@test "GNOME OS follows the current official stable and nightly x86 links" {
	ARCH=amd64 RELEASE=51 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "$CDN/tag/51.2/gnome_os_51.2-x86_64.iso" ]
	ARCH=amd64 RELEASE=nightly run get_
	[ "$status" -eq 0 ]
	[ "$output" = "$CDN/iso/nightly.20261230.0/gnome_os_nightly.20261230.0-x86_64.iso" ]
}
