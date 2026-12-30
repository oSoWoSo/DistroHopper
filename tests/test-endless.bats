#!/usr/bin/env bats

setup() {
	source "${BATS_TEST_DIRNAME}/../templates/endless"
	web_pipe() {
		case "$1" in
			https://images-dl.endlessm.com/releases-eos-3.json)
				cat <<'JSON'
{"images": {
  "eos6.0 6.0.8 eos-amd64-amd64": {
    "arch": "amd64", "platform": "amd64", "version": "6.0.8", "personality_images": {
      "base": {"iso": {"file": "release/6.0.8/eos-amd64-amd64/base/eos-eos6.0-amd64-amd64.251107-052648.base.iso", "checksum": "release/6.0.8/eos-amd64-amd64/base/eos-eos6.0-amd64-amd64.251107-052648.base.iso.sha256"}},
      "en": {"full": {"file": "release/6.0.8/eos-amd64-amd64/en/example.img.xz"}}
    }
  },
  "eos6.0 6.0.13 eos-amd64-amd64": {
    "arch": "amd64", "platform": "amd64", "version": "6.0.13", "personality_images": {
      "base": {"iso": {"file": "release/6.0.13/eos-amd64-amd64/base/eos-eos6.0-amd64-amd64.261116-131459.base.iso", "checksum": "release/6.0.13/eos-amd64-amd64/base/eos-eos6.0-amd64-amd64.261116-131459.base.iso.sha256"}}
    }
  },
  "eos6.0 6.0.14 eos-arm64-rpi4": {
    "arch": "arm64", "platform": "rpi4", "version": "6.0.14", "personality_images": {"base": {"full": {"file": "example.img.xz"}}}
  }
}}
JSON
				;;
			https://images-dl.endlessm.com/release/6.0.8/eos-amd64-amd64/base/eos-eos6.0-amd64-amd64.251107-052648.base.iso.sha256)
				printf '%064d  eos-eos6.0-amd64-amd64.251107-052648.base.iso\n' 1;;
			https://images-dl.endlessm.com/release/6.0.13/eos-amd64-amd64/base/eos-eos6.0-amd64-amd64.261116-131459.base.iso.sha256)
				printf '%064d  wrong.iso\n' 2;;
			*) return 22;;
		esac
	}
}

@test "Endless discovers PC ISO versions in semver order" {
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = '6.0.13 6.0.8' ]
}

@test "Endless does not offer a raw-only personality as an ISO edition" {
	RELEASE=6.0.8
	run editions_
	[ "$status" -eq 0 ]
	[ "$output" = base ]
}

@test "Endless resolves the exact release-specific ISO and checksum from the manifest" {
	RELEASE=6.0.8 EDITION=base
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://images-dl.endlessm.com/release/6.0.8/eos-amd64-amd64/base/eos-eos6.0-amd64-amd64.251107-052648.base.iso $(printf '%064d' 1)" ]
}

@test "Endless rejects a sidecar that does not name its ISO" {
	RELEASE=6.0.13 EDITION=base
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
