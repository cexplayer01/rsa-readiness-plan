# Worked example: a real register

This is the register produced by running Moves 1–2 of the plan on a real
estate: eight production sites on one VPS (seven public domains plus an
auth subdomain), a functions tier, transactional email via a hosted
provider, and developer access by SSH. Findings are real; a few
infrastructure specifics (container names, the host's address) are
generalized. Register built 2026-11-30, operating posture Level 1.

| # | Touchpoint | Class | Finding (measured) | Level 1 action | Status |
|---|---|---|---|---|---|
| 1 | TLS certs — seven domains | Signatures, ours | RSA **4096**, Let's Encrypt via Traefik ACME default key type | Switch ACME key type to ECDSA (`keytype=EC256` in the proxy's resolver args) | ✅ Done — resolver set + forced reissue one domain at a time; final sweep: all seven serve EC 256-bit, HTTP 200. Lesson bought on the way: recreating the proxy container dropped its dynamic app-network attachments and took three backends down ~15 min; re-attach every app network after any proxy recreate (stop/start cycles are safe) |
| 2 | TLS certs — two more domains | Signatures, **not ours** | First sweep said "RSA 2048" — an artifact: those domains aren't in the proxy's cert store, so loopback probes were served its self-signed *default* cert. Measured publicly, both already serve **ECDSA 256** (one still DNS-hosted at the old platform; one a SaaS custom domain) | None — vendor/platform class | ✅ Corrected + closed |
| 3 | VPS sshd host key | Access keys | Server offered ECDSA + Ed25519 + **RSA** host keys; clients verified to negotiate Ed25519 first | Remove the RSA host key (keep the file), config-test, reload, prove a fresh connection | ✅ Done — keyscan now offers only Ed25519 + ECDSA |
| 4 | SSH client/access keys | Access keys | Ed25519 only, everywhere checked | None | ✅ Compliant |
| 5 | JWTs we issue | Signatures, ours | **No first-party RS256/PS256 in the source tree** (sweep excluding `node_modules`). Session JWTs from our auth provider are HS256 (symmetric — not factoring-exposed) | None | ✅ Compliant |
| 6 | JWTs we verify (OAuth IdP tokens) | Verification of others' | RS256 — the IdP's keys and migration; our verifiers also accept ES256 | Record only | ✅ Recorded |
| 7 | Payment webhooks | Verification of others' | HMAC-SHA256 — not RSA | None | ✅ Compliant |
| 8 | DKIM — two sending domains | Signatures, vendor's keys | Configured via **delegated selectors** (CNAMEs to the mail provider); keys measured at the provider's targets: **RSA-2048** | None available — provider holds the keys; recorded as vendor class | ✅ Recorded |
| 9 | PGP/GPG | — | None in the estate; no release signing | None | ✅ Compliant by absence |
| 10 | Code-hosting account keys | Access keys | API check: **no SSH keys registered** on the account; access is token-based | None | ✅ Compliant by absence |
| 11 | Hybrid PQ key exchange | Encryption in transit | Server stack negotiates **X25519MLKEM768 by default** (current Go TLS stack); no disabling configuration present in the proxy's static or dynamic config | None | ✅ On (config-layer proof; a live-handshake capture is still owed — see method notes) |

## What the register says, in one paragraph

The exposure was concentrated and boring — which is what you want. No RSA
in keys, tokens, or code. The whole surface was: the certificates (one
setting + a forced reissue, done), one legacy sshd host key (one edit,
done), and the mail provider's DKIM keys (theirs to migrate, ours to
record). Nothing
long-lived is *encrypted to* RSA anywhere in the estate, so the
harvest-now-decrypt-later exposure runs only through TLS key exchange —
already elliptic-curve, and hybrid post-quantum by platform default.

## Method notes (so your sweep doesn't repeat our mistakes)

- **Proxied workstations can't do direct TLS checks.** `openssl
  s_client` ignores HTTP proxy settings; run cert checks on the server
  itself (loopback + SNI).
- **Parse DNS answers properly.** A naive grep over a DNS-over-HTTPS
  response matches the authority-section SOA and "finds" DKIM on every
  selector. Check the `Answer` array for `v=DKIM1` — and check CNAME
  delegation, or you'll miss provider-held keys entirely (we did, once).
- **Exclude `node_modules` from source greps,** or your findings are a
  library's own test files.
- **A negative needs the right query.** "No DKIM at the usual selectors"
  and "the account has no SSH keys" are different kinds of answers; the
  second came from the provider's API, not from failing to find files.
- **Beware the default certificate.** Probing a TLS terminator by
  loopback+SNI for a domain it holds no cert for returns its self-signed
  *default* cert — which here was RSA-2048 and briefly entered this
  register as a finding against two domains that were, publicly, already
  ECDSA. If a measured cert's issuer is the terminator's own name, you
  measured the fallback, not the domain.
