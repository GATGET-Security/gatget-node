# 0047 – Finding shares and clouds on known systems

Status: Accepted (0.13.1).

## Context

Setting up an SMB share or a Nextcloud meant typing an address that Proxmox already
knows. Scanning the network would find more, but it is loud, slow and none of the
app's business. A guessed suggestion would be worse than none: the user signs in there.

## Decision

1. **Only running systems of the connected Proxmox server are looked at**, at the addresses Proxmox reports for them
   (`sshSuggestionsProvider`, as for SSH): at most three per system, private ones only. No network scan, no
   broadcast, no other hosts. For a cloud the ports 443, 8443 and 5006 (Synology), for SMB port 445.
2. **Only while the page for a new SMB or WebDAV connection is open**, in the background, six systems at a time. No VPN
   is started for it, and without a connection to Proxmox nothing happens.
3. **Only if Proxmox itself is reached at a private address.** Somewhere else, such as in a hotel, the same private
   addresses belong to strangers.
4. **SMB is suggested only when confirmed:** the server answered the negotiation with a version the app speaks and
   offers NTLM. The app hangs up before any sign-in.
5. **A cloud is confirmed only over a certificate the phone trusts**, by `status.php` or by the `DAV` header. A demand
   for a password alone is not enough.
6. **Reverse proxies:** the names in the certificate are asked for at the very same address. For a wildcard these are
   `cloud.` and `nextcloud.`. The app does not look the names up, so a certificate cannot lead it anywhere else.
7. **With a certificate the phone does not trust, nothing is sent.** If the name of the system or of the certificate
   sounds like a cloud, or the port is 5006, it is suggested as *not confirmed*. The certificate is then reviewed as always.
8. **A suggestion fills in address and name.** No user name, no password, no certificate, and nothing connects by itself.
   Typing the address is always possible, also without Proxmox.

## Consequences

- A cloud behind a proxy with an unusual name under a wildcard certificate, or behind one that only answers to known
  names, is not found. Neither is one that speaks only HTTP inside; its address in the browser has to be typed.
- VMs without a guest agent report no address and are not looked at.
- With a private address of a mesh VPN and a foreign network that uses the same addresses as home, a stranger's server
  could be suggested. It gets no password unless the user enters one, never in plain text with SMB, and with WebDAV
  only after its certificate was checked.
- Security tools on the network may notice the connections to port 445.
