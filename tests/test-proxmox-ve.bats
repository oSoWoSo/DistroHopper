#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/proxmox-ve"
	hash=$(printf '%064d' 7)
}

web_pipe() {
	case "$1" in
		https://enterprise.proxmox.com/iso/)
			printf '%s\n' 'proxmox-ve_9.3-1.iso' 'proxmox-ve_9.2-1.iso' ;;
		https://enterprise.proxmox.com/iso/SHA256SUMS)
			printf '%s  proxmox-ve_9.3-1.iso\n' "$hash" ;;
		*) return 1 ;;
	esac
}

@test "Proxmox VE preserves version suffix and returns one-line release list" {
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = '9.3-1 9.2-1' ]
	RELEASE=9.3-1 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://enterprise.proxmox.com/iso/proxmox-ve_9.3-1.iso $hash" ]
}
