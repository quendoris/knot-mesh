# R01-B.3 — invitation lifetime and phase-separated measurements

A new, intentionally incompatible R03 invitation format (v=2) contains no expiry timestamp. Use B.3 on both devices. The invitation is generated inside a running foreground process. The process waits indefinitely for input; Ctrl+C closes the socket. After accepting one valid peer invitation and deriving keys, it consumes the local invitation for that invocation, even if establishment fails. No persistent replay database or guaranteed memory zeroization. Trusted out-of-band exchange is required. HMAC-authenticated test datagrams are not encrypted chat.

IPv4 only for this isolated experiment. Choose either --advertise YOUR_LOCAL_IP (no external traffic before accepting the peer) or --stun HOST:PORT (only the observed endpoint is advertised). Explicit STUN mode rechecks the external mapping on the same UDP socket every 15 seconds while waiting (configurable with --keepalive-seconds). Unchanged mappings preserve the token; a changed mapping invalidates it and generates a new key and token. If STUN fails, the process warns and continues waiting, but the old endpoint is not confirmed fresh. A stale invitation may need to be exchanged again. Refresh toward STUN cannot guarantee the mapping toward a different destination, and LAN address changes are not monitored. No route migration yet. No daemon or automatic system settings changes.

Run from repository root on both endpoints:

    python -B research/R01-connectivity/B-global/B3/probe.py --stun stun.cloudflare.com:3478 --seconds 120 --interval-ms 500 --copy

On Termux use the working private Python interpreter and --clipboard off instead of --copy if the helper times out. STUN is an explicitly selected external discovery service, not a relay. It sees your source endpoint. Never publish invitations or actual endpoint addresses.

Once a peer invitation is accepted, a bounded readiness phase (default 120 seconds; --connect-timeout) uses authenticated HELLO/READY messages and a fresh random challenge. Each side starts its own fresh measurement sequence only after the peer echoes its challenge; the peer can respond once its keys are ready. This is not clock synchronization or an atomic simultaneous start. Measurement uses distinct PING/PONG types; no readiness RTT is included. A fixed path is selected by the first matching READY response; no route switching during measurement. The local sender attempts seconds*1000/interval_ms packets, without catch-up bursts; actual elapsed time can differ from nominal duration due to scheduling. The responder remains available for at least 3 seconds after last local send and up to 15 seconds if peer DONE is missing. DONE is an authenticated indication that the peer finished sending, not a reliable two-phase close. Control and measurement send errors are combined.

PASS means at least one matched measurement pong and all planned send attempts completed, not zero loss or a voice-quality threshold. Check both sides' counts, peer_done, p95, deadline_misses_250ms and errors. Unmatched includes send failures and replies not observed by the drain deadline; it is not a direct network-loss estimate. The 250 ms RTT threshold is diagnostic, not a voice requirement. RTT is not one-way audio latency. Intervals 5, 20, 100 and 500 ms are selectable; high-rate field performance is unverified.

## Local validation (Linux container)
Run:
    cd research/R01-connectivity/B-global/B3
    python -B -m unittest -v test_probe

Four tests passed: clock-independent parsing and incompatible prefix rejection, HMAC phase separation/tamper rejection, actual two-process exchange with 2 seconds of deliberate input skew, and actual UDP fixture mapping refresh/rotation on one socket with Ctrl+C exit 130. Latest loopback sample: 50/50 matched both directions, readiness 2000.533 / 0.327 ms, median RTT 0.211 / 0.202 ms, p95 0.333 / 0.374 ms, zero unmatched and 250 ms deadline misses, both observed DONE. The fixture simulates mapping changes, not real NAT. No field B.3 result yet. High-rate and long-duration WAN soak remain open.

SHA-256:
- probe.py: e0f7265a8187554eb509f6cf61e79999565e7bb3c5b3770bef2900cd4cef0abd
- test_probe.py: f2f19437bc59499da099241c4a9aedade1846fc4e49ae341c45035f5a4575f57

B1 probe.py and stun_probe.py are reused unchanged. Their Git blob IDs at the tested baseline are dbe6a22f974cdc848fb86e105f19cff5ae781afd and 2de4b90427a4040168cdb1cc13bb746abf1e51f4. Historical root SHA256SUMS remains the bootstrap inventory.

## Orbot / Tor
Tor SOCKS does not support UDP ASSOCIATE (https://spec.torproject.org/socks-extensions). Orbot VPN mode is not evidence that UDP travels through Tor. Keep it off for the direct UDP baseline. Later test explicit TCP-over-Tor to an authorized reachable destination, or an onion transport; these exercise different topology/latency than direct international UDP. For actual UDP geography use consenting remote peers or a UDP-capable VPN as an explicitly distinct experimental route. Do not assume Tor changes circuits for every packet or that existing connections automatically migrate.
