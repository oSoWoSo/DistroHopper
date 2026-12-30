#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/vanillaos"
	BASE='https://github.com/Vanilla-OS/live-iso/releases/download'
	AMD_DIGEST=78e81fc55310edda40c6296b972da1508d76fed8f56ecaf889db311f6f20f70d
	ARM_DIGEST=30fe483b54f1525d7382f414ce6695c5c3537ae55a9516c9154436fcefc9d610
}

vanilla_current_assets() {
	printf '%s\n' "{\"id\":375589859,\"tag_name\":\"3.0\",\"draft\":false,\"assets\":[{\"name\":\"Vanilla-OS-3-stable-arm64.20261106.iso\",\"digest\":\"${ARM_ASSET_DIGEST:-sha256:$ARM_DIGEST}\",\"browser_download_url\":\"$BASE/3.0/Vanilla-OS-3-stable-arm64.20261106.iso\"},{\"name\":\"Vanilla-OS-3-stable-amd64.20261106.sha256.txt\",\"digest\":\"sha256:$ARM_DIGEST\",\"browser_download_url\":\"$BASE/3.0/Vanilla-OS-3-stable-amd64.20261106.sha256.txt\"},{\"name\":\"Vanilla-OS-3-stable-amd64.20261106.iso\",\"digest\":\"sha256:$AMD_DIGEST\",\"browser_download_url\":\"$BASE/3.0/Vanilla-OS-3-stable-amd64.20261106.iso\"}]}"
}

vanilla_legacy_assets() {
	printf '%s\n' "{\"id\":123,\"tag_name\":\"22.10-r8\",\"draft\":false,\"assets\":[{\"name\":\"VanillaOS-22.10-all.20230226.iso\",\"digest\":null,\"browser_download_url\":\"$BASE/22.10-r8/VanillaOS-22.10-all.20230226.iso\"},{\"name\":\"VanillaOS-22.10-all.20230226.sha256.txt\",\"browser_download_url\":\"$BASE/22.10-r8/VanillaOS-22.10-all.20230226.sha256.txt\"}]}"
}

web_pipe() {
	case "$1" in
		'https://api.github.com/repos/Vanilla-OS/live-iso/releases') printf '[%s]\n' "$(vanilla_current_assets)" ;;
		'https://api.github.com/repos/Vanilla-OS/live-iso/releases?per_page=100&page=1')
			vanilla_current_assets | jq -c '[., {tag_name: "2.0", assets: []}, (range(98) | {tag_name: "no-iso", assets: []})]' ;;
		'https://api.github.com/repos/Vanilla-OS/live-iso/releases?per_page=100&page=2') printf '[%s]\n' "$(vanilla_legacy_assets)" ;;
		'https://api.github.com/repos/Vanilla-OS/live-iso/releases/tags/3.0') vanilla_current_assets ;;
		'https://api.github.com/repos/Vanilla-OS/live-iso/releases/tags/22.10-r8') vanilla_legacy_assets ;;
		"$BASE/22.10-r8/VanillaOS-22.10-all.20230226.sha256.txt")
			printf '%s  %s\n' e30d833a78ac2e383270344ba0438665aa37e624d602f17984237029594c87f6 "${MANIFEST_ISO:-VanillaOS-22.10-all.20230226.iso}" ;;
		*) return 1 ;;
	esac
}

@test "Vanilla lists actual tags across pages and excludes tags without ISO assets" {
	ARCH=amd64 run releases_
	[ "$status" -eq 0 ]
	[ "$output" = '3.0 22.10-r8' ]
}

@test "Vanilla selects the amd64 ISO rather than the first asset or a sidecar" {
	ARCH=amd64 RELEASE=3.0 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "$BASE/3.0/Vanilla-OS-3-stable-amd64.20261106.iso $AMD_DIGEST" ]
}

@test "Vanilla returns the ARM image and does not advertise an amd64-only legacy tag on ARM" {
	ARCH=arm64 run releases_
	[ "$status" -eq 0 ]
	[ "$output" = '3.0' ]
	ARCH=arm64 RELEASE=3.0 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "$BASE/3.0/Vanilla-OS-3-stable-arm64.20261106.iso $ARM_DIGEST" ]
	ARCH=arm64 RELEASE=22.10-r8 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Vanilla verifies a legacy all-editions x86 ISO with its listed SHA-256 file" {
	ARCH=amd64 RELEASE=22.10-r8 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "$BASE/22.10-r8/VanillaOS-22.10-all.20230226.iso e30d833a78ac2e383270344ba0438665aa37e624d602f17984237029594c87f6" ]
}

@test "Vanilla rejects malformed digests and sidecars for a different file" {
	ARM_ASSET_DIGEST=sha256:not-a-sha256 ARCH=arm64 RELEASE=3.0 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
	MANIFEST_ISO=other.iso ARCH=amd64 RELEASE=22.10-r8 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Vanilla rejects internal IDs rather than returning GitHub API JSON URLs" {
	ARCH=amd64 RELEASE=375589859 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
