# SIMP packages

Source for <https://packages.simp-project.com>, the yum/dnf repositories for
SIMP 7 on EL8, EL9 and EL10.

The site holds only repository metadata. Every RPM stays attached to the
GitHub Release of the SIMP repository that built it, and the metadata points
dnf straight at those release downloads. All packages and `repomd.xml` are
signed with the SIMP 7 release key, `RPM-GPG-KEY-SIMP-7`.

The site is deployed by the `Deploy GitHub Pages` workflow
(`.github/workflows/pages.yml`) from the contents of `site/`.

## Third-party module RPMs

The third-party Puppet modules that SIMP ships are mirrored at
`https://github.com/simp/<repo>` and pinned in simp-core's
`Puppetfile.pinned`. The `RELENG: Build + release third-party module RPMs`
workflow (`.github/workflows/release_third_party_rpms.yml`) builds them from
those pins and attaches the signed RPMs to releases in this repository, one
per package, named `<rpm name>-<version>-<release>` (for example
`pupmod-puppetlabs-stdlib-10.2.0-1`). Each release's notes record the mirror,
pin and commit it was built from.

The workflow runs as a dry run by default. Published files are never
replaced: to publish a new build of the same version, raise its `:release:`
in simp-core's `build/rpm/dependencies.yaml`.

See simp/simp-core#957 for the design.
