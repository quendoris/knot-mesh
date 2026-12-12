# R01-B.4 — interruption and resumed communication

Date: 2026-12-12. Operator confirms previous repeat did not include mobile-data interruption and this new trial did. Both screenshots show matching session checks; Android shows 4G at the end. The earlier unconfirmed trial remains immutable, and is now classified as an uninterrupted repeat. Reference B.4 implementation: 6c6e2290e0bc7ec27da00cd15b5022606b7e5624. No participant addresses, ports, invitations or fingerprints reproduced.

| Metric | PC | Android |
| --- | ---: | ---: |
| Planned / attempted | 6000 | 6000 |
| Sent | 6000 | 5329 |
| Measurement send errors | 0 | 671 |
| Control send errors | 0 | 9 |
| Matched pongs | 5326 | 5326 |
| Unmatched | 674 | 3 |
| Received unique pings | 5329 | 5336 |
| Deadline misses (250 ms RTT, excluding send failures) | 674 | 3 |
| Skipped slots | 0 | 0 |
| Achieved send rate (Hz) | 50.0 | 44.408 |
| Readiness (ms) | 27.408 | 12401.472 |
| Elapsed including drain (ms) | 123000.559 | 123012.981 |
| RTT min (ms) | 15.573 | 15.380 |
| RTT median (ms) | 19.912 | 20.107 |
| RTT p95 (ms) | 29.279 | 30.081 |
| Slot lateness p95 (ms) | 0.204 | 1.030 |
| Peer DONE | true | true |
| Rejected packets | 0 | 0 |
| Status | INCOMPLETE | INCOMPLETE |

All 12000 scheduled slots attempted. Combined 11329 accepted local sends, 10652 matched, 677 unmatched, 671 failed sends. All observed matched replies met 250 ms. At 20 ms per slot, 671 send failures represent 13.42 seconds of scheduled slots, not measured contiguous outage duration. Both peers observed authenticated DONE, consistent with resumed communication under the same session after operator interruption. No new invitation was reported. Actual outage start/end, endpoint continuity, route migration and recovery latency remain unmeasured. B.4 responds to authenticated pings from new sources but matches pongs only from its fixed route, and does not actively revalidate or switch paths. This is not a migration result.

Evidence SHA-256 (original screenshots retained privately):
- PC: df18be6bf886d5ae20de0e6b11592223f4909791892fdb4dc4e67974fc68ac21
- Android: 09bfa469ab8665ff85b70425421282a11c5a611f29a3c6b76a3563b17d775c79
