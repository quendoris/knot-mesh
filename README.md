# KnotMesh

**No center. No owner. Just peers.**

[Русский](README.ru.md)

KnotMesh is an open research project exploring peer-to-peer communication without an obligatory application server, permanent administrator, or domain. The goal is replicated encrypted conversations and low-latency group voice, with temporary invitations and transport-independent identities. These are design goals, not capabilities of the current prototype.

## Current experiment: R01-B.1

Two endpoints exchange temporary public keys and literal network candidates out of band. Authenticated UDP probes measure whether a direct path exists. Optional STUN discovers the apparent IPv4 endpoint of the same socket; it does not relay messages. No chat, payload encryption, persistent identity, or production security guarantee yet.

```sh
cd research/R01-connectivity/B-global/B1
python -B probe.py --version
python -B -m unittest -v test_probe test_stun_probe
python -B probe.py --stun stun.l.google.com:19302 --stun-only --seconds 60
```

Use the working Python interpreter on each device; see the [experiment instructions](research/R01-connectivity/B-global/B1/README.md) for dependencies and Termux. STUN is explicit opt-in and discloses the source endpoint to the chosen server. Share invitations privately. Both instances must remain running during the exchange. No STUN flag means no external discovery. The Google endpoint is an example, not a required service.

## Evidence and boundaries

- [R01-A.2 LAN and WAN field evidence](research/R01-connectivity/B-global/B1/R01-field-evidence.md): authenticated LAN exchange observed; direct cellular attempt without verified public mapping unsuccessful.
- [Bootstrap verification](research/R01-connectivity/results/bootstrap-verification.json): 11 local tests passed for B.1, including a local STUN fixture, not a real NAT.
- [Research register](research/R01-connectivity/README.md)
- [Protocol sketch](protocol/invitations.md) and [limitations](docs/limitations.md)

No live invitations, secret keys, raw screenshots or personal network addresses belong in public results. Publish sanitized summaries, retain original evidence privately. This is a manually launched foreground experiment; no auto-start, resident service, or automatic router configuration.

The project is experimental and is not a substitute for an audited secure messenger.
