# R01-B.2 — STUN reachability matrix

B.1 field observation (2026-12-12): two laptop attempts against stun.l.google.com:19302 resolved DNS and opened a UDP socket but obtained no valid binding within the three-second window. Android failure reported by operator, not independently observed. Original screenshot SHA-256: 181c8265df33779c80e73f69a19bfead19e8fdaad26598425b3e71fc61695598. No participant addresses or invitations archived here. Cause unresolved: missing replies, filtering, or response validation are distinct possibilities.

Run from this directory:

    python -B diagnose.py --matrix

No third-party Python packages required. Explicit opt-in sends STUN requests to Google, Cloudflare and Twilio. IPv4 only, up to two resolved addresses per service/port, three attempts per address, one UDP socket throughout. No relay, peer packets, invitations, credentials or persistent process. JSON omits observed addresses and ports. --show-endpoints explicitly displays private diagnostic data on stderr; do not publish it. DNS resolution uses OS resolver and its timeouts. Distinct observed mappings alone do not classify NAT or establish peer reachability. Each third-party server sees the source endpoint. Public endpoint availability has not been independently tested.

Sources:
- https://developers.cloudflare.com/realtime/turn/ (UDP 3478 and alternate 53)
- https://www.twilio.com/docs/video/ip-addresses (UDP 3478)

Local validation: B.1 suite 11/11; B.2 two local UDP fixture checks (malformed reply followed by valid XOR-MAPPED-ADDRESS, and silent endpoint) passed. Field matrix pending. No changes to historical B.1 source. The root SHA256SUMS remains the original bootstrap inventory, not a manifest of later research revisions.

diagnose.py SHA-256: e336864ed0d4bd29618c3c72b415e0617aa47f87f885230e60abb16432ba79b3
