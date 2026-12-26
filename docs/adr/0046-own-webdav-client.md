# 0046 – A WebDAV client of our own, and Nextcloud

Status: Accepted (0.13.0).

## Context

`webdav_client` (last release 2024, brings `dio`) knows no pinned certificates and
no parts of files. `nextcloud` brings the whole interface of a Nextcloud. Both would open connections
past our rules for certificates.

## Decision

1. **`lib/core/webdav`, on the HTTP client of the Proxmox part.** The rules for TLS are the same:
   HTTPS only, a self-signed certificate only with the fingerprint the user has confirmed for this host.
2. **Passwords are only sent after the certificate was checked, and never to another host.** Redirects are
   not followed; the address they lead to is shown.
3. **XML is read by `xml`** (ADR 0004), which loads nothing from outside, with limits for depth and size.
4. **Nextcloud: sign-in in the browser** (Login Flow v2). The app never sees the
   user's password, a second factor works, and it gets a password of its own that can be
   ended in Nextcloud. When the connection is deleted, the app gives it back.
   An app password typed in works too.
5. **Nothing is replaced blindly.** A new file is only taken if there is none (`If-None-Match`). New content for a
   file goes next to it and is moved over it, on condition that the file still has the ETag that was seen
   (`If`). Nextcloud and Apache keep to that. rclone and SFTPGo know no such conditions: there the app looks right before.
6. **Checks name the step that failed:** name, port, certificate, WebDAV, sign-in, files.

## Consequences

- On servers without conditions, somebody who changes the same file within milliseconds loses that change.
- Deleting a directory always takes its content along in WebDAV. The app lists it right before.
- Only Nextcloud takes large files in parts. Elsewhere an interrupted upload starts again.
- Digest sign-in is left out: it only helps without TLS, which does not exist here.
- No sharing, versions, tags or comments of Nextcloud.
- Client certificates and OAuth are not supported.
