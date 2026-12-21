# AEXVA mobile VPN profile API (v1)

**Status: implemented in the integration branch; deployment and end-to-end validation pending.** The client requests `X-AEXVA-Client: 1` and `User-Agent: AEXVA/0.1`. Initial profiles expose Mieru only; HWID access rules continue to apply.

The mobile client imports the subscription document at GET /:subscriptionToken.
Each returned server contains an opaque engine_profile_id. Immediately before
connecting, the app requests a short-lived sing-box configuration from the same
subscription URL with /profiles/:engineProfileId appended to its path.

Example:

- Subscription: https://web.aexva.shop/7f...short-token
- Profile: https://web.aexva.shop/7f...short-token/profiles/profile-de-1

The profile endpoint must independently validate the subscription token,
current expiry, traffic limits, ban state and server access. It must not trust a
client-supplied user ID. It must return only profiles that the subscription may
currently use. It must not expose panel/admin credentials.

## Response

~~~json
{
  "schema_version": 1,
  "profile_id": "profile-de-1",
  "config": {
    "log": { "level": "error" },
    "inbounds": [],
    "outbounds": [
      {
        "type": "mieru",
        "tag": "proxy",
        "server": "node.example",
        "server_port": 443,
        "transport": "TCP",
        "username": "opaque-user",
        "password": "short-lived-secret"
      }
    ],
    "route": { "final": "proxy" }
  }
}
~~~

The config object must contain a valid sing-box outbounds list and route and
be accepted by the pinned mbox sing-box core. The mobile plugin applies the
client routing rules and injects its default TUN inbound before starting the
OS-native VPN service. The endpoint must use HTTPS and return
Content-Type: application/json. Redirects are rejected. The response is
limited to 512 KiB. The app keeps the configuration in memory only and never
logs it. A profile should be short-lived where protocol semantics permit; the
server remains authoritative for entitlement and revocation.

The profile endpoint is intentionally separate from the subscription summary:
raw protocol credentials are not included in the server list or persisted in
secure storage. The bearer subscription token remains in the URL path and must
not be logged by proxies, analytics, or application diagnostics.

The externally issued subscription is an AEXVA v1 URI, not an HTTPS link. The app decodes and securely stores the validated internal HTTPS endpoint. Both the public URI and decoded endpoint are bearer credentials. Do not log either. Android and iOS register the custom scheme; a deep link opens the import form for explicit confirmation.
