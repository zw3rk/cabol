import Contracts.Auction
import Contracts.Escrow
import Contracts.Minting
import Contracts.Vesting

open Moist.Plutus.Term

set_option maxRecDepth 16384
set_option maxHeartbeats 8000000

def auctionTerm : Term := compile! V3Bench.auctionValidator
def vestingTerm : Term := compile! V3Bench.vestingValidator
def escrowTerm : Term := compile! V3Bench.escrowValidator
def mintingTerm : Term := compile! V3Bench.mintingValidator

def main (args : List String) : IO Unit := do
  let workload := args.headD ""
  let outDir := args[1]?.getD "out"
  let term : Term := match workload with
    | "auction" => auctionTerm
    | "vesting" => vestingTerm
    | "escrow" => escrowTerm
    | "minting" => mintingTerm
    | _ => vestingTerm
  if workload == "auction" || workload == "vesting" ||
      workload == "escrow" || workload == "minting" then
    IO.FS.createDirAll outDir
    let program : Program := .Program (.Version 1 1 0) term
    IO.FS.writeBinFile s!"{outDir}/{workload}.flat"
      (ByteArray.mk (Moist.Plutus.Encode.encode_program program).toByteList.toArray)
    IO.println s!"wrote {outDir}/{workload}.flat"
  else
    IO.eprintln s!"unknown workload: {workload}"
