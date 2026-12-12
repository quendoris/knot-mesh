# R01-B.4 — repeat 50 Hz field trial; interruption unconfirmed

Date: 2026-12-12. Two operator-provided screenshots, Linux PC and Android Termux. Android shows 4G at the end, both show B.4 and matching session checks. This follows the proposed interruption experiment, but the operator has not yet explicitly confirmed whether or when mobile data was disabled. No time-resolved packet or network transition log is available. Command lines and exact checkout SHA are not visible. B.4 reference implementation: 6c6e2290e0bc7ec27da00cd15b5022606b7e5624. Private addresses, invitations and fingerprint omitted.

| Metric | PC | Android |
| --- | ---: | ---: |
| Planned | 6000 | 6000 |
| Attempted | 6000 | 6000 |
| Sent | 6000 | 6000 |
| Skipped slots | 0 | 0 |
| Achieved send rate (Hz) | 50.0 | 50.0 |
| Matched pongs | 5998 | 5998 |
| Unmatched | 2 | 2 |
| Received unique pings | 6000 | 5998 |
| Deadline misses (250 ms RTT) | 2 | 2 |
| Nominal window (ms) | 120000 | 120000 |
| Elapsed including drain (ms) | 123000.494 | 123008.211 |
| Readiness (ms) | 29.439 | 16423.858 |
| RTT min (ms) | 14.415 | 14.838 |
| RTT median (ms) | 18.959 | 18.516 |
| RTT p95 (ms) | 30.587 | 29.839 |
| Slot lateness p95 (ms) | 0.187 | 1.372 |
| Peer DONE | true | true |
| Send errors | 0 | 0 |
| Control send errors | 0 | 0 |
| Rejected packets | 0 | 0 |
| Status | INCOMPLETE | INCOMPLETE |

Combined 11996/12000 matched (99.9667%), zero skipped slots. The directional aggregate discrepancy is identical to the earlier 50 Hz trial. All observed replies were within 250 ms. A complete 10-second outage during the measurement window would be inconsistent with these counters at the observed 50 Hz rate under ordinary direct delivery assumptions. Do not claim outage survival, route migration, or measured recovery time. Clarify operator action before classification. A future time-resolved instrument should report per-window send/receive counters, age of last authenticated response, outages and recovery without changing the historical B.4 implementation. Separate controlled interruption from network migration tests.

SHA-256 of original supplied screenshots, retained privately:
- PC: de7047b79491fe54a1d73047953ed6225252c7ab83c4885da28ce6f21ebdc5fc
- Android: 682b491a98946ea4a5971db477716373f0c3544c860c216a15348d98705d02fb
