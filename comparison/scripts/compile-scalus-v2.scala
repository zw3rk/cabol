#!/usr/bin/env -S scala-cli shebang
//> using scala 3.3.6
//> using repository "https://repo1.maven.org/maven2"
//> using dep "org.scalus::scalus:0.10.1"
//> using plugin "org.scalus::scalus-plugin:0.10.1"
//> using options "-Xplugin-require:scalus"

import scalus.*
import scalus.builtin.Data
import scalus.ledger.api.v3.*
import scalus.prelude.*
import scalus.prelude.Prelude.*
import scalus.uplc.*
import scalus.ledger.api.PlutusLedgerLanguage
import java.nio.file.{Files, Path, Paths}

// Re-define the validators from our examples directory
@Compile
object HelloValidator extends Validator {
    override def spend(datum: Option[Data], redeemer: Data, tx: TxInfo, ownRef: TxOutRef): Unit = {
        val Some(ownerData) = datum: @unchecked
        val owner = ownerData.to[PubKeyHash]
        val signed = tx.signatories.contains(owner)
        require(signed, "Must be signed")
        val saysHello = redeemer.to[String] == "Hello, World!"
        require(saysHello, "Invalid redeemer")
    }
}

@Compile
object GiftValidator extends Validator {
    override def spend(datum: Option[Data], redeemer: Data, tx: TxInfo, ownRef: TxOutRef): Unit = {
        val Some(recipientData) = datum: @unchecked
        val recipient = recipientData.to[PubKeyHash]
        val signed = tx.signatories.contains(recipient)
        require(signed, "Gift must be claimed by recipient")
    }
}

@Compile
object MultisigValidator extends Validator {
    override def spend(datum: Option[Data], redeemer: Data, tx: TxInfo, ownRef: TxOutRef): Unit = {
        val Some(datumData) = datum: @unchecked
        val signatories = datumData.to[(List[PubKeyHash], BigInt)]._1
        val threshold = datumData.to[(List[PubKeyHash], BigInt)]._2
        val validSigs = signatories.count(sig => tx.signatories.contains(sig))
        require(validSigs >= threshold, "Insufficient signatures")
    }
}

@Compile
object PubKeyValidator extends Validator {
    override def spend(datum: Option[Data], redeemer: Data, tx: TxInfo, ownRef: TxOutRef): Unit = {
        val Some(ownerData) = datum: @unchecked
        val owner = ownerData.to[PubKeyHash]
        val signed = tx.signatories.contains(owner)
        require(signed, "Must be signed by owner")
    }
}

@Compile
object VestingValidator extends Validator {
    override def spend(datum: Option[Data], redeemer: Data, tx: TxInfo, ownRef: TxOutRef): Unit = {
        val Some(datumData) = datum: @unchecked
        val (beneficiary, deadline) = datumData.to[(PubKeyHash, BigInt)]
        val currentTime = tx.validRange.lowerBound.lowerBound.finite
        require(currentTime >= deadline, "Vesting period not complete")
        require(tx.signatories.contains(beneficiary), "Must be signed by beneficiary")
    }
}

object CompileAllScalus extends App {
    def compileValidator(name: String, validator: CompiledValidator): Unit = {
        try {
            println(s"Compiling $name...")
            
            // Compile to UPLC for Plutus V3
            val uplcProgram = validator.toUplc(PlutusLedgerLanguage.PlutusV3)
            
            // Convert to hex
            val hexString = uplcProgram.flatEncoded.map("%02x".format(_)).mkString
            
            // Write UPLC file
            val outputDir = Paths.get(sys.props.getOrElse("OUTPUT_DIR", "output"))
            Files.createDirectories(outputDir)
            
            val outputFile = outputDir.resolve(s"$name.uplc")
            Files.write(outputFile, hexString.getBytes)
            
            println(s"  ✓ Generated: $outputFile (${hexString.length / 2} bytes)")
            
            // Write metadata
            val metadataFile = outputDir.resolve(s"$name.json")
            val metadata = s"""{
              |  "source": "$name.scala",
              |  "uplc": "$hexString",
              |  "size": ${hexString.length / 2},
              |  "version": [3, 0, 0],
              |  "method": "scalus-v2"
              |}""".stripMargin
            Files.write(metadataFile, metadata.getBytes)
            
        } catch {
            case e: Exception =>
                println(s"  ✗ Failed to compile $name: ${e.getMessage}")
                e.printStackTrace()
        }
    }
    
    println("=== Scalus V2 Compilation ===")
    println("Compiling validators to UPLC...")
    println()
    
    // Compile all validators
    val validators = Map(
        "HelloValidator" -> HelloValidator.compiledValidator,
        "GiftValidator" -> GiftValidator.compiledValidator,
        "MultisigValidator" -> MultisigValidator.compiledValidator,
        "PubKeyValidator" -> PubKeyValidator.compiledValidator,
        "VestingValidator" -> VestingValidator.compiledValidator
    )
    
    validators.foreach { case (name, validator) =>
        compileValidator(name, validator)
    }
    
    println()
    println("Compilation complete!")
}