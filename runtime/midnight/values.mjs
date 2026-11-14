/** Scalar boundary codec for ABI v3. No provider imports or value-bearing errors. */
export const FIELD_MODULUS = 52435875175126190479447740508185965837690552500527637822603658699938581184513n;
export function inputError(message) {
  return Object.assign(new Error(message), { code: 'MIDNIGHT-PRODUCT-INPUT', exitCode: 2 });
}
const fail = (message) => { throw inputError(message); };
const object = (value) => value !== null && typeof value === 'object' && !Array.isArray(value);

/** Accept an ABI argument/storage/return row or a declarative witness type. */
export function scalarType({ type }) {
  if (!object(type)) fail('Missing scalar boundary type');
  const returning = typeof type.returnType === 'string';
  const compact = returning ? type.returnType : type.compactType;
  const get = (key) => type[returning ? `return${key[0].toUpperCase()}${key.slice(1)}` : key];
  let kind = type.kind ?? get('boundaryKind');
  let bits = type.bits;
  let length = type.length ?? get('exactByteLength');
  if (compact !== undefined) {
    let match;
    let inferred;
    if ((match = /^Uint<([1-9][0-9]*)>$/.exec(compact))) { inferred = 'uint'; bits = Number(match[1]); }
    else if ((match = /^Bytes<([0-9]+)>$/.exec(compact))) { inferred = 'bytes'; length = Number(match[1]); }
    else inferred = ({ Boolean: 'boolean', Field: 'field', '[]': 'unit' })[compact];
    if (!inferred || (kind && kind !== inferred)) fail('Unsupported or inconsistent scalar boundary type');
    kind = inferred;
  }
  if (!['uint', 'bytes', 'boolean', 'field', 'unit'].includes(kind)) fail('Unsupported scalar boundary type');
  if (type.occursCount != null || type.returnOccursCount != null || type.mapOf != null) fail('Composite values are unsupported');
  if (kind === 'uint') {
    bits ??= 64;
    if (!Number.isSafeInteger(bits) || bits < 1 || bits > 64 || bits % 8 !== 0) fail('Unsupported integer width');
  }
  if (kind === 'bytes' && (!Number.isSafeInteger(length) || length < 0)) fail('Invalid byte boundary length');
  const policy = get('byteLengthPolicy') ?? 'exact';
  if (kind === 'bytes' && !['max', 'exact'].includes(policy)) fail('Invalid byte boundary policy');
  if (kind === 'field' && (get('fieldPayloadKind') === 'raw-data' || type.usage === 'DATA' || type.returnUsage === 'DATA')) fail('Raw data fields are unsupported');
  return { kind, bits, length, policy };
}

function decimal(value, maximum) {
  if (typeof value !== 'bigint' && (typeof value !== 'string' || !/^[0-9]+$/.test(value))) fail('Expected an unsigned decimal string');
  const result = BigInt(value);
  if (result < 0n || result > maximum) fail('Scalar value is outside its range');
  return result;
}

/** The first bounded collection surface is a public, fixed pair of Uint64.
 * Keep scalarType closed: witnesses, ledger cells and results do not acquire
 * vector support merely because public argument decoding supports this shape.
 * Raw-data Field public arguments for the enrolled Map<Bytes<32>, Field>
 * capability decode through a sanitized Field scalar; scalarType stays closed. */
export function argumentType({ type }) {
  if (type && typeof type === 'object' && type.compactType === 'Field' &&
      (type.fieldPayloadKind === 'raw-data' || type.usage === 'DATA')) {
    if (type.boundaryKind !== 'field' || type.fieldPayloadKind !== 'raw-data' ||
        type.fieldPayloadShape !== 'non-empty-data-payload' ||
        !(type.storage === undefined || type.storage === 'linkage') ||
        type.fieldRangePolicy != null || type.fieldMinimumInteger != null ||
        type.fieldMaximumInteger != null || type.fieldModulus != null ||
        type.occursCount != null || type.mapOf != null) {
      fail('Raw data fields are unsupported');
    }
    return { kind: 'field', rawDataArgument: true };
  }
  if (type?.compactType !== 'Vector<Uint<64>>') return scalarType({ type });
  if (type.returnType !== undefined || type.storage !== 'linkage' ||
      type.boundaryKind !== 'vector' || type.occursCount !== 2 ||
      type.vectorElementType !== 'Uint<64>' || type.vectorElementKind !== 'uint' ||
      (type.kind !== undefined && type.kind !== 'vector') ||
      type.mapOf != null || type.mapBoundary != null || type.exactByteLength != null ||
      type.byteLengthPolicy != null || type.minimumInteger != null ||
      type.fieldPayloadRequired === true || type.usage === 'DATA')
    fail('Unsupported public vector boundary');
  return { kind: 'vector', length: 2, element: { kind: 'uint', bits: 64 } };
}

function vectorItems(spec, value, typedOnly) {
  if (object(value)) {
    if (value.kind !== 'vector' || Object.keys(value).length !== 2 || !Object.hasOwn(value, 'items'))
      fail('Invalid typed vector argument');
    value = value.items;
    typedOnly = true;
  } else if (typedOnly) fail('Expected a typed vector argument');
  if (!Array.isArray(value) || value.length !== spec.length ||
      !Array.from({ length: spec.length }, (_, index) => Object.hasOwn(value, index)).every(Boolean))
    fail('Vector argument has an invalid length');
  return value.map((item) => typedOnly
    ? decodeValue({ type: spec.element, value: item })
    : toRuntimeValue({ type: spec.element, value: item }));
}

export function toRuntimeArgument({ type, value }) {
  const spec = argumentType({ type });
  if (spec.kind === 'vector') return vectorItems(spec, value, false);
  if (spec.rawDataArgument) {
    return toRuntimeValue({ type: { compactType: 'Field', boundaryKind: 'field' }, value });
  }
  return toRuntimeValue({ type, value });
}

/** Typed JSON calls keep scalar codecs unchanged and admit only the fixed
 * public vector shape checked against its explicit source-derived length.
 * Raw-data Field arguments decode through the sanitized Field scalar. */
export function decodeArgument({ type, value }) {
  const spec = argumentType({ type });
  if (spec.kind === 'vector') return vectorItems(spec, value, true);
  if (spec.rawDataArgument) {
    return decodeValue({ type: { compactType: 'Field', boundaryKind: 'field' }, value });
  }
  return decodeValue({ type, value });
}

/** Convert positional CLI text, typed JSON, or an already typed runtime scalar. */
export function toRuntimeValue({ type, value }) {
  const spec = scalarType({ type });
  if (spec.kind === 'unit') {
    if (value !== undefined && value !== null && !(Array.isArray(value) && value.length === 0)) fail('Expected a unit result');
    return [];
  }
  let typed = false;
  if (object(value) && !(value instanceof Uint8Array)) {
    const key = ({ uint: 'decimal', field: 'decimal', bytes: 'hex', boolean: 'value' })[spec.kind];
    if (value.kind !== spec.kind || Object.keys(value).length !== 2 || !Object.hasOwn(value, key)) fail('Invalid typed scalar value');
    value = value[key];
    typed = true;
    if ((spec.kind === 'uint' || spec.kind === 'field' || spec.kind === 'bytes') && typeof value !== 'string') fail('Typed scalar payload must be a string');
  }
  if (spec.kind === 'uint') return decimal(value, (1n << BigInt(spec.bits)) - 1n);
  if (spec.kind === 'field') return decimal(value, FIELD_MODULUS - 1n);
  if (spec.kind === 'boolean') {
    if (typeof value === 'boolean') return value;
    if (!typed && (value === 'true' || value === 'false')) return value === 'true';
    fail('Expected a boolean');
  }
  let bytes;
  let text = false;
  if (value instanceof Uint8Array) bytes = new Uint8Array(value);
  else if (typeof value === 'string' && (typed || value.startsWith('hex:'))) {
    const hex = typed ? value : value.slice(4);
    if (!/^(?:[0-9a-fA-F]{2})*$/.test(hex)) fail('Expected complete hexadecimal bytes');
    bytes = Uint8Array.from(Buffer.from(hex, 'hex'));
  } else if (typeof value === 'string' && spec.policy === 'max') {
    // Reject unpaired surrogates rather than silently replacing user input.
    if (!value.isWellFormed()) fail('Text is not valid Unicode');
    bytes = new TextEncoder().encode(value);
    text = true;
  } else fail('Expected exact hexadecimal bytes');
  if (bytes.length > spec.length || (!text && bytes.length !== spec.length)) fail('Byte value has an invalid length');
  if (text && bytes.length < spec.length) {
    const padded = new Uint8Array(spec.length);
    padded.set(bytes);
    return padded;
  }
  return bytes;
}

/** Encode runtime values for lossless JSON. Byte output never drops NULs. */
export function encodeValue({ type, value }) {
  const spec = scalarType({ type });
  // Runtime outputs must already have the SDK scalar representation.
  if ((['uint', 'field'].includes(spec.kind) && typeof value !== 'bigint') ||
      (spec.kind === 'bytes' && !(value instanceof Uint8Array)) ||
      (spec.kind === 'boolean' && typeof value !== 'boolean')) fail('Invalid runtime scalar representation');
  const scalar = toRuntimeValue({ type, value });
  if (spec.kind === 'unit') return null;
  if (spec.kind === 'bytes') return { kind: 'bytes', hex: Buffer.from(scalar).toString('hex') };
  if (spec.kind === 'boolean') return { kind: 'boolean', value: scalar };
  return { kind: spec.kind, decimal: scalar.toString() };
}

/** Decode only the frozen typed wire representation (unit result is null). */
export function decodeValue({ type, value }) {
  if (scalarType({ type }).kind === 'unit' && value === null) return [];
  if (!object(value) || value instanceof Uint8Array) fail('Expected a typed scalar object');
  return toRuntimeValue({ type, value });
}

const fold = (name) => name.replace(/[a-z]/g, (ch) => ch.toUpperCase());
/** Arrays are positional scalar collections; objects use explicit ABI aliases. */
export function parseArguments({ entry, arguments: supplied = [] }) {
  const rows = entry?.publicArgs;
  if (!Array.isArray(rows)) fail('Missing ABI argument declarations');
  rows.forEach((type) => { if (argumentType({ type }).kind === 'unit') fail('Unit arguments are unsupported'); });
  if (Array.isArray(supplied)) {
    if (supplied.length !== rows.length) fail('Incorrect argument count');
    return rows.map((type, index) => toRuntimeArgument({ type, value: supplied[index] }));
  }
  if (!object(supplied)) fail('Arguments must be a positional array or named object');
  const values = new Map();
  for (const [name, value] of Object.entries(supplied)) {
    const matches = rows.filter((row) => [row.sourceName, row.compactName].some((alias) => typeof alias === 'string' && fold(alias) === fold(name)));
    if (matches.length !== 1) fail('Unknown or ambiguous argument name');
    if (values.has(matches[0])) fail('Argument supplied through duplicate aliases');
    values.set(matches[0], value);
  }
  if (values.size !== rows.length) fail('Missing argument');
  return rows.map((type) => toRuntimeArgument({ type, value: values.get(type) }));
}
