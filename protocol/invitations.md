# Invitation model — R01 and future work

R01 uses a temporary X25519 public key, nonce, expiration and address/port candidates in canonical JSON encoded as base64url. The two invitation byte strings bind the HKDF transcript; direction-specific HMAC keys authenticate probe packets. An authenticated response proves possession of the matching private key, conditional on authentic exchange of invitations. A matching public session check alone is not authentication. See the exact implementation in R01-B.1.

Future design separates temporary discovery identity, session keys and permanent user identity. One-time group admissions, durable replay protection, encrypted payloads and key rotation are not implemented. Public keys are not secrets; invitations expose network candidates and should be shared privately. No secure erasure claim.
