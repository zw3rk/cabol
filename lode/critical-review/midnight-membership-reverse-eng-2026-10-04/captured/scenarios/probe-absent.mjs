// Throwaway probe: read_absent variants — empty map vs non-empty map (absent key).
import * as RT from '@midnight-ntwrk/compact-runtime';
import { Contract as C3 } from '/Users/angerman/Projects/zw3rk/cabol/SCRATCH/midnight-membership-re-2026-10-04/contracts/C3-absent-read/out/contract/index.js';
import { Contract as C1 } from '/Users/angerman/Projects/zw3rk/cabol/SCRATCH/midnight-membership-re-2026-10-04/contracts/C1-map-rw/out/contract/index.js';

const k3 = new Uint8Array(32).fill(0x33);
const kOther = new Uint8Array(32).fill(0x0d);
const mk = (ch) => ({ currentQueryContext: new RT.QueryContext(ch, RT.dummyContractAddress()), costModel: RT.CostModel.initialCostModel() });

const c3 = new C3({});
const init3 = () => c3.initialState({ initialPrivateState: {}, initialZswapLocalState: RT.emptyZswapLocalState() }).currentContractState.data;

// variant 1: C3 read_absent on EMPTY map (s5 as asked)
try {
  const rd = c3.circuits.read_absent(mk(init3()), k3);
  console.log('C3 read_absent EMPTY map: OK result =', rd.result);
} catch (e) { console.log('C3 read_absent EMPTY map: THREW:', String(e).slice(0, 100)); }

// variant 2: C3 seed(kOther); read_absent(k3) — non-empty map, absent key (s6 as asked)
try {
  const ch0 = init3();
  const seed = c3.circuits.seed(mk(ch0), kOther);
  const chO = new RT.ChargedState(seed.context.currentQueryContext.state.state);
  console.log('after seed(kOther):', chO.toString(true));
  const rd = c3.circuits.read_absent(mk(chO), k3);
  console.log('C3 read_absent NON-EMPTY map (absent k3): OK result =', rd.result);
  const popeq = rd.proofData.publicTranscript.filter((o) => o.popeq !== undefined);
  console.log('popeq shape:', JSON.stringify(JSON.parse(JSON.stringify(popeq, (_, v) => (typeof v === 'bigint' ? v.toString() : v instanceof Uint8Array ? Array.from(v) : v)))));
} catch (e) { console.log('C3 read_absent NON-EMPTY map (absent k3): THREW:', String(e).slice(0, 100)); }

// variant 3: C1 read on NON-EMPTY map, absent key (does empty-vs-nonempty matter?)
const c1 = new C1({});
const init1 = () => c1.initialState({ initialPrivateState: {}, initialZswapLocalState: RT.emptyZswapLocalState() }).currentContractState.data;
try {
  const ch0 = init1();
  const ins = c1.circuits.insert(mk(ch0), kOther, 7n);
  const chO = new RT.ChargedState(ins.context.currentQueryContext.state.state);
  const rd = c1.circuits.read(mk(chO), k3);
  console.log('C1 read NON-EMPTY map (absent k3): OK result =', rd.result);
} catch (e) { console.log('C1 read NON-EMPTY map (absent k3): THREW:', String(e).slice(0, 100)); }
