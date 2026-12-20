import 'package:sing_box/sing_box.dart';

import '../../domain/subscription.dart';
import 'engine_profile_repository.dart';
import 'vpn_engine.dart';

/// Native Android VpnService / iOS Packet Tunnel adapter backed by libbox.
///
/// The linked native core must be built from the pinned `third_party/mbox`
/// source, not downloaded from the upstream sing-box release. Profile JSON is
/// resolved just-in-time and is never persisted or logged by this adapter.
class SingBoxVpnEngine implements VpnEngine {
  SingBoxVpnEngine({required EngineProfileRepository profileRepository})
    : _profileRepository = profileRepository;

  final EngineProfileRepository _profileRepository;
  final SingBox _singBox = SingBox.instance;

  @override
  Future<void> prepare() => _singBox.initialize();

  @override
  Future<void> connect(AexvaServer server) async {
    final config = await _profileRepository.loadConfig(server);
    await _singBox.connect(config, applyRules: false, waitUntilConnected: true);
  }

  @override
  Future<void> disconnect() => _singBox.disconnect();

  @override
  Stream<VpnConnectionState> get connectionStates =>
      _singBox.watchConnectionState().map(_mapConnectionState);

  @override
  Stream<VpnTrafficStats> get trafficStats =>
      _singBox.watchConnectionStats().map(
        (stats) => VpnTrafficStats(
          downloadBytesPerSecond: stats.downloadSpeed,
          uploadBytesPerSecond: stats.uploadSpeed,
          totalDownloadBytes: stats.downloadTotal,
          totalUploadBytes: stats.uploadTotal,
        ),
      );

  static VpnConnectionState _mapConnectionState(SingBoxConnectionState state) {
    if (state.status == SingBoxConnectionStatus.disconnected &&
        state.error != null) {
      return VpnConnectionState.failed;
    }

    return switch (state.status) {
      SingBoxConnectionStatus.disconnected => VpnConnectionState.disconnected,
      SingBoxConnectionStatus.connecting =>
        state.startedAt == null
            ? VpnConnectionState.connecting
            : VpnConnectionState.reconnecting,
      SingBoxConnectionStatus.connected => VpnConnectionState.connected,
      SingBoxConnectionStatus.disconnecting => VpnConnectionState.disconnecting,
    };
  }
}
