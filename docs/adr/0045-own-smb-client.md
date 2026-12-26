# 0045 – An SMB client of our own

Status: Accepted (0.13.0).

## Context

| Package | Why not |
|---|---|
| `dart_smb2` 0.7.7 | contains libsmb2 (LGPL) and fetches ready-made binaries while building |
| `smb_connect` 0.0.9 | not maintained since January 2025, speaks SMB1 |
| jcifs-ng, smbj (Java) | LGPL, or Android only and with a large tail of dependencies |

## Decision

1. **Written in Dart from the open specifications** (MS-SMB2, MS-NLMP, MS-SPNG, MS-FSCC, MS-SRVS), in
   `lib/core/smb`. Hashes and ciphers come from `crypto`; AES-GCM, AES-CCM and CMAC are our own because
   those of `pointycastle` are too slow in Dart, and they are checked against the published test vectors.
2. **SMB 2.1 to 3.1.1.** SMB1 and 2.0.2 are not in the code, so there is nothing to
   fall back to. In 3.0 and later the negotiation is verified; a changed one ends the connection.
3. **Everything is signed or encrypted.** Encryption is used whenever the server can do it.
   An unsigned answer ends the connection.
4. **Guests only if the user chose that.** A server that turns a wrong password into
   a guest is refused.
5. **The connection runs in an isolate of its own**, so encryption does not make the screen stutter.
6. **Links to directories are never followed while deleting or copying.** Samba before 4.22
   does not say what a link is; the app recognises them by their position in the tree, and leaves them alone.

## Consequences

- Code we have to maintain, against hostile servers as well. Lengths are
  checked before anything is read; the tests send broken and forged answers.
- No Kerberos, no DFS, no permissions or owners.
- NTLMv2, as everywhere: who listens can try passwords offline. A strong password or the
  VPN helps; the app says so.
- AES with tables is not constant in time. Somebody who measures the phone from inside
  could learn from it; over the network nothing is known.
- Tested with Samba 4.15, 4.19, 4.22 and 4.23, ksmbd and impacket. Never with Windows or a real NAS.
