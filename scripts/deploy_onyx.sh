#!/usr/bin/env bash
# Gnome Bounty Tavern — Onyx testnet deployment template.
#
# What this does, in order:
#   1. Sanity checks (gnokey present, account exists, shows balance)
#   2. Publishes the realm with `gnokey maketx addpkg`
#   3. Optionally runs a one-bounty smoke lifecycle (create -> board)
#
# Account handling (IMPORTANT):
#   This script NEVER takes a raw seed phrase or private key as an
#   argument and contains none. It uses a named account from your
#   local gnokey keybase; gnokey asks for that account's password
#   interactively when signing. Create/import the account ONCE,
#   outside this script:
#
#     gnokey add tavern-operator              # new account
#     gnokey add -recover tavern-operator     # or import a seed phrase
#
#   Fund it with testnet GNOT before deploying (Onyx faucet:
#   https://faucet.gno.land — if it moved, see https://docs.gno.land).
#
# Usage:
#   KEY=tavern-operator scripts/deploy_onyx.sh
#   KEY=tavern-operator SMOKE=1 scripts/deploy_onyx.sh
#
# Env overrides: REMOTE, CHAINID, PKGPATH, PKGDIR, MAXDEPOSIT, GNOKEY.
# Note (gno v1.8): addpkg has no -deposit flag; the storage deposit is
# capped with -max-deposit and charged from the account. A realm cannot
# receive coins in the addpkg tx itself (inert policy) — bounties fund
# the realm later through CreateBounty payments.
set -euo pipefail

KEY="${KEY:?Set KEY to your gnokey account name, e.g. KEY=tavern-operator}"
GNOKEY="${GNOKEY:-gnokey}"
REMOTE="${REMOTE:-https://rpc.onyx.testnets.gno.land:443}"
CHAINID="${CHAINID:-onyx-1}"
PKGPATH="${PKGPATH:-gno.land/r/g1ul7fk3xrsa4wmtq35te5snrevwmkwghscp2ncv/gnomebounty}"
MAXDEPOSIT="${MAXDEPOSIT:-20000000ugnot}"
SMOKE="${SMOKE:-0}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKGDIR="${PKGDIR:-$SCRIPT_DIR/../realm}"

echo "== Gnome Bounty Tavern -> Onyx =="
echo "remote : $REMOTE"
echo "chainid: $CHAINID"
echo "pkgpath: $PKGPATH"
echo "pkgdir : $PKGDIR"
echo "account: $KEY"
echo

command -v "$GNOKEY" >/dev/null || { echo "gnokey not found in PATH" >&2; exit 1; }

echo "-- account --"
"$GNOKEY" list | grep -F "$KEY" || {
  echo "account '$KEY' not in keybase; create it with: gnokey add $KEY" >&2
  exit 1
}

echo
echo "-- balance (must cover the storage deposit + gas) --"
"$GNOKEY" query "bank/balances/$("$GNOKEY" keys get "$KEY" -address 2>/dev/null || echo unknown)" \
  -remote "$REMOTE" || echo "(balance query failed; continuing — addpkg will report if underfunded)"

echo
echo "-- publishing realm (maketx addpkg) --"
"$GNOKEY" maketx addpkg \
  -pkgpath "$PKGPATH" \
  -pkgdir "$PKGDIR" \
  -max-deposit "$MAXDEPOSIT" \
  -gas-wanted 30000000 \
  -gas-fee 1000000ugnot \
  -remote "$REMOTE" \
  -broadcast \
  -chainid "$CHAINID" \
  "$KEY"

echo
echo "Realm published: https://onyx.testnets.gno.land/r/g1ul7fk3xrsa4wmtq35te5snrevwmkwghscp2ncv/gnomebounty"
echo "Render check:    gnokey query vm/qrender -remote $REMOTE -data \"$PKGPATH:\""

if [ "$SMOKE" = "1" ]; then
  echo
  echo "-- smoke: post one bounty (maketx call) --"
  "$GNOKEY" maketx call \
    -pkgpath "$PKGPATH" \
    -func CreateBounty \
    -args "Design the tavern sign" \
    -args "5000000" \
    -send "5000000ugnot" \
    -gas-wanted 10000000 \
    -gas-fee 100000ugnot \
    -remote "$REMOTE" \
    -broadcast \
    -chainid "$CHAINID" \
    "$KEY"

  echo
  echo "-- smoke: board after create --"
  "$GNOKEY" query "vm/qrender" -remote "$REMOTE" -data "$PKGPATH:"
  echo
  echo "Next steps (see scripts/interact.sh): claim -> fulfill -> disburse"
  echo "from a second account to walk the full lifecycle on testnet."
fi
