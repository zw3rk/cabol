#!/usr/bin/env bash
#
# Proper Scalus compilation using the Scalus CLI
# This script uses the Scalus compiler to generate UPLC from annotated validators
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
SCALUS_DIR="${PROJECT_ROOT}/comparison/compilers/scalus/scalus"
INPUT_DIR="${PROJECT_ROOT}/comparison/examples/scalus"
OUTPUT_DIR="${PROJECT_ROOT}/comparison/output/uplc/scalus"

# Create output directory
mkdir -p "$OUTPUT_DIR"

echo "=== Scalus Proper Compilation ==="
echo "Input directory: $INPUT_DIR"
echo "Output directory: $OUTPUT_DIR"
echo

# Function to compile a Scalus file using the Scalus compiler
compile_scalus_file() {
    local input_file="$1"
    local filename=$(basename "$input_file" .scala)
    local output_file="$OUTPUT_DIR/${filename}.uplc"
    
    echo "Compiling: $filename"
    
    # Create a temporary build directory
    local temp_dir="$OUTPUT_DIR/_build_${filename}"
    mkdir -p "$temp_dir"
    
    # Copy the source file
    cp "$input_file" "$temp_dir/"
    
    # Create a minimal build.sbt for this compilation
    cat > "$temp_dir/build.sbt" << EOF
lazy val root = (project in file("."))
  .settings(
    scalaVersion := "3.3.6",
    libraryDependencies ++= Seq(
      "org.scalus" %% "scalus" % "0.10.1"
    ),
    addCompilerPlugin("org.scalus" %% "scalus-plugin" % "0.10.1"),
    scalacOptions ++= Seq(
      "-Xplugin-require:scalus"
    )
  )
EOF

    # Create a wrapper that extracts and saves the compiled UPLC
    cat > "$temp_dir/ExtractUPLC.scala" << 'EOF'
import scalus.*
import scalus.builtin.Data
import scalus.ledger.api.PlutusLedgerLanguage
import scalus.ledger.api.v3.*
import scalus.prelude.*
import scalus.uplc.*
import scalus.utils.Utils
import java.nio.file.{Files, Paths}

object ExtractUPLC extends App {
  try {
    // Import the validator
    import scalus.examples.HelloValidator
    
    // Get the compiled validator
    val compiledValidator = HelloValidator.compiledValidator
    val program = compiledValidator.toUplc(PlutusLedgerLanguage.PlutusV3)
    
    // Convert to hex
    val hex = Utils.bytesToHex(program.flatEncoded)
    
    // Write to file
    val outputPath = sys.env.getOrElse("OUTPUT_FILE", "output.uplc")
    Files.write(Paths.get(outputPath), hex.getBytes)
    
    println(s"Generated UPLC: $outputPath")
    println(s"Size: ${hex.length / 2} bytes")
  } catch {
    case e: Exception =>
      println(s"Error: ${e.getMessage}")
      e.printStackTrace()
      System.exit(1)
  }
}
EOF

    # Try to compile and extract UPLC
    cd "$temp_dir"
    if OUTPUT_FILE="$output_file" sbt -batch "runMain ExtractUPLC" 2>/dev/null; then
        if [ -f "$output_file" ]; then
            echo "  ✓ Generated: $output_file"
            
            # Generate metadata
            local hex_content=$(cat "$output_file")
            local size=$((${#hex_content} / 2))
            cat > "$OUTPUT_DIR/${filename}.json" << JSON
{
  "source": "$(basename "$input_file")",
  "uplc": "$hex_content",
  "size": $size,
  "version": [3, 0, 0],
  "method": "scalus-proper"
}
JSON
            cd - >/dev/null
            rm -rf "$temp_dir"
            return 0
        fi
    fi
    
    echo "  ✗ Failed to compile $filename"
    cd - >/dev/null
    rm -rf "$temp_dir"
    return 1
}

# Alternative: Try using scalus-cli if available
if command -v scalus-cli >/dev/null 2>&1; then
    echo "Found scalus-cli, using it for compilation"
    
    for file in "$INPUT_DIR"/*.scala; do
        if [ -f "$file" ]; then
            filename=$(basename "$file" .scala)
            echo "Compiling $filename with scalus-cli..."
            
            if scalus-cli compile "$file" -o "$OUTPUT_DIR/${filename}.uplc" 2>/dev/null; then
                echo "  ✓ Generated: $OUTPUT_DIR/${filename}.uplc"
            else
                echo "  ✗ Failed to compile $filename"
            fi
        fi
    done
else
    echo "scalus-cli not found, using SBT method"
    
    # Find all Scalus files
    files=$(find "$INPUT_DIR" -name "*.scala" -type f 2>/dev/null | sort)
    
    if [ -z "$files" ]; then
        echo "No Scalus (.scala) files found"
        exit 0
    fi
    
    success=0
    failed=0
    
    for file in $files; do
        if compile_scalus_file "$file"; then
            ((success++))
        else
            ((failed++))
        fi
        echo
    done
    
    echo "=== Compilation Summary ==="
    echo "Successful: $success"
    echo "Failed: $failed"
    echo "Total: $((success + failed))"
fi