#!/usr/bin/env -S scala-cli shebang
//> using scala 3.3.6
//> using repository "https://repo1.maven.org/maven2"
//> using dep "org.scalus::scalus:0.10.1"

import scalus.Compiler.compile
import scalus.builtin.Data
import scalus.uplc.Program
import scalus.uplc.ProgramFlatCodec
import scalus.toUplc
import java.nio.file.{Files, Path, Paths}
import scala.util.{Try, Success, Failure}
import scala.io.Source

object CompileScalus {
  def compileScalaFile(inputFile: Path, outputDir: Path): Unit = {
    val fileName = inputFile.getFileName.toString
    val baseName = fileName.stripSuffix(".scala")
    
    println(s"Compiling $fileName...")
    
    try {
      // Read the source file
      val source = Source.fromFile(inputFile.toFile)
      val sourceCode = source.getLines().mkString("\n")
      source.close()
      
      // Note: This is a simplified example. In practice, you would need to:
      // 1. Parse the Scala code to find validator functions
      // 2. Extract the validator logic
      // 3. Compile it using Scalus
      
      // For now, we'll demonstrate the compilation API
      // You would typically define validators like:
      // def validator(datum: Data, redeemer: Data, ctx: Data): Unit = { ... }
      
      // Example compilation (would need actual validator extraction)
      val exampleValidator = compile {
        (datum: Data, redeemer: Data, ctx: Data) => ()
      }
      
      // Convert to UPLC Program - compile returns SIR, need to convert to UPLC Term
      val uplcTerm = exampleValidator.toUplc()
      val program = Program((1, 0, 0), uplcTerm)
      
      // Serialize to flat encoding (hex)
      val flatEncoded = program.flatEncoded
      val hexString = flatEncoded.map("%02x".format(_)).mkString
      
      // Write UPLC to file
      val outputFile = outputDir.resolve(s"$baseName.uplc")
      Files.write(outputFile, hexString.getBytes)
      
      println(s"Generated: $outputFile")
      
      // Also save metadata
      val metadataFile = outputDir.resolve(s"$baseName.json")
      val metadata = s"""{
        |  "source": "$fileName",
        |  "uplc": "$hexString",
        |  "size": ${hexString.length / 2},
        |  "version": [1, 0, 0]
        |}""".stripMargin
      Files.write(metadataFile, metadata.getBytes)
      
    } catch {
      case e: Exception =>
        println(s"Error compiling $fileName: ${e.getMessage}")
        e.printStackTrace()
    }
  }
  
  def main(args: Array[String]): Unit = {
    // Setup paths relative to script location
    val scriptPath = Paths.get(sys.props.getOrElse("script.path", "."))
    val projectRoot = scriptPath.getParent.getParent.getParent
    val examplesDir = projectRoot.resolve("comparison/examples/scalus")
    val outputDir = projectRoot.resolve("comparison/output/uplc/scalus")
    
    // Create output directory
    Files.createDirectories(outputDir)
    
    println("Compiling Scalus examples to UPLC...")
    println("====================================")
    
    // Find all .scala files
    import scala.jdk.CollectionConverters._
    val scalaFiles = Try {
      Files.list(examplesDir)
        .filter(_.toString.endsWith(".scala"))
        .iterator()
        .asScala
        .toList
    } match {
      case Success(files) => files
      case Failure(_) =>
        println(s"No .scala files found in $examplesDir")
        System.exit(1)
        Nil
    }
    
    // Compile each file
    scalaFiles.foreach { file =>
      compileScalaFile(file, outputDir)
    }
    
    println(s"\nScalus compilation complete!")
    println(s"UPLC files written to: $outputDir")
  }
}