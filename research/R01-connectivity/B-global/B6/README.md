# R01-B.6 — authenticated observed-endpoint migration

B.5 and earlier snapshots unchanged. B.6 uses B.3 invitations and HMAC-authenticated probe packets, and B.5 liveness. Both peers should use B.6. On a fresh authenticated PING from an alternative endpoint, if the current route has had no timely matching pong for at least 250 ms, send a HELLO challenge with a random 64-bit nonce to that endpoint. At most one pending candidate, probes spaced by at least 250 ms, one-second challenge validity. A matching authenticated READY from that endpoint before expiration can select the new route. Timely pongs from the old active route cancel pending validation. A duplicate PING alone cannot select a route. This proves a live authenticated response reached the receiver from the candidate in this experiment, not that the endpoint is a unique physical device or that the protocol has undergone a security audit.

PONG matching is tied to the destination of each outstanding request, so delayed old-path replies may contribute to aggregate RTT but do not refresh active-route liveness. Route changes are logged as PATH events and in path_changes, path_probes, path_events in final JSON; no actual addresses printed by these fields. Elapsed times are relative to local measurement start, not synchronized physical transition timestamps. Path probes count attempts including failed control sends. A zero liveness-gap count means no qualifying gap of >=1 s; shorter gaps may exist. No new discovery service, socket recreation, proactive alternate-route probing or simultaneous migration handling. At least one peer must reach the other with a fresh authenticated packet. No production E2EE or general replay/DoS resistance claim. Foreground only, Ctrl+C closes the socket. No system changes.

## Local validation

    cd research/R01-connectivity/B-global/B6
    python -B -m unittest -v test_probe

2/2 tests passed. Deterministic path checks reject wrong source, wrong nonce, expired challenge and consumed challenge; accept a fresh matching challenge. A five-second loopback exchange at 50 Hz uses three UDP sockets and two threads, changing one peer's active socket at approximately 1 and 3 seconds. Fixed test keys; no NAT or actual handshake in this fixture. The stationary peer recorded two path changes at local offsets 1240.368 and 3240.400 ms (about 240 ms after the scheduled simulated transitions, not independently measured migration latency); moving peer recorded zero. Matched counts 237/250 and 250/250; both observed DONE; no >=1 s timely-reply gaps. Stationary peer 26 deadline misses, 13 unmatched and 13 late matches; its p95 1780.815 ms includes delayed replies from old socket queues in this fixture. Moving peer p95 0.362 ms. Do not claim loss-free migration.

SHA-256:
- probe.py: cd9d4c490fc348dd67ab7e4aea57d1fafab52227d33d1d7361c49d17367c8fe8
- route_state.py: e9977c44b0d14f776b7a051361462d88df19ee7f9245e9dcc10ebeb53e3900eb
- test_probe.py: 33d6ddcb2f762f55556a610a704ea1d620b6bfd09c471f0c19961330762369ab

## Physical trial (pending)

Run both endpoints from repository root:
    python -B research/R01-connectivity/B-global/B6/probe.py --stun stun.cloudflare.com:3478 --seconds 120 --interval-ms 20 --copy

On Termux use the existing private Python interpreter and --clipboard off instead of --copy. Start on mobile data with Wi-Fi off. After both confirm, wait about 30 seconds, enable Wi-Fi and disable mobile data to ensure Wi-Fi is selected, wait about 20 seconds, then enable mobile data and disable Wi-Fi. Keep processes and invitations unchanged. Record approximate switch times, both PATH/LIVENESS lines and final JSON. B.5 field trial is a comparator, not a controlled identical-condition baseline. Distinguish no observed address change, detected change, successful authenticated validation and timely reply resumption. Do not infer physical interface from an endpoint change alone. No field B.6 result yet.
