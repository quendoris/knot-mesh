# R01-B.1 — optional IPv4 STUN discovery / direct UDP probe

Research only. Not a chat, production secure protocol, ICE implementation, or voice-latency test. Both endpoints run identical code and exchange one invitation each over a trusted out-of-band channel. The invitations include ephemeral X25519 public keys, a random nonce, expiry and literal address/port candidates. HKDF-SHA256 binds the sorted canonical invitations to direction-separated HMAC-SHA256 keys. Authenticated ping/pong probes confirm possession of the corresponding private key. Packets contain no user data and are authenticated, not encrypted. Out-of-band authenticity remains necessary; the public transcript fingerprint can be compared through a trusted channel. No permanent identity, group authorization, secure memory erasure or persistent replay database is implemented.

## A.2 changes

Accept either the complete `INVITE=R01...` output line or the bare `R01...` token. Canonical wire bytes and cryptographic derivation remain unchanged. Interactive invalid input can be retried with a specific error; own invitations are rejected. Local candidates and the first authenticated reply are displayed. `--version` identifies this build. For the initial LAN test use one explicit Wi-Fi/LAN IPv4 per endpoint via `--advertise IP`, both devices on the same non-guest network. The token is a single logical line; do not add literal line breaks.

## Run

Arch: `sudo pacman -S --needed python python-cryptography`.
Termux: `pkg install python python-cryptography` (if missing).
If the installed cryptography fails with `No module named _cffi_backend`, repair in a private environment in Termux HOME (not Android shared storage):

```sh
pkg install python-pip clang make pkg-config libffi
python -m venv --system-site-packages --without-pip "$HOME/.venvs/p2p-r01"
python -m pip --python "$HOME/.venvs/p2p-r01/bin/python" install --ignore-installed --no-cache-dir cffi
"$HOME/.venvs/p2p-r01/bin/python" -B probe.py --check
```
Use that interpreter instead of `python` for launch. CFFI may be built from source; installation requires internet. This is an explicit environment repair, not a launcher action. No global pip upgrade. Exact Termux build not tested here.
Copy the same `probe.py` to both devices. No installation by the launcher.

```
python -B probe.py --seconds 60
```

At the prompt, press Enter on an empty line to request copying your invitation (without the `INVITE=` label). Paste the other device's invitation and press Enter. Optionally use `--copy` to explicitly request copying at launch. `--clipboard auto` prefers the Termux clipboard helper when present, otherwise emits OSC 52 to the terminal. OSC 52 support/permission depends on the terminal; a request is not a confirmed clipboard write. Use `--clipboard osc52` to select it explicitly, or `--clipboard off` to disable programmatic copying. Manual copying remains possible.

For native Android clipboard integration use `pkg install termux-api` and, where required by your Termux distribution, the Termux:API Android companion app signed by the same distribution key. In `--clipboard termux` mode, `p` then Enter explicitly reads the peer invitation from the clipboard; manual paste remains available. Android may restrict clipboard reads. The helper is bounded and its process group is killed on timeout/interruption. No clipboard watcher or desktop clipboard-owner daemon is started by this probe. Clipboard contents are not automatically cleared. Invitations disclose candidate addresses; copy and share privately. There is no mouse/touch button yet: Enter on the phone keyboard is the single-action copy control.

 Both instances must stay running; invitation expires after five minutes. Exchange promptly, with reasonably synchronized clocks. If automatic address collection fails, use `--advertise YOUR_IP` (repeat for more local IPs). It uses the actual local UDP port. IPv6 link-local addresses are excluded; global and ULA candidates are supported. Without --stun, no STUN, TURN, DHT, UPnP, DNS discovery or port forwarding. Wildcard UDP sockets are temporary; only exchanged candidate addresses and authenticated source endpoints are probed, at a bounded rate. The invitation contains IP addresses; share privately. Private candidates may coincide with unrelated LAN endpoints across different networks; this experiment sends only bounded authenticated probes, not user data. For the mobile-network test prefer explicitly selected global addresses where available.

First test both devices on the same Wi-Fi, then turn Wi-Fi off on phone and generate new invitations on both. Do not reuse old invitations. NO_ROUTE_OBSERVED means this attempt did not establish a path, not a proof of impossibility. The measurement window begins after each endpoint enters the other invitation; the windows may differ. Only matched replies contribute to RTT. sent/matched_pongs is an aggregate across candidate attempts, not an established-path packet-loss measurement. RTT includes process scheduling and is not one-way or voice latency. Exit code 0: at least one authenticated response; 1: no matched response; 2: input/setup error; 130: Ctrl+C. Both sides must report PASS for mutual test acceptance. No profile or log written by program. Python -B disables bytecode cache writes. Ctrl+C closes sockets; no child process remains after bounded address discovery. Super+C integration is not implemented in this standalone research probe.

## Local tests

`python -B -m unittest -v test_probe`

Tests: OSC 52 encoding and non-terminal refusal, mocked Termux copy helper, disabled clipboard; invalid/expired invitation; mutual key derivation, directional separation, packet tampering and transcript changes; two real localhost processes. No claim of security audit or field NAT traversal. Tested in Linux container with cryptography 46.0.4. Android and Arch hardware tests pending. Clipboard tests are mocked/byte-level; actual system clipboard acceptance is pending. Network wire format is unchanged from R01-A.

## B.1 — WAN experiment

New optional IPv4 STUN Binding discovery (RFC 8489). No extra Python dependency; existing X25519/HMAC protocol and invitation format are unchanged. STUN runs only with an explicit `--stun HOST:PORT`; it learns the apparent UDP endpoint from the same socket that will send peer packets. `--stun-only` suppresses all host candidates and requires `--stun`; it is useful for WAN tests to avoid probing private addresses from an unrelated network. The external STUN server sees the source endpoint, and hostname resolution can disclose the selected hostname to the configured DNS resolver. No chat content, keys, or invitation sent to STUN. Example server from WebRTC samples: `stun.l.google.com:19302`; availability not tested. The Binding response is matched by source, cookie and transaction ID, not cryptographically authenticated. Treat returned endpoints as untrusted hints.

Run on both endpoints with Wi-Fi on laptop, cellular on phone, and VPN disabled for the probe:

```sh
python -B probe.py --stun stun.l.google.com:19302 --stun-only --seconds 60 --copy
```

On Termux substitute the previously working private Python interpreter and optionally `--clipboard off` for manual copy if Termux:API times out. Exchange fresh invitations promptly and paste both within a few seconds of one another. A NAT mapping can expire before the five-minute invitation TTL; no STUN keepalive, re-gathering, or ICE state machine is implemented. The STUN mapping may be destination-dependent or blocked by filtering. If no path, retry with fresh invitations; never assume the STUN endpoint guarantees reachability. Do not advertise arbitrary IPs that are not verified to belong to your device. No router changes, no relaying or port forwarding. An external STUN server is discovery infrastructure, not a payload relay. Strict mode remains available without the new flags. IPv6 is supported as explicit host candidates, but STUN discovery is IPv4 only. Tor SOCKS does not transport raw UDP, so no Tor in this UDP baseline.

Tests: `python -B -m unittest -v test_probe test_stun_probe`. Seven inherited tests plus four new tests: RFC 5769 IPv4 example, malformed/transaction checks, duplicate/missing mapping, and local reflector with two actual client processes. The local reflector is a fixture, not an actual NAT. Both processes matched ten replies each with STUN and ten each in strict loopback. Field WAN results remain pending.
