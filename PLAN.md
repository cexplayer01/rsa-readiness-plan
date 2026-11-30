# The RSA Readiness Plan

## What is actually known

- A rumor that an AI lab factored RSA-2048 is circulating (late Nov 2026).
  It is **unverified**. Factoring is provable in one line — publish the two
  primes of the RSA-2048 challenge number — and nobody has.
- The public factoring record is **RSA-896** (September 2026): one engineer,
  AI used as a programming partner to port classical factoring software
  (CADO-NFS) to GPUs, ~2,048 GPUs, ten days. The author states deployed
  RSA-2048 is unaffected. RSA-1024 also remains unfactored publicly.
- A group of 21 senior cryptographers (the Cryptography Incident Review
  Group, cirg.org) formed on Nov 29, 2026 to track exactly this class of
  claim — follow primary sources like that, not the re-report cascade.
- NIST finalized the post-quantum standards (FIPS 203/204/205) in August
  2024, and NSA's CNSA 2.0 already carries dated migration deadlines. The
  migration path exists and is standardized; what is scarce on the day a
  proof lands is *time*, not knowledge.

## Plan against the curve, not the headline

RSA-768 fell in 2009 to a multi-year academic effort. RSA-896 fell in 2026
to one engineer plus AI plus rented compute in ten days. The inputs that
changed are engineering leverage and GPU economics, and both keep moving.
You do not need to predict the date RSA-2048 falls. You need your estate to
be a two-week project instead of a two-quarter one, starting from an
inventory you already have.

## Response levels

Evidence and posture are separate columns. Posture may run ahead of
evidence; it may never be *reported* as evidence.

### Level 0 — Rumor (where the evidence stands today)

Triggers: unverified claims, however loud. Actions: build the inventory
(Move 1) and the register. No production changes are forced by a rumor —
but nothing stops you adopting a higher posture voluntarily.

### Level 1 — Credible claim (the posture this plan adopts now)

Triggers: a named institution stands behind the claim, **or** RSA-1024 is
factored publicly, **or** a challenge factor is published for any key
≥1024 bits. Actions, on a **two-week clock**:

- Freeze all *new* RSA deployments (certs, keys, token signing).
- Execute the no-regret swaps (Move 3) for everything in the 5+-year
  secrecy class first.
- Send the vendor letter (Move 3) with a deadline; record non-answers in
  the register — a vendor who cannot answer is a finding.

### Level 2 — Proof

Trigger: the factors are published, or a lab/NIST/CISA statement confirms
a practical break. Actions, on a **72-hour clock**, revoke-first:

1. Rotate in the order: access keys → token-signing keys → certificates.
2. Revoke before you reissue where the system allows it; a revoked RSA
   credential is a closed door even before its replacement exists.
3. Force re-authentication where sessions ride on RSA-signed tokens.
4. Announce to your users what changed and what they must do — once,
   plainly, with the action they need to take.

The runbook for Level 2 is written and rehearsed at Level 1 (Move 5), so
Level 2 is an execution, not a planning meeting.

## Move 1 — Inventory

Find every RSA touchpoint. The sweep (also in
[tools/inventory-sweep.sh](tools/inventory-sweep.sh)):

```bash
# Certificates your servers present (run where direct TLS works)
for d in example.com app.example.com; do
  echo | openssl s_client -connect $d:443 -servername $d 2>/dev/null \
    | openssl x509 -noout -text | grep -E 'Signature Algorithm|Public-Key'
done

# Source code: RSA algorithm identifiers, key blocks, legacy SSH
rg -n "RS256|PS256|ssh-rsa|rsa-sha2|BEGIN RSA|RSA_PKCS1|createSign\('RSA" \
   --glob '!node_modules' .

# SSH surface
ls ~/.ssh/*.pub; ssh-keygen -l -f ~/.ssh/*.pub   # what are YOUR keys?
sshd -T | grep -i hostkey                        # what does the server offer?

# Tokens you issue or verify: decode a sample header
echo "$TOKEN" | cut -d. -f1 | base64 -d 2>/dev/null   # look for "alg":"RS256"
```

Do not forget the quiet places: DKIM selectors in DNS (check the
*delegated* selectors too — a CNAME means the provider holds the key),
CI/CD deploy keys, code-signing keys, VPN certificates, embedded/IoT
credentials, and the keys *other people's systems* use to talk to you.

## Move 2 — Classify

Every register row gets two labels:

**Class** — *Encryption to RSA* (the dangerous one: recorded ciphertext is
already gone if the data must outlive the key), *Signatures, ours*
(forgery risk), *Access keys* (SSH/API), *Verification of others'*
(their migration, your record-keeping).

**Secrecy lifetime** — *Ephemeral* (sessions, tokens: hours), *1–5 years*
(business records), *5+ years* (health, legal, identity, archives — and
anything an adversary would record today to decrypt later:
harvest-now-decrypt-later is the named driver for this row). The 5+ row
migrates first, at every level.

## Move 3 — Swap

The no-regret list (each is a setting, not a project):

- **Certificates:** ECDSA (EC256) from your ACME provider — for Traefik,
  one resolver argument: `--certificatesresolvers.letsencrypt.acme.keytype=EC256`.
- **SSH:** Ed25519 user keys; remove RSA host keys from `sshd` once your
  clients are verified to negotiate Ed25519/ECDSA (prove it with a verbose
  connect *before* you change the server).
- **JWTs:** ES256 if you issue; if your IdP issues, it is their setting —
  the major IdPs support ES256; ask and record the answer.
- **TLS key exchange:** hybrid post-quantum (X25519MLKEM768) — current Go,
  OpenSSL 3.5, Chrome, and Cloudflare-class stacks negotiate it by default;
  verify yours does and record the proof.
- **Client hardening, pre-staged** (enable at Level 2): SSH configs that
  drop `ssh-rsa` / `rsa-sha2` host and public-key algorithms.

**The vendor letter.** Send it in writing; record answers *and*
non-answers in the register:

1. What in your service still depends on RSA on our behalf?
2. What is your dated migration plan, including hybrid post-quantum TLS?
3. What do you do in the first 72 hours after a published break?

## Move 4 — Crypto-agility

- One configuration value selects each algorithm (cert key type, token
  signing alg, SSH key type). If changing algorithm means editing code,
  that is the defect to fix now.
- A CI gate that fails the build when new RSA appears:

```bash
# fail if a new RSA touchpoint lands in the tree
if rg -n "RS256|PS256|BEGIN RSA PRIVATE KEY|ssh-rsa" --glob '!node_modules' .; then
  echo "New RSA touchpoint: register it or remove it."; exit 1
fi
```

## Move 5 — Verify

- Verify at the layer where behavior lives: the served certificate (not
  the config that should have produced it), a fresh SSH connection (not
  the sshd config), a decoded production token (not the library default).
- Census your public surface after changes — every page, every depth,
  every URL form your platform treats as canonical.
- Pre-stage the Level 2 runbook: the rotation order, the owners, the
  rollback for each step, and the user-facing notice drafted. Rehearse it
  once on a non-production slice.

## What not to touch

SHA-256 and AES are not factoring problems. A quantum Grover speedup
leaves SHA-256 at ~2¹²⁸ work — your hashes, HMACs, and symmetric ciphers
stay exactly as they are. Anyone selling you a hash migration on the back
of an RSA rumor is selling, not informing.

## If the rumor is false

Then you own: a complete cryptographic inventory, modern defaults, one
config value between you and the next migration, and a rehearsed 72-hour
runbook. That is the correct posture for the decade regardless — the
curve in the first section does not depend on the rumor being true.
