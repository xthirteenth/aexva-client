class AexvaSubscription {
  const AexvaSubscription({
    required this.id,
    required this.expiresAt,
    required this.servers,
    this.nativeLinks = const [],
  });

  final String id;
  final DateTime expiresAt;
  final List<AexvaServer> servers;
  final List<String> nativeLinks;

  factory AexvaSubscription.fromJson(Map<String, dynamic> json) {
    if (json['schema_version'] != 1) {
      throw const FormatException('Unsupported AEXVA subscription version.');
    }

    final id = json['subscription_id'];
    final expiry = json['expires_at'];
    final rawServers = json['servers'];
    if (id is! String ||
        id.isEmpty ||
        expiry is! String ||
        rawServers is! List ||
        rawServers.isEmpty) {
      throw const FormatException('Invalid AEXVA subscription document.');
    }

    final expiresAt = DateTime.tryParse(expiry);
    if (expiresAt == null) {
      throw const FormatException('Invalid subscription expiry.');
    }

    final rawLinks = json['native_links'];
    final nativeLinks = <String>[];
    if (rawLinks is List) {
      for (final link in rawLinks) {
        if (link is String &&
            RegExp(
              r'^(vless|mierus|mieru|trojan|ss|hysteria2)://[^\s]+$',
            ).hasMatch(link)) {
          nativeLinks.add(link);
        }
      }
    }

    return AexvaSubscription(
      id: id,
      expiresAt: expiresAt.toUtc(),
      nativeLinks: List.unmodifiable(nativeLinks),
      servers: rawServers
          .map((entry) {
            if (entry is! Map<String, dynamic>) {
              throw const FormatException('Invalid server entry.');
            }
            return AexvaServer.fromJson(entry);
          })
          .toList(growable: false),
    );
  }
}

class AexvaServer {
  const AexvaServer({
    required this.id,
    required this.name,
    required this.countryCode,
    required this.engineProfileId,
    this.entryCountryCode,
  });

  final String id;
  final String name;
  final String countryCode;

  /// Opaque identifier resolved by the selected native VPN engine adapter.
  /// Widgets must never receive raw credentials or protocol configuration.
  final String engineProfileId;
  final String? entryCountryCode;

  factory AexvaServer.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final countryCode = json['country_code'];
    final profileId = json['engine_profile_id'];
    final entryCountry = json['entry_country_code'];
    if (id is! String ||
        id.isEmpty ||
        name is! String ||
        name.isEmpty ||
        countryCode is! String ||
        !RegExp(r'^[A-Za-z]{2}$').hasMatch(countryCode) ||
        profileId is! String ||
        profileId.isEmpty ||
        (entryCountry != null &&
            (entryCountry is! String ||
                !RegExp(r'^[A-Za-z]{2}$').hasMatch(entryCountry)))) {
      throw const FormatException('Invalid AEXVA server entry.');
    }
    return AexvaServer(
      id: id,
      name: name,
      countryCode: countryCode.toUpperCase(),
      engineProfileId: profileId,
      entryCountryCode: (entryCountry as String?)?.toUpperCase(),
    );
  }
}
