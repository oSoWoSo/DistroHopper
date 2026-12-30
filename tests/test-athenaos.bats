#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/athenaos"
	BASE='https://github.com/Athena-OS/athena/releases/download'
	LIVE_DIGEST=11b2af268c3476f7e923b8b96dfca25f02baf6485f4a6a87a3bdb0bfb2cc9dca
	ARM_DIGEST=9b29ce2f9200606720f569d7aca0ab8428f887d4419d675c97a2c8c58e53a77d
}

athena_live_assets() {
	printf '%s\n' "{\"id\":303333472,\"tag_name\":\"v23.11\",\"draft\":false,\"assets\":[{\"name\":\"athenaos-rolling-x86_64.iso\",\"digest\":\"sha256:0f95245c11eed7d72003966aa9f6fa94d90cbcf5e37e36e61eef7d2cfa033851\",\"browser_download_url\":\"$BASE/v23.11/athenaos-rolling-x86_64.iso\"},{\"name\":\"athenaos-live-aarch64.iso\",\"digest\":\"sha256:$ARM_DIGEST\",\"browser_download_url\":\"$BASE/v23.11/athenaos-live-aarch64.iso\"},{\"name\":\"athenaos-live-x86_64.iso\",\"digest\":\"sha256:$LIVE_DIGEST\",\"browser_download_url\":\"$BASE/v23.11/athenaos-live-x86_64.iso\"}]}"
}

athena_legacy_assets() {
	printf '%s\n' "{\"id\":123,\"tag_name\":\"v23.06.23\",\"draft\":false,\"assets\":[{\"name\":\"athena-rolling-x86_64.iso\",\"digest\":null,\"browser_download_url\":\"$BASE/v23.06.23/athena-rolling-x86_64.iso\"},{\"name\":\"athena-rolling-x86_64.iso.sha256\",\"browser_download_url\":\"$BASE/v23.06.23/athena-rolling-x86_64.iso.sha256\"}]}"
}

athena_unverified_assets() {
	printf '%s\n' "{\"id\":124,\"tag_name\":\"v22.07.14\",\"draft\":false,\"assets\":[{\"name\":\"athena-2022.07.14-x86_64.iso\",\"digest\":null,\"browser_download_url\":\"$BASE/v22.07.14/athena-2022.07.14-x86_64.iso\"}]}"
}

web_pipe() {
	case "$1" in
		'https://api.github.com/repos/Athena-OS/athena/releases') printf '[%s]\n' "$(athena_live_assets)" ;;
		'https://api.github.com/repos/Athena-OS/athena/releases?per_page=100&page=1')
			athena_live_assets | jq -c '[., (. | .draft = true | .tag_name = "draft"), (range(98) | {tag_name: "no-iso", assets: []})]' ;;
		'https://api.github.com/repos/Athena-OS/athena/releases?per_page=100&page=2') printf '[%s,%s]\n' "$(athena_legacy_assets)" "$(athena_unverified_assets)" ;;
		'https://api.github.com/repos/Athena-OS/athena/releases/tags/v23.11') athena_live_assets ;;
		'https://api.github.com/repos/Athena-OS/athena/releases/tags/v23.06.23') athena_legacy_assets ;;
		"$BASE/v23.06.23/athena-rolling-x86_64.iso.sha256")
			printf '%s  %s\n' bf7b76a2a164fed27d82ed9dfe5d145a20e562daaf1ae75bfdc28ac4b4141fc9 "/github/home/Athena-Out/${MANIFEST_ISO:-athena-rolling-x86_64.iso}" ;;
		*) return 1 ;;
	esac
}

@test "Athena enumerates public ISO tags across pages, not internal IDs" {
	ARCH=amd64 run releases_
	[ "$status" -eq 0 ]
	[ "$output" = 'v23.11 v23.06.23' ]
}

@test "Athena offers ARM only for releases with an ARM ISO" {
	ARCH=arm64 run releases_
	[ "$status" -eq 0 ]
	[ "$output" = 'v23.11' ]
	ARCH=arm64 RELEASE=v23.06.23 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Athena selects the live x86 ISO when the same tag also publishes rolling and ARM" {
	ARCH=amd64 RELEASE=v23.11 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "$BASE/v23.11/athenaos-live-x86_64.iso $LIVE_DIGEST" ]
}

@test "Athena uses the ARM ISO's own asset digest" {
	ARCH=arm64 RELEASE=v23.11 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "$BASE/v23.11/athenaos-live-aarch64.iso $ARM_DIGEST" ]
}

@test "Athena verifies a historical ISO against its published SHA-256 sidecar" {
	ARCH=amd64 RELEASE=v23.06.23 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "$BASE/v23.06.23/athena-rolling-x86_64.iso bf7b76a2a164fed27d82ed9dfe5d145a20e562daaf1ae75bfdc28ac4b4141fc9" ]
}

@test "Athena rejects a legacy sidecar that names another ISO" {
	MANIFEST_ISO=other.iso ARCH=amd64 RELEASE=v23.06.23 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Athena rejects internal IDs and tags without usable metadata" {
	ARCH=amd64 RELEASE=303333472 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
