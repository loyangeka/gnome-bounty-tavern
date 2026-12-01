#!/usr/bin/env bash
# Gnome Bounty Tavern — gnokey interaction helper.
#
# Usage:
#   KEY=<gnokey-name> scripts/interact.sh create "Title" <reward-ugnot>
#   KEY=<gnokey-name> scripts/interact.sh claim    <id>
#   KEY=<gnokey-name> scripts/interact.sh fulfill  <id> "<proof>"
#   KEY=<gnokey-name> scripts/interact.sh disburse <id>
#   KEY=<gnokey-name> scripts/interact.sh cancel   <id>
#   scripts/interact.sh board                 (read-only, no KEY needed)
#   scripts/interact.sh bounty <id>           (read-only, no KEY needed)
#
# Env overrides: REMOTE (default Onyx RPC), CHAINID, PKGPATH, GNOKEY.
set -euo pipefail

REMOTE="${REMOTE:-https://rpc.onyx.testnets.gno.land:443}"
CHAINID="${CHAINID:-onyx-1}"
PKGPATH="${PKGPATH:-gno.land/r/g1ul7fk3xrsa4wmtq35te5snrevwmkwghscp2ncv/gnomebounty}"
GNOKEY="${GNOKEY:-gnokey}"
KEY="${KEY:-}"

call() {
  local fn="$1"; shift
  local send="${SEND:-}"
  local args=(
    maketx call
    -pkgpath "$PKGPATH"
    -func "$fn"
    -gas-wanted 10000000
    -gas-fee 100000ugnot
    -remote "$REMOTE"
    -broadcast
    -chainid "$CHAINID"
  )
  if [ -n "$send" ]; then args+=(-send "$send"); fi
  for a in "$@"; do args+=(-args "$a"); done
  args+=("$KEY")
  "$GNOKEY" "${args[@]}"
}

query() {
  "$GNOKEY" query "vm/qrender" \
    -remote "$REMOTE" \
    -data "$PKGPATH:$1"
}

cmd="${1:-}"
case "$cmd" in
  create)
    [ -n "$KEY" ] || { echo "KEY env required" >&2; exit 1; }
    SEND="${3}ugnot" call CreateBounty "$2" "$3"
    ;;
  claim)
    [ -n "$KEY" ] || { echo "KEY env required" >&2; exit 1; }
    call ClaimBounty "$2"
    ;;
  fulfill)
    [ -n "$KEY" ] || { echo "KEY env required" >&2; exit 1; }
    call FulfillBounty "$2" "$3"
    ;;
  disburse)
    [ -n "$KEY" ] || { echo "KEY env required" >&2; exit 1; }
    call DisburseBounty "$2"
    ;;
  cancel)
    [ -n "$KEY" ] || { echo "KEY env required" >&2; exit 1; }
    call CancelBounty "$2"
    ;;
  board)
    query ""
    ;;
  bounty)
    query "bounty/$2"
    ;;
  *)
    echo "usage: $0 create|claim|fulfill|disburse|cancel|board|bounty ..." >&2
    exit 1
    ;;
esac
