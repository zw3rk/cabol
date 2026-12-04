#!/usr/bin/env bash
#
# Compile Scalus validators using SBT
# This creates a proper SBT project to compile the validators
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
INPUT_DIR="${PROJECT_ROOT}/comparison/examples/scalus"
OUTPUT_DIR="${PROJECT_ROOT}/comparison/output/uplc/scalus-proper"
BUILD_DIR="${PROJECT_ROOT}/comparison/output/scalus-build"

# Create build directory
mkdir -p "$BUILD_DIR"
mkdir -p "$OUTPUT_DIR"

echo "=== Scalus SBT Compilation ==="
echo "Creating SBT project for Scalus compilation..."
echo

# Create build.sbt
cat > "$BUILD_DIR/build.sbt" << 'EOF'
ThisBuild / scalaVersion := "3.3.6"
ThisBuild / organization := "scalus.examples"

lazy val root = (project in file("."))
  .settings(
    name := "scalus-compiler",
    libraryDependencies ++= Seq(
      "org.scalus" %% "scalus" % "0.10.1"
    ),
    addCompilerPlugin("org.scalus" %% "scalus-plugin" % "0.10.1"),
    scalacOptions ++= Seq(
      "-Xplugin-require:scalus"
    )
  )
EOF

# Create project/build.properties
mkdir -p "$BUILD_DIR/project"
echo "sbt.version=1.10.7" > "$BUILD_DIR/project/build.properties"

# Copy all Scalus examples to src/main/scala
mkdir -p "$BUILD_DIR/src/main/scala/scalus/examples"
cp "$INPUT_DIR"/*.scala "$BUILD_DIR/src/main/scala/scalus/examples/" 2>/dev/null || true

# Create the compiler app
cat > "$BUILD_DIR/src/main/scala/CompileAll.scala" << 'EOF'
import scalus.*
import scalus.builtin.Data
import scalus.ledger.api.v3.*
import scalus.prelude.*
import scalus.uplc.*
import scalus.ledger.api.PlutusLedgerLanguage
import java.nio.file.{Files, Path, Paths}
import scala.util.{Try, Success, Failure}

object CompileAll extends App {
  def saveValidator(name: String, validator: => CompiledValidator): Unit = {
    println(s"Compiling $name...")
    Try {
      val uplcProgram = validator.toUplc(PlutusLedgerLanguage.PlutusV3)
      val hexString = uplcProgram.flatEncoded.map("%02x".format(_)).mkString
      
      val outputDir = Paths.get(sys.env.getOrElse("OUTPUT_DIR", "output"))
      Files.createDirectories(outputDir)
      
      val outputFile = outputDir.resolve(s"$name.uplc")
      Files.write(outputFile, hexString.getBytes)
      
      val metadataFile = outputDir.resolve(s"$name.json")
      val metadata = s"""{
        |  "source": "$name.scala",
        |  "uplc": "$hexString",
        |  "size": ${hexString.length / 2},
        |  "version": [3, 0, 0]
        |}""".stripMargin
      Files.write(metadataFile, metadata.getBytes)
      
      println(s"  ✓ Generated: $outputFile (${hexString.length / 2} bytes)")
    } match {
      case Success(_) => ()
      case Failure(e) => 
        println(s"  ✗ Failed: ${e.getMessage}")
        e.printStackTrace()
    }
  }
  
  println("=== Scalus Compilation ===")
  println()
  
  // Try to compile each validator
  import scalus.examples._
  
  Try(saveValidator("HelloValidator", HelloValidator.compiledValidator))
  Try(saveValidator("GiftValidator", GiftValidator.compiledValidator))
  Try(saveValidator("MultisigValidator", MultisigValidator.compiledValidator))
  Try(saveValidator("PubKeyValidator", PubKeyValidator.compiledValidator))
  Try(saveValidator("VestingValidator", VestingValidator.compiledValidator))
  Try(saveValidator("TokenMinting", TokenMinting.compiledMintingPolicy))
  Try(saveValidator("HTLCContract", HTLCContract.compiledValidator))
  Try(saveValidator("PreimageValidator", PreimageValidator.compiledValidator))
  
  println()
  println("Compilation complete!")
}
EOF

# Run SBT to compile
cd "$BUILD_DIR"
echo "Building and running Scalus compiler..."
echo

if OUTPUT_DIR="$OUTPUT_DIR" sbt -batch "runMain CompileAll" 2>&1; then
    echo
    echo "✓ Scalus compilation successful!"
    echo "UPLC files written to: $OUTPUT_DIR"
    
    # Count generated files
    if [ -d "$OUTPUT_DIR" ]; then
        count=$(find "$OUTPUT_DIR" -name "*.uplc" | wc -l)
        echo "Generated $count UPLC files"
    fi
else
    echo
    echo "✗ Scalus compilation failed"
    echo "Check the build directory: $BUILD_DIR"
fi