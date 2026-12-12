# R01-B.5 — mobile to Wi-Fi and back

Date: 2026-12-12. Operator reports switching Android from mobile data to Wi-Fi, waiting, then returning to mobile data during a single run. Both screenshots show matching session checks and B.5. Reference revision cd9c8177d5b3e6380fcef605ed3fb72149d39685. Exact transition times and route addresses are not logged. No private endpoints, invitation tokens or fingerprints reproduced.

| Metric | PC | Android |
| --- | ---: | ---: |
| Planned / attempted | 6000 | 6000 |
| Sent | 6000 | 5980 |
| Matched pongs | 5667 | 5970 |
| Unmatched | 333 | 10 |
| Received unique pings | 5978 | 5675 |
| Measurement send errors | 0 | 20 |
| Control send errors | 0 | 7 |
| Deadline misses (250 ms RTT; excludes failed sends) | 333 | 37 |
| Skipped slots | 0 | 0 |
| Achieved send rate (Hz) | 50.0 | 49.833 |
| Readiness (ms) | 21.948 | 5925.795 |
| Elapsed including drain (ms) | 123000.592 | 123014.533 |
| RTT min (ms) | 14.348 | 1.448 |
| RTT median (ms) | 19.676 | 19.924 |
| RTT p95 (ms) | 33.720 | 34.705 |
| Slot lateness p95 (ms) | 0.179 | 2.137 |
| Peer DONE | true | true |
| Rejected packets | 0 | 0 |
| Status | INCOMPLETE | INCOMPLETE |

PC gap: from 32185.869 ms to 38818.851 ms, duration 6632.982 ms, recovered=true, initial=false. Detection emitted at 33191.110 ms. Android reported no gap of one second or more. Android 27 matched replies exceeded 250 ms (37 deadline misses minus 10 unmatched). Both peers completed the same session and observed DONE.

B.5 uses a fixed destination after initial READY; it answers authenticated PINGs from any valid source but matches PONGs only from the chosen route. The asymmetry and lower Android minimum RTT are consistent with Android reaching the PC over Wi-Fi while the PC continues sending to the prior mobile endpoint. Actual source endpoint changes and which network carried particular packets are not measured. No claim of successful path migration or exact physical outage duration. Next: explicit fresh challenge/response validation of newly observed endpoints, local route-change counters, and independent controlled endpoint-rebinding tests before physical migration trials.

SHA-256 of original screenshots retained privately:
- PC: 59597a4af78f1d6027faa2abdc2ba7c49dd74dba92294b25fb968df61729134f
- Android: 2b8e6c213ac5472e025ef11dea954fb7412bfbad1fadf118b638a59203921dcf
