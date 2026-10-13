// Throwaway diagnostic: full guarded_insert transcript replay vs absent state at x1/x10/x100 gas.
import * as RT from '@midnight-ntwrk/compact-runtime';
import { Contract as C2 } from '/Users/angerman/Projects/zw3rk/cabol/SCRATCH/midnight-membership-re-2026-10-04/contracts/C2-member-guard/out/contract/index.js';

const k2 = new Uint8Array(32).fill(0xcd);
const c = new C2({});
const charged0 = c.initialState({ initialPrivateState: {}, initialZswapLocalState: RT.emptyZswapLocalState() }).currentContractState.data;
const mk = (ch) => ({ currentQueryContext: new RT.QueryContext(ch, RT.dummyContractAddress()), costModel: RT.CostModel.initialCostModel() });
const g = c.circuits.guarded_insert(mk(charged0), k2, 9n);
const scale = (f) => ({ readTime: g.gasCost.readTime * f, computeTime: g.gasCost.computeTime * f, bytesWritten: g.gasCost.bytesWritten * f, bytesDeleted: g.gasCost.bytesDeleted * f });
console.log('gasCost:', JSON.stringify(g.gasCost, (_, v) => (typeof v === 'bigint' ? v.toString() : v)));

const eff = { claimedNullifiers: [], claimedShieldedReceives: [], claimedShieldedSpends: [], claimedContractCalls: [], shieldedMints: new Map(), unshieldedMints: new Map(), unshieldedInputs: new Map(), unshieldedOutputs: new Map(), claimedUnshieldedSpends: new Map() };
const tryGas = (label, gas) => {
  const fresh = c.initialState({ initialPrivateState: {}, initialZswapLocalState: RT.emptyZswapLocalState() }).currentContractState.data;
  try {
    const qc = new RT.QueryContext(fresh, RT.dummyContractAddress());
    qc.runTranscript({ gas, effects: eff, program: g.proofData.publicTranscript }, RT.CostModel.initialCostModel());
    console.log(label, ': OK');
  } catch (e) {
    console.log(label, ': THREW', String(e).slice(0, 120));
  }
};
tryGas('gas=x1(gasCost)', g.gasCost);
tryGas('gas=x10', scale(10n));
tryGas('gas=x100', scale(100n));
