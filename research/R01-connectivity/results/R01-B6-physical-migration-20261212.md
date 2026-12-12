# R01-B.6 — physical authenticated endpoint migration

Date: 2026-12-12. Two operator-supplied screenshots, Linux PC and Android Termux. B.6 and matching session checks are visible; experiment follows the proposed network-transition trial, but exact physical interface transition times and actual selected endpoints were not logged. Reference revision 1dc8459a33716033a3cd25afe6f5ca9311bd48ee. No addresses, ports, invitation tokens or session fingerprint reproduced.

| Metric | PC | Android |
| --- | ---: | ---: |
| Planned / attempted | 6000 | 6000 |
| Sent | 6000 | 5971 |
| Matched pongs | 5821 | 5848 |
| Unmatched | 179 | 123 |
| Received unique pings | 5893 | 5897 |
| Measurement send errors | 0 | 29 |
| Control send errors | 0 | 0 |
| Deadline misses (250 ms RTT; excludes failed sends) | 185 | 130 |
| Skipped slots | 0 | 0 |
| Achieved send rate (Hz) | 50.0 | 49.758 |
| Readiness (ms) | 24.123 | 14919.127 |
| Elapsed including drain (ms) | 123000.343 | 123014.110 |
| RTT min (ms) | 1.857 | 1.871 |
| RTT median (ms) | 22.649 | 22.918 |
| RTT p95 (ms) | 53.934 | 51.651 |
| Slot lateness p95 (ms) | 0.176 | 2.137 |
| Path probes | 2 | 0 |
| Path changes | 2 | 0 |
| Timely pong gaps >= 1 s | 0 | 0 |
| Peer DONE | true | true |
| Rejected packets | 0 | 0 |
| Status | INCOMPLETE | INCOMPLETE |

PC PATH_CHANGED local offsets: 21476.847 ms (index 1), 33141.886 ms (index 2). Interval between selections 11665.039 ms; not a migration duration. Two challenge-confirmed endpoint changes occurred within one authenticated probe session. Both peers observed DONE, no additional invitation exchange reported. No proof that endpoint 2 equals the original endpoint, or that the two changes correspond exactly to specific interface switches. No >=1-second gap does not imply uninterrupted delivery. Combined 11971 successful local sends, 11669 matched, 302 unmatched, 29 failed sends, 13 matched replies exceeding 250 ms. B.5 had a 6632.982 ms PC gap in a different run; conditions are not controlled identically, so no causal speedup estimate. No general security or production E2EE claim. B.6 authenticates packets using HMAC with session-specific directional keys, not a digital signature.

SHA-256 of supplied original screenshots (private):
- PC: 39cbe8f7177c878872b01f3d499ee66775a3310b185f3bbe7ec0995746da52d3
- Android: 7b57db16d7eb81803ac8fc64725ff8541efdf7070791969539b4de7fee7ec11e
