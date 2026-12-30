#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/antix"
	ARCH=amd64
}

web_pipe() {
	case "$1" in
		'https://sourceforge.net/projects/antix-linux/files/Final/')
			cat <<'HTML'
<a href="/projects/antix-linux/files/Final/antiX-26.1/">antiX-26.1</a>
<a href="/projects/antix-linux/files/Final/antiX-26/">antiX-26</a>
<a href="/projects/antix-linux/files/Final/antiX-23.2/">antiX-23.2</a>
<a href="/projects/antix-linux/files/Final/antiX-23.1/">antiX-23.1</a>
<a href="/projects/antix-linux/files/Final/antiX-23/">antiX-23</a>
<a href="/projects/antix-linux/files/Final/antiX-22/">antiX-22</a>
<a href="/projects/antix-linux/files/Final/antiX-21/">antiX-21</a>
<a href="/projects/antix-linux/files/Final/antiX-19/">antiX-19</a>
<a href="/projects/antix-linux/files/Final/antiX-17.5/">antiX-17.5</a>
HTML
			;;
		'https://sourceforge.net/projects/antix-linux/rss?path=/Final/antiX-26.1')
			cat <<'XML'
<title><![CDATA[/Final/antiX-26.1/antiX-26.1_386-core.iso]]></title>
<title><![CDATA[/Final/antiX-26.1/antiX-26.1_x64-full.iso]]></title>
<title><![CDATA[/Final/antiX-26.1/antiX-26.1_x64-core.iso]]></title>
<title><![CDATA[/Final/antiX-26.1/README.txt]]></title>
XML
			;;
		'https://sourceforge.net/projects/antix-linux/rss?path=/Final/antiX-26')
			cat <<'XML'
<title><![CDATA[/Final/antiX-26/antiX-26_x64-full.iso]]></title>
<title><![CDATA[/Final/antiX-26/antiX-26_x64-core.iso]]></title>
<title><![CDATA[/Final/antiX-26/README.txt]]></title>
XML
			;;
		'https://sourceforge.net/projects/antix-linux/rss?path=/Final/antiX-23.2')
			cat <<'XML'
<title><![CDATA[/Final/antiX-23.2/runit-antiX-23.2/antiX-23.2-runit_x64-base.iso]]></title>
<title><![CDATA[/Final/antiX-23.2/antiX-23.2_x64-base.iso]]></title>
<title><![CDATA[/Final/antiX-23.2/runit-antiX-23.2/README2.txt]]></title>
<title><![CDATA[/Final/antiX-23.2/README.txt]]></title>
XML
			;;
		'https://downloads.sourceforge.net/project/antix-linux/Final/antiX-26.1/README.txt')
			if [ "${bad_hash:-no}" = yes ]; then
				printf 'md5sums:\n\n0d769a1b19f8290b46e189683b0578f6  antiX-26.1_x64-full.iso\n\nsha256:\n\nshort-not-a-sha256  antiX-26.1_x64-full.iso\n'
			else
				printf 'md5sums:\n\n0d769a1b19f8290b46e189683b0578f6  antiX-26.1_x64-full.iso\n\nsha256:\n\n293381af0b7c48399abe015da8f67d41fd34372b73c4aafcf53747fbaed22371  antiX-26.1_x64-full.iso\n4f17a36c506a6771460545e18de6f5ea08f5664bca0e0bc285be52b41f5be762  antiX-26.1_x64-core.iso\n'
			fi
			;;
		'https://downloads.sourceforge.net/project/antix-linux/Final/antiX-23.2/runit-antiX-23.2/README2.txt')
			printf 'md5sums:\n\nb3fa37dd5eab88649873a83755a24b2c  antiX-23.2-runit_x64-base.iso\n\nsha256:\n\n720dd239066766d2fb14e2e694fe235d94c40d6a3a9863141fd2a64053f6f8cb  antiX-23.2-runit_x64-base.iso\n'
			;;
		*) return 1 ;;
	esac
}

@test "antiX releases come from the published Final listing, without nonexistent or legacy folders" {
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = "26.1 26 23.2 23.1 23 22 21" ]
}

@test "antiX 26 advertises only the multi-init full and core editions" {
	RELEASE=26
	run editions_
	[ "$status" -eq 0 ]
	[ "$output" = "full core" ]
}

@test "antiX 26.1 resolves the exact RSS image to a direct download and its SHA-256" {
	RELEASE=26.1 ARCH=amd64 EDITION=full
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.sourceforge.net/project/antix-linux/Final/antiX-26.1/antiX-26.1_x64-full.iso 293381af0b7c48399abe015da8f67d41fd34372b73c4aafcf53747fbaed22371" ]
}

@test "antiX 26 rejects the retired base-runit edition instead of inventing an image path" {
	RELEASE=26 ARCH=amd64 EDITION=base-runit
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "antiX 23.2 runit resolves its own directory and published README2 manifest" {
	RELEASE=23.2 ARCH=amd64 EDITION=base-runit
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.sourceforge.net/project/antix-linux/Final/antiX-23.2/runit-antiX-23.2/antiX-23.2-runit_x64-base.iso 720dd239066766d2fb14e2e694fe235d94c40d6a3a9863141fd2a64053f6f8cb" ]
}

@test "antiX fails closed when no valid SHA-256 matches the selected image" {
	bad_hash=yes RELEASE=26.1 ARCH=amd64 EDITION=full
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
