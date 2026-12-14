# Pocket ID Auth Components

## `components/auth`

Creates a `PocketIDOIDCClient` (`${APP}`) and its credentials Secret (`${OIDC_SECRET_NAME:-${APP}-oidc-credentials}`) in the app's namespace.

### PostBuild Variables

| Variable                       | Default                         |
| ------------------------------ | ------------------------------- |
| `APP`                          | _(required)_                    |
| `OIDC_NAME`                    | `${APP}`                        |
| `OIDC_HOSTNAME`                | `${APP}`                        |
| `OIDC_BASE_URL`                | `${OIDC_HOSTNAME}.tholinka.dev` |
| `OIDC_CALLBACK_PATH`           | `/oauth2/callback`              |
| `OIDC_LOGOUT_CALLBACK_PATH`    | `/`                             |
| `OIDC_LOGO_NAME`               | `${APP}`                        |
| `OIDC_LOGO_URL`                | _(operator default template)_   |
| `OIDC_DARK_LOGO_URL`           | _(operator default template)_   |
| `OIDC_ALLOWED_GROUP`           | `admin`                         |
| `OIDC_ALLOWED_GROUP_NAMESPACE` | `security`                      |
| `OIDC_SECRET_NAME`             | `${APP}-oidc-credentials`       |
| `OIDC_KEY_CLIENT_ID`           | `client_id`                     |
| `OIDC_KEY_CLIENT_SECRET`       | `client_secret`                 |
| `OIDC_KEY_ISSUER_URL`          | `issuer_url`                    |
| `OIDC_KEY_DISCOVERY_URL`       | `discovery_url`                 |

## `components/auth/ext`

Composes `components/auth` and adds an Envoy Gateway native OIDC `SecurityPolicy` targeting `${EXT_AUTH_TARGET:-${APP}}`.

For apps with 2 or 3 protected HTTPRoutes, also include `components/auth/ext/two` (and `components/auth/ext/three`) and set `EXT_AUTH_TARGET_2` / `OIDC_HOSTNAME_2` (and `_3`).

## `components/auth/groups`

Composes `components/auth` and replaces `spec.allowedUserGroups` on all `PocketIDOIDCClient` resources in the Kustomization with `${OIDC_ALLOWED_GROUPS}` (YAML flow sequence, e.g. `[{ name: media-admin }, { name: media }]`).

## `components/auth/backchannel`

Patches all `PocketIDOIDCClient` resources in the Kustomization with a `spec.backchannelLogoutUrl` set to the provided `OIDC_BACKCHANNEL_LOGOUT_PATH`
