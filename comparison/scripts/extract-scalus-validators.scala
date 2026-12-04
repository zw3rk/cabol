package scalus.examples

import scalus.*
import scalus.uplc.Program
import java.nio.file.{Files, Paths}
import scala.util.Try

object ExtractValidators extends App {
  val outputDir = "../../../output/uplc/scalus"
  Files.createDirectories(Paths.get(outputDir))
  
  def saveValidator(name: String, program: Program): Unit = {
    val uplcHex = program.doubleCborHex
    Files.write(Paths.get(s"$outputDir/$name.uplc"), uplcHex.getBytes())
    println(s"✓ Saved $name.uplc (${uplcHex.length / 2} bytes)")
  }
  
  // HelloCardano validator
  Try {
    val program = HelloCardano.compiledProgram
    saveValidator("HelloCardano", program)
  }.recover { case e => 
    println(s"✗ Failed to compile HelloCardano: ${e.getMessage}")
  }
  
  // PreimageValidator
  Try {
    val program = PreimageValidator.compiledProgram
    saveValidator("PreimageValidator", program)
  }.recover { case e => 
    println(s"✗ Failed to compile PreimageValidator: ${e.getMessage}")
  }
  
  // PubKeyValidator
  Try {
    val program = PubKeyValidator.compiledProgram
    saveValidator("PubKeyValidator", program)
  }.recover { case e => 
    println(s"✗ Failed to compile PubKeyValidator: ${e.getMessage}")
  }
  
  // HtlcValidator
  Try {
    val program = HtlcValidator.compiledProgram
    saveValidator("HtlcValidator", program)
  }.recover { case e => 
    println(s"✗ Failed to compile HtlcValidator: ${e.getMessage}")
  }
  
  // MintingPolicy
  Try {
    val program = MintingPolicy.compiledProgram
    saveValidator("MintingPolicy", program)
  }.recover { case e => 
    println(s"✗ Failed to compile MintingPolicy: ${e.getMessage}")
  }
  
  println("\nExtraction complete!")
}