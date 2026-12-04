#!/usr/bin/env tsx
/**
 * plu-ts compilation script - compiles .ts files to UPLC
 */

import * as fs from 'fs';
import * as path from 'path';

// Import from the built plu-ts directory
const plutsPath = path.join(__dirname, '..', '..', 'comparison', 'compilers', 'pluts', 'plu-ts', 'dist');
const { compile, makeValidator } = require(plutsPath);

interface CompiledContract {
  validator: any;
  uplc: string;
}

async function compilePlutsFile(inputFile: string, outputDir: string): Promise<void> {
  const baseName = path.basename(inputFile, '.ts');
  console.log(`Compiling ${path.basename(inputFile)}...`);
  
  try {
    // Dynamic import of the TypeScript file
    const contractModule = await import(inputFile);
    
    // Look for exported validator or contract
    let validator = null;
    
    // Common export patterns
    if (contractModule.validator) {
      validator = contractModule.validator;
    } else if (contractModule.contract) {
      validator = contractModule.contract;
    } else if (contractModule.default) {
      validator = contractModule.default;
    } else {
      // Try to find any exported function that looks like a validator
      for (const key of Object.keys(contractModule)) {
        if (typeof contractModule[key] === 'function' || 
            (contractModule[key] && typeof contractModule[key].type === 'object')) {
          validator = contractModule[key];
          break;
        }
      }
    }
    
    if (!validator) {
      throw new Error('No validator/contract found in exports');
    }
    
    // Make validator untyped for on-chain use
    const untypedValidator = makeValidator(validator);
    
    // Compile to UPLC
    const compiledContract = compile(untypedValidator);
    
    // Convert to hex string
    const uplcHex = compiledContract.toBuffer().toString('hex');
    
    // Write UPLC hex to file
    const outputFile = path.join(outputDir, `${baseName}.uplc`);
    fs.writeFileSync(outputFile, uplcHex);
    
    console.log(`Generated: ${outputFile}`);
    
    // Also save metadata
    const metadataFile = path.join(outputDir, `${baseName}.json`);
    const metadata = {
      source: path.basename(inputFile),
      uplc: uplcHex,
      size: uplcHex.length / 2, // Size in bytes
      generated: new Date().toISOString()
    };
    fs.writeFileSync(metadataFile, JSON.stringify(metadata, null, 2));
    
  } catch (error) {
    console.error(`Error compiling ${path.basename(inputFile)}:`, error);
  }
}

async function main() {
  // Setup paths
  const scriptDir = __dirname;
  const projectRoot = path.join(scriptDir, '..', '..');
  const examplesDir = path.join(projectRoot, 'comparison', 'examples', 'pluts');
  const outputDir = path.join(projectRoot, 'comparison', 'output', 'uplc', 'pluts');
  
  // Create output directory
  if (!fs.existsSync(outputDir)) {
    fs.mkdirSync(outputDir, { recursive: true });
  }
  
  console.log('Compiling plu-ts examples to UPLC...');
  console.log('====================================');
  
  // Find all .ts files in examples directory
  const tsFiles = fs.readdirSync(examplesDir)
    .filter(f => f.endsWith('.ts'))
    .map(f => path.join(examplesDir, f));
  
  if (tsFiles.length === 0) {
    console.error(`No .ts files found in ${examplesDir}`);
    process.exit(1);
  }
  
  // Compile each file
  for (const tsFile of tsFiles) {
    await compilePlutsFile(tsFile, outputDir);
  }
  
  console.log('\nplu-ts compilation complete!');
  console.log(`UPLC files written to: ${outputDir}`);
}

// Run if called directly
if (require.main === module) {
  main().catch(console.error);
}

export { compilePlutsFile };