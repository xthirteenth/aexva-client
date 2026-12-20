# Third-party notices

## mbox / sing-box with Mieru support

- Project: https://github.com/enfein/mbox
- Source: `third_party/mbox` Git submodule
- Pinned revision: `4a94ac692ebd54899b768ba744418851fb164092`
- Upstream branch at pin time: `mieru`
- License: GNU General Public License, version 3 or (at your option) any later version.

The upstream license notice includes an additional restriction concerning use of
its application name or implying association with that application. AEXVA does
not use the upstream project's name as its product name and does not imply
endorsement or affiliation. Preserve the upstream `LICENSE` file and notices
when redistributing the engine or derivative binaries.

The AEXVA client is distributed under GPL-3.0-or-later. The complete
corresponding source for distributed client builds must include this
repository, the pinned engine source, and the build instructions and scripts
needed to reproduce the bundled mobile engine. Update this notice whenever the
engine revision or build inputs change.

## `sing_box` Flutter platform bridge

- Package: `sing_box` version `1.1.1`
- Source: https://github.com/QUSAD-prod/sing_box
- Source path: `third_party/flutter-sing-box` Git submodule
- Pinned revision: `e45cec214a968b405d837ef35cc7ebbaa0b169fc`
- License: GNU General Public License, version 3 or (at your option) any later version.

This package supplies the Flutter-facing Android VPN service and iOS Network
Extension integration. AEXVA builds and links its own `libbox` artifacts from
the pinned `third_party/mbox` source rather than using the package's default
upstream sing-box core binaries. Preserve the package's source and license
notices when redistributing the client.
