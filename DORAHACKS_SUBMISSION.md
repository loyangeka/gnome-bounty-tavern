# DoraHacks BUIDL Submission — Gnome Tavern Hackathon

> Teks siap salin ke formulir BUIDL DoraHacks. Semua bukti di bawah
> dapat diverifikasi publik: realm live di Onyx testnet dan repo
> terbuka. Deadline submisi: 18 Dec 2026, 08:00 WIB.

---

## Project name

**Gnome Bounty Tavern**

## Tagline

An on-chain micro-bounty tavern on Gno.land — post a task, lock the
reward in the realm itself, and let the realm act as the escrow:
create → claim → fulfill → disburse, with no middleman and no
off-chain bookkeeping.

## Summary

Gnome Bounty Tavern is a Gno.land realm that runs a complete
micro-bounty board as a smart contract. A bounty creator posts a
task and attaches its reward in GNOT; the coins are locked in the
realm's own account. A guild member claims the bounty, delivers the
work, and submits a proof reference. The creator then releases the
locked reward to the worker with a single call. A bounty that is
still open can be cancelled by its creator for a full refund.

The full lifecycle:

```
CreateBounty ──► ClaimBounty ──► FulfillBounty ──► DisburseBounty
 (lock ugnot)     (one worker,    (submit proof)     (pay worker)
                   FCFS)
      │
      └──► CancelBounty ──► full refund to creator (only while OPEN)
```

Statuses form a strict state machine — OPEN → CLAIMED → FULFILLED →
COMPLETED, or CANCELLED from OPEN — and every illegal transition or
wrong actor aborts with a named panic. There are no silent failures
and no admin backdoors.

## Why it matters

Guilds, DAOs, and open-source communities constantly hand out small
tasks with small rewards, and the money movement is usually the
fragile part: spreadsheets, chat screenshots, and trust-me payouts.
Gnome Bounty Tavern collapses the whole flow into one realm whose
balance *is* the ledger: `TotalLocked()` always equals what the
realm owes, and it returns to 0 when every bounty settles. Payment
is verified, not trusted — `CreateBounty` sums the ugnot actually
attached to the call and rejects underfunded posts.

## Design highlights

- **Realm-as-escrow, minimal state.** One struct, one map, one ID
  slice, two counters. Nothing else to go wrong.
- **Caller security per the gno security guide.** Every mutating
  function requires a direct user call and derives identity from
  the previous caller, so an intermediary contract or an ephemeral
  `maketx run` realm cannot consume someone else's payment envelope
  or impersonate a worker. Creators cannot claim their own bounties.
- **Cheap, safe reads.** Payouts use the realm-send banker; balance
  checks are single-denom reads. The board renders natively for
  gnoweb (`Render("")` and `Render("bounty/<id>")`).

## Trust model (read this — it is deliberate)

**Creator = Release Evaluator.** Disbursement is the creator's
signature: the creator evaluates the submitted proof and alone
decides whether the reward is released. A creator who refuses to
release after delivery can strand a fulfilled bounty. This matches
the hackathon scope — guild-internal bounties between known
members — and an arbitration / timeout-release extension is the
named next step, not a hidden flaw.

Further honest limitations: single denomination (`ugnot`) only, and
no per-bounty deadline/expiry yet — open bounties live until claimed
or cancelled by their creator.

## Tests

Local suite, `gno test` with the official gno v1.8.0 toolchain:
**5/5 PASS**.

| Test | Covers |
| --- | --- |
| `TestFullLifecycle` | Create → claim → fulfill → disburse, with coin-movement assertions at every step |
| `TestCancelRefunds` | Cancel while OPEN refunds the full locked reward |
| `TestGuards` | Six abort cases: wrong actor / wrong state transitions |
| `TestCreateValidation` | Underfunded and invalid bounty creation is rejected |
| `TestRenderSmoke` | Board and detail rendering |

## On-chain proof (Onyx testnet, chain-id `onyx-1`)

The realm is deployed and was exercised end-to-end on-chain:

- **Realm:** `gno.land/r/g1ul7fk3xrsa4wmtq35te5snrevwmkwghscp2ncv/gnomebounty`
- **gnoweb (live board):**
  https://onyx.testnets.gno.land/r/g1ul7fk3xrsa4wmtq35te5snrevwmkwghscp2ncv/gnomebounty
- **Publisher:** `g1ul7fk3xrsa4wmtq35te5snrevwmkwghscp2ncv`
  (gnokey account `tavern-operator`)
- **Publish transaction:** `7D2oGEcjWQUImxnLEF5JPzRmbfrQK7LGFXCl/xY6AhQ=`
  at block height **1552006**

Live smoke test — bounty #1, "Design the tavern sign", 5 GNOT:

| Step | Transaction |
| --- | --- |
| Create (5 GNOT locked) | `Ja139aBQ/ygnlMc479VpBCGxhYNAFzeAIpvo5PRG+PY=` |
| Claim (worker `g1mr2xwaw9vyzzztdalqyl7sjghmekrehxpv6czy`) | `nclLVre+s8LjifVVh/N75IUsrpWS196ln1M7fFKvPGQ=` |
| Fulfill (proof submitted) | `z8haeiAwrbtL7XtSHvRkZ0aZW+3JF5DJ7eTnqqzzcgc=` |
| Disburse (reward released) | `MKmVQIsrWPEtcI/+P67nRxx/SEGAWH4p8WyE4OWYqIY=` |

Final on-chain state, re-verified 2026-12-02: the public board
shows bounty #1 as **COMPLETED**, **total locked: 0 ugnot**, and the
worker's balance reflects the 5 GNOT reward (minus its own gas).

One transparent note: the publish transaction carries the v1.0
source, whose board links use a stale path prefix (cosmetic only).
The repository carries the v1.1 fix; the test suite passes 5/5 on
the current source.

## Links

- **Repository (public):** https://github.com/loyangeka/gnome-bounty-tavern
- **Live realm on gnoweb:**
  https://onyx.testnets.gno.land/r/g1ul7fk3xrsa4wmtq35te5snrevwmkwghscp2ncv/gnomebounty

## Built with

Gno (gno.land) · gno v1.8.0 toolchain · GNOT on the Onyx testnet ·
gnoweb

## Team

Solo build — Eka Loyang (GitHub: `loyangeka`).
