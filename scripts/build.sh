#!/bin/sh
# Build the static Chameleon Sileo/Zebra repository.
#
#   sh site/scripts/build.sh [path/to/Chameleon-<ver>-public.deb]
#   cd site && bash scripts/build.sh [path/to/deb]
#
# What it does
#   1. reads the package version from ios/control (relative to the repo root);
#   2. copies the current .deb to
#        site/repo/debs/com.flipanybag7.chameleon_<ver>_iphoneos-arm64.deb
#      and makes the stable link copy
#        site/repo/debs/com.flipanybag7.chameleon_latest_iphoneos-arm64.deb;
#   3. computes Size/MD5/SHA1/SHA256 and writes site/repo/Packages;
#   4. writes site/repo/Release.
#
# If no package is found it still writes the package stanza, with zero hashes
# and the expected filename, so the repository is syntactically present while
# the real package is built.  It never fabricates a package file.
#
# POSIX sh on purpose: it is run by Vercel's build image, a macOS shell and the
# developer's Linux box.  All paths are resolved from this script, so the
# working directory does not matter.

set -eu

SCRIPT_DIR=$(CDPATH= cd "$(dirname "$0")" && pwd)
SITE_DIR=$(CDPATH= cd "$SCRIPT_DIR/.." && pwd)
REPO_DIR="$SITE_DIR/repo"
DEBS_DIR="$REPO_DIR/debs"
PACKAGE_ID="com.flipanybag7.chameleon"
ARCH="iphoneos-arm64"
# Replace this (or export CHAMELEON_SITE_URL) with the deployed origin.
SITE_URL=${CHAMELEON_SITE_URL:-https://chameleon-tweak.vercel.app}
SITE_URL=${SITE_URL%/}

mkdir -p "$DEBS_DIR"

# ---------------------------------------------------------------------------
# Locate the repository root.  site/ can be the Vercel root directory, so the
# ios/control file is usually one level up; a deployment that contains only the
# site/ directory falls back to the version in the existing Release below.
# ---------------------------------------------------------------------------
ROOT=""
for candidate in "$SITE_DIR/.." "$PWD" "$SITE_DIR"; do
  [ -f "$candidate/ios/control" ] || continue
  ROOT=$(CDPATH= cd "$candidate" && pwd)
  break
done

# ---------------------------------------------------------------------------
# Version.  ios/control is authoritative; if this checkout does not include it,
# keep the last published version instead of inventing one.
# ---------------------------------------------------------------------------
VERSION=${CHAMELEON_VERSION:-}
if [ -z "$VERSION" ] && [ -n "$ROOT" ]; then
  VERSION=$(sed -n 's/^Version:[[:space:]]*//p' "$ROOT/ios/control" | head -n 1 | tr -d '\r' | sed 's/[[:space:]]*$//')
fi
if [ -z "$VERSION" ] && [ -f "$REPO_DIR/Release" ]; then
  VERSION=$(sed -n 's/^Version:[[:space:]]*//p' "$REPO_DIR/Release" | head -n 1 | tr -d '\r' | sed 's/[[:space:]]*$//')
fi
if [ -z "$VERSION" ] && [ -f "$REPO_DIR/Packages" ]; then
  VERSION=$(sed -n 's/^Version:[[:space:]]*//p' "$REPO_DIR/Packages" | head -n 1 | tr -d '\r' | sed 's/[[:space:]]*$//')
fi
if [ -z "$VERSION" ]; then
  echo "error: cannot determine a version (ios/control not found, and no Release/Packages)" >&2
  exit 1
fi

TARGET="$DEBS_DIR/${PACKAGE_ID}_${VERSION}_${ARCH}.deb"
LATEST="$DEBS_DIR/${PACKAGE_ID}_latest_${ARCH}.deb"

# Read the Version field out of a package when dpkg-deb is available.  This is
# what stops a 1.9.x package from being published under the 1.9.x+1 label just
# because its file name says so.
deb_version_of() {
  if command -v dpkg-deb >/dev/null 2>&1; then
    dpkg-deb -f "$1" Version 2>/dev/null | tr -d '\r' || true
  fi
}

# If a previous run left a current-version target whose control file disagrees,
# it is not this version's package.  Remove it rather than serve it.
if [ -f "$TARGET" ]; then
  TARGET_VERSION=$(deb_version_of "$TARGET")
  if [ -n "$TARGET_VERSION" ] && [ "$TARGET_VERSION" != "$VERSION" ]; then
    echo "removing mislabelled $TARGET (Version $TARGET_VERSION != $VERSION)" >&2
    rm -f "$TARGET" "$LATEST"
  fi
fi

# ---------------------------------------------------------------------------
# Pick the package.
#   1. an explicit argument wins;
#   2. otherwise prefer a file whose name carries the current ios/control
#      version (the CI artifact is usually Chameleon-<ver>-public.deb);
#   3. otherwise take the newest package-looking .deb in the known build
#      output directories, and warn if its name does not carry this version;
#   4. otherwise reuse the already staged current-version file, if there is
#      one.  An older staged version is not silently relabelled.
# ---------------------------------------------------------------------------
SRC=""
consider() {
  [ -f "$1" ] || return 0
  candidate_version=$(deb_version_of "$1")
  if [ -n "$candidate_version" ] && [ "$candidate_version" != "$VERSION" ]; then
    echo "skipping $1 (Version $candidate_version != $VERSION)" >&2
    return 0
  fi
  if [ -z "$SRC" ] || [ "$1" -nt "$SRC" ]; then
    SRC="$1"
  fi
}

DEB_ARG=${1:-}
if [ -n "$DEB_ARG" ]; then
  if [ ! -f "$DEB_ARG" ] && [ -n "$ROOT" ] && [ -f "$ROOT/$DEB_ARG" ]; then
    DEB_ARG="$ROOT/$DEB_ARG"
  fi
  if [ ! -f "$DEB_ARG" ]; then
    echo "error: package not found: $DEB_ARG" >&2
    exit 1
  fi
  DEB_VERSION=$(deb_version_of "$DEB_ARG")
  if [ -n "$DEB_VERSION" ] && [ "$DEB_VERSION" != "$VERSION" ]; then
    echo "error: $DEB_ARG reports Version $DEB_VERSION, but ios/control says $VERSION" >&2
    echo "       build the $VERSION package, or pass CHAMELEON_VERSION to override the version." >&2
    exit 1
  fi
  if [ -z "$DEB_VERSION" ]; then
    case "$(basename "$DEB_ARG")" in
      *"$VERSION"*) ;;
      *) echo "warning: cannot read the package version; $DEB_ARG does not name $VERSION" >&2 ;;
    esac
  fi
  SRC="$DEB_ARG"
fi

if [ -z "$SRC" ] && [ -n "$ROOT" ]; then
  for dir in "$ROOT" "$ROOT/ios/packages" "$ROOT/packages" "$ROOT/dist" "$ROOT/build" "$ROOT/artifacts"; do
    consider "$dir/Chameleon-${VERSION}-public.deb"
    consider "$dir/${PACKAGE_ID}_${VERSION}_${ARCH}.deb"
  done
fi

if [ -z "$SRC" ] && [ -n "$ROOT" ]; then
  for dir in "$ROOT" "$ROOT/ios/packages" "$ROOT/packages" "$ROOT/dist" "$ROOT/build" "$ROOT/artifacts"; do
    for candidate in \
      "$dir"/Chameleon-*-public.deb \
      "$dir"/Chameleon-*.deb \
      "$dir"/"${PACKAGE_ID}"_*_"${ARCH}".deb
    do
      [ -f "$candidate" ] || continue
      # Without dpkg-deb the file name is the only version evidence we have;
      # never relabel a package that does not name the current version.
      case "$(basename "$candidate")" in
        *"$VERSION"*) consider "$candidate" ;;
        *)
          if command -v dpkg-deb >/dev/null 2>&1; then
            consider "$candidate"
          fi
          ;;
      esac
    done
  done
  if [ -n "$SRC" ]; then
    case "$(basename "$SRC")" in
      *"$VERSION"*) ;;
      *) echo "warning: using $(basename "$SRC") although it does not name version $VERSION" >&2 ;;
    esac
  fi
fi

if [ -z "$SRC" ] && [ -f "$TARGET" ]; then
  consider "$TARGET"
fi

# ---------------------------------------------------------------------------
# Stage it.  Compare first so repeated runs leave an identical file alone.
# ---------------------------------------------------------------------------
if [ -n "$SRC" ]; then
  if [ ! -f "$TARGET" ] || ! cmp -s "$SRC" "$TARGET"; then
    tmp="$TARGET.tmp.$$"
    cp "$SRC" "$tmp"
    mv -f "$tmp" "$TARGET"
    echo "staged $TARGET"
  else
    echo "already staged $TARGET"
  fi
  if [ ! -f "$LATEST" ] || ! cmp -s "$TARGET" "$LATEST"; then
    tmp="$LATEST.tmp.$$"
    cp "$TARGET" "$tmp"
    mv -f "$tmp" "$LATEST"
  fi
else
  # No package at all for this version.  The stable link must not keep serving
  # an older build under the current version's name.
  rm -f "$LATEST"
  echo "warning: no package found for $VERSION; writing placeholder hashes" >&2
fi

# ---------------------------------------------------------------------------
# Hashes.  coreutils is what the Vercel build image has; the shasum/md5 branches
# keep the script working on a stock macOS.
# ---------------------------------------------------------------------------
hash_md5() {
  if command -v md5sum >/dev/null 2>&1; then
    md5sum "$1" | awk '{print $1}'
  elif command -v md5 >/dev/null 2>&1; then
    md5 -q "$1"
  elif command -v openssl >/dev/null 2>&1; then
    openssl dgst -md5 "$1" | awk '{print $NF}'
  else
    echo "error: no MD5 tool (md5sum, md5 or openssl)" >&2
    exit 1
  fi
}

hash_sha1() {
  if command -v sha1sum >/dev/null 2>&1; then
    sha1sum "$1" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 1 "$1" | awk '{print $1}'
  elif command -v openssl >/dev/null 2>&1; then
    openssl dgst -sha1 "$1" | awk '{print $NF}'
  else
    echo "error: no SHA1 tool (sha1sum, shasum or openssl)" >&2
    exit 1
  fi
}

hash_sha256() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print $1}'
  elif command -v openssl >/dev/null 2>&1; then
    openssl dgst -sha256 "$1" | awk '{print $NF}'
  else
    echo "error: no SHA256 tool (sha256sum, shasum or openssl)" >&2
    exit 1
  fi
}

if [ -f "$TARGET" ]; then
  SIZE=$(wc -c < "$TARGET" | tr -d '[:space:]')
  MD5=$(hash_md5 "$TARGET")
  SHA1=$(hash_sha1 "$TARGET")
  SHA256=$(hash_sha256 "$TARGET")
else
  SIZE=0
  MD5=00000000000000000000000000000000
  SHA1=0000000000000000000000000000000000000000
  SHA256=0000000000000000000000000000000000000000000000000000000000000000
fi

# ---------------------------------------------------------------------------
# Write Packages and Release atomically.  Keep these field values in sync with
# ios/control; only Version is read from that file automatically.
# ---------------------------------------------------------------------------
TMP_PACKAGES="$REPO_DIR/.Packages.tmp.$$"
TMP_RELEASE="$REPO_DIR/.Release.tmp.$$"
cleanup() {
  rm -f "$TMP_PACKAGES" "$TMP_RELEASE"
}
trap cleanup 0
trap 'cleanup; exit 1' HUP INT TERM

cat > "$TMP_PACKAGES" <<EOF
Package: $PACKAGE_ID
Name: Chameleon
Version: $VERSION
Architecture: $ARCH
Filename: debs/${PACKAGE_ID}_${VERSION}_${ARCH}.deb
Size: $SIZE
MD5sum: $MD5
SHA256: $SHA256
SHA1: $SHA1
Section: Tweaks
Priority: optional
Maintainer: flipanybag7
Author: flipanybag7
Depends: firmware (>= 15.0), ellekit | mobilesubstrate, preferenceloader
Description: Per-app containers for rootless iOS, switched by a root daemon
 Separate logins, caches, keychain namespaces, per-container device identity,
 proxy and location, iCloud/DeviceCheck/push isolation, a launch chooser and
 linked Google/Meta family containers. Rootless iOS 15.0-17.3.1, 18.7.1,
 26.0-26.0.1, arm64. Device evidence covers iOS 15.8 / iPhone9,3 / Dopamine
 for one app. Switching and container management are free; a per-device licence
 unlocks the identity, fingerprint, proxy and location features.
Depiction: $SITE_URL/repo/
Homepage: $SITE_URL/

EOF

cat > "$TMP_RELEASE" <<EOF
Origin: Chameleon
Label: Chameleon
Suite: stable
Version: $VERSION
Codename: ios
Architectures: $ARCH
Components: main
Description: Chameleon - per-app containers for rootless iOS

EOF

mv -f "$TMP_PACKAGES" "$REPO_DIR/Packages"
mv -f "$TMP_RELEASE" "$REPO_DIR/Release"

echo "wrote $REPO_DIR/Packages and $REPO_DIR/Release (version $VERSION)"
