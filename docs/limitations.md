# Current boundaries

- No universal serverless NAT traversal: at least one reachable path or external exchange is necessary. STUN may discover an endpoint that is not reachable by the peer.
- No mandatory STUN: strict mode remains separate. B.1 does not implement ICE, STUN keepalive or migration.
- Tor is not a raw UDP transport. Future TCP experiments and controlled network impairment are distinct from direct UDP field measurements.
- Authenticated synthetic ping/pong only, not encrypted application traffic; no production security audit.
- RTT includes application scheduling; aggregate missing replies are not a calibrated packet loss measurement. The 50 ms voice target is not established.
- Current Python implementation tested on Linux and in R01-A.2 on Android/Termux; B.1 physical tests pending. Native cross-platform distribution is a future goal.
- No resident daemon, no automatic router or firewall changes. Ctrl+C closes the experiment's sockets; global Super+C is a future integration requirement, not an existing guarantee.
- The original screenshots remain private. Report only sanitized summaries, never invitations or public/private device addresses.
