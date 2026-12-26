# WQFiles 0.9.72 – Panther key-only access

This variant starts at a license screen. After the server validates the license,
the initial screen exposes only **Ir a ruta** (Go to Path), plus **Cambiar key**
to switch credentials. WQFiles' normal home, tabs and tools menu are not the
entry screen; the path picker opens the existing file navigation UI.

## Server

Configured URL: `https://panther-servidor.onrender.com`

- `POST /v1/activate`, JSON `{ "key": "user-key", "device_id": "persistent-uuid" }`
- `GET /v1/license/status`, `Authorization: Bearer <session-token>`

Both endpoints already exist in `rayjosediaz-dev/ultimo-server`, `app/main.py`.
The app uses no admin token, reseller credentials, patch downloads, or new tables.
The `X-App-Build` header uses `CFBundleVersion` (138), as expected by the
server's optional minimum-build policy. HTTP 426 blocks entry until the
server's minimum supported build is compatible with this client.

The client persists its key, 30-day bearer token, and stable device ID in iOS
Keychain (ThisDeviceOnly). Device ID is intentionally kept when changing keys,
since the server binds keys to a device. First activation is followed by a
separate status check; access is never granted based on locally saved values.
The client checks status when the app becomes active and every 60 seconds while
running. Failed checks, revocation, expiry and network errors prevent further
access. Old folder screens are closed when a status check denies authorization.

## Build and verification

Build `build.sh` on a macOS machine with Xcode and iOS SDK. The ZIP is **source
code**, not a signed IPA; compilation/device testing has not been run here.
Ensure this build is acceptable under `ultimo-server`'s version policy.

Verify with a test key: valid key, revoked key, expired key, key bound to a
second device, no network, session expiration, reopening, and switching key.
Do not commit test keys or administrative secrets. This is a UI license gate,
not a rewrite of the app's separate App Intents/Shortcuts or filesystem APIs.

## Global remote app switch

The separate `ultimo-server` change adds authenticated `GET /admin/app/control` and `PUT /admin/app/control` with JSON `{"enabled": false}` (or `true`). This server-side switch is independent of individual keys. When disabled, both `/v1/activate` and authenticated client calls (including `/v1/license/status`) return HTTP 403 with `detail.code == "APP_DISABLED"`. The client shows “Aplicación desactivada por el administrador.” and closes protected navigation when revalidating. It rechecks every 60 seconds and when foregrounded; network failure continues to block access. The server remains the authority; no static local flag is sufficient to enable access. Do not place the admin token in the iOS app or this public repository.

The app and server changes must both be deployed. A modified client with the entire license gate removed can never be made impossible to run solely by putting code in that client; protect server-managed resources and enforce the decision server-side. The licensing UI does not cover every background App Intent entrypoint. Build and device tests remain necessary.
