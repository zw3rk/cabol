// Throwaway probe: verify contract.initialState + circuit calls work for C0/C1/C2/C3 shapes.
import * as RT from '@midnight-ntwrk/compact-runtime';
import { Contract as C0 } from '/Users/angerman/Projects/zw3rk/cabol/SCRATCH/midnight-membership-re-2026-10-04/contracts/C0-scalar-control/out/contract/index.js';

const c0 = new C0({});
const cr = c0.initialState({ initialPrivateState: {}, initialZswapLocalState: RT.emptyZswapLocalState() });
console.log('initialState keys:', Object.keys(cr));
const charged = cr.currentContractState.data;
console.log('C0 post-constructor state:', charged.toString(true));

const mkctx = () => ({ currentQueryContext: new RT.QueryContext(charged, RT.dummyContractAddress()), costModel: RT.CostModel.initialCostModel() });
const w = c0.circuits.write(mkctx(), 7n);
const charged7 = new RT.ChargedState(w.context.currentQueryContext.state.state);
console.log('after write(7):', charged7.toString(true));
const rd = c0.circuits.read({ currentQueryContext: new RT.QueryContext(charged7, RT.dummyContractAddress()), costModel: RT.CostModel.initialCostModel() });
console.log('read result:', rd.result, '| proofData keys:', Object.keys(rd.proofData), '| gasCost:', rd.gasCost);
console.log('popeq ops in read transcript:', JSON.stringify(rd.proofData.publicTranscript.filter((o) => o.popeq !== undefined), (k, v) => (typeof v === 'bigint' ? v.toString() : v instanceof Uint8Array ? Array.from(v) : v)));
console.log('input/output:', JSON.stringify({ input: rd.proofData.input, output: rd.proofData.output }, (k, v) => (typeof v === 'bigint' ? v.toString() : v instanceof Uint8Array ? Array.from(v) : v)));
