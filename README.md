# Gnome Bounty Tavern

An on-chain micro-bounty & guild realm for **Gno.land**, built for the
**Gnome Tavern Hackathon** (DoraHacks, $20,000 GNOT pool, deadline
18 Dec 2026 08:00 WIB).

Post a micro-task, lock the reward in the realm itself, let a guild
member claim and deliver it, and release the payout with one call —
no middleman, no off-chain bookkeeping. The realm is the escrow.

## The lifecycle

```
CreateBounty ──► ClaimBounty ──► FulfillBounty ──► DisburseBounty
 (lock ugnot)     (stake claim)    (submit proof)     (pay worker)
      │
      └──► CancelBounty ──► full refund to creator (only while OPEN)
```

| Step | Who | What happens |
|---|---|---|
| `CreateBounty(title, reward)` | anyone | Attaches ≥ `reward` ugnot to the call; coins land in the realm account and are locked. Returns the bounty ID. |
| `ClaimBounty(id)` | a guild member | Stakes their claim on an OPEN bounty. One worker per bounty, first come first served. Creator cannot self-claim. |
| `FulfillBounty(id, proof)` | the worker | Submits a proof reference (link/hash) and marks the bounty ready for release. |
| `DisburseBounty(id)` | the creator | Releases the locked reward to the worker via the realm banker. |
| `CancelBounty(id)` | the creator | Only while OPEN; refunds the full locked reward. |

Read paths: `Render("")` renders the tavern board for gnoweb,
`Render("bounty/<id>")` one bounty in detail, plus `GetBounty(id)`,
`TotalLocked()` and `BountyCount()` for queries.

## Architecture highlights

- **Realm-as-escrow, minimal state.** One struct, one map, one ID
  slice, two counters. `totalLocked` is the realm's entire liability
  ledger: every ugnot the realm owes is accounted by it, and it
  returns to 0 when all bounties settle.
- **Payment is verified, not trusted.** `CreateBounty` sums the
  ugnot actually attached to the call (`chain/runtime/unsafe`
  `OriginSend()`) and rejects underfunded posts. Excess sent above
  the reward stays in the realm account as tavern float.
- **Caller security follows the gno security guide.** Every mutating
  function requires a direct user call (`cur.Previous().IsUserCall()`)
  and derives identity from `cur.Previous().Address()` — so a
  `maketx run` ephemeral realm or an intermediary contract cannot
  consume someone else's send envelope or impersonate a worker.
- **Cheap balance reads.** Payouts use the realm-send banker;
  single-denom `GetCoin` reads only (never a full `GetCoins` walk
  whose cost a third party could inflate).
- **Strict state machine.** Statuses OPEN → CLAIMED → FULFILLED →
  COMPLETED (or CANCELLED from OPEN), with a named panic for every
  illegal transition or wrong actor — no silent failures.

## Files

```
realm/realm.gno              the realm (package gnomebounty, ~7.6 KB)
realm/realm_test.gno         full local test suite (5 tests, 5/5 passing)
realm/gnomod.toml            module gno.land/r/g1ul7fk3xrsa4wmtq35te5snrevwmkwghscp2ncv/gnomebounty
scripts/interact.sh          gnokey helper for the whole bounty lifecycle
scripts/deploy_onyx.sh  Onyx deployment template (addpkg + smoke)
```

## Run the tests locally

Toolchain: the official `gno`/`gnokey` **v1.8.0** binaries plus the
matching source tree as `GNOROOT` (the standalone binary resolves
stdlibs from the source checkout).

```bash
export GNOROOT=/path/to/gno-1.8.0
cd realm
gno test .
```

Current status: **5/5 passing** — full lifecycle with coin-movement
assertions, cancel/refund, every authorization & state guard,
create validation, and a render smoke test.

> One hard-won testing note (also documented in `realm_test.gno`):
> in gno v1.8.0 the `testing.Set*` context setters are scoped to
> the calling frame — a caller switch made inside a helper function
> reverts when the helper returns. All context setters are therefore
> called inline in the test bodies.

## Deploy to the Onyx testnet

You need a gnokey account funded with testnet GNOT (Onyx
faucet: <https://faucet.gno.land> — if the faucet moved, check
<https://docs.gno.land> for the current testnet parameters).

The ready-made template is `scripts/deploy_onyx.sh`. It takes
the account by NAME from your gnokey keybase (gnokey prompts for its
password when signing) — no seed phrase or private key is ever an
argument or stored in this repo:

```bash
gnokey add tavern-operator        # once; save the mnemonic offline
KEY=tavern-operator scripts/deploy_onyx.sh          # publish
KEY=tavern-operator SMOKE=1 scripts/deploy_onyx.sh  # + smoke bounty
```

The exact command it runs (Onyx: remote
`https://rpc.onyx.testnets.gno.land:443`, chain-id `onyx-1`):

```bash
gnokey maketx addpkg \
  -pkgpath "gno.land/r/g1ul7fk3xrsa4wmtq35te5snrevwmkwghscp2ncv/gnomebounty" \
  -pkgdir ./realm \
  -max-deposit "20000000ugnot" \
  -gas-wanted 30000000 -gas-fee 1000000ugnot \
  -remote "https://rpc.onyx.testnets.gno.land:443" -broadcast -chainid onyx-1 \
  tavern-operator
```

> gno v1.8 note: `addpkg` has no `-deposit` flag, and a realm cannot
> receive coins in its own publish transaction (the chain rejects it:
> "a package submitted under the inert policy cannot carry a payment").
> The storage deposit is capped with `-max-deposit` and charged from
> the publisher's account; the realm is funded afterwards by the
> payments attached to `CreateBounty` calls.

## Live deployment (Onyx, chain-id `onyx-1`)

The realm is **live** under the publisher's personal-address (PA)
namespace — on Onyx, `gno.land/r/<your-address>/...` is the namespace
any account may deploy to without prior registration, while named
namespaces (including `r/demo/...`) require a registered username:

- **Realm:** `gno.land/r/g1ul7fk3xrsa4wmtq35te5snrevwmkwghscp2ncv/gnomebounty`
- **gnoweb:** <https://onyx.testnets.gno.land/r/g1ul7fk3xrsa4wmtq35te5snrevwmkwghscp2ncv/gnomebounty>
- **Publisher:** `g1ul7fk3xrsa4wmtq35te5snrevwmkwghscp2ncv` (`tavern-operator`)
- **Publish tx:** `7D2oGEcjWQUImxnLEF5JPzRmbfrQK7LGFXCl/xY6AhQ=` (height 1552006)

A full lifecycle was executed on-chain as a live smoke test —
bounty #1 "Design the tavern sign" (5 GNOT): created
(`Ja139aBQ/ygnlMc479VpBCGxhYNAFzeAIpvo5PRG+PY=`), claimed by a second
account (`nclLVre+s8LjifVVh/N75IUsrpWS196ln1M7fFKvPGQ=`), fulfilled
(`z8haeiAwrbtL7XtSHvRkZ0aZW+3JF5DJ7eTnqqzzcgc=`), and disbursed
(`MKmVQIsrWPEtcI/+P67nRxx/SEGAWH4p8WyE4OWYqIY=`). The worker's balance
increased by the 5 GNOT reward (minus its own gas), and the board now
shows the bounty as COMPLETED with 0 ugnot locked.

One cosmetic note: the publish transaction above carries the v1.0
source, whose board links use a stale path prefix. The source in this
repo carries the v1.1 fix (links point at the deployed path above);
the test suite passes 5/5 on the current source.

Then browse it on gnoweb (`https://onyx.testnets.gno.land/r/g1ul7fk3xrsa4wmtq35te5snrevwmkwghscp2ncv/gnomebounty`)
or drive it from the CLI with the helper:

```bash
KEY=tavern-operator scripts/interact.sh create "Design the tavern sign" 5000000
KEY=tavern-operator scripts/interact.sh board        # render the board
KEY=guild-worker    scripts/interact.sh claim 1
KEY=guild-worker    scripts/interact.sh fulfill 1 "ipfs://tavern-sign-v1"
KEY=tavern-operator scripts/interact.sh disburse 1
```

## Trust model & limitations (honest list)

- **Creator = Release Evaluator.** Disbursement is the creator's
  signature: the creator evaluates the submitted proof and alone
  decides whether the reward is released. A creator who refuses to
  release after delivery can strand a fulfilled bounty. This
  matches the hackathon scope (guild-internal bounties between
  known members); an arbitration/timeout-release extension is the
  natural next step.
- **Single denom.** Only `ugnot` is escrowed.
- **No deadline/expiry per bounty yet.** OPEN bounties live until
  claimed or cancelled by the creator.

## License

MIT
