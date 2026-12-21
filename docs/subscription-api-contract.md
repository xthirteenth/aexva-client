# AEXVA subscription API contract (proposed v1)

**Status: implemented in AEXVA integration branches; deployment and end-to-end validation pending.** The mobile format is selected with `X-AEXVA-Client: 1` and `User-Agent: AEXVA/0.1`; ordinary Remnawave clients retain existing responses. The public subscription proxy must forward these headers and the profile path.

## Transport

- The user receives `aexva://import/v1/<base64url(HTTPS endpoint)>`. The app imports this link only after confirmation, decodes its internal HTTPS endpoint, validates the host, securely stores that endpoint, and performs `GET` with the AEXVA header. Existing securely stored HTTPS credentials may be restored but direct HTTPS imports are no longer accepted.
- HTTPS only; certificate validation is provided by the platform HTTP stack.
- Allowed hosts are `aexva.online`, `*.aexva.online`, `aexva.shop`, and `*.aexva.shop`.
- Redirects are rejected so a bearer subscription URL is never forwarded to another host.
- Response content type must be `application/json`; maximum body size is 1 MiB.
- The client does not log the URL, token, response body, or engine profile identifiers.

## Response

```json
{
  "schema_version": 1,
  "subscription_id": "opaque-subscription-id",
  "expires_at": "2027-01-31T23:59:59Z",
  "servers": [
    {
      "id": "de-1",
      "name": "Germany 1",
      "country_code": "DE",
      "engine_profile_id": "opaque-profile-id"
    }
  ]
}
```

`schema_version` is an integer. `subscription_id`, server `id`, `name`, and `engine_profile_id` are non-empty strings. `expires_at` is an ISO-8601 timestamp. `country_code` is a two-letter ISO country code. `engine_profile_id` is an opaque reference resolved by the backend/engine adapter; it must not contain a raw proxy URI or credential.

The backend remains authoritative for expiry, traffic limits, bans, and entitlement. A client-side expiry display is informational only and must never grant access. Server/profile configuration must be delivered through an authenticated, versioned AEXVA contract and must not expose Remnawave administrative credentials.

## Compatibility gate

Before enabling this in production, implement the endpoint in the AEXVA backend, agree the final host/path and token semantics, and add an integration test against a non-production fixture. If the backend chooses a different response shape, update the adapter and contract together; do not make the Flutter UI parse Remnawave formats directly.
