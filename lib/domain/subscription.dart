class AexvaSubscription {
  const AexvaSubscription({
    required this.id,
    required this.expiresAt,
    required this.servers,
  });

  final String id;
  final DateTime expiresAt;
  final List<AexvaServer> servers;
}

class AexvaServer {
  const AexvaServer({
    required this.id,
    required this.name,
    required this.countryCode,
    required this.engineProfileId,
  });

  final String id;
  final String name;
  final String countryCode;

  /// Opaque identifier resolved by the selected native VPN engine adapter.
  /// Widgets must never receive raw credentials or protocol configuration.
  final String engineProfileId;
}
