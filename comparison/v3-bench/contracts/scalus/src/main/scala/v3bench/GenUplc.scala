package v3bench

import scalus.compiler.Options
import scalus.uplc.PlutusV3
import java.nio.file.{Files, Path}

// Renders one workload's validator (arg: auction|vesting|escrow|minting)
// to textual UPLC under outDir (default ./out). Compilation to SIR happens
// at scalac time via the Scalus plugin; this lowers + renders.
// valueBuiltins=false: the battery's Values carry explicit zero-amount ADA
// entries, which the CIP-153 lookupCoin builtin rejects as non-canonical;
// the portable lowering tolerates them (see Options.valueBuiltins).
object GenUplc {
    def main(args: Array[String]): Unit = {
        val workload = args.head
        val outDir = if args.length > 1 then Path.of(args(1)) else Path.of("out")
        Files.createDirectories(outDir)
        given Options = Options.release.copy(valueBuiltins = false)
        val text = workload match
            case "auction"  => PlutusV3.compile(AuctionValidator.validate).program.show
            case "vesting"  => PlutusV3.compile(VestingValidator.validate).program.show
            case "escrow"   => PlutusV3.compile(EscrowValidator.validate).program.show
            case "minting"  => PlutusV3.compile(MintingValidator.validate).program.show
            case other      => sys.error(s"unknown workload: $other")
        Files.writeString(outDir.resolve(s"$workload.uplc"), text + "\n")
        println(s"wrote ${outDir.resolve(s"$workload.uplc")}")
    }
}
