# R01-B.5 — time-resolved liveness

B.4 fixed-route transport, B.3 invitation and packet format unchanged. Use B.5 on both peers. No new dependencies, background workers or system settings. A timely reply is an authenticated PONG from the selected route, matching a pending request and measured RTT <=250 ms. During the local nominal send window, an interval of at least one second without such a reply is reported as NO_TIMELY_PONG. The next timely reply emits TIMELY_PONG_RESUMED. Initial gaps and gaps still open at the end are marked separately. The final JSON contains timely_pong_gaps with from_ms, to_ms, duration_ms, recovered, initial; no addresses or tokens in telemetry. Times are local monotonic offsets, not synchronized clocks. Duration is between observed replies (or the start/end of the window), not the measured physical outage duration or exact recovery latency. The one-second threshold is diagnostic, not a voice-quality target. Shorter interruptions are not reported as gaps. Drain responses do not alter the liveness timeline. Console logging itself can affect scheduling. B.4 aggregate counters and strict PASS criterion retained. deadline_misses_250ms excludes local failed sends and skipped slots.

Run from repository root:
    python -B research/R01-connectivity/B-global/B5/probe.py --stun stun.cloudflare.com:3478 --seconds 120 --interval-ms 20 --copy

Termux: existing private interpreter and --clipboard off instead of --copy. Fresh invitations; initial Android mobile data on, Wi-Fi off. After both confirm, wait ~30 s, disable mobile data ~10 s, restore it without restarting either process. Record live LIVENESS lines and both final JSONs. Then separately repeat with a deliberate switch from 4G to Wi-Fi, Wi-Fi on before disabling mobile data if possible. No migration claim if selected route changes; B.5 does not actively revalidate, refresh STUN during exchange, or switch endpoints. A network change may leave the session unreachable. No real B.5 field observation yet.

## Local validation
    cd research/R01-connectivity/B-global/B5
    python -B -m unittest -v test_probe

2/2 passed on Linux container. Deterministic test covers timely/late reply and censored terminal gap. Synthetic test uses two loopback UDP sockets in threads, fixed test keys, and 1.6 s injected outbound send errors at one peer. Both recorded recovered gaps (1620.009 and 1620.080 ms), matched 170 pongs each, observed DONE; 80 local measurement send errors on interrupted side, 80 unmatched on other side. Neither passed strict all-packets criterion. This is not a physical network outage, NAT migration or handshake test.

SHA-256:
- probe.py: b2a892ffd81148401ce5106e35609c9a104ba36f869c9584a1589466b2ba3e32
- telemetry.py: a9cb58a9f3ed5b52b3689caa7ada2a399fad65899897bd1a7e896d961cea774d
- test_probe.py: f321cb1845bf2629ab4009578c2eab741e394ce903c490574e270d812339dd2d

## Future media privacy research (not implemented)
Direct low-latency peer UDP does not hide endpoints, timing, call duration or traffic existence from an observer with suitable visibility. Content confidentiality and traffic-analysis resistance are distinct goals. Tor is a low-latency anonymity network, not a high-latency mixnet; global correlation resistance is not assumed. Consider fixed-duration, fixed-size encrypted voice datagrams, Opus CBR or padding inside the encrypted payload, and continuous transmission including silence (no DTX) as an optional research mode. Size and timing need separate tests. Constant-size packets do not hide call existence or guarantee anonymity; adaptive rate changes can reveal network state, and padding/continuous traffic cost bandwidth and energy. Do not promise cost-free metadata protection or claim codec selection is final. Sources: RFC 6716 sections 2.1.7–2.1.8; RFC 7587 sections 3.1.2–3.1.3, 5; RFC 6562. See https://datatracker.ietf.org/doc/html/rfc7587 .
