# RSA Readiness Plan

**What you do in the first 72 hours after a credible RSA break — decided before you need it.**

In late November 2026, a rumor began circulating that an AI lab had factored
a 2048-bit RSA key. As of this writing it is **unverified**: factoring is
provable in one line (publish the two primes), and nobody has. The public
record is RSA-896, factored in September 2026 by one engineer using AI as a
programming partner and a GPU fleet — an engineering result, not a new
algorithm, and its author says deployed RSA-2048 is unaffected.

This plan does not ask you to believe the rumor. It asks you to notice the
curve:

- **2009:** RSA-768 falls to a multi-year academic effort.
- **2026:** RSA-896 falls to one engineer, an AI pair-programmer, and rented
  GPUs, in ten days.

The distance between those two data points is the argument. RSA-1024 and
RSA-2048 are not broken today, as far as anyone has publicly proven — and
the cost of being ready is a few days of inventory work, while the cost of
starting from zero on the day a proof lands is a scramble measured against
everyone else's.

## The operating assumption

We run this plan on the assumption the rumor is **true**, while stating the
evidence plainly: today the evidence level is *rumor*. Standing down from a
high posture is cheap. Scrambling up from a low one, if it is true, is not.
Assumption and evidence are different columns, and this plan keeps them
separate throughout.

## What's in this repo

| File | What it is |
|---|---|
| [PLAN.md](PLAN.md) | The full plan: response levels, the five moves, the vendor escalation letter, and what **not** to touch |
| [tools/inventory-sweep.sh](tools/inventory-sweep.sh) | Move 1 as a runnable script: find every RSA touchpoint in your estate |
| [tools/route-census.sh](tools/route-census.sh) | Full-depth route census for static sites (every page, every depth, both URL forms) |
| [tools/nginx-pretty-urls.md](tools/nginx-pretty-urls.md) | A migration defect this plan's implementation uncovered — and the fix pattern |
| [examples/REGISTER.example.md](examples/REGISTER.example.md) | A real register from running this plan on our own eight-site estate, findings included |

## The five moves, in one breath

1. **Inventory** — find every place RSA still touches your systems.
2. **Classify** — by class (encryption, signatures, access keys, verification
   of others') and by how long the data must stay secret.
3. **Swap** — the no-regret replacements first: ECDSA/Ed25519 certs and keys,
   ES256 JWTs, hybrid post-quantum TLS.
4. **Crypto-agility** — one config value between you and the next migration,
   and a CI gate that fails the build when new RSA appears.
5. **Verify** — prove the swaps at the layer where behavior lives, and
   pre-stage the 72-hour runbook so a proof landing is an execution, not a
   planning meeting.

Response levels (rumor → credible claim → published proof) and the clock
attached to each are in [PLAN.md](PLAN.md).

## What this plan deliberately does not touch

SHA-256 and AES are different primitives. Nothing about factoring threatens
them (a quantum Grover speedup would still leave SHA-256 at ~2¹²⁸). If your
hashes and symmetric crypto are modern, they stay.

## License

MIT. Use it, fork it, ship it inside your own runbook. If it saves you a
weekend someday, it did its job.
