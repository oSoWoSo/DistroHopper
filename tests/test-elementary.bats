#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/elementary"
	BASE='https://dl.elementaryos.org/MTc5ODYxNjAzNw=='
	AMD_ISO=elementaryos-8.1-stable-amd64.20260219.iso
	ARM_ISO=elementaryos-8.1-stable-arm64.20260219.iso
	AMD_DIGEST=bda93040d08c05911fb159f8150bf8f4ef2db6567ef6e2acd197cb6f395d3446
	ARM_DIGEST=85116d48c406ae7cd60c936050a099d4b8610321273f6f0a694796db4d4e86ba
}

web_pipe() {
	case "$1" in
		'https://api.github.com/repos/elementary/os/releases?per_page=20')
			printf '%s\n' '[{"tag_name":"8.1.1-rc1","prerelease":true,"assets":[]}]' ;;
		'https://elementary.io/')
			printf '%s\n' "<a href=\"magnet:?xt=urn:btih:example&dn=$AMD_ISO\">Magnet</a>" \
				"<a class=\"button download-link http arm\" href=\"$BASE/$ARM_ISO\">Download</a>" \
				"<a class=\"button download-link http x86\" href=\"$BASE/$AMD_ISO\">Download</a>" ;;
		'https://elementary.io/docs/installation')
			printf '%s\n' "<pre><code class=\"language-bash\">SHA256 hash of Downloads\\$AMD_ISO:" \
				"$AMD_DIGEST</code></pre>" \
				"SHA256 hash of Downloads\\${DOCUMENTED_ARM_ISO:-$ARM_ISO}:" \
				"$ARM_DIGEST</code></pre>" ;;
		*) return 1 ;;
	esac
}

@test "elementary advertises the version served by the official download page, not GitHub RCs" {
	ARCH=amd64 run releases_
	[ "$status" -eq 0 ]
	[ "$output" = '8.1' ]
}

@test "elementary resolves the published x86 ISO and its documented SHA-256" {
	ARCH=amd64 RELEASE=8.1 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "$BASE/$AMD_ISO $AMD_DIGEST" ]
}

@test "elementary offers and resolves the official arm64 ISO with its own SHA-256" {
	ARCH=arm64 run releases_
	[ "$status" -eq 0 ]
	[ "$output" = '8.1' ]
	ARCH=arm64 RELEASE=8.1 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "$BASE/$ARM_ISO $ARM_DIGEST" ]
}

@test "elementary refuses versions and ISO filenames without matching official download metadata" {
	ARCH=amd64 RELEASE=8.1.1 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
	DOCUMENTED_ARM_ISO=elementaryos-8.1-stable-arm64.older.iso ARCH=arm64 RELEASE=8.1 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
