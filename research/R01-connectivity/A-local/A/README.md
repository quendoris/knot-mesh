# R01-A — mutual ephemeral invitation / direct UDP probe

Research only. Not a chat, production secure protocol, ICE implementation, or voice-latency test. Both endpoints run identical code and exchange one invitation each over a trusted out-of-band channel. The invitations include ephemeral X25519 public keys, a random nonce, expiry and literal address/port candidates. HKDF-SHA256 binds the sorted canonical invitations to direction-separated HMAC-SHA256 keys. Authenticated ping/pong probes confirm possession of the corresponding private key. Packets contain no user data and are authenticated, not encrypted. Out-of-band authenticity remains necessary; the public transcript fingerprint can be compared through a trusted channel. No permanent identity, group authorization, secure memory erasure or persistent replay database is implemented.

## Run

Arch: `sudo pacman -S --needed python python-cryptography`.
Termux: `pkg install python python-cryptography` (if missing).
Copy the same `probe.py` to both devices. No installation by the launcher.

```
python -B probe.py --seconds 60
```

Copy the text after `INVITE=` to the other device and paste the other device's invitation at the input prompt. Both instances must stay running; invitation expires after five minutes. Exchange promptly, with reasonably synchronized clocks. If automatic address collection fails, use `--advertise YOUR_IP` (repeat for more local IPs). It uses the actual local UDP port. IPv6 link-local addresses are excluded; global and ULA candidates are supported. No STUN, TURN, DHT, UPnP, DNS discovery or port forwarding. Wildcard UDP sockets are temporary; only exchanged candidate addresses and authenticated source endpoints are probed, at a bounded rate. The invitation contains IP addresses; share privately. Private candidates may coincide with unrelated LAN endpoints across different networks; this experiment sends only bounded authenticated probes, not user data. For the mobile-network test prefer explicitly selected global addresses where available.

First test both devices on the same Wi-Fi, then turn Wi-Fi off on phone and generate new invitations on both. Do not reuse old invitations. NO_ROUTE_OBSERVED means this attempt did not establish a path, not a proof of impossibility. The measurement window begins after each endpoint enters the other invitation; the windows may differ. Only matched replies contribute to RTT. sent/matched_pongs is an aggregate across candidate attempts, not an established-path packet-loss measurement. RTT includes process scheduling and is not one-way or voice latency. Exit code 0: at least one authenticated response; 1: no matched response; 2: input/setup error; 130: Ctrl+C. Both sides must report PASS for mutual test acceptance. No profile or log written by program. Python -B disables bytecode cache writes. Ctrl+C closes sockets; no child process remains after bounded address discovery. Super+C integration is not implemented in this standalone research probe.

## Local tests

`python -B -m unittest -v test_probe`

Tests: invalid/expired invitation; mutual key derivation, directional separation, packet tampering and transcript changes; two real localhost processes. No claim of security audit or field NAT traversal. Tested in Linux container with cryptography 46.0.4. Android and Arch hardware tests pending.
