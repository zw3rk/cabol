// Throwaway probe: does read_absent complete if k3 is PRESENT but maps to a null value?
// Tries two shapes for the Bytes<32> key cell AlignedValue.
import * as RT from '@midnight-ntwrk/compact-runtime';
import { Contract as C3 } from '/Users/angerman/Projects/zw3rk/cabol/SCRATCH/midnight-membership-re-2026-10-04/contracts/C3-absent-read/out/contract/index.js';

const k3 = new Uint8Array(32).fill(0x33);
const c3 = new C3({});
const al32 = [{ tag: 'atom', value: { tag: 'bytes', length: 32 } }];

const candidates = [
  ['CompactTypeBytes key + null value', new RT.CompactTypeBytes(32).toValue(k3), RT.StateValue.newNull()],
];

for (const [label, ksv, vsv] of candidates) {
  try {
    const m = new RT.StateMap();
    m.insert(ksv, vsv);
    const sv = RT.StateValue.newArray().arrayPush(RT.StateValue.newMap(m));
    const charged = new RT.ChargedState(sv);
    console.log(`[${label}] state:`, charged.toString(true));
    const rd = c3.circuits.read_absent({ currentQueryContext: new RT.QueryContext(charged, RT.dummyContractAddress()), costModel: RT.CostModel.initialCostModel() }, k3);
    console.log(`[${label}] read_absent(k3->null): OK result =`, rd.result);
    const popeq = rd.proofData.publicTranscript.filter((o) => o.popeq !== undefined);
    console.log(`[${label}] popeq shape:`, JSON.stringify(JSON.parse(JSON.stringify(popeq, (_, v) => (typeof v === 'bigint' ? v.toString() : v instanceof Uint8Array ? Array.from(v) : v)))));
    break;
  } catch (e) {
    console.log(`[${label}] FAILED:`, String(e).slice(0, 140));
  }
}
