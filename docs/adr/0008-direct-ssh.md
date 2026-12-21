# 0008 – Direct SSH in the terminal, trust on first use for host keys

**Status:** Accepted · **Date:** 2026-12

## Context

termproxy (ADR 0007) only reaches node shells and LXC consoles through the
Proxmox API, and API tokens are often not allowed to open them. Admins asked
for direct SSH to nodes and other hosts, with password or key, from the same
terminal.

## Decision

- Use `dartssh2` (pure Dart, MIT). It needs no native code and no network access beyond the connection the user opens.
- **Host keys: trust on first use.**
  - On the first connection, the app shows the key type and the OpenSSH-style `SHA256:` fingerprint. The user compares it with `ssh-keygen -lf` on the server.
  - Only an accepted key is pinned. It is stored with the host entry; it is public, not a secret.
  - A different key on a later connection **blocks** the connection. There is no "connect anyway" button. The user can only forget the pinned key explicitly in the host settings.
  - Automatic reconnects never accept an unknown key and never ask for anything.
- **Secrets:** password, private key and passphrase live only in `SecretStore`, under `ssh.<id>.*`. The host list in preferences holds no secrets. Passwords can also be asked for on every connection.
- Keyboard-interactive login only answers a single hidden prompt with the password. Anything else (e.g. OTP prompts) is declined rather than guessed.
- **Saved commands** are typed in, never run. Saving rejects line breaks and control characters, so a saved command cannot press Enter or send escape sequences. The UI warns not to store secrets in commands.
- **Reconnect** after a broken connection opens a new session and says so in the terminal. Resuming the old shell is not possible with termproxy or plain SSH. tmux or screen on the server is the way to keep programs running.

## Consequences

- No agent forwarding, port forwarding or SFTP for now.
- Key formats: OpenSSH and PEM (Ed25519, ECDSA, RSA), as supported by dartssh2.
- Real-device validation of SSH (several servers, key types, network changes) is tracked in STATUS.md.
