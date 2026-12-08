#!/bin/bash
# Check that every package in a SIMP yum repository can be installed: each of
# its dependencies must be met by the repository itself, the OS, EPEL or
# OpenVox 9, the repositories a SIMP system uses.
#
# Usage: repoclosure.sh REPODIR
#
# REPODIR holds repodata/ (from build_repodata.sh). Run as root on the EL
# release the repository is for; this adds the EPEL and OpenVox 9 repos.

set -euo pipefail

repodir="$(realpath "$1")"
major="$(rpm -E '%{rhel}')"

dnf -q -y install dnf-plugins-core epel-release \
  "https://yum.voxpupuli.org/openvox9-release-el-${major}.noarch.rpm"

# EPEL packages may depend on CRB (PowerTools on EL8).
if [ "$major" -eq 8 ]; then
  dnf config-manager --set-enabled powertools
else
  dnf config-manager --set-enabled crb
fi

dnf repoclosure --refresh --repofrompath "simp,file://${repodir}" --check simp
