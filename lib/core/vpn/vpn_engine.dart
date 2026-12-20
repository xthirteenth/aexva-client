import '../../domain/subscription.dart';

enum VpnConnectionState {
  disconnected,
  preparing,
  connecting,
  connected,
  reconnecting,
  disconnecting,
  failed,
}

class VpnTrafficStats {
  const VpnTrafficStats({
    required this.downloadBytesPerSecond,
    required this.uploadBytesPerSecond,
    required this.totalDownloadBytes,
    required this.totalUploadBytes,
  });

  final int downloadBytesPerSecond;
  final int uploadBytesPerSecond;
  final int totalDownloadBytes;
  final int totalUploadBytes;
}

abstract interface class VpnEngine {
  Future<void> prepare();
  Future<void> connect(AexvaServer server);
  Future<void> disconnect();
  Stream<VpnConnectionState> get connectionStates;
  Stream<VpnTrafficStats> get trafficStats;
}
