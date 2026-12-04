#!/usr/bin/env bash
# Wrapper script for Scalus compilation

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SCALUS_DIR="$PROJECT_ROOT/comparison/compilers/scalus/scalus"

# Check if Scalus is built
if [ ! -d "$SCALUS_DIR/target" ]; then
    echo "Error: Scalus not built"
    echo "Please build Scalus first by running:"
    echo "  cd $SCALUS_DIR && sbt compile"
    exit 1
fi

# Create a proper Scala project for compilation
TEMP_PROJECT=$(mktemp -d)
trap "rm -rf $TEMP_PROJECT" EXIT

# Create build.sbt
cat > "$TEMP_PROJECT/build.sbt" << 'EOF'
scalaVersion := "3.3.6"

libraryDependencies ++= Seq(
  "org.scalus" %% "scalus" % "0.10.1"
)

// Add the Scalus compiler plugin
addCompilerPlugin("org.scalus" %% "scalus-plugin" % "0.10.1")

resolvers += "Sonatype OSS Snapshots" at "https://oss.sonatype.org/content/repositories/snapshots"
EOF

# Create the compilation script in the project
mkdir -p "$TEMP_PROJECT/src/main/scala"
cp "$SCRIPT_DIR/compile-scalus.scala" "$TEMP_PROJECT/src/main/scala/CompileScalus.scala"

# Remove shebang line from the scala file
sed -i '' '1,2d' "$TEMP_PROJECT/src/main/scala/CompileScalus.scala" 2>/dev/null || \
sed -i '1,2d' "$TEMP_PROJECT/src/main/scala/CompileScalus.scala"

# Run the compilation
cd "$TEMP_PROJECT"
sbt -Dscript.path="$SCRIPT_DIR/compile-scalus.scala" "runMain CompileScalus"