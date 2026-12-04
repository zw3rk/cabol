// Shared helpers for the midnight-membership scenario gathers.
// Semantics are copied verbatim from the controller prototypes:
//   smoke/gather.mjs   (gather, replay controls, body building)
//   smoke/doctor.mjs   (popeq-result doctoring)
//   smoke/doctor2.mjs  (fully-consistent lie: popeq AND output)
import * as RT from '@midnight-ntwrk/compact-runtime';
import * as L from '@midnight-ntwrk/ledger-v8';
import * as fs from 'node:fs';
import * as path from 'node:path';

export const SCRATCH = '/Users/angerman/Projects/zw3rk/cabol/SCRATCH/midnight-membership-re-2026-10-04';

export const OUT_DIRS = {
  C0: path.join(SCRATCH, 'contracts/C0-scalar-control/out'),
  C1: path.join(SCRATCH, 'contracts/C1-map-rw/out'),
  C2: path.join(SCRATCH, 'contracts/C2-member-guard/out'),
  C3: path.join(SCRATCH, 'contracts/C3-absent-read/out'),
};

// wasm Fr objects serialize as {"0":N}; bigint -> string; Uint8Array -> array.
// (prototype gather.mjs dumpOps, verbatim)
export const dumpOps = (ops) => JSON.parse(JSON.stringify(ops, (_, v) => (typeof v === 'bigint' ? v.toString() : v instanceof Uint8Array ? Array.from(v) : v)));

export const key = (byte) => new Uint8Array(32).fill(byte);

// Post-constructor (post-deployment) ledger state, via the compiled contract's
// own initialState. `.data` is the ChargedState (onchain-runtime-v3 ContractState.data).
export const initialCharged = (Contract) =>
  new Contract({}).initialState({ initialPrivateState: {}, initialZswapLocalState: RT.emptyZswapLocalState() })
    .currentContractState.data;

export const chargedAfter = (r) => new RT.ChargedState(r.context.currentQueryContext.state.state);

export const mkctx = (charged) => ({
  currentQueryContext: new RT.QueryContext(charged, RT.dummyContractAddress()),
  costModel: RT.CostModel.initialCostModel(),
});

// ---- replay controls (prototype gather.mjs tryReplay, verbatim semantics) ----
export const emptyEffects = () => ({
  claimedNullifiers: [], claimedShieldedReceives: [], claimedShieldedSpends: [],
  claimedContractCalls: [], shieldedMints: new Map(), unshieldedMints: new Map(),
  unshieldedInputs: new Map(), unshieldedOutputs: new Map(), claimedUnshieldedSpends: new Map(),
});
export const transcriptOf = (r) => ({ gas: r.gasCost, effects: emptyEffects(), program: r.proofData.publicTranscript });
export const tryReplay = (label, state, r) => {
  try {
    const qc = new RT.QueryContext(state, RT.dummyContractAddress());
    qc.runTranscript(transcriptOf(r), RT.CostModel.initialCostModel());
    console.log(label, ': replay OK');
    return `${label} : replay OK`;
  } catch (e) {
    console.log(label, ': replay THREW:', String(e).slice(0, 200));
    return `${label} : replay THREW: ${String(e).slice(0, 200)}`;
  }
};

// Replay an explicit program (e.g. a transcript prefix) against a state.
export const tryReplayProgram = (label, state, program, gas) => {
  try {
    const qc = new RT.QueryContext(state, RT.dummyContractAddress());
    qc.runTranscript({ gas, effects: emptyEffects(), program }, RT.CostModel.initialCostModel());
    console.log(label, ': replay OK');
    return `${label} : replay OK`;
  } catch (e) {
    console.log(label, ': replay THREW:', String(e).slice(0, 200));
    return `${label} : replay THREW: ${String(e).slice(0, 200)}`;
  }
};

// ---- body building (prototype gather.mjs + doctor.mjs/doctor2.mjs, verbatim) ----
// doctorOps(publicTranscript) -> (possibly doctored) ops; doctorOutput(output) -> output.
export function writeBodies({ dir, base, circuitName, proofData, outDir, doctorOps, doctorOutput }) {
  const ops = doctorOps ? doctorOps(proofData.publicTranscript) : proofData.publicTranscript;
  const output = doctorOutput ? doctorOutput(proofData.output) : proofData.output;
  const pre = L.proofDataIntoSerializedPreimage(proofData.input, output, ops, proofData.privateTranscriptOutputs, circuitName);
  const ir = fs.readFileSync(path.join(outDir, 'zkir', `${circuitName}.bzkir`));
  fs.writeFileSync(path.join(dir, `${base}.check-body`), L.createCheckPayload(pre, ir));
  fs.writeFileSync(path.join(dir, `${base}.prove-body`), L.createProvingPayload(pre, undefined, {
    proverKey: fs.readFileSync(path.join(outDir, 'keys', `${circuitName}.prover`)),
    verifierKey: fs.readFileSync(path.join(outDir, 'keys', `${circuitName}.verifier`)),
    ir,
  }));
  return {
    base,
    circuitName,
    key_location: circuitName,
    preimageBytes: pre.length,
    checkBodyBytes: fs.statSync(path.join(dir, `${base}.check-body`)).size,
    proveBodyBytes: fs.statSync(path.join(dir, `${base}.prove-body`)).size,
    ops: dumpOps(ops),
    output: dumpOps([output])[0],
    input: dumpOps([proofData.input])[0],
  };
}

// Doctor helpers (prototype doctor.mjs/doctor2.mjs pattern, verbatim):
// replace every popeq result value; optionally the circuit output value.
export const liePopeq = (lieValue) => (ops) => ops.map((op) => {
  if (op.popeq !== undefined) {
    console.log(`  original popeq result: ${JSON.stringify(dumpOps([op]))}`);
    const doctored = { popeq: { ...op.popeq, result: { value: RT.bigIntToValue(lieValue), alignment: op.popeq.result.alignment } } };
    console.log(`  doctored popeq result -> ${lieValue}: ${JSON.stringify(dumpOps([doctored]))}`);
    return doctored;
  }
  return op;
});
export const lieOutput = (lieValue) => (output) => {
  const doctored = { value: RT.bigIntToValue(lieValue), alignment: output.alignment };
  console.log(`  doctored circuit output -> ${lieValue}: ${JSON.stringify(dumpOps([doctored]))}`);
  return doctored;
};

export const writeJson = (file, obj) => fs.writeFileSync(file, JSON.stringify(obj, null, 1));
