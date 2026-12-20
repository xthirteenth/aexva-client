# VPN engine decision — open

Do not lock the app to a core until Android and iOS proof-of-concepts are tested against the actual AEXVA protocol set and the distribution licence is accepted.

## Required AEXVA protocols

- VLESS / REALITY
- Hysteria2
- NaiveProxy
- Mieru

The client must use the existing AEXVA server-side configuration and entitlement mechanisms. Do not rewrite the current node agent, Mieru integration, NaiveProxy implementation, or command mechanism to fit a mobile engine.

## Candidate findings

### sing-box / `sing_box` Flutter package

The community `sing_box` Flutter package provides a Dart API over the native sing-box `libbox` core, an Android `VpnService`, and an iOS Packet Tunnel integration. Its published setup guide describes the iOS extension target and native framework delivery. Upstream sing-box documents VLESS, Hysteria2, and NaiveProxy support, but does not document a Mieru outbound. The package and core are GPL-3.0-or-later, so distributing the app with this engine requires a GPL-compatible distribution plan and corresponding source-code compliance. This is a technically useful baseline, not a complete AEXVA engine by itself.

### `enfein/mbox`

`mbox` is a sing-box fork that adds a Mieru outbound. Its README calls it a reference implementation, says not all sing-box features are guaranteed, and recommends maintaining a fork. It is the strongest single-core candidate for the required protocol mix, but the Android AAR and iOS XCFramework integration into this app has not been built or tested. It is GPL-3.0; the licensing gate is the same as above.

### `flutter_vless`

This package advertises native Android and iOS VPN tunnel support and VLESS/REALITY plus Hysteria2, under an MIT package licence. Its published protocol matrix does not list Mieru or NaiveProxy. It may be a partial-core alternative, but cannot currently satisfy the full AEXVA protocol matrix alone.

### Karing

Karing's official FAQ lists VLESS, Hysteria2, NaiveProxy, and Mieru across supported platforms. Its source is GPL-3.0 with additional project-specific branding terms. It is evidence that the protocol combination can be shipped in a mobile client, but copying its engine integration or core would require a separate source, dependency, and licence audit. It is not selected as a dependency.

## Required proof-of-concept matrix

| Capability | Android | iOS |
|---|---|---|
| VLESS / REALITY | prove | prove |
| Hysteria2 | prove | prove |
| NaiveProxy | prove | prove |
| Mieru | prove | prove |
| System VPN lifecycle | prove | prove |
| reconnect after network change | prove | prove |
| traffic counters | prove | prove |
| app background / process recovery | prove | prove |
| credential redaction in logs | prove | prove |

A proof is not complete merely because a parser accepts a profile. It must establish a tunnel on a physical device, route traffic, confirm DNS behavior, test reconnect, and observe counters against a non-production AEXVA node.

## Decision rule

Prefer one core on both platforms only if it supports all four protocols, has reliable mobile integration, and its redistribution terms are compatible with AEXVA's business model. Otherwise use the shared Flutter UI with platform-specific adapters while preserving one subscription/domain contract.

Do not enable the Connect button or show a connected state until a real tunnel is established and verified. The current `VpnEngine` interface is only an abstraction; it is not an implemented engine.

## Current decision

**No engine selected.** `mbox` is the leading technical candidate for a single-core POC, but its mobile integration and GPL obligations are unresolved. `sing_box` is the best integration reference for Android/iOS tunnel lifecycle, but upstream lacks Mieru. Before shipping any GPL core, AEXVA must decide whether the distributed client and corresponding source can be GPL-compatible. The final choice must be based on device tests, not documentation claims alone.
