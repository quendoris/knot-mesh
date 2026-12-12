# R01-B.4 — physical 200 Hz mobile WAN stress trial

Date: 2026-12-12. Operator confirms mobile data; Android screenshot shows 4G and the command options --stun stun.cloudflare.com:3478 --seconds 120 --interval-ms 5 --clipboard off. Both devices show B.4 and matching session checks. PC command line and exact checkout SHA are not visible. Reference implementation: 6c6e2290e0bc7ec27da00cd15b5022606b7e5624. No participant addresses, invitations or session fingerprint reproduced.

| Metric | PC | Android |
| --- | ---: | ---: |
| Planned | 24000 | 24000 |
| Attempted | 24000 | 23999 |
| Sent | 24000 | 23999 |
| Skipped slots | 0 | 1 |
| Achieved send rate (Hz) | 200.0 | 199.992 |
| Matched pongs | 23983 | 23982 |
| Unmatched | 17 | 17 |
| Received unique pings | 23999 | 23983 |
| Deadline misses (250 ms RTT) | 17 | 17 |
| Nominal window (ms) | 120000 | 120000 |
| Elapsed including drain (ms) | 123001.222 | 123017.986 |
| Readiness (ms) | 22.436 | 5070.025 |
| RTT min (ms) | 14.157 | 14.028 |
| RTT median (ms) | 17.879 | 18.341 |
| RTT p95 (ms) | 35.832 | 35.796 |
| Slot lateness p95 (ms) | 0.172 | 0.578 |
| Peer DONE | true | true |
| Send errors | 0 | 0 |
| Control send errors | 0 | 0 |
| Rejected packets | 0 | 0 |
| Status | INCOMPLETE | INCOMPLETE |

Combined: 47965/47999 matched (99.9292%), 34 unmatched, one skipped local slot. All observed matched replies were within 250 ms, since deadline misses equal unmatched counts. Aggregate counters are consistent with 17 PC requests not observed by Android and 17 replies to Android-originated requests not matched at Android. No sequence-level trace or location of fault is established. Same directional pattern as previous 50 Hz mobile trial, but two samples do not establish causal load dependence. RTT p95 remained near 36 ms at nominal 200 Hz; prior 50 Hz sample was near 33 ms. No one-way or media latency conclusion. No universal availability guarantee.

Evidence SHA-256 (original screenshots retained privately):
- PC: b4a4d72dcc5e219a3a61ab537d1906b93dadead985a6abdc93734c82dca8a0d3
- Android: 60c4ad3518dd6b2d94ba372ede87748de99dbabfbb1593c14e15c4583c4304d9

## Next controlled interruption baseline (not run)

Use unchanged B.4, both peers --seconds 120 --interval-ms 20, explicit Cloudflare STUN, fresh invitations, initial phone Wi-Fi off and mobile data on. After both display measurement started, wait approximately 30 s; turn mobile data off on Android for approximately 10 s, then on again, leaving both processes running and Wi-Fi off. Record approximate interruption times, both final JSON reports, and any Android process/network errors. Do not exchange new invitations mid-test. Separately repeat with a deliberate mobile-to-Wi-Fi transition, not combined with the first test. B.4 has no active route migration and only aggregate counters; a successful post-interruption exchange cannot be timed precisely from these logs, and an unsuccessful trial does not prove recovery is impossible. Next instrumentation should add per-window statistics and authenticated path revalidation, then extend duration. No acceptance criteria changed retrospectively.
