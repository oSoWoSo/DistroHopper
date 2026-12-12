#!/bin/sh
# Install build/runtime dependencies for the DistroHopper AppImage.
# Runs inside the pkgforge archlinux container (see .github/workflows/AppImage.yml).

set -eu

REPO_DIR="$(pwd)"

echo "Installing package dependencies..."
echo "---------------------------------------------------------------"
pacman -Syu --noconfirm \
	bash coreutils grep sed util-linux procps-ng unzip zsync \
	qemu-full qemu-img fzf jq curl wget socat swtpm spice-gtk virt-viewer samba openbsd-netcat mesa-utils python3 \
	xdg-user-dirs \
	base-devel git autogen autoconf automake libtool pkgconf patchelf \
	gtk3 glib2 intltool gettext

echo "Installing debloated packages..."
echo "---------------------------------------------------------------"
get-debloated-pkgs --add-common --prefer-nano

# Build yad from source without the optional webkit/spell/sourceview
# dependencies (those pull in huge, often unavailable packages).
echo "Building yad..."
cd /tmp
rm -rf yad-src
git clone --depth 1 https://github.com/v1cont/yad.git yad-src
cd yad-src
autoreconf -fi
./configure --prefix=/usr --disable-html --disable-spell --disable-sourceview
make -j"$(nproc)"
make install

# Install DistroHopper itself into a predictable prefix.
cd "$REPO_DIR"
echo "Installing DistroHopper resources..."
echo "---------------------------------------------------------------"
mkdir -p /usr/share/distrohopper
rm -rf /usr/share/distrohopper/public
cp -a dh generate qget q quickemu quickreport chunkcheck lib.sh dh-refresh templates icons \
	/usr/share/distrohopper/
# Provide an application icon from website-source (SVG is not reliably shown).
mkdir -p /usr/share/distrohopper/icons
cp website-source/hop220.png /usr/share/distrohopper/icons/hop.png 2>/dev/null || true
mkdir -p /usr/share/applications
cp dh.desktop /usr/share/applications/dh.desktop
mkdir -p /usr/share/icons/hicolor/256x256/apps
cp /usr/share/distrohopper/icons/hop.png /usr/share/icons/hicolor/256x256/apps/hop.png 2>/dev/null || true
