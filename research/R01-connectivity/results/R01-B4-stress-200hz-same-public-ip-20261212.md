# R01-B.4 — physical 200 Hz trial, same observed public IP

Date: 2026-12-12. Two operator-provided screenshots, Linux PC and Android Termux. B.4 output, matching session checks, nominal 120-second measurement. PC output includes the preceding 50 Hz evidence file from commit 608edacc5c6bf34325b785fc035916b9567064ae; exact checkout and command lines are not shown. Reference B.4 implementation: 6c6e2290e0bc7ec27da00cd15b5022606b7e5624.

Topology caution: Android displays a Wi-Fi icon rather than the prior 4G indicator. Both invitations encode the same public IPv4 address with different ports, as verified by decoding the candidate prefixes locally. This is consistent with a shared NAT/hairpin path. The actual path and network configuration are not independently established. Do not classify this trial as a different-network mobile WAN measurement. Actual addresses, ports, tokens and session fingerprint are omitted.

| Metric | PC | Android |
| --- | ---: | ---: |
| Planned | 24000 | 24000 |
| Attempted | 24000 | 23993 |
| Sent | 24000 | 23993 |
| Skipped slots | 0 | 7 |
| Achieved send rate (Hz) | 200.0 | 199.942 |
| Matched pongs | 24000 | 23993 |
| Unmatched | 0 | 0 |
| Received unique pings | 23993 | 24000 |
| Deadline misses (250 ms RTT) | 0 | 0 |
| Nominal window (ms) | 120000 | 120000 |
| Elapsed including drain (ms) | 123001.344 | 123032.592 |
| Readiness (ms) | 3.009 | 9164.918 |
| RTT min (ms) | 0.934 | 1.046 |
| RTT median (ms) | 2.930 | 3.074 |
| RTT p95 (ms) | 3.745 | 3.819 |
| Slot lateness p95 (ms) | 0.169 | 0.286 |
| Peer DONE | true | true |
| Send errors | 0 | 0 |
| Control send errors | 0 | 0 |
| Rejected packets | 0 | 0 |
| Status | PASS | INCOMPLETE |

Combined 47993 matched of 47993 sent, 48000 planned; seven local skipped slots, 0 unmatched. The peer receive counts equal the opposite sender's actual sends. 95986 request/reply datagrams accounted for, excluding control messages. No universal loss-free claim. Android INCOMPLETE is explained by skipped slots under the existing strict acceptance rule. RTT is not one-way voice latency. The 61-byte probe datagrams do not exercise realistic media bandwidth.

Next: repeat unchanged B.4 at 200 Hz with phone Wi-Fi off, mobile data on, distinct-network topology and Orbot off; generate fresh invitations after selecting networks. Compare full counters and avoid attributing RTT changes to pacing across different topologies. Later isolate sustained duration, payload size and route interruption.

Evidence SHA-256 (originals retained privately):
- PC: eb52db1be44baa758c2b9f3336ad0402b776b3b7ef6f36972bcc656eb952491e
- Android: df4730387c1d61e1fa3377f7939f5d36d571e4587f3b113fd505b97a2084595e
