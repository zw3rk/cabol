(* Midnight-js consumable package emission (Lane X item 3).

   Assembles, per compile, the package a midnight-js dapp consumes:
   - contract/index.js — the Lane E executor
     (cabol-compact-executor 0.1.0, embedded below) bundled with this
     compile's exec-IR, exposing the { Contract, ledger, pureCircuits,
     contractReferenceLocations } surface compactc's per-contract
     index.js exposes.
   - zkir/<circuit>.bzkir — serializer-owned binary ZKIR copies.
   - keys/<circuit>.prover / .verifier — lifecycle key copies.
   - compiler/contract-info.json — honest CABOL-valued metadata:
     real CABOL compiler identity (never compactc's), the circuit list,
     and the zkir/key availability each circuit actually has.

   The embedded executor sources are byte-exact copies of the
   G3-accepted Lane E interpreter; {!executor_source_digests} pins
   their sha256 so any drift fails the suite. Witnesses are NOT part
   of the package (dapp-provided, as with compactc output).
*)

let executor_name = "cabol-compact-executor"

let executor_version = "0.1.0"

(* Byte-exact Lane E sources. Pinned digests (sha256), updated for Lane
   M2b (ledger() map accessors: member/size/isEmpty/[Symbol.iterator];
   2026-10-05) and the 0.9.2 Field range/modular-arithmetic fix
   (descriptors.mjs + runner.mjs; keep in sync with
   executor_source_digests below):
   - descriptors.mjs: 92ed1512800d25be1e4e8bb30ac838604e8da1f4eec95163d772f42196e5166d
   - runner.mjs:      a753530daf9360971b539749b5ba71740ad69b0bd065f0903c7d15c0b4a37585
   - contract.mjs:    e8e56e390aa050dbd6c27e3b1c2de21994f8574968094e118a506acd406f23de
*)
let executor_descriptors_source = {|// cabol-compact-executor: descriptor construction (SCHEMA §1).
// uint -> CompactTypeUnsignedInteger(BigInt(max), bits/8); bytes ->
// CompactTypeBytes(length); boolean; field. Alignment and toValue/fromValue
// then come from the runtime, identical to compactc's descriptors.
import * as RT from '@midnight-ntwrk/compact-runtime';

// BLS12-381 scalar field range: 0 <= x <= MAX_FIELD (= r - 1). Field
// arithmetic wraps modulo FIELD_MODULUS = MAX_FIELD + 1.
export const MAX_FIELD =
  52435875175126190479447740508185965837690552500527637822603658699938581184512n;
export const FIELD_MODULUS = MAX_FIELD + 1n;

export function buildDescriptor(def) {
  switch (def.kind) {
    case 'uint':
      return new RT.CompactTypeUnsignedInteger(BigInt(def.max), def.bits / 8);
    case 'bytes':
      return new RT.CompactTypeBytes(def.length);
    case 'boolean':
      return RT.CompactTypeBoolean;
    case 'field':
      return RT.CompactTypeField;
    case 'vector':
      // C6 admits only the fixed two-element public Uint64 boundary.
      // The descriptor table below also checks the referenced element ID.
      if (def.compactType !== 'Vector<Uint<64>>' || def.length !== 2 ||
          def.element?.compactType !== 'Uint<64>' ||
          typeof def.element.descriptor !== 'string') {
        throw new RT.CompactError(`cabol-compact-executor: unsupported vector descriptor '${def.id}'`);
      }
      return new RT.CompactTypeVector(2,
        new RT.CompactTypeUnsignedInteger(18446744073709551615n, 8));
    case 'map': {
      // SCHEMA §1 (Lane M1/E1): a map descriptor is a schema-level
      // composite (kind 'map' + key/value sub-descriptor refs), never a
      // runtime CompactType. Ledger map cells are touched ONLY through the
      // query-map-read/query-map-insert op programs (Lane M2a) and the
      // ledger() map accessors (Lane M2b), whose builders resolve
      // def.key.descriptor / def.value.descriptor through the same table;
      // using the map descriptor itself as a value codec fails closed here
      // (a StateMap has no scalar encoding).
      const codecError = () => {
        throw new RT.CompactError(
          `cabol-compact-executor: map descriptor '${def.id}' has no scalar value codec (ledger map cells are read/written via query-map-read/query-map-insert op programs)`
        );
      };
      return { alignment: codecError, toValue: codecError, fromValue: codecError };
    }
    default:
      throw new RT.CompactError(`cabol-compact-executor: unknown descriptor kind '${def.kind}' (id ${def.id})`);
  }
}

export function buildDescriptorMap(descriptors) {
  const map = new Map();
  for (const def of descriptors ?? []) {
    if (map.has(def.id)) {
      throw new RT.CompactError(`cabol-compact-executor: duplicate descriptor id '${def.id}'`);
    }
    map.set(def.id, { def, rt: buildDescriptor(def) });
  }
  for (const { def } of map.values()) {
    if (def.kind !== 'vector') continue;
    const element = map.get(def.element.descriptor)?.def;
    if (element?.kind !== 'uint' || element.compactType !== 'Uint<64>' ||
        element.bits !== 64 || element.max !== '18446744073709551615') {
      throw new RT.CompactError(`cabol-compact-executor: vector '${def.id}' element descriptor mismatch`);
    }
  }
  return map;
}

export const lookupDescriptor = (map, id, where) => {
  const d = map.get(id);
  if (!d) throw new RT.CompactError(`cabol-compact-executor: ${where}: unknown descriptor '${id}'`);
  return d;
};

// Zero value per descriptor kind (compactc initialState structure phase).
export function zeroValue(entry) {
  switch (entry.def.kind) {
    case 'uint':
      return 0n;
    case 'bytes':
      return new Uint8Array(entry.def.length);
    case 'boolean':
      return false;
    case 'field':
      return 0n;
    default:
      throw new RT.CompactError(`cabol-compact-executor: no zero value for descriptor kind '${entry.def.kind}'`);
  }
}

// Typed constant resolution (SCHEMA §2/§3: cells + constant wires).
export function constantValue(c, where) {
  switch (c.kind) {
    case 'uint':
      return BigInt(c.value);
    case 'bytes':
      return new Uint8Array(Buffer.from(c.hex, 'hex'));
    case 'boolean':
      return !!c.value;
    case 'field': {
      const v = BigInt(c.value);
      if (v < 0n || v > MAX_FIELD) {
        throw new RT.CompactError(`cabol-compact-executor: ${where}: field constant out of range`);
      }
      return v;
    }
    default:
      throw new RT.CompactError(`cabol-compact-executor: ${where}: unknown constant kind '${c.kind}'`);
  }
}

const isByteView = (v) =>
  v != null && v.buffer instanceof ArrayBuffer && v.BYTES_PER_ELEMENT === 1;

function isUint64Pair(value) {
  if (!Array.isArray(value) || value.length !== 2) return false;
  for (let i = 0; i < 2; i++) {
    if (!Object.hasOwn(value, i) || typeof value[i] !== 'bigint' ||
        value[i] < 0n || value[i] > 18446744073709551615n) return false;
  }
  return true;
}

// Argument/witness-result validation, mirroring compactc's emitted checks
// (same RT.typeError entry point; location names the exec-IR circuit since
// CABOL sources have no contract.compact line numbers).
export function checkValue(entry, value, who, what, where) {
  const { def } = entry;
  let ok = false;
  if (def.kind === 'bytes') {
    ok = isByteView(value) && value.length === def.length;
  } else if (def.kind === 'uint') {
    ok = typeof value === 'bigint' && value >= 0n && value <= BigInt(def.max);
  } else if (def.kind === 'boolean') {
    ok = typeof value === 'boolean';
  } else if (def.kind === 'field') {
    ok = typeof value === 'bigint' && value >= 0n && value <= MAX_FIELD;
  } else if (def.kind === 'vector' && def.compactType === 'Vector<Uint<64>>' &&
             def.length === 2) {
    ok = isUint64Pair(value);
  }
  if (!ok) RT.typeError(who, what, where, def.compactType ?? def.kind, value);
  return value;
}
|}

let executor_runner_source = {|// cabol-compact-executor: circuit runner (SCHEMA §3.1, §4).
// Interprets body steps in order through the same runtime entry points
// compactc's generated executors use, so transcripts AND gasCost match.
import * as RT from '@midnight-ntwrk/compact-runtime';
import { checkValue, constantValue, lookupDescriptor, MAX_FIELD, FIELD_MODULUS } from './descriptors.mjs';

const envGet = (env, wire, what) => {
  if (!(wire in env)) {
    throw new RT.CompactError(`cabol-compact-executor: ${what}: unbound wire '${wire}'`);
  }
  const v = env[wire];
  // A ledger-MAP wire binds a non-readable cell reference, never a value
  // (SCHEMA §3.1: each wire binds exactly once; the field Idx of a map
  // cell is folded into the consuming query-map-read/query-map-insert
  // step — Lane M2a/F2). Consuming the reference as a value is a schema
  // gap and fails closed, exactly like an unbound ledger wire.
  if (v != null && typeof v === 'object' && v.__ledgerMapRef != null) {
    throw new RT.CompactError(
      `cabol-compact-executor: ${what}: wire '${wire}' is a ledger map cell reference, not a value`
    );
  }
  return v;
};

const isBytes = (v) => v != null && v.buffer instanceof ArrayBuffer && v.BYTES_PER_ELEMENT === 1;

// Field-typed wire detection for modular arithmetic: a binary-op result is
// a Field iff either operand wire's descriptor kind is 'field'. Uint
// arithmetic is untouched (values stay exact bigints, underflow included).
function isFieldWire(dx, ref) {
  const descId = dx?.wireDescs?.get(ref?.wire);
  if (descId == null) return false;
  return dx?.descriptors?.get(descId)?.def?.kind === 'field';
}

function assertFieldOperand(v, where, what) {
  if (typeof v !== 'bigint' || v < 0n || v > MAX_FIELD) {
    throw new RT.CompactError(`cabol-compact-executor: ${where}: ${what} field operand out of range`);
  }
}

function fieldAdd(l, r, where) {
  assertFieldOperand(l, where, 'add left');
  assertFieldOperand(r, where, 'add right');
  return (l + r) % FIELD_MODULUS;
}

function fieldSub(l, r, where) {
  assertFieldOperand(l, where, 'subtract left');
  assertFieldOperand(r, where, 'subtract right');
  return ((l - r) % FIELD_MODULUS + FIELD_MODULUS) % FIELD_MODULUS;
}

// compactc emits one _equal_N helper per compared type (strict === for
// scalars, elementwise for bytes). The generic form dispatches on value
// shape; anything else fails closed.
function compactEqual(l, r) {
  if (isBytes(l) && isBytes(r)) {
    return l.length === r.length && l.every((x, i) => r[i] === x);
  }
  if (isBytes(l) || isBytes(r)) return false;
  return l === r;
}

export function evalExpr(expr, env, dx, where) {
  const w = (ref, role) => envGet(env, ref.wire, `${where}: ${role ?? 'operand'} wire`);
  switch (expr.kind) {
    case 'reference':
      // A ledger-MAP wire never holds a value (Lane M2a/F2): the reference
      // row binds a non-readable cell marker under its `into` wire; the
      // consuming query-map-read/query-map-insert step carries the cell +
      // key directly. Reading the marker as a value fails closed in
      // envGet. Scalar ledger wires stay unbound (envGet throws below).
      if (dx.ledgerMapWires?.has(expr.wire)) return { __ledgerMapRef: expr.wire };
      return w(expr, 'reference');
    case 'uint-literal':
      return BigInt(expr.value);
    case 'index-access': {
      if (expr.length !== 2) {
        throw new RT.CompactError(`cabol-compact-executor: ${where}: unsupported vector index width`);
      }
      const receiver = w(expr.receiver, 'vector receiver');
      const index = w(expr.index, 'vector index');
      if (!Array.isArray(receiver) || receiver.length !== 2 ||
          receiver.some((element) => typeof element !== 'bigint' ||
            element < 0n || element > 18446744073709551615n) ||
          typeof index !== 'bigint') {
        throw new RT.CompactError(`cabol-compact-executor: ${where}: malformed fixed Uint64 vector index`);
      }
      RT.assert(index >= 0n && index < 2n, 'VECTOR_INDEX_RANGE');
      return receiver[Number(index)];
    }
    case 'boolean-literal':
      return !!expr.value;
    case 'bytes-literal':
      return new Uint8Array(Buffer.from(expr.hex, 'hex'));
    case 'pad-bytes': {
      const v = new Uint8Array(w(expr.value, 'pad-bytes value'));
      if (v.length === expr.width) return v;
      if (v.length > expr.width) {
        throw new RT.CompactError(
          `cabol-compact-executor: ${where}: pad-bytes width ${expr.width} < value length ${v.length}`
        );
      }
      const out = new Uint8Array(expr.width); // zero right-pad (SCHEMA §2 convention)
      out.set(v, 0);
      return out;
    }
    case 'bytes-concat': {
      const parts = expr.parts.map((p) => new Uint8Array(w(p, 'bytes-concat part')));
      const out = new Uint8Array(parts.reduce((n, p) => n + p.length, 0));
      let off = 0;
      for (const p of parts) {
        out.set(p, off);
        off += p.length;
      }
      return out;
    }
    case 'slice': {
      const src = new Uint8Array(w(expr.source, 'slice source'));
      if (expr.offset < 0 || expr.width < 0 || expr.offset + expr.width > src.length) {
        throw new RT.CompactError(
          `cabol-compact-executor: ${where}: slice [${expr.offset},${expr.offset + expr.width}) out of range (len ${src.length})`
        );
      }
      return src.slice(expr.offset, expr.offset + expr.width);
    }
    case 'binary-op': {
      const l = w(expr.left, 'binary-op left');
      const r = w(expr.right, 'binary-op right');
      switch (expr.operatorKind ?? expr.operator) {
        case 'equal':
        case '==':
          return compactEqual(l, r);
        case 'not-equal':
        case '!=':
          return !compactEqual(l, r);
        case 'greater-than':
        case '>':
          return l > r;
        case 'less-than':
        case '<':
          return l < r;
        case 'and':
        case '&&':
          return l && r;
        case 'add':
        case '+':
          return (isFieldWire(dx, expr.left) || isFieldWire(dx, expr.right))
            ? fieldAdd(l, r, where) : l + r;
        case 'subtract':
        case '-':
          return (isFieldWire(dx, expr.left) || isFieldWire(dx, expr.right))
            ? fieldSub(l, r, where) : l - r;
        default:
          throw new RT.CompactError(`cabol-compact-executor: ${where}: unknown binary operator '${expr.operator}' (${expr.operatorKind})`);
      }
    }
    case 'unary-op': {
      const v = w(expr.operand, 'unary-op operand');
      if (expr.operator === '!') return !v;
      throw new RT.CompactError(`cabol-compact-executor: ${where}: unknown unary operator '${expr.operator}'`);
    }
    case 'conditional':
      // Operands are wires (pre-evaluated), so the JS-ternary choice below
      // is observationally identical to lazy compactc semantics.
      return w(expr.condition, 'conditional condition') ? w(expr.then, 'conditional then') : w(expr.else, 'conditional else');
    case 'persistent-hash': {
      // Composite tuple semantics per SCHEMA §1: ordered toValue concat,
      // exactly as compactc's _tuple_N.toValue.
      const parts = expr.inputs.map((inp) => ({
        rt: lookupDescriptor(dx.descriptors, inp.descriptor, where).rt,
        value: w(inp, 'persistent-hash input'),
      }));
      const tuple = {
        alignment: () => parts.flatMap((p) => p.rt.alignment()),
        toValue: (vals) => vals.flatMap((v, i) => parts[i].rt.toValue(v)),
        fromValue: (vals) => parts.map((p) => p.rt.fromValue(vals)),
      };
      return RT.persistentHash(tuple, parts.map((p) => p.value));
    }
    default:
      throw new RT.CompactError(`cabol-compact-executor: ${where}: unknown expr kind '${expr.kind}'`);
  }
}

// Exact compactc query programs (dup/idx/popeq resp. push/push/ins).
export function readProgram(cell, dcell) {
  if (!dcell) {
    throw new RT.CompactError('cabol-compact-executor: query-read needs the dcell descriptor (absent from exec-IR)');
  }
  return [
    { dup: { n: 0 } },
    {
      idx: {
        cached: false,
        pushPath: false,
        path: [
          { tag: 'value', value: { value: dcell.rt.toValue(BigInt(cell)), alignment: dcell.rt.alignment() } },
        ],
      },
    },
    { popeq: { cached: false, result: undefined } },
  ];
}

export function writeProgram(cell, value, desc, dcell) {
  if (!dcell) {
    throw new RT.CompactError('cabol-compact-executor: query-write needs the dcell descriptor (absent from exec-IR)');
  }
  return [
    {
      push: {
        storage: false,
        value: RT.StateValue.newCell({ value: dcell.rt.toValue(BigInt(cell)), alignment: dcell.rt.alignment() }).encode(),
      },
    },
    {
      push: {
        storage: true,
        value: RT.StateValue.newCell({ value: desc.rt.toValue(value), alignment: desc.rt.alignment() }).encode(),
      },
    },
    { ins: { cached: false, n: 1 } },
  ];
}

// Shared Idx path entries (Lane M2a): compactc encodes every observed path
// entry as { tag: 'value', value: <AlignedValue> } (op-tables cross-cutting
// invariant); the ledger field index rides the path dcell-encoded, a read
// key rides it as the disclosed gather-time value.
const cellPathEntry = (dcell, cell) => {
  if (!dcell) {
    throw new RT.CompactError('cabol-compact-executor: map ops need the dcell descriptor (absent from exec-IR)');
  }
  return { value: dcell.rt.toValue(BigInt(cell)), alignment: dcell.rt.alignment() };
};

const valuePathEntry = (desc, value) => ({
  value: desc.rt.toValue(value),
  alignment: desc.rt.alignment(),
});

// Exact compactc 0.31.1 constructor map-init program (op-tables "Map
// field"): push key cell; push empty StateMap; ins{cached:false}. Consumed
// by the constructor's init pass for cells whose initial carries the
// map-initial marker (SCHEMA §2).
export function mapInitProgram(cell, dcell) {
  return [
    {
      push: {
        storage: false,
        value: RT.StateValue.newCell(cellPathEntry(dcell, cell)).encode(),
      },
    },
    { push: { storage: true, value: RT.StateValue.newMap(new RT.StateMap()).encode() } },
    { ins: { cached: false, n: 1 } },
  ];
}

// Exact compactc map-read program (ANALYSIS 2.1 C1 read): dup; idx
// {cached:false,pushPath:false,path:[value field]}; idx{cached:false,
// pushPath:false,path:[value key]}; popeq{cached:false}. An absent key
// fails closed inside RT.queryLedgerState itself — CompactError
// 'expected a cell, received null' (C3 capture; probed on 0.16.x) — so no
// default-value claim can exist, exactly like compactc's gather.
export function mapReadProgram(cell, key, dkey, dcell) {
  return [
    { dup: { n: 0 } },
    {
      idx: {
        cached: false,
        pushPath: false,
        path: [{ tag: 'value', value: cellPathEntry(dcell, cell) }],
      },
    },
    {
      idx: {
        cached: false,
        pushPath: false,
        path: [{ tag: 'value', value: valuePathEntry(dkey, key) }],
      },
    },
    { popeq: { cached: false, result: undefined } },
  ];
}

// Exact compactc map-insert program (ANALYSIS 2.1 insert row):
// idx{cached:false,pushPath:true,path:[value field]}; push{storage:false,
// Cell(key)}; push{storage:true,Cell(value)}; ins{cached:false,n:1};
// ins{cached:true,n:1}. queryLedgerState applies the state mutation (new
// map with the key inserted) to the query-context state.
export function mapInsertProgram(cell, key, value, dkey, dvalue, dcell) {
  return [
    {
      idx: {
        cached: false,
        pushPath: true,
        path: [{ tag: 'value', value: cellPathEntry(dcell, cell) }],
      },
    },
    {
      push: {
        storage: false,
        value: RT.StateValue.newCell(valuePathEntry(dkey, key)).encode(),
      },
    },
    {
      push: {
        storage: true,
        value: RT.StateValue.newCell(valuePathEntry(dvalue, value)).encode(),
      },
    },
    { ins: { cached: false, n: 1 } },
    { ins: { cached: true, n: 1 } },
  ];
}

// Auto-generated ledger() map accessors (Lane M2b): compactc's exact
// accessor op programs (op-tables "Accessors for map m" :115-154; C1
// index.js:251-314). Every accessor ends popeq{cached:true} — the
// cached:true-for-boolean/accessor-results invariant (op-tables :242-248).
//
// Canonical codecs for the accessor results: compactc bakes one descriptor
// per returned/compared type. The size count and isEmpty's compared zero
// are Uint<64>-coded and member/isEmpty results are Boolean-coded (the C1
// capture's _descriptor_1/_descriptor_2) — a count and a boolean are never
// the map's value type, so they do not ride dvalue (_descriptor_1 doubles
// as C1's value descriptor only because that fixture's value type is
// Uint<64>).
export const mapCountType = new RT.CompactTypeUnsignedInteger(18446744073709551615n, 8);
export const mapPredicateType = RT.CompactTypeBoolean;

// member: dup{n:0}; idx{cached:false,pushPath:false,path:[value field]};
// push{storage:false,Cell(key)}; 'member'; popeq{cached:true} (C1 member).
export function mapMemberProgram(cell, key, dkey, dcell) {
  return [
    { dup: { n: 0 } },
    {
      idx: {
        cached: false,
        pushPath: false,
        path: [{ tag: 'value', value: cellPathEntry(dcell, cell) }],
      },
    },
    {
      push: {
        storage: false,
        value: RT.StateValue.newCell(valuePathEntry(dkey, key)).encode(),
      },
    },
    'member',
    { popeq: { cached: true, result: undefined } },
  ];
}

// size: dup{n:0}; idx{cached:false,pushPath:false,path:[value field]};
// 'size'; popeq{cached:true} (C1 size).
export function mapSizeProgram(cell, dcell) {
  return [
    { dup: { n: 0 } },
    {
      idx: {
        cached: false,
        pushPath: false,
        path: [{ tag: 'value', value: cellPathEntry(dcell, cell) }],
      },
    },
    'size',
    { popeq: { cached: true, result: undefined } },
  ];
}

// isEmpty: size's program with push{storage:false, Cell(Uint<64> 0n)} and
// 'eq' inserted before the popeq (C1 isEmpty). The compared zero is the
// SIZE zero (count 0), Uint<64>-coded — exactly the captured
// _descriptor_1.toValue(0n) cell.
export function mapIsEmptyProgram(cell, dcell) {
  return [
    { dup: { n: 0 } },
    {
      idx: {
        cached: false,
        pushPath: false,
        path: [{ tag: 'value', value: cellPathEntry(dcell, cell) }],
      },
    },
    'size',
    {
      push: {
        storage: false,
        value: RT.StateValue.newCell({ value: mapCountType.toValue(0n), alignment: mapCountType.alignment() }).encode(),
      },
    },
    'eq',
    { popeq: { cached: true, result: undefined } },
  ];
}

// Execute a step list. Returns { returned, value } — a `return` step stops
// the sequence (returns may sit in `if` arms; read_status proves it).
export function runSteps(steps, cx) {
  const { descs, dcell, circuitName } = cx;
  for (const s of steps ?? []) {
    const where = `circuit ${circuitName}`;
    switch (s.step) {
      case 'eval':
        cx.env[s.into] = evalExpr(s.expr, cx.env, cx, where);
        // C4/C5 stage both checked arithmetic values before their first map
        // insert. Check at the eval, not at the later insert: otherwise a
        // target overflow can fail after the source map was already updated
        // inside the SDK query context. Ordinary scalar and C1–C3 circuits
        // retain their existing evaluation path.
        if (cx.preflightMapTransfer && s.expr?.kind === 'binary-op' &&
            ['add', '+', 'subtract', '-'].includes(s.expr.operatorKind ?? s.expr.operator)) {
          const value = cx.env[s.into];
          const output = lookupDescriptor(descs, cx.wireDescs.get(s.into), `${where}: transfer arithmetic`);
          if (output.def.kind !== 'uint' || output.def.compactType !== 'Uint<64>') {
            throw new RT.CompactError(`cabol-compact-executor: ${where}: transfer arithmetic must produce Uint<64>`);
          }
          if (typeof value === 'bigint') {
            RT.assert(value >= 0n && value <= BigInt(output.def.max), 'RMW_UINT64_RANGE');
          }
        }
        break;
      case 'query-read': {
        const desc = lookupDescriptor(descs, s.descriptor, where);
        const res = RT.queryLedgerState(cx.context, cx.partialProofData, readProgram(s.cell, dcell));
        cx.env[s.into] = desc.rt.fromValue(res.value);
        break;
      }
      case 'query-write': {
        const desc = lookupDescriptor(descs, s.descriptor, where);
        RT.queryLedgerState(cx.context, cx.partialProofData, writeProgram(s.cell, envGet(cx.env, s.valueWire, `${where}: query-write value`), desc, dcell));
        break;
      }
      case 'query-map-read': {
        // ANALYSIS 2.1 C1 read via mapReadProgram. The key MUST be the
        // resolved/disclosed value bound to keyWire: unbound fails closed
        // (envGet) and anything but a plain key value fails the key
        // descriptor's check (a leaked map-cell reference included).
        const desc = lookupDescriptor(descs, s.descriptor, where);
        if (desc.def.kind !== 'map') {
          throw new RT.CompactError(`cabol-compact-executor: ${where}: query-map-read needs a map descriptor, received kind '${desc.def.kind}'`);
        }
        const dkey = lookupDescriptor(descs, desc.def.key.descriptor, `${where}: query-map-read key descriptor`);
        const dvalue = lookupDescriptor(descs, desc.def.value.descriptor, `${where}: query-map-read value descriptor`);
        const key = checkValue(dkey, envGet(cx.env, s.keyWire, `${where}: query-map-read key`), circuitName, 'map key', where);
        const res = RT.queryLedgerState(cx.context, cx.partialProofData, mapReadProgram(s.cell, key, dkey, dcell));
        cx.env[s.into] = dvalue.rt.fromValue(res.value);
        break;
      }
      case 'query-map-insert': {
        // ANALYSIS 2.1 insert row via mapInsertProgram; the runtime applies
        // the state mutation (new map with the key inserted). mapWrite
        // metadata + disclosure are exec-neutral at the gather layer
        // (same convention as the assign step's disclosure, SCHEMA §3.1).
        const desc = lookupDescriptor(descs, s.descriptor, where);
        if (desc.def.kind !== 'map') {
          throw new RT.CompactError(`cabol-compact-executor: ${where}: query-map-insert needs a map descriptor, received kind '${desc.def.kind}'`);
        }
        const dkey = lookupDescriptor(descs, desc.def.key.descriptor, `${where}: query-map-insert key descriptor`);
        const dvalue = lookupDescriptor(descs, desc.def.value.descriptor, `${where}: query-map-insert value descriptor`);
        const key = checkValue(dkey, envGet(cx.env, s.keyWire, `${where}: query-map-insert key`), circuitName, 'map key', where);
        const rawValue = envGet(cx.env, s.valueWire, `${where}: query-map-insert value`);
        // The qualified C2 arithmetic result must reject before the map
        // mutation. A malformed non-BigInt wire still follows the ordinary
        // type-error path, so setup defects are not mislabeled as rejection.
        if (s.mapWrite?.readModifyWrite === true && typeof rawValue === 'bigint') {
          RT.assert(rawValue >= 0n && rawValue <= BigInt(dvalue.def.max),
            'RMW_UINT64_RANGE');
        }
        const value = checkValue(dvalue, rawValue, circuitName, 'map value', where);
        RT.queryLedgerState(cx.context, cx.partialProofData, mapInsertProgram(s.cell, key, value, dkey, dvalue, dcell));
        break;
      }
      case 'fail':
        RT.assert(false, `${s.code}: ${s.reason}`);
        break;
      case 'witness': {
        const desc = lookupDescriptor(descs, s.returnDescriptor, where);
        const fn = cx.witnesses[s.compactTarget];
        if (typeof fn !== 'function') {
          throw new RT.CompactError(`cabol-compact-executor: ${where}: missing witness function '${s.compactTarget}'`);
        }
        const witnessContext = RT.createWitnessContext(
          cx.ledgerFn(cx.context.currentQueryContext.state),
          cx.context.currentPrivateState,
          cx.context.currentQueryContext.address
        );
        const argVals = (s.args ?? []).map((a) => envGet(cx.env, a.wire, `${where}: witness arg`));
        const [nextPrivateState, result] = fn(witnessContext, ...argVals);
        cx.context.currentPrivateState = nextPrivateState;
        checkValue(desc, result, s.compactTarget, 'return value', `exec-ir circuit ${circuitName}`, );
        cx.partialProofData.privateTranscriptOutputs.push({
          value: desc.rt.toValue(result),
          alignment: desc.rt.alignment(),
        });
        cx.env[s.into] = result;
        break;
      }
      case 'if':
        if (envGet(cx.env, s.conditionWire, `${where}: if condition`)) {
          const r = runSteps(s.then, cx);
          if (r.returned) return r;
        } else {
          const r = runSteps(s.else, cx);
          if (r.returned) return r;
        }
        break;
      case 'assign':
        // disclosure:true is exec-neutral (SCHEMA §3.1): the bind still happens.
        cx.env[s.targetWire] = envGet(cx.env, s.valueWire, `${where}: assign value`);
        break;
      case 'return': {
        if (s.wire == null) {
          cx.partialProofData.output = { value: [], alignment: [] };
          return { returned: true, value: [] };
        }
        const v = envGet(cx.env, s.wire, `${where}: return value`);
        const descId = s.descriptor ?? cx.wireDescs.get(s.wire);
        const desc = lookupDescriptor(descs, descId, `${where}: return descriptor`);
        cx.partialProofData.output = { value: desc.rt.toValue(v), alignment: desc.rt.alignment() };
        return { returned: true, value: v };
      }
      default:
        throw new RT.CompactError(`cabol-compact-executor: ${where}: unknown step '${s.step}'`);
    }
  }
  return { returned: false, value: undefined };
}

// Full circuit body run: env init (public inputs + non-ledger constants)
// then steps. Ledger-role wires stay unbound by design — EXCEPT ledger-MAP
// wires, which bind a non-readable cell reference (Lane M2a/F2): a map
// cell's field Idx is folded into the consuming query-map-read/
// query-map-insert step, so the map-reference eval row must not throw, and
// the marker it binds is rejected wherever a value is required (envGet).
// Any direct eval reference to a scalar ledger wire is still a schema gap
// and must fail closed, never read stale.
export function runCircuitBody(circuit, args, cx) {
  const env = {};
  const pis = [...(circuit.publicInputs ?? [])].sort((a, b) => a.order - b.order);
  if (args.length !== pis.length) {
    throw new RT.CompactError(
      `cabol-compact-executor: circuit ${circuit.compactName}: expected ${pis.length} args, received ${args.length}`
    );
  }
  pis.forEach((pi, i) => {
    env[pi.wire] = args[i];
  });
  for (const wire of circuit.wires ?? []) {
    if (wire.constant != null && wire.role !== 'ledger') {
      env[wire.id] = constantValue(wire.constant, `circuit ${circuit.compactName} wire ${wire.id}`);
    }
  }
  const ledgerMapWires = new Set(
    (circuit.wires ?? [])
      .filter((w) => w.role === 'ledger' && cx.descs.get(w.descriptor)?.def?.kind === 'map')
      .map((w) => w.id)
  );
  const mapWrites = (circuit.body ?? []).filter((step) => step.step === 'query-map-insert');
  const preflightMapTransfer = mapWrites.length === 2 &&
    mapWrites.every((step) => step.mapWrite?.readModifyWrite === true);
  const stepCx = { ...cx, env, circuitName: circuit.compactName, ledgerMapWires,
    preflightMapTransfer };
  const end = runSteps(circuit.body, stepCx);
  if (!end.returned) {
    throw new RT.CompactError(`cabol-compact-executor: circuit ${circuit.compactName}: body fell off the end without a return step`);
  }
  return end.value;
}
|}

let executor_contract_source = {|// cabol-compact-executor: generic Contract module factory (SCHEMA §1-§5).
// loadExecIr(ir) builds the { Contract, ledger, pureCircuits,
// contractReferenceLocations } surface compactc's per-contract index.js
// exposes — one interpreter, all contracts.
import * as RT from '@midnight-ntwrk/compact-runtime';
import { buildDescriptorMap, checkValue, constantValue, lookupDescriptor, zeroValue } from './descriptors.mjs';
import { mapCountType, mapInitProgram, mapIsEmptyProgram, mapMemberProgram, mapPredicateType, mapSizeProgram, readProgram, runCircuitBody, writeProgram } from './runner.mjs';

const freshProofData = () => ({
  input: { value: [], alignment: [] },
  output: undefined,
  publicTranscript: [],
  privateTranscriptOutputs: [],
});

function collectWitnessTargets(steps, out) {
  for (const s of steps ?? []) {
    if (s.step === 'witness') out.add(s.compactTarget);
    if (s.step === 'if') {
      collectWitnessTargets(s.then, out);
      collectWitnessTargets(s.else, out);
    }
  }
  return out;
}

export function loadExecIr(ir) {
  if (ir?.format !== 'cabol-midnight-exec-ir' || ir?.execIrVersion !== 1) {
    throw new RT.CompactError(
      `cabol-compact-executor: unsupported exec-IR (format=${ir?.format} version=${ir?.execIrVersion})`
    );
  }
  const runtimeStr = ir.costModel?.runtime ?? '';
  const vm = /@(\d+\.\d+\.\d+)$/.exec(runtimeStr);
  if (!vm) {
    throw new RT.CompactError(`cabol-compact-executor: costModel.runtime '${runtimeStr}' carries no version`);
  }
  // Same baked-version contract compactc's modules present.
  RT.checkRuntimeVersion(vm[1]);

  const descs = buildDescriptorMap(ir.descriptors);
  // Cell-less families (pure/R7) carry no dcell; it is required only when a
  // query program is actually built (readProgram/writeProgram fail closed).
  const dcell = descs.get('dcell') ?? null;
  const cells = [...(ir.cells ?? [])].sort((a, b) => a.index - b.index);
  const circuits = ir.circuits ?? [];
  const requiredWitnesses = new Set();
  for (const c of circuits) {
    if (c.status === 'ready') collectWitnessTargets(c.body, requiredWitnesses);
  }
  // Lane A (compactc parity): baked per-circuit partition flags.
  // assemble_index_js emits __cabolCircuitFlags; external loadExecIr
  // callers (R7 node harness) lack it: impure stays legacy-total
  // while provable defaults to {} (fail-closed; the harness only
  // reads circuits, which is unaffected).
  const __cabolFlags = (typeof __cabolCircuitFlags !== 'undefined')
    ? __cabolCircuitFlags : { pure: [], provable: [] };
  const __pureSet = new Set(__cabolFlags.pure ?? []);
  const __provableSet = new Set(__cabolFlags.provable ?? []);

  function ledger(stateOrChargedState) {
    const state = stateOrChargedState instanceof RT.StateValue ? stateOrChargedState : stateOrChargedState.state;
    const chargedState =
      stateOrChargedState instanceof RT.StateValue ? new RT.ChargedState(stateOrChargedState) : stateOrChargedState;
    const context = {
      currentQueryContext: new RT.QueryContext(chargedState, RT.dummyContractAddress()),
      costModel: RT.CostModel.initialCostModel(),
    };
    const partialProofData = freshProofData();
    const getters = {};
    for (const cell of cells) {
      const desc = lookupDescriptor(descs, cell.descriptor, `ledger cell ${cell.index}`);
      if (desc.def.kind === 'map') {
        // Auto-generated map accessors (Lane M2b; op-tables "Accessors for
        // map m" :115-154): member/size/isEmpty run compactc's exact
        // accessor programs; [Symbol.iterator] (compactc's iter) reads the
        // state DIRECTLY with no transcript ops. The scalar fromValue codec
        // below is never applied to a map cell (M2a REVIEW L2). The
        // accessor object is built once per ledger() call, like compactc's
        // emitted `{ m: { ... } }` surface.
        const where = `ledger cell ${cell.index}`;
        const dkey = lookupDescriptor(descs, desc.def.key.descriptor, `${where}: map key descriptor`);
        const dvalue = lookupDescriptor(descs, desc.def.value.descriptor, `${where}: map value descriptor`);
        const accessors = {
          isEmpty(...args) {
            if (args.length !== 0) {
              throw new RT.CompactError(`isEmpty: expected 0 arguments, received ${args.length}`);
            }
            return mapPredicateType.fromValue(
              RT.queryLedgerState(context, partialProofData, mapIsEmptyProgram(cell.index, dcell)).value
            );
          },
          size(...args) {
            if (args.length !== 0) {
              throw new RT.CompactError(`size: expected 0 arguments, received ${args.length}`);
            }
            return mapCountType.fromValue(
              RT.queryLedgerState(context, partialProofData, mapSizeProgram(cell.index, dcell)).value
            );
          },
          member(...args) {
            if (args.length !== 1) {
              throw new RT.CompactError(`member: expected 1 argument, received ${args.length}`);
            }
            // compactc checks the accessor argument through the key type
            // (captured typeError('member', 'argument 1', …)); the exec-IR
            // `where` replaces the .compact line number (no source lines).
            const key = checkValue(dkey, args[0], 'member', 'argument 1', where);
            return mapPredicateType.fromValue(
              RT.queryLedgerState(context, partialProofData, mapMemberProgram(cell.index, key, dkey, dcell)).value
            );
          },
          [Symbol.iterator](...args) {
            if (args.length !== 0) {
              throw new RT.CompactError(`iter: expected 0 arguments, received ${args.length}`);
            }
            // compactc's iter verbatim (C1 index.js:347-353): direct state
            // read, zero transcript ops; asMap().keys() is an AlignedValue
            // array, get(key).asCell() the value cell.
            const self = state.asArray()[cell.index];
            return self.asMap().keys().map((key) => {
              const value = self.asMap().get(key).asCell();
              return [dkey.rt.fromValue(key.value), dvalue.rt.fromValue(value.value)];
            })[Symbol.iterator]();
          },
        };
        Object.defineProperty(getters, cell.compactName, {
          enumerable: true,
          get: () => accessors,
        });
        continue;
      }
      Object.defineProperty(getters, cell.compactName, {
        enumerable: true,
        get: () =>
          desc.rt.fromValue(
            RT.queryLedgerState(context, partialProofData, readProgram(cell.index, dcell)).value
          ),
      });
    }
    return getters;
  }

  function makeCircuit(circuit, witnesses) {
    const name = circuit.compactName;
    const where = `exec-ir circuit ${name}`;
    if (circuit.status !== 'ready') {
      const reason = circuit.unavailable ? `${circuit.unavailable.reason}: ${circuit.unavailable.detail}` : circuit.status;
      return (..._args) => {
        throw new RT.CompactError(`cabol-compact-executor: circuit ${name} unavailable (${reason})`);
      };
    }
    const pis = [...(circuit.publicInputs ?? [])].sort((a, b) => a.order - b.order);
    const wireDescs = new Map((circuit.wires ?? []).map((w) => [w.id, w.descriptor]));
    return (...args) => {
      const want = 1 + pis.length;
      if (args.length !== want) {
        throw new RT.CompactError(
          `${name}: expected ${want} argument${want === 1 ? '' : 's'} (as invoked from Typescript), received ${args.length}`
        );
      }
      const contextOrig = args[0];
      if (!(typeof contextOrig === 'object' && contextOrig.currentQueryContext != undefined)) {
        RT.typeError(name, 'argument 1 (as invoked from Typescript)', where, 'CircuitContext', contextOrig);
      }
      const argVals = pis.map((pi, i) =>
        checkValue(
          lookupDescriptor(descs, pi.descriptor, where),
          args[1 + i],
          name,
          `argument ${i + 1} (argument ${i + 2} as invoked from Typescript)`,
          where
        )
      );
      const context = { ...contextOrig, gasCost: RT.emptyRunningCost() };
      const partialProofData = freshProofData();
      // Input leg: unit for argless circuits, the single descriptor leg for
      // one arg, ordered concat for multi-arg (multi-arg concat is an
      // inference — no compactc oracle above one arg; out of the G3 gate).
      if (argVals.length === 1) {
        const d = lookupDescriptor(descs, pis[0].descriptor, where);
        partialProofData.input = { value: d.rt.toValue(argVals[0]), alignment: d.rt.alignment() };
      } else if (argVals.length > 1) {
        const legs = pis.map((pi, i) => {
          const d = lookupDescriptor(descs, pi.descriptor, where);
          return { value: d.rt.toValue(argVals[i]), alignment: d.rt.alignment() };
        });
        partialProofData.input = {
          value: legs.flatMap((l) => l.value),
          alignment: legs.flatMap((l) => l.alignment),
        };
      }
      const result = runCircuitBody(circuit, argVals, {
        descs,
        descriptors: descs,
        dcell,
        context,
        partialProofData,
        witnesses,
        wireDescs,
        ledgerFn: ledger,
      });
      // queryLedgerState replaces currentQueryContext on the object it is
      // handed (probed on compact-runtime 0.16.x), and the circuit runs on
      // a per-call spread copy — propagate the (possibly replaced) query
      // context back to the caller's context, exactly like the
      // initialState tail writes state.data back. Without this, the NEXT
      // circuit call would replay from the stale pre-circuit ledger state
      // (found by the map_read_js insert-then-read fixture, Lane M2a).
      contextOrig.currentQueryContext = context.currentQueryContext;
      return { result, context, proofData: partialProofData, gasCost: context.gasCost };
    };
  }

  class Contract {
    constructor(...args) {
      if (args.length !== 1) {
        throw new RT.CompactError(
          `Contract constructor: expected 1 argument, received ${args.length}`
        );
      }
      const witnesses = args[0];
      if (typeof witnesses !== 'object') {
        throw new RT.CompactError('first (witnesses) argument to Contract constructor is not an object');
      }
      for (const target of requiredWitnesses) {
        if (typeof witnesses[target] !== 'function') {
          throw new RT.CompactError(
            `first (witnesses) argument to Contract constructor does not contain a function-valued field named ${target}`
          );
        }
      }
      this.witnesses = witnesses;
      const fns = {};
      for (const c of circuits) fns[c.compactName] = makeCircuit(c, this.witnesses);
      // Lane A (compactc parity): circuits stays total; impure/provable
      // partition by the baked flags (see __pureSet/__provableSet).
      this.circuits = { ...fns };
      this.impureCircuits = Object.fromEntries(
        Object.entries(fns).filter(([name]) => !__pureSet.has(name)));
      this.provableCircuits = Object.fromEntries(
        Object.entries(fns).filter(([name]) => __provableSet.has(name)));
    }

    initialState(...args) {
      if (args.length !== 1) {
        throw new RT.CompactError(
          `Contract state constructor: expected 1 argument (as invoked from Typescript), received ${args.length}`
        );
      }
      const ctor = args[0];
      if (typeof ctor !== 'object') {
        throw new RT.CompactError(
          `Contract state constructor: expected 'constructorContext' in argument 1 (as invoked from Typescript) to be an object`
        );
      }
      if (!('initialPrivateState' in ctor)) {
        throw new RT.CompactError(
          `Contract state constructor: expected 'initialPrivateState' in argument 1 (as invoked from Typescript)`
        );
      }
      if (!('initialZswapLocalState' in ctor)) {
        throw new RT.CompactError(
          `Contract state constructor: expected 'initialZswapLocalState' in argument 1 (as invoked from Typescript)`
        );
      }
      if (typeof ctor.initialZswapLocalState !== 'object') {
        throw new RT.CompactError(
          `Contract state constructor: expected 'initialZswapLocalState' in argument 1 (as invoked from Typescript) to be an object`
        );
      }
      const state = new RT.ContractState();
      let stateValue = RT.StateValue.newArray();
      for (const _cell of cells) stateValue = stateValue.arrayPush(RT.StateValue.newNull());
      state.data = new RT.ChargedState(stateValue);
      for (const c of circuits) state.setOperation(c.compactName, new RT.ContractOperation());
      const context = RT.createCircuitContext(
        RT.dummyContractAddress(),
        ctor.initialZswapLocalState.coinPublicKey,
        state.data,
        ctor.initialPrivateState
      );
      const partialProofData = freshProofData();
      // Structure phase (type zeros), then init phase (cell initials) —
      // compactc's exact two-pass shape. Map cells skip the zero pass (a
      // map has no scalar zero) and init in pass 2 via the constructor
      // map-init program (op-tables "Map field": push key cell; push
      // newMap; ins) when their initial carries the map-initial marker
      // (SCHEMA §2) — one block per map field, matching compactc.
      for (const cell of cells) {
        if (cell.initial?.kind === 'map-initial') continue;
        const desc = lookupDescriptor(descs, cell.descriptor, `initialState cell ${cell.index}`);
        RT.queryLedgerState(context, partialProofData, writeProgram(cell.index, zeroValue(desc), desc, dcell));
      }
      for (const cell of cells) {
        if (cell.initial?.kind === 'map-initial') {
          RT.queryLedgerState(context, partialProofData, mapInitProgram(cell.index, dcell));
          continue;
        }
        const desc = lookupDescriptor(descs, cell.descriptor, `initialState cell ${cell.index}`);
        RT.queryLedgerState(
          context,
          partialProofData,
          writeProgram(cell.index, constantValue(cell.initial, `initialState cell ${cell.index}`), desc, dcell)
        );
      }
      state.data = new RT.ChargedState(context.currentQueryContext.state.state);
      return {
        currentContractState: state,
        currentPrivateState: context.currentPrivateState,
        currentZswapLocalState: context.currentZswapLocalState,
      };
    }
  }

  return {
    Contract,
    ledger,
    // Lane A (compactc parity): pure circuits as witness-free fns
    // (pure circuits never touch witnesses, so {} is exact).
    pureCircuits: Object.fromEntries(
      circuits
        .filter((c) => __pureSet.has(c.compactName))
        .map((c) => [c.compactName, makeCircuit(c, {})])),
    contractReferenceLocations: { tag: 'publicLedgerArray', indices: {} },
  };
}
|}

let executor_source_digests =
  [
    ( "descriptors.mjs",
      "92ed1512800d25be1e4e8bb30ac838604e8da1f4eec95163d772f42196e5166d" );
    ( "runner.mjs",
      "a753530daf9360971b539749b5ba71740ad69b0bd065f0903c7d15c0b4a37585" );
    ( "contract.mjs",
      "e8e56e390aa050dbd6c27e3b1c2de21994f8574968094e118a506acd406f23de" );
  ]

let executor_sources =
  [
    ("descriptors.mjs", executor_descriptors_source);
    ("runner.mjs", executor_runner_source);
    ("contract.mjs", executor_contract_source);
  ]

(* ------------------------------------------------------------------ *)
(* Single-file bundling transform. Each embedded module loses its       *)
(* import lines and its `export ` prefixes; the bundle re-exports the  *)
(* assembled surface at the end. Anything outside the known module     *)
(* shapes fails the emission loudly (fail-fast: the embedded           *)
(* constants are compile-time data, so an unknown shape means a bad    *)
(* edit, caught here and by the package goldens).                       *)
(* ------------------------------------------------------------------ *)

let starts_with ~prefix value =
  String.length value >= String.length prefix
  && String.sub value 0 (String.length prefix) = prefix

let strip_module_syntax filename source =
  let lines = String.split_on_char '\n' source in
  let map_line line =
    let trimmed =
      let length = String.length line in
      let start = ref 0 in
      while !start < length && (line.[!start] = ' ' || line.[!start] = '\t') do
        incr start
      done;
      String.sub line !start (length - !start)
    in
    if starts_with ~prefix:"import " trimmed then None
    else if starts_with ~prefix:"export function " trimmed then
      Some (String.sub trimmed 7 (String.length trimmed - 7))
    else if starts_with ~prefix:"export const " trimmed then
      Some (String.sub trimmed 7 (String.length trimmed - 7))
    else if starts_with ~prefix:"export class " trimmed then
      Some (String.sub trimmed 7 (String.length trimmed - 7))
    else if
      starts_with ~prefix:"export default " trimmed
      || starts_with ~prefix:"export {" trimmed
      || starts_with ~prefix:"export *" trimmed
      || trimmed = "export"
    then
      failwith
        (Printf.sprintf
           "midnight-js package bundler: unsupported export shape in %s: %s"
           filename trimmed)
    else Some line
  in
  String.concat "\n" (List.filter_map map_line lines)

let escape_exec_ir_for_js text =
  (* JSON is a valid JS expression except for U+2028/U+2029 in strings;
     escape their UTF-8 byte sequences (E2 80 A8 / E2 80 A9). *)
  let buffer = Buffer.create (String.length text) in
  let length = String.length text in
  let index = ref 0 in
  while !index < length do
    if
      !index + 2 < length
      && Char.code text.[!index] = 0xE2
      && Char.code text.[!index + 1] = 0x80
      && (Char.code text.[!index + 2] = 0xA8
         || Char.code text.[!index + 2] = 0xA9)
    then (
      Buffer.add_string buffer
        (if Char.code text.[!index + 2] = 0xA8 then "\\u2028" else "\\u2029");
      index := !index + 3)
    else (
      Buffer.add_char buffer text.[!index];
      incr index)
  done;
  Buffer.contents buffer

let assemble_index_js_with_timings timings ~contract_name ~exec_ir_json ~exec_ir_digest
    ~pure_circuits ~provable_circuits =
  let descriptors =
    strip_module_syntax "descriptors.mjs" executor_descriptors_source
  in
  let runner = strip_module_syntax "runner.mjs" executor_runner_source in
  let contract = strip_module_syntax "contract.mjs" executor_contract_source in
  let executor_digest =
    Phase_timings.with_phase timings Package_executor_sha256 (fun () ->
    Cabol_common.Sha256.hex_string
      (executor_descriptors_source ^ executor_runner_source
     ^ executor_contract_source))
  in
  let circuit_flags_json =
    Yojson.Safe.to_string
      (`Assoc
        [
          ("pure", `List (List.map (fun name -> `String name) pure_circuits));
          ( "provable",
            `List (List.map (fun name -> `String name) provable_circuits) );
        ])
  in
  Printf.sprintf
    {|// GENERATED by CABOL — do not hand-edit.
// Contract: %s
// Executor: %s %s (sha256 %s)
// Exec-IR: sha256 %s
// Exposes the { Contract, ledger, pureCircuits,
// contractReferenceLocations } surface over the bundled exec-IR.
// Witnesses are dapp-provided (see contract-info.json).
import * as RT from '@midnight-ntwrk/compact-runtime';

// ---- bundled executor: descriptors.mjs ----
%s

// ---- bundled executor: runner.mjs ----
%s

// ---- bundled executor: contract.mjs ----
%s

// ---- baked circuit partition (compactc parity: pure/proof flags) ----
const __cabolCircuitFlags = %s;

// ---- bundled exec-IR ----
const EXEC_IR = %s;
const __cabolPackage = loadExecIr(EXEC_IR);
export const Contract = __cabolPackage.Contract;
export const ledger = __cabolPackage.ledger;
export const pureCircuits = __cabolPackage.pureCircuits;
export const contractReferenceLocations =
  __cabolPackage.contractReferenceLocations;
export const contractName = %S;
export const execIrDigestSha256 = %S;
export const executorDigestSha256 = %S;
|}
    contract_name executor_name executor_version executor_digest
    exec_ir_digest descriptors runner contract circuit_flags_json
    (escape_exec_ir_for_js exec_ir_json)
    contract_name exec_ir_digest executor_digest

let assemble_index_js ~contract_name ~exec_ir_json ~exec_ir_digest
    ~pure_circuits ~provable_circuits =
  assemble_index_js_with_timings (Phase_timings.from_env ()) ~contract_name
    ~exec_ir_json ~exec_ir_digest ~pure_circuits ~provable_circuits

(* ------------------------------------------------------------------ *)
(* Emission.                                                            *)
(* ------------------------------------------------------------------ *)

(* Lane A (compactc parity): [pure]/[proof] mirror compactc 0.31.1
   contract-info.json circuit flags: pure = no transcript-producing
   operations; proof = platform-provable (ledger-touching). *)
type circuit_files = {
  circuit : string;
  bzkir_source : string option;
  prover_source : string option;
  verifier_source : string option;
  trusted : bool;
  pure : bool;
  proof : bool;
}

let ensure_dir path =
  let rec loop path =
    if path = "" || path = Filename.dirname path then ()
    else if Sys.file_exists path then ()
    else (
      loop (Filename.dirname path);
      Unix.mkdir path 0o755)
  in
  loop path

let read_file_opt path =
  if not (Sys.file_exists path) then None
  else
    let ic = open_in_bin path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () -> Some (really_input_string ic (in_channel_length ic)))

let write_file path content =
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc content)

let copy_if_present ~source_dir ~source_rel ~destination =
  match source_rel with
  | None -> (false, None, None)
  | Some rel -> (
      match read_file_opt (Filename.concat source_dir rel) with
      | None -> (false, None, None)
      | Some content ->
          ensure_dir (Filename.dirname destination);
          write_file destination content;
          (true, Some content, Some (Cabol_common.Sha256.hex_string content)))

let file_json ~path ~available ~digest =
  `Assoc
    [
      ("available", `Bool available);
      ( "path",
        match path with
        | Some rel -> `String rel
        | None -> `Null );
      ( "digestSha256",
        match digest with
        | Some hex -> `String hex
        | None -> `Null );
    ]

let emit_package ~output_dir ~contract_name ~backend_mode ~ir_minor ~ir_major
    ~exec_ir_text ~circuits =
  let timings = Phase_timings.from_env () in
  let time phase body = Phase_timings.with_phase timings phase body in
  time Package (fun () ->
  let contract_dir = Filename.concat output_dir "contract" in
  let zkir_dir = Filename.concat output_dir "zkir" in
  let keys_dir = Filename.concat output_dir "keys" in
  let compiler_dir = Filename.concat output_dir "compiler" in
  List.iter ensure_dir [ contract_dir; zkir_dir; keys_dir; compiler_dir ];
  let exec_ir_digest =
    time Package_exec_sha256 (fun () -> Cabol_common.Sha256.hex_string exec_ir_text)
  in
  let pure_circuits =
    circuits
    |> List.filter_map (fun files ->
           if files.pure then Some files.circuit else None)
  in
  let provable_circuits =
    circuits
    |> List.filter_map (fun files ->
           if files.proof then Some files.circuit else None)
  in
  let index_js =
    time Package_assemble (fun () ->
    assemble_index_js_with_timings timings ~contract_name ~exec_ir_json:exec_ir_text
      ~exec_ir_digest ~pure_circuits ~provable_circuits)
  in
  let index_rel = "contract/index.js" in
  time Package_index_write (fun () ->
    write_file (Filename.concat output_dir index_rel) index_js);
  let index_digest =
    time Package_index_sha256 (fun () -> Cabol_common.Sha256.hex_string index_js)
  in
  let executor_digest =
    time Package_executor_sha256 (fun () ->
      Cabol_common.Sha256.hex_string
      (executor_descriptors_source ^ executor_runner_source
     ^ executor_contract_source))
  in
  let circuit_rows =
    time Package_assets (fun () ->
      circuits
    |> List.map (fun files ->
           let zkir_rel = "zkir/" ^ files.circuit ^ ".bzkir" in
           let prover_rel = "keys/" ^ files.circuit ^ ".prover" in
           let verifier_rel = "keys/" ^ files.circuit ^ ".verifier" in
           let zkir_available, _, zkir_digest =
             copy_if_present ~source_dir:output_dir
               ~source_rel:files.bzkir_source
               ~destination:(Filename.concat output_dir zkir_rel)
           in
           let prover_available, _, prover_digest =
             copy_if_present ~source_dir:output_dir
               ~source_rel:files.prover_source
               ~destination:(Filename.concat output_dir prover_rel)
           in
           let verifier_available, _, verifier_digest =
             copy_if_present ~source_dir:output_dir
               ~source_rel:files.verifier_source
               ~destination:(Filename.concat output_dir verifier_rel)
           in
           `Assoc
             [
               ("compactName", `String files.circuit);
               (* Lane A: compactc-parity markers (contract-info.json
                  circuit flags). *)
               ("pure", `Bool files.pure);
               ("proof", `Bool files.proof);
               ( "zkir",
                 file_json
                   ~path:(if zkir_available then Some zkir_rel else None)
                   ~available:zkir_available ~digest:zkir_digest );
               ( "proverKey",
                 file_json
                   ~path:(if prover_available then Some prover_rel else None)
                   ~available:prover_available ~digest:prover_digest );
               ( "verifierKey",
                 file_json
                   ~path:
                     (if verifier_available then Some verifier_rel else None)
                   ~available:verifier_available ~digest:verifier_digest );
               ( "trustedForCurrentCompile",
                 `Bool
                   (files.trusted && zkir_available && prover_available
                  && verifier_available) );
             ]))
  in
  let proof_bundle_available =
    circuits <> []
    &&
    let all_available row =
      let available field =
        match row with
        | `Assoc fields -> (
            match List.assoc_opt field fields with
            | Some (`Assoc entry) -> (
                match List.assoc_opt "available" entry with
                | Some (`Bool value) -> value
                | _ -> false)
            | _ -> false)
        | _ -> false
      in
      available "zkir" && available "proverKey" && available "verifierKey"
    in
    List.for_all all_available circuit_rows
  in
  let info =
    `Assoc
      [
        ("format", `String "cabol-midnight-contract-info");
        ("version", `Int 1);
        ("contractName", `String contract_name);
        ( "compiler",
          `Assoc
            ([
              ("name", `String Cabol_common.Cip171.default_compiler);
              ( "version",
                `String Cabol_common.Cip171.default_compiler_version );
              ("midnightBackendMode", `String backend_mode);
              ("irMinorVersion", `Int ir_minor);
            ]
            @ (if ir_major = 3 then [ ("irMajorVersion", `Int ir_major) ] else []))
            );
        ("entrypoint", `String index_rel);
        ("entrypointDigestSha256", `String index_digest);
        ("execIrDigestSha256", `String exec_ir_digest);
        ( "executor",
          `Assoc
            [
              ("name", `String executor_name);
              ("version", `String executor_version);
              ("digestSha256", `String executor_digest);
            ] );
        ("circuits", `List circuit_rows);
        ("proofBundleAvailable", `Bool proof_bundle_available);
        (* Witnesses are dapp-provided, exactly as with compactc output:
           the package carries the interpreter + IR + proving artifacts,
           never witness implementations. *)
        ("witnesses", `String "not-included-dapp-provided");
      ]
  in
  time Package_metadata_write (fun () ->
  write_file
    (Filename.concat compiler_dir "contract-info.json")
    (Yojson.Safe.pretty_to_string info ^ "\n")))
