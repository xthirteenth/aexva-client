import '../../domain/subscription.dart';

/// Resolves an opaque AEXVA profile ID to a complete sing-box JSON document.
///
/// The implementation must authenticate against the AEXVA profile API and
/// must never log the returned configuration or its credentials.
abstract interface class EngineProfileRepository {
  Future<String> loadConfig(AexvaServer server);
}
