#!/usr/bin/env bats

@test "Kan-Linux only lists releases with the matching ISO and uses its checksum" {
	web_pipe() {
		case "$1" in
			https://api.github.com/repos/kantv-linux/kan/releases\?*)
				printf '%s\n' '[{"tag_name":"v0.4.0","assets":[]},{"tag_name":"v0.3.6","assets":[{"name":"kan-linux-0.3.6-x86_64.iso"}]}]' ;;
			https://github.com/kantv-linux/kan/releases/download/v0.3.6/kan-linux-0.3.6-x86_64.iso.sha256)
				printf '%064d  kan-linux-0.3.6-x86_64.iso\n' 1 ;;
			*) return 1 ;;
		esac
	}
	. "${BATS_TEST_DIRNAME}/../templates/kanlinux"
	[ "$(releases_)" = 0.3.6 ]
	RELEASE=0.3.6 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://github.com/kantv-linux/kan/releases/download/v0.3.6/kan-linux-0.3.6-x86_64.iso $(printf '%064d' 1)" ]
}
