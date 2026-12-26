#!/bin/sh
################################################################################
# git-sum.sh
#
# Generate SHA256 checksums for GitHub release assets.
#
# Copyright (C) 2026 Richard Elwell
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.
#
################################################################################

set -eu

PROGRAM=$(basename "$0")

usage()
{
    echo "Usage: $PROGRAM DIRECTORY REPOSITORY VERSION" >&2
    exit 1
}

error()
{
    echo "$PROGRAM: error: $*" >&2
    exit 1
}

# Validate arguments
[ "$#" -eq 3 ] || usage

DIRECTORY=$1
REPOSITORY=$2
VERSION=$3

[ -d "$DIRECTORY" ] || error "directory does not exist: $DIRECTORY"

command -v sha256sum >/dev/null 2>&1 ||
    error "sha256sum not found"

# Output file
OUTPUT="$DIRECTORY/SHA256SUMS"

# Generate timestamp in UTC
GENERATED=$(date -u '+%Y-%m-%dT%H:%M:%SZ') ||
    error "unable to generate timestamp"

# Create temporary file
TMP="${OUTPUT}.tmp.$$"

trap 'rm -f "$TMP"' EXIT HUP INT TERM

# Generate header
{
    echo "# SHA256 checksums for release assets"
    echo "#"
    printf "# Repository:    %s\n" "$REPOSITORY"
    printf "# Release tag:   %s\n" "$VERSION"
    echo "#"
    echo "# These checksums were generated from the published release assets."
    echo "#"
    printf "# Generated (UTC):   %s\n" "$GENERATED"
    echo "#"

    # Generate checksums for regular files, sorted by filename.
    (
        cd "$DIRECTORY"

        find . -maxdepth 1 -type f \
            ! -name "SHA256SUMS" \
            ! -name "SHA256SUMS.tmp.*" \
            -print |
            LC_ALL=C sort |
            while IFS= read -r FILE
            do
                sha256sum "${FILE#./}"
            done
    )

} > "$TMP" || error "failed to generate checksums"

# Publish output atomically
mv "$TMP" "$OUTPUT" || error "unable to write $OUTPUT"

trap - EXIT HUP INT TERM

echo "Generated: $OUTPUT"

