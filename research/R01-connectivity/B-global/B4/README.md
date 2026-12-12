# R01-B.4 — absolute-slot pacing

Research direction: expand the conditions under which communication can survive, not merely catalog failures. Treat DNS, address families, discovery, path availability, transport and application deadlines as separate failure domains. Future route recovery must preserve authenticated identity and never silently downgrade security. No new discovery service, transport, relay, route migration or media scheduling is implemented in B.4.

B.4 reuses B.3 invitation, STUN waiting and authenticated packet code; both ends should use B.4. No new dependencies. History unchanged. Each local measurement window uses a monotonic nanosecond clock and absolute slots, with no replay of skipped slots. Only the latest eligible slot is attempted; this is not a strict minimum interpacket-spacing guarantee. On completion, DONE is sent repeatedly and the socket drains for 3 to 15 seconds. Readiness and drain are outside the nominal send window.

Accounting:
- planned = attempted + skipped_slots
- attempted = sent + send_errors (measurement sends only)
- sent = matched_pongs + unmatched
- deadline_misses_250ms = unmatched + matched replies above 250 ms.
- control_send_errors separate from measurement errors.
- achieved_send_rate_hz = successful send count / nominal window duration.
- slot_lateness_ms_p95 measures lateness within attempted slots only; skipped slots reported separately.
- elapsed_including_drain_ms includes drain and is not the send-window duration.
PASS requires all planned sends attempted and matched, at least one response and peer DONE. It does not require zero late replies or zero control errors. A skipped slot or unmatched reply may lead to INCOMPLETE while the link still functions. The responder and measurement are not synchronized by a shared clock.

Run from repository root:
    python -B research/R01-connectivity/B-global/B4/probe.py --stun stun.cloudflare.com:3478 --seconds 120 --interval-ms 20 --copy

Termux: use the existing private interpreter and --clipboard off instead of --copy. Repeat with --interval-ms 5 on both devices. Use new invitations each run. Physical B.4 evidence pending. No port forwarding, no changes to system settings. HMAC probe packets have no user data and are not encrypted. STUN explicitly contacts an external service.

## Local verification
    cd research/R01-connectivity/B-global/B4
    python -B -m unittest -v test_probe

2 tests passed (six deterministic slot cases and two independent process pairs at 50/200 Hz, 5 s each, with 0.4 s input skew). 50 Hz: 250/250 matched per endpoint, no skipped slots. 200 Hz: 991/991 and 1000/1000 matched; 9 skipped slots on the first endpoint; status INCOMPLETE/PASS respectively, both saw DONE, no unmatched or 250 ms deadline misses. Total 2491 matched of 2491 sent, 2500 planned. Tests permit up to 5% skipped slots in this non-real-time container; passing tests does not mean every trial meets the strict PASS status. No WAN or synthetic NAT load test in this revision.

SHA-256:
- probe.py: 38430230bd8de06b5c387241d514a3090b46ab02497f1a2688a74b5fade85bba
- test_probe.py: 59e8314193078c417c954b8a5bc2e5b0717f7f71827dffb35d6872c783b1bdd8

B.3 dependency Git blob: d8e85b7aa64547b2c48a849d2ae8033d09e86441. Root SHA256SUMS remains the historical bootstrap inventory.
