#!/usr/bin/env bash
#
# Direct Scalus compilation using the Scalus project
# This runs a simple test within the Scalus project to compile validators
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
SCALUS_DIR="${PROJECT_ROOT}/comparison/compilers/scalus/scalus"
OUTPUT_DIR="${PROJECT_ROOT}/comparison/output/uplc/scalus-direct"

# Create output directory
mkdir -p "$OUTPUT_DIR"

echo "=== Scalus Direct Compilation ==="
echo "Using Scalus project to compile validators..."
echo

# Create a test file that compiles and exports validators
cat > "$SCALUS_DIR/CompileForExport.scala" << 'EOF'
import scalus.*
import scalus.ledger.api.PlutusLedgerLanguage
import scalus.uplc.*
import java.nio.file.{Files, Paths}
import scalus.examples.*

object CompileForExport extends App {
  def exportValidator(name: String, program: Program): Unit = {
    val outputDir = sys.env.getOrElse("OUTPUT_DIR", "output")
    val hexString = program.flatEncoded.map("%02x".format(_)).mkString
    
    Files.createDirectories(Paths.get(outputDir))
    Files.write(Paths.get(s"$outputDir/$name.uplc"), hexString.getBytes)
    
    val metadata = s"""{
      |  "source": "$name.scala",
      |  "uplc": "$hexString",
      |  "size": ${hexString.length / 2},
      |  "version": [3, 0, 0]
      |}""".stripMargin
    Files.write(Paths.get(s"$outputDir/$name.json"), metadata.getBytes)
    
    println(s"Exported $name (${hexString.length / 2} bytes)")
  }
  
  println("Compiling Scalus validators...")
  
  // Compile and export HelloCardano
  try {
    val helloProgram = HelloCardano.compiledValidator.toUplc(PlutusLedgerLanguage.PlutusV3)
    exportValidator("HelloCardano", helloProgram)
  } catch {
    case e: Exception => println(s"Failed to compile HelloCardano: ${e.getMessage}")
  }
  
  // Try other examples if they exist
  try {
    val alwaysSucceedsProgram = compile((d: Data, r: Data, c: Data) => ()).toUplc(PlutusLedgerLanguage.PlutusV3)
    exportValidator("AlwaysSucceeds", alwaysSucceedsProgram)
  } catch {
    case e: Exception => println(s"Failed to compile AlwaysSucceeds: ${e.getMessage}")
  }
  
  println("Done!")
}
EOF

# Run within the Scalus project
cd "$SCALUS_DIR"
echo "Building Scalus project (this may take a while)..."

if OUTPUT_DIR="$OUTPUT_DIR" sbt -batch "scalusExamples/runMain CompileForExport" 2>&1 | tail -100; then
    echo
    echo "✓ Compilation successful!"
    
    # Check results
    if [ -d "$OUTPUT_DIR" ]; then
        count=$(find "$OUTPUT_DIR" -name "*.uplc" 2>/dev/null | wc -l || echo "0")
        echo "Generated $count UPLC files in: $OUTPUT_DIR"
        
        # Show sizes
        for uplc in "$OUTPUT_DIR"/*.uplc; do
            if [ -f "$uplc" ]; then
                size=$(wc -c < "$uplc")
                echo "  $(basename "$uplc"): $((size / 2)) bytes"
            fi
        done
    fi
else
    echo
    echo "✗ Compilation failed"
fi

# Clean up
rm -f "$SCALUS_DIR/CompileForExport.scala"