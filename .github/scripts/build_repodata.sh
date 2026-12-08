#!/bin/bash
# Build the yum repository metadata for one dist from the RPM list written by
# repodata_rpms.rb, for .github/workflows/repodata.yml.
#
# Usage: build_repodata.sh LIST DIST KEY OUTDIR
#
#   LIST    lines of `<dist> TAB <path>`; https://github.com/<path> is an RPM
#   DIST    the dist to build (el8, el9, ...)
#   KEY     the public key every RPM must be signed with
#   OUTDIR  where to write repodata/ and manifest.txt
#
# Downloads each RPM to <path> under a scratch tree, checks that it is signed
# with KEY, and runs createrepo_c with `--baseurl https://github.com/`, so
# each package's location is its GitHub Release download URL. Only the
# metadata is kept. Runs on EL, where rpm and createrepo_c are native.

set -euo pipefail

list="$1"
dist="$2"
key="$3"
outdir="$4"

baseurl='https://github.com/'
tree="$(mktemp -d)"
rpmdb="$(mktemp -d)"
trap 'rm -rf -- "$tree" "$rpmdb"' EXIT

mapfile -t paths < <(awk -F'\t' -v d="$dist" '$1 == d { print $2 }' "$list")
if [ "${#paths[@]}" -eq 0 ]; then
  echo "::error ::No ${dist} RPMs in ${list}"
  exit 1
fi
echo "${dist}: ${#paths[@]} RPMs"

# The key's ID, as rpm reports it in signatures (lower-case hex)
key_id="$(gpg --show-keys --with-colons "$key" | awk -F: '$1 == "pub" { print tolower($5); exit }')"
rpmkeys --dbpath "$rpmdb" --import "$key"

failed=0
for path in "${paths[@]}"; do
  mkdir -p "${tree}/$(dirname "$path")"
  curl -fsSL --retry 5 --retry-connrefused -o "${tree}/${path}" "${baseurl}${path}"

  # Every RPM must carry a valid signature by this key.
  if ! grep -q 'digests signatures OK$' <<< "$(rpmkeys --dbpath "$rpmdb" --checksig "${tree}/${path}")"; then
    echo "::error ::${path}: signature check failed"
    failed=1
    continue
  fi
  sig="$(rpm --dbpath "$rpmdb" -qp --qf '%{RSAHEADER:pgpsig}' "${tree}/${path}" 2> /dev/null)"
  if [[ "$sig" != *"Key ID ${key_id}" ]]; then
    echo "::error ::${path}: not signed with ${key_id} (${sig})"
    failed=1
  fi
done
[ "$failed" -eq 0 ] || exit 1

createrepo_c --quiet --baseurl "$baseurl" --general-compress-type=gz "$tree"

# Every package's xml:base + href must be the URL it was downloaded from.
mapfile -t locations < <(
  zcat "$tree"/repodata/*-primary.xml.gz |
    grep -o '<location xml:base="[^"]*" href="[^"]*"/>' |
    sed -E 's|<location xml:base="([^"]*)" href="([^"]*)"/>|\1\2|' |
    sort
)
mapfile -t expected < <(printf "${baseurl}%s\n" "${paths[@]}" | sort)
if [ "${locations[*]}" != "${expected[*]}" ]; then
  echo "::error ::The ${dist} metadata's package URLs don't match the RPM list"
  diff <(printf '%s\n' "${expected[@]}") <(printf '%s\n' "${locations[@]}") || true
  exit 1
fi

mkdir -p "$outdir"
rm -rf -- "${outdir}/repodata"
cp -a "${tree}/repodata" "${outdir}/"
printf '%s\n' "${expected[@]}" > "${outdir}/manifest.txt"
echo "${dist}: wrote ${outdir}/repodata for ${#expected[@]} packages"
