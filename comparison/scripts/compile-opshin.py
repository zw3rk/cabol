#!/usr/bin/env python3
"""OpShin compilation script - compiles .py files to UPLC"""

import os
import sys
import json
from pathlib import Path

# Add OpShin to Python path
opshin_path = Path(__file__).parent.parent / "compilers" / "opshin" / "opshin"
sys.path.insert(0, str(opshin_path))

# Activate the virtual environment
venv_path = opshin_path / "venv"
activate_this = venv_path / "bin" / "activate_this.py"
if activate_this.exists():
    exec(open(activate_this).read(), {'__file__': str(activate_this)})

# Set up the correct Python path for the virtual environment
import site
site_packages = venv_path / "lib" / f"python{sys.version_info.major}.{sys.version_info.minor}" / "site-packages"
if site_packages.exists():
    sys.path.insert(0, str(site_packages))

import ast
from opshin.builder import compile as opshin_compile

def compile_opshin_file(input_file: Path, output_dir: Path):
    """Compile a single OpShin Python file to UPLC"""
    print(f"Compiling {input_file.name}...")
    
    try:
        # Read the source code
        with open(input_file, 'r') as f:
            source_code = f.read()
        
        # Parse to AST and compile to UPLC
        tree = ast.parse(source_code)
        compiled = opshin_compile(tree, contract_filename=str(input_file))
        
        # The result is a UPLC Program object
        # Convert to hex format (standard for UPLC)
        uplc_hex = compiled.dumps()
        
        # Write UPLC hex to file
        output_file = output_dir / f"{input_file.stem}.uplc"
        with open(output_file, 'w') as f:
            f.write(uplc_hex)
        
        print(f"Generated: {output_file}")
        
        # Also save metadata
        contract_file = output_dir / f"{input_file.stem}.json"
        contract_data = {
            "code": uplc_hex,
            "size": len(uplc_hex) // 2,  # Size in bytes
            "source": str(input_file.name)
        }
        with open(contract_file, 'w') as f:
            json.dump(contract_data, f, indent=2)
            
    except Exception as e:
        print(f"Error compiling {input_file.name}: {e}")
        import traceback
        traceback.print_exc()

def main():
    # Setup paths
    script_dir = Path(__file__).parent
    project_root = script_dir.parent.parent
    examples_dir = project_root / "comparison" / "examples" / "opshin"
    output_dir = project_root / "comparison" / "output" / "uplc" / "opshin"
    
    # Create output directory
    output_dir.mkdir(parents=True, exist_ok=True)
    
    print("Compiling OpShin examples to UPLC...")
    print("==================================")
    
    # Find all .py files in examples directory
    py_files = list(examples_dir.glob("*.py"))
    
    if not py_files:
        print(f"No .py files found in {examples_dir}")
        sys.exit(1)
    
    # Compile each file
    for py_file in py_files:
        compile_opshin_file(py_file, output_dir)
    
    print(f"\nOpShin compilation complete!")
    print(f"UPLC files written to: {output_dir}")

if __name__ == "__main__":
    main()