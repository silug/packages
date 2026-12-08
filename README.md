# SIMP packages

Source for <https://packages.simp-project.com>, the yum/dnf repositories for
SIMP 7 on EL8, EL9 and EL10.

The site holds only repository metadata. Every RPM stays attached to the
GitHub Release of the SIMP repository that built it, and the metadata points
dnf straight at those release downloads. All packages and `repomd.xml` are
signed with the SIMP 7 release key, `RPM-GPG-KEY-SIMP-7`.

The site is deployed by the `Deploy GitHub Pages` workflow
(`.github/workflows/pages.yml`) from the contents of `site/`.

See simp/simp-core#957 for the design.
