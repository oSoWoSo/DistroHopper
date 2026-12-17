#!/usr/bin/env bats

@test "SystemRescue finds the newest amd64 ISO on the official CDN and checks its hash" {
	web_pipe() {
		case "$1" in
			https://www.system-rescue.org/Download/)
				printf '%s\n' \
					'<a href="https://fastly-cdn.system-rescue.org/releases/13.03/systemrescue-13.03-amd64.iso">ISO</a>' \
					'<a href="https://fastly-cdn.system-rescue.org/releases/13.12/systemrescue-13.12-amd64.iso">ISO</a>' \
					'<a href="https://fastly-cdn.system-rescue.org/releases/99.0/systemrescue-99.0-arm64.iso">ISO</a>' ;;
			https://fastly-cdn.system-rescue.org/releases/13.12/systemrescue-13.12-amd64.iso.sha256)
				printf '%064d *systemrescue-13.12-amd64.iso\n' 2 ;;
			*) return 1 ;;
		esac
	}
	. "${BATS_TEST_DIRNAME}/../templates/systemrescue"
	[ "$(releases_)" = 13.12 ]
	RELEASE=13.12 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://fastly-cdn.system-rescue.org/releases/13.12/systemrescue-13.12-amd64.iso $(printf '%064d' 2)" ]
}
