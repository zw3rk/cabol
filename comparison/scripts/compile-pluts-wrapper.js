#!/usr/bin/env node
/**
 * Wrapper to compile plu-ts files with proper module resolution
 */

const path = require('path');
const fs = require('fs');
const { execSync } = require('child_process');

// Setup paths
const scriptDir = __dirname;
const projectRoot = path.join(scriptDir, '..', '..');
const plutsDir = path.join(projectRoot, 'comparison', 'compilers', 'pluts', 'plu-ts');
const examplesDir = path.join(projectRoot, 'comparison', 'examples', 'pluts');
const outputDir = path.join(projectRoot, 'comparison', 'output', 'uplc', 'pluts');

// Create output directory
if (!fs.existsSync(outputDir)) {
  fs.mkdirSync(outputDir, { recursive: true });
}

console.log('Compiling plu-ts examples to UPLC...');
console.log('====================================');

// Find all .ts files
const tsFiles = fs.readdirSync(examplesDir)
  .filter(f => f.endsWith('.ts'))
  .map(f => path.join(examplesDir, f));

if (tsFiles.length === 0) {
  console.error(`No .ts files found in ${examplesDir}`);
  process.exit(1);
}

// For each file, create a temporary compilation script
for (const tsFile of tsFiles) {
  const baseName = path.basename(tsFile, '.ts');
  console.log(`Compiling ${path.basename(tsFile)}...`);
  
  try {
    // Create a temporary compilation script that properly imports plu-ts
    const tempScript = path.join(outputDir, `_compile_${baseName}.js`);
    
    const scriptContent = `
const path = require('path');
const fs = require('fs');

// Setup module paths
const plutsPath = '${plutsDir}';
const Module = require('module');
const originalResolveFilename = Module._resolveFilename;

Module._resolveFilename = function (request, parent, isMain) {
  if (request === '@harmoniclabs/plu-ts') {
    return path.join(plutsPath, 'dist', 'index.js');
  }
  return originalResolveFilename(request, parent, isMain);
};

// Now require the plu-ts library
const pluts = require('@harmoniclabs/plu-ts');

// Read and compile the TypeScript file
const ts = require('typescript');
const tsConfig = {
  compilerOptions: {
    target: ts.ScriptTarget.ES2020,
    module: ts.ModuleKind.CommonJS,
    lib: ["es2020"],
    esModuleInterop: true,
    skipLibCheck: true,
    allowSyntheticDefaultImports: true
  }
};

// Read the source file
const sourceFile = '${tsFile}';
const source = fs.readFileSync(sourceFile, 'utf8');

// Compile TypeScript to JavaScript
const result = ts.transpileModule(source, tsConfig);

// Create a sandbox for execution
const sandbox = {
  require: (id) => {
    if (id === '@harmoniclabs/plu-ts') {
      return pluts;
    }
    return require(id);
  },
  module: { exports: {} },
  exports: {},
  console,
  __dirname: path.dirname(sourceFile),
  __filename: sourceFile,
  // Make all plu-ts exports available globally
  ...pluts
};

// Execute the compiled code
const vm = require('vm');
vm.createContext(sandbox);
vm.runInContext(result.outputText, sandbox);

// Extract the validator or script
const contractModule = sandbox.module.exports;
const allExports = { ...sandbox.exports, ...contractModule };
let validator = null;
let script = null;

// Common export names for scripts
const scriptNames = ['script', 'mintingScript', 'validatorScript', 'stakingScript',
                     'multisigScript', 'oracleScript', 'nftMintingScript', 'vestingScript'];

// Common export names for validators
const validatorNames = ['validator', 'contract', 'simpleValidator', 'default', 
                       'mintingPolicy', 'spendingValidator', 'stakingValidator'];

// Try script names first
for (const name of scriptNames) {
  if (allExports[name] && allExports[name].constructor && 
      allExports[name].constructor.name === 'Script') {
    script = allExports[name];
    console.log(\`Found Script as '\${name}'\`);
    break;
  }
}

// If no script, try validator names
if (!script) {
  for (const name of validatorNames) {
    if (allExports[name]) {
      validator = allExports[name];
      break;
    }
  }
}

// If still not found, look for any term-like object or Script
if (!validator && !script) {
  for (const key of Object.keys(allExports)) {
    const val = allExports[key];
    if (val && val.constructor && val.constructor.name === 'Script') {
      script = val;
      console.log(\`Found Script as '\${key}'\`);
      break;
    } else if (val && (typeof val === 'function' || 
               (typeof val === 'object' && val.toIR) ||
               (typeof val === 'object' && val.type))) {
      validator = val;
      console.log(\`Found validator as '\${key}'\`);
      break;
    }
  }
}

if (!validator && !script) {
  console.error('No validator or script found in exports');
  process.exit(1);
}

// Compile to UPLC
try {
  let uplcHex;
  
  if (script) {
    // If it's already a Script, extract the compiled code
    if (script.toBuffer && typeof script.toBuffer === 'function') {
      uplcHex = script.toBuffer().toString('hex');
    } else if (script.compiledCode) {
      uplcHex = script.compiledCode;
    } else {
      console.error('Unable to extract UPLC from Script object');
      process.exit(1);
    }
  } else if (validator) {
    // Otherwise compile the validator
    try {
      const untypedValidator = pluts.makeValidator(validator);
      const compiledContract = pluts.compile(untypedValidator);
      
      // Check different ways to get the hex
      if (compiledContract.toBuffer && typeof compiledContract.toBuffer === 'function') {
        uplcHex = compiledContract.toBuffer().toString('hex');
      } else if (typeof compiledContract === 'string') {
        uplcHex = compiledContract;
      } else if (compiledContract.hex) {
        uplcHex = compiledContract.hex;
      } else if (compiledContract.toHex && typeof compiledContract.toHex === 'function') {
        uplcHex = compiledContract.toHex();
      } else {
        // Try to get raw bytes
        const bytes = compiledContract.bytes || compiledContract._bytes || compiledContract;
        if (bytes instanceof Uint8Array) {
          uplcHex = Buffer.from(bytes).toString('hex');
        } else {
          console.error('Unknown compiled contract format:', typeof compiledContract, Object.keys(compiledContract || {}));
          process.exit(1);
        }
      }
    } catch (err) {
      console.error('Error during compilation:', err.message);
      console.error('Stack:', err.stack);
      process.exit(1);
    }
  } else {
    console.error('No validator or script to compile');
    process.exit(1);
  }
  
  // Write output
  const outputFile = path.join('${outputDir}', '${baseName}.uplc');
  fs.writeFileSync(outputFile, uplcHex);
  
  console.log(\`Generated: \${outputFile}\`);
  
  // Save metadata
  const metadataFile = path.join('${outputDir}', '${baseName}.json');
  const metadata = {
    source: '${path.basename(tsFile)}',
    uplc: uplcHex,
    size: uplcHex.length / 2,
    generated: new Date().toISOString()
  };
  fs.writeFileSync(metadataFile, JSON.stringify(metadata, null, 2));
} catch (err) {
  console.error('Compilation error:', err.message);
  console.error('Stack:', err.stack);
  process.exit(1);
}
`;

    fs.writeFileSync(tempScript, scriptContent);
    
    // Execute the temporary script
    execSync(`node ${tempScript}`, { 
      stdio: 'inherit',
      cwd: projectRoot 
    });
    
    // Clean up temp script
    fs.unlinkSync(tempScript);
    
  } catch (error) {
    console.error(`Error compiling ${path.basename(tsFile)}:`, error.message);
  }
}

console.log('\nplu-ts compilation complete!');
console.log(`UPLC files written to: ${outputDir}`);