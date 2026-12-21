import 'dart:convert';

/// Decode the public, versioned AEXVA link to its internal HTTPS endpoint.
/// The entire link is a bearer credential: do not log it.
Uri? parseAexvaSubscriptionLink(String value) {
  try {
    final link = Uri.tryParse(value.trim());
    if (link == null ||
        link.scheme != 'aexva' ||
        link.host != 'import' ||
        link.userInfo.isNotEmpty ||
        link.hasPort ||
        link.hasQuery ||
        link.hasFragment ||
        link.pathSegments.length != 2 ||
        link.pathSegments.first != 'v1') {
      return null;
    }
    final payload = link.pathSegments.last;
    if (payload.isEmpty ||
        payload.length > 4096 ||
        !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(payload)) {
      return null;
    }
    final decoded = utf8.decode(base64Url.decode(base64Url.normalize(payload)));
    final endpoint = Uri.tryParse(decoded);
    return endpoint != null && isAllowedAexvaEndpoint(endpoint)
        ? endpoint
        : null;
  } on FormatException {
    return null;
  }
}

/// All network requests (including old saved credentials) use HTTPS and
/// remain on an AEXVA-controlled host. This is not a public import format.
bool isAllowedAexvaEndpoint(Uri endpoint) {
  final host = endpoint.host.toLowerCase();
  final allowedHost =
      host == 'aexva.online' ||
      host.endsWith('.aexva.online') ||
      host == 'aexva.shop' ||
      host.endsWith('.aexva.shop');
  return endpoint.scheme == 'https' &&
      allowedHost &&
      endpoint.userInfo.isEmpty &&
      !endpoint.hasFragment &&
      !endpoint.hasQuery &&
      endpoint.pathSegments.isNotEmpty &&
      endpoint.pathSegments.last.isNotEmpty;
}
