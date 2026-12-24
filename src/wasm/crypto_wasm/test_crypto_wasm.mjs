// test_crypto_wasm.mjs — Node test for cabol_crypto.wasm.
//
// Exercises every exported function of the standalone Wasm crypto module
// against the Plutus V3 / PV11 vectors pinned by the native differential
// suite (test/backend/test_eval_crypto_parity.ml, itself probed against
// pluc) plus standard hash values (cross-checked with Python hashlib).
// Length pre-checks that Eval_reference performs in OCaml (e.g. G1
// compressed input must be exactly 48 bytes) are mirrored in the JS
// helpers below; fixed-size point arguments must therefore be passed
// at their exact length.
//
// Run: nix develop .#wasm -c node src/wasm/crypto_wasm/test_crypto_wasm.mjs

import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const bytes = readFileSync(join(here, "cabol_crypto.wasm"));
const mod = new WebAssembly.Module(bytes);
const imports = WebAssembly.Module.imports(mod);
if (imports.length !== 0)
  throw new Error(`cabol_crypto.wasm must have zero imports, got ${JSON.stringify(imports)}`);
const { exports } = new WebAssembly.Instance(mod, {});
const mem = () => new Uint8Array(exports.memory.buffer);

// --- helpers ---------------------------------------------------------------
const hex = (s) => {
  const out = new Uint8Array(s.length / 2);
  for (let i = 0; i < out.length; i++) out[i] = parseInt(s.slice(2 * i, 2 * i + 2), 16);
  return out;
};
const toHex = (u8) => [...u8].map((b) => b.toString(16).padStart(2, "0")).join("");
const utf8 = (s) => new TextEncoder().encode(s);
const ff = (n) => "ff".repeat(n);
const zz = (n) => "00".repeat(n);

let passed = 0, failed = 0;
function check(label, actual, expected) {
  const a = typeof actual === "string" ? actual : JSON.stringify(actual);
  const e = typeof expected === "string" ? expected : JSON.stringify(expected);
  if (a === e) { passed++; }
  else { failed++; console.log(`FAIL ${label}\n  expected: ${e}\n  actual:   ${a}`); }
}

// Scratch discipline: reset before each top-level op; copy outputs out
// (as hex) before the next reset.
function allocWrite(data) {
  const p = exports.cabol_crypto_scratch_alloc(data.length);
  if (p < 0) throw new Error("scratch_alloc failed");
  mem().set(data, p);
  return p;
}
function readHex(ptr, len) { return toHex(mem().slice(ptr, ptr + len)); }
// Checked output allocation (wave-5A 1b): scratch_alloc returns -1 on
// overflow; -1 must never reach C as an out-pointer.
function allocOut(n) {
  const p = exports.cabol_crypto_scratch_alloc(n);
  if (p < 0) throw new Error("scratch_alloc(out) failed");
  return p;
}
function op(fn) {
  exports.cabol_crypto_scratch_reset();
  return fn();
}
function hash1(fn, data, outlen) {
  return op(() => {
    const m = allocWrite(data), o = allocOut(outlen);
    exports[fn](m, data.length, o);
    return readHex(o, outlen);
  });
}
function verify3(fn, pk, msg, sig) {
  return op(() => {
    const p = allocWrite(pk), m = allocWrite(msg), s = allocWrite(sig);
    return exports[fn](p, pk.length, m, msg.length, s, sig.length);
  });
}
// Fixed-size point ops: Eval_reference rejects wrong lengths before the
// library call; mirror that here.
function g1(fn, a, b) {
  if (a.length !== 48) return -1;
  if (b !== undefined && b.length !== 48) return -1;
  return op(() => {
    const pa = allocWrite(a);
    const pb = b === undefined ? 0 : allocWrite(b);
    const out = allocOut(48);
    const rc = b === undefined ? exports[fn](pa, out) : exports[fn](pa, pb, out);
    return rc === 0 ? readHex(out, 48) : rc;
  });
}
function g2(fn, a, b) {
  if (a.length !== 96) return -1;
  if (b !== undefined && b.length !== 96) return -1;
  return op(() => {
    const pa = allocWrite(a);
    const pb = b === undefined ? 0 : allocWrite(b);
    const out = allocOut(96);
    const rc = b === undefined ? exports[fn](pa, out) : exports[fn](pa, pb, out);
    return rc === 0 ? readHex(out, 96) : rc;
  });
}
function gEq(fn, a, b, len) {
  if (a.length !== len || b.length !== len) return -1;
  return op(() => exports[fn](allocWrite(a), allocWrite(b)));
}
const BLS_R = 52435875175126190479447740508185965837690552500527637822603658699938581184513n;
function scalarMul(fn, scalar, point, plen) {
  const reduced = ((scalar % BLS_R) + BLS_R) % BLS_R; // Fr.of_z wrap
  const s = hex(reduced.toString(16).padStart(64, "0"));
  if (point.length !== plen) return -1;
  return op(() => {
    const ps = allocWrite(s), pp = allocWrite(point);
    const out = allocOut(plen);
    const rc = exports[fn](ps, pp, out);
    return rc === 0 ? readHex(out, plen) : rc;
  });
}
function hashToGroup(fn, msg, dst, plen) {
  return op(() => {
    const m = allocWrite(msg), d = allocWrite(dst);
    const out = allocOut(plen);
    const rc = exports[fn](m, msg.length, d, dst.length, out);
    return rc === 0 ? readHex(out, plen) : rc;
  });
}
const FP12 = exports.cabol_bls_fp12_size();
function miller(g1c, g2c) {
  return op(() => {
    const a = allocWrite(g1c), b = allocWrite(g2c);
    const out = allocOut(FP12);
    const rc = exports.cabol_bls_miller_loop(a, b, out);
    return rc === 0 ? mem().slice(out, out + FP12) : rc;
  });
}
function mulMl(a, b) {
  return op(() => {
    const pa = allocWrite(a), pb = allocWrite(b);
    const out = allocOut(FP12);
    const rc = exports.cabol_bls_mul_ml_result(pa, pb, out);
    return rc === 0 ? mem().slice(out, out + FP12) : rc;
  });
}
function finalVerify(a, b) {
  return op(() => exports.cabol_bls_final_verify(allocWrite(a), allocWrite(b)));
}

// --- exports present ---------------------------------------------------------
for (const name of [
  "cabol_sha2_256", "cabol_sha3_256", "cabol_blake2b_256", "cabol_blake2b_224",
  "cabol_keccak_256", "cabol_ripemd_160",
  "cabol_verify_ed25519", "cabol_verify_ecdsa_secp256k1",
  "cabol_verify_schnorr_secp256k1",
  "cabol_bls_g1_add", "cabol_bls_g1_neg", "cabol_bls_g1_scalar_mul",
  "cabol_bls_g1_equal", "cabol_bls_g1_compress", "cabol_bls_g1_uncompress",
  "cabol_bls_g1_hash_to_group",
  "cabol_bls_g2_add", "cabol_bls_g2_neg", "cabol_bls_g2_scalar_mul",
  "cabol_bls_g2_equal", "cabol_bls_g2_compress", "cabol_bls_g2_uncompress",
  "cabol_bls_g2_hash_to_group",
  "cabol_bls_miller_loop", "cabol_bls_mul_ml_result",
  "cabol_bls_final_verify", "cabol_bls_fp12_size",
  "cabol_crypto_scratch_ptr", "cabol_crypto_scratch_size",
  "cabol_crypto_scratch_alloc", "cabol_crypto_scratch_reset",
]) check(`export ${name}`, typeof exports[name], "function");
check("memory exported", exports.memory instanceof WebAssembly.Memory, true);
check("fp12 size", FP12, 576);
check("scratch size > 0", exports.cabol_crypto_scratch_size() > 0, true);

// --- hashes (digestif; sha3 pad 0x06 vs keccak pad 0x01) ---------------------
const ABC = utf8("abc");
check("sha2_256(abc)", hash1("cabol_sha2_256", ABC, 32),
  "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
check("sha2_256(empty)", hash1("cabol_sha2_256", utf8(""), 32),
  "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855");
check("sha3_256(abc)", hash1("cabol_sha3_256", ABC, 32),
  "3a985da74fe225b2045c172d6bd390bd855f086e3e9d525b46bfe24511431532");
check("sha3_256(empty)", hash1("cabol_sha3_256", utf8(""), 32),
  "a7ffc6f8bf1ed76651c14756a061d662f580ff4de43b49fa82d80a4b80f8434a");
check("keccak_256(abc)", hash1("cabol_keccak_256", ABC, 32),
  "4e03657aea45a94fc7d47ba826c8d667c0d1e6e33a64a036ec44f58fa12d6c45");
check("keccak_256(empty)", hash1("cabol_keccak_256", utf8(""), 32),
  "c5d2460186f7233c927e7db2dcc703c0e500b653ca82273b7bfad8045d85a470");
check("blake2b_256(abc)", hash1("cabol_blake2b_256", ABC, 32),
  "bddd813c634239723171ef3fee98579b94964e3bb1cb3e427262c8c068d52319");
check("blake2b_256(empty)", hash1("cabol_blake2b_256", utf8(""), 32),
  "0e5751c026e543b2e8ab2eb06099daa1d1e5df47778f7787faab45cdf12fe3a8");
check("blake2b_224(abc)", hash1("cabol_blake2b_224", ABC, 28),
  "9bd237b02a29e43bdd6738afa5b53ff0eee178d6210b618e4511aec8");
check("blake2b_224(empty)", hash1("cabol_blake2b_224", utf8(""), 28),
  "836cc68931c2e4e3e838602eca1902591d216837bafddfe6f0c8cb07");
check("ripemd160(empty)", hash1("cabol_ripemd_160", utf8(""), 20),
  "9c1185a5c5e9fc54612808977ee8f548b2258d31");
check("ripemd160(abc)", hash1("cabol_ripemd_160", ABC, 20),
  "8eb208f7e05d987a9b044a8e98c6b087f15a0bfc");
check("ripemd160(00ff)", hash1("cabol_ripemd_160", hex("00ff"), 20),
  "742dcba5d24837058e3fa56f1c36f9878484d1c2");
check("ripemd160(long)", hash1("cabol_ripemd_160",
  utf8("abcdefghijklmnopqrstuvwxyz0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"), 20),
  "53cdb5242d99271c82c51cea74d1fada48528626");

// --- Ed25519 (HACL*; vectors from test_eval_crypto_parity) -------------------
const edPk = hex("03a107bff3ce10be1d70dd18e74bc09967e4d6309ba50d5f1ddc8664125531b8");
const edMsg = hex("68656c6c6f206361626f6c");
const edSig = hex("0cd85ddee1afe83c9e4599f21b7a060a3cdd2892edaef01cbe24241e6f4213c58ed8521bf59593ec903d4e2e9e6179c4e8726a57abf437416b4faadd86811d08");
const ed = (pk, m, s) => verify3("cabol_verify_ed25519", pk, m, s);
check("ed25519 valid", ed(edPk, edMsg, edSig), 1);
check("ed25519 wrong msg", ed(edPk, hex("00"), edSig), 0);
check("ed25519 zero pk", ed(hex(zz(32)), edMsg, edSig), 0);
check("ed25519 short pk 31", ed(edPk.slice(0, 31), edMsg, edSig), -1);
check("ed25519 long pk 33", ed(hex("03a107bff3ce10be1d70dd18e74bc09967e4d6309ba50d5f1ddc8664125531b8aa"), edMsg, edSig), -1);
check("ed25519 short sig 63", ed(edPk, edMsg, edSig.slice(0, 63)), -1);
check("ed25519 long sig 65", ed(edPk, edMsg, hex(toHex(edSig) + "aa")), -1);
check("ed25519 identity pk", ed(hex("01" + zz(31)), edMsg, edSig), 0);
check("ed25519 R=identity S=1",
  ed(edPk, edMsg, hex("01" + zz(31) + "01" + zz(31))), 0);
check("ed25519 zero sig", ed(edPk, edMsg, hex(zz(64))), 0);
{ // S + L malleability must be rejected (non-canonical S)
  const L = (1n << 252n) + 27742317777372353535851937790883648493n;
  const sLE = BigInt("0x" + [...edSig.slice(32)].reverse().map((b) => b.toString(16).padStart(2, "0")).join(""));
  const sPlus = sLE + L;
  const sig2 = new Uint8Array(edSig);
  let v = sPlus;
  for (let i = 0; i < 32; i++) { sig2[32 + i] = Number(v & 0xffn); v >>= 8n; }
  check("ed25519 S+L rejected", ed(edPk, edMsg, sig2), 0);
  const sig3 = new Uint8Array(edSig);
  let w = L;
  for (let i = 0; i < 32; i++) { sig3[32 + i] = Number(w & 0xffn); w >>= 8n; }
  check("ed25519 S=L rejected", ed(edPk, edMsg, sig3), 0);
}
check("ed25519 torsion R forgery", ed(edPk, edMsg,
  hex("e127a2211e5017c361ba660de485f9f5c322d76d12510fe341dbdbe190bdec3a8ed8521bf59593ec903d4e2e9e6179c4e8726a57abf437416b4faadd86811d08")), 0);
check("ed25519 all-ff pk", ed(hex(ff(32)), edMsg, edSig), 0);

// --- ECDSA secp256k1 (33B pk, 32B msg, 64B r||s; low-S enforced) -------------
const secpPk = hex("03b2b9ae7d540d29a4551e439a5449d6a74044795316257e58b527db7fa552fde3");
const secpMsg = hex("76b0db8be40611fb3a41fd6e196d54f1d60510d7048a46bff9d70dea1a1502cd");
const ecSigLow = hex("ce16a2e63935d1d5edfa99660d023a266ff4995821a80ea0d41200c11ff67b6454a38bf8329515b9129e9f4be57533403b8d939938992717bde862068031ae1f");
const ecSigHigh = hex("ce16a2e63935d1d5edfa99660d023a266ff4995821a80ea0d41200c11ff67b64ab5c7407cd6aea46ed6160b41a8accbe7f21494d76af792401e9fc8650049322");
const ec = (pk, m, s) => verify3("cabol_verify_ecdsa_secp256k1", pk, m, s);
check("ecdsa valid", ec(secpPk, secpMsg, ecSigLow), 1);
check("ecdsa high-S -> false", ec(secpPk, secpMsg, ecSigHigh), 0);
check("ecdsa wrong msg", ec(secpPk, hex(zz(32)), ecSigLow), 0);
check("ecdsa msg 31B", ec(secpPk, secpMsg.slice(0, 31), ecSigLow), -1);
check("ecdsa msg 33B", ec(secpPk, hex(toHex(secpMsg) + "aa"), ecSigLow), -1);
check("ecdsa sig 63B", ec(secpPk, secpMsg, ecSigLow.slice(0, 63)), -1);
check("ecdsa pk 32B", ec(secpPk.slice(1), secpMsg, ecSigLow), -1);
check("ecdsa pk 04-prefix", ec(hex("04" + toHex(secpPk.slice(1))), secpMsg, ecSigLow), -3);
check("ecdsa pk not on curve", ec(hex("02" + ff(32)), secpMsg, ecSigLow), -3);
check("ecdsa pk zero-x", ec(hex("00" + zz(32)), secpMsg, ecSigLow), -3);
check("ecdsa r=0 -> false", ec(secpPk, secpMsg, hex(zz(32) + toHex(ecSigLow.slice(32)))), 0);
check("ecdsa s=0 -> false", ec(secpPk, secpMsg, hex(toHex(ecSigLow.slice(0, 32)) + zz(32))), 0);
check("ecdsa r=2^256-1 -> -2", ec(secpPk, secpMsg, hex(ff(32) + toHex(ecSigLow.slice(32)))), -2);
check("ecdsa s=2^256-1 -> -2", ec(secpPk, secpMsg, hex(toHex(ecSigLow.slice(0, 32)) + ff(32))), -2);
{ // r = n / s = n -> -2 (Eval_reference "Invalid ECDSA signature")
  const nHex = "fffffffffffffffffffffffffffffffebaaedce6af48a03bbfd25e8cd0364141";
  check("ecdsa r=n -> -2", ec(secpPk, secpMsg, hex(nHex + toHex(ecSigLow.slice(32)))), -2);
  check("ecdsa s=n -> -2", ec(secpPk, secpMsg, hex(toHex(ecSigLow.slice(0, 32)) + nHex)), -2);
}

// --- Schnorr BIP-340 secp256k1 (32B x-only pk, any msg, 64B sig) -------------
const schnorrPk = hex("b2b9ae7d540d29a4551e439a5449d6a74044795316257e58b527db7fa552fde3");
const schnorrSig = hex("259d88f038784446a5e9617a9342974abc695c88a4d38b06e5092fc5b2c86c5247b3b9b7df410161fcfba3f129b4d6813d0d5ee901cb66047a161031106a73e6");
const schnorrArbSig = hex("eb00d095fb7ae53c9565ded7eeac14f4068d3d30e6373febc6f735d4c654c67b419f2fb847341b71cfef43ed7b17e65e6a2ab1292f84ee25d1c99d2c297ace4d");
const schnorrArbMsg = hex("6172626974726172792d6c656e677468206d657373616765");
const schn = (pk, m, s) => verify3("cabol_verify_schnorr_secp256k1", pk, m, s);
check("schnorr valid 32B msg", schn(schnorrPk, secpMsg, schnorrSig), 1);
check("schnorr valid arb msg", schn(schnorrPk, schnorrArbMsg, schnorrArbSig), 1);
check("schnorr wrong msg", schn(schnorrPk, hex(zz(32)), schnorrSig), 0);
check("schnorr empty msg wrong sig", schn(schnorrPk, utf8(""), schnorrSig), 0);
check("schnorr pk 31B", schn(schnorrPk.slice(0, 31), secpMsg, schnorrSig), -1);
check("schnorr pk 33B", schn(hex("02" + toHex(schnorrPk)), secpMsg, schnorrSig), -1);
check("schnorr sig 63B", schn(schnorrPk, secpMsg, schnorrSig.slice(0, 63)), -1);
check("schnorr pk x=2^256-1", schn(hex(ff(32)), secpMsg, schnorrSig), -3);
check("schnorr pk x=0", schn(hex(zz(32)), secpMsg, schnorrSig), -3);
check("schnorr Rx=2^256-1 -> 0", schn(schnorrPk, secpMsg, hex(ff(32) + toHex(schnorrSig.slice(32)))), 0);
check("schnorr s=2^256-1 -> 0", schn(schnorrPk, secpMsg, hex(toHex(schnorrSig.slice(0, 32)) + ff(32))), 0);
check("schnorr s=0 -> 0", schn(schnorrPk, secpMsg, hex(toHex(schnorrSig.slice(0, 32)) + zz(32))), 0);
check("schnorr Rx=0 -> 0", schn(schnorrPk, secpMsg, hex(zz(32) + toHex(schnorrSig.slice(32)))), 0);

// --- BLS12-381 G1 --------------------------------------------------------------
const G1_GEN = "97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb";
const G1_NEG = "b7f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb";
const G1_INF = "c0" + zz(47);
const gen = hex(G1_GEN), negGen = hex(G1_NEG), inf1 = hex(G1_INF);
const g1c = (x) => g1("cabol_bls_g1_compress", x);
check("g1 compress(uncompress(gen)) via uncompress", g1("cabol_bls_g1_uncompress", gen), G1_GEN);
check("g1 compress(gen)", g1c(gen), G1_GEN);
check("g1 neg(gen)", g1("cabol_bls_g1_neg", gen), G1_NEG);
check("g1 neg(neg(gen))", g1("cabol_bls_g1_neg", negGen), G1_GEN);
check("g1 add(gen,inf)", g1("cabol_bls_g1_add", gen, inf1), G1_GEN);
check("g1 add(gen,neg)", g1("cabol_bls_g1_add", gen, negGen), G1_INF);
check("g1 add(gen,gen) = scalarMul(2,gen) [ledger, not pluc]",
  g1("cabol_bls_g1_add", gen, gen), scalarMul("cabol_bls_g1_scalar_mul", 2n, gen, 48));
check("g1 equal(gen,gen)", gEq("cabol_bls_g1_equal", gen, gen, 48), 1);
check("g1 equal(gen,neg)", gEq("cabol_bls_g1_equal", gen, negGen, 48), 0);
check("g1 scalarMul 0 = inf", scalarMul("cabol_bls_g1_scalar_mul", 0n, gen, 48), G1_INF);
check("g1 scalarMul 1 = gen", scalarMul("cabol_bls_g1_scalar_mul", 1n, gen, 48), G1_GEN);
check("g1 scalarMul -1 = neg", scalarMul("cabol_bls_g1_scalar_mul", -1n, gen, 48), G1_NEG);
check("g1 scalarMul r = inf", scalarMul("cabol_bls_g1_scalar_mul", BLS_R, gen, 48), G1_INF);
check("g1 scalarMul r+1 = gen", scalarMul("cabol_bls_g1_scalar_mul", BLS_R + 1n, gen, 48), G1_GEN);
check("g1 scalarMul 3r+5 = scalarMul 5",
  scalarMul("cabol_bls_g1_scalar_mul", 3n * BLS_R + 5n, gen, 48),
  scalarMul("cabol_bls_g1_scalar_mul", 5n, gen, 48));
check("g1 scalarMul -2 = scalarMul(r-2)",
  scalarMul("cabol_bls_g1_scalar_mul", -2n, gen, 48),
  scalarMul("cabol_bls_g1_scalar_mul", BLS_R - 2n, gen, 48));
check("g1 uncompress short (JS-side length guard)", g1c(hex("97f1d3a7")), -1);
check("g1 uncompress 49B (JS-side length guard)", g1c(hex(G1_GEN + "aa")), -1);
check("g1 uncompress zeros48", g1c(hex(zz(48))), -1);
check("g1 uncompress inf", g1c(inf1), G1_INF);
check("g1 uncompress e0 flags", g1c(hex("e0" + zz(47))), -1);
check("g1 uncompress 60 flags", g1c(hex("60" + zz(47))), -1);
check("g1 uncompress x=0 not subgroup", g1c(hex("80" + zz(47))), -1);
check("g1 uncompress all-ones", g1c(hex(ff(48))), -1);
check("g1 uncompress neg-gen", g1c(negGen), G1_NEG);
const MSG = utf8("message"), DST = utf8("DEST");
const g1Hash = hashToGroup("cabol_bls_g1_hash_to_group", MSG, DST, 48);
const g1HashRev = hashToGroup("cabol_bls_g1_hash_to_group", DST, MSG, 48);
check("g1 hashToGroup returns point", typeof g1Hash === "string" && g1Hash.length === 96, true);
check("g1 hashToGroup(msg,dst) != (dst,msg)", g1Hash !== g1HashRev, true);
check("g1 hashToGroup compress roundtrip", g1c(hex(g1Hash)), g1Hash);
check("g1 hashToGroup equal self", gEq("cabol_bls_g1_equal", hex(g1Hash), hex(g1Hash), 48), 1);
check("g1 hashToGroup empty dst works",
  typeof hashToGroup("cabol_bls_g1_hash_to_group", MSG, utf8(""), 48), "string");
check("g1 hashToGroup empty msg works",
  typeof hashToGroup("cabol_bls_g1_hash_to_group", utf8(""), DST, 48), "string");
check("g1 hashToGroup dst 255 ok",
  typeof hashToGroup("cabol_bls_g1_hash_to_group", hex("6d"), hex("61".repeat(255)), 48), "string");
check("g1 hashToGroup dst 256 fails",
  hashToGroup("cabol_bls_g1_hash_to_group", hex("6d"), hex("61".repeat(256)), 48), -1);
check("g1 hashToGroup msg 300B ok",
  typeof hashToGroup("cabol_bls_g1_hash_to_group", hex("61".repeat(300)), DST, 48), "string");

// --- BLS12-381 G2 ----------------------------------------------------------------
const G2_INF = "c0" + zz(95);
const inf2 = hex(G2_INF);
const g2c = (x) => g2("cabol_bls_g2_compress", x);
const g2Hash = hashToGroup("cabol_bls_g2_hash_to_group", MSG, DST, 96);
const g2HashRev = hashToGroup("cabol_bls_g2_hash_to_group", DST, MSG, 96);
check("g2 hashToGroup returns point", typeof g2Hash === "string" && g2Hash.length === 192, true);
check("g2 roundtrip compress(uncompress(compress(hash)))",
  g2("cabol_bls_g2_uncompress", hex(g2Hash)), g2Hash);
check("g2 compress(hash)", g2c(hex(g2Hash)), g2Hash);
check("g2 scalarMul r = inf", scalarMul("cabol_bls_g2_scalar_mul", BLS_R, hex(g2Hash), 96), G2_INF);
check("g2 scalarMul 0 = inf", scalarMul("cabol_bls_g2_scalar_mul", 0n, hex(g2Hash), 96), G2_INF);
check("g2 add(P,P) = scalarMul(2,P) [ledger semantics]",
  g2("cabol_bls_g2_add", hex(g2Hash), hex(g2Hash)),
  scalarMul("cabol_bls_g2_scalar_mul", 2n, hex(g2Hash), 96));
check("g2 neg(neg(P))", g2("cabol_bls_g2_neg", hex(g2("cabol_bls_g2_neg", hex(g2Hash)))), g2Hash);
check("g2 equal self", gEq("cabol_bls_g2_equal", hex(g2Hash), hex(g2Hash), 96), 1);
check("g2 equal other hash false", gEq("cabol_bls_g2_equal", hex(g2Hash), hex(g2HashRev), 96), 0);
check("g2 hashToGroup dst 256 fails",
  hashToGroup("cabol_bls_g2_hash_to_group", hex("6d"), hex("61".repeat(256)), 96), -1);
check("g2 uncompress zeros96", g2c(hex(zz(96))), -1);
check("g2 uncompress inf96", g2c(inf2), G2_INF);
check("g2 uncompress 95B (JS-side guard)", g2c(hex(zz(95))), -1);
check("g2 uncompress short (JS-side guard)", g2c(hex("aabb")), -1);

// --- Pairing ---------------------------------------------------------------------
const ml = miller(gen, hex(g2Hash));
const mlOther = miller(gen, hex(hashToGroup("cabol_bls_g2_hash_to_group", utf8("other"), DST, 96)));
check("millerLoop returns fp12", ml instanceof Uint8Array && ml.length === FP12, true);
check("finalVerify(ml, ml)", finalVerify(ml, ml), 1);
check("finalVerify(ml, ml_other)", finalVerify(ml, mlOther), 0);
const mlSq = mulMl(ml, ml);
check("finalVerify(mulMl(ml,ml), mulMl(ml,ml))", finalVerify(mlSq, mlSq), 1);
check("finalVerify(mulMl(ml,ml), ml)", finalVerify(mlSq, ml), 0);
const mlOne = miller(inf1, hex(g2Hash)); // miller(inf, Q) = 1 in Fp12
check("finalVerify(miller(inf,hash), same)", finalVerify(mlOne, mlOne), 1);
check("finalVerify(zero MlResult, ml) -> -1", finalVerify(new Uint8Array(FP12), ml), -1);
check("finalVerify(ml, zero MlResult) -> -1", finalVerify(ml, new Uint8Array(FP12)), -1);
check("millerLoop invalid g1", miller(hex(zz(48)), hex(g2Hash)), -1);
check("millerLoop invalid g2", miller(gen, hex(zz(96))), -1);

// Wave-5A 1b: an input that fits the 1MiB scratch but leaves no room
// for the output allocation must fail checked (throw), never pass -1
// to C as the out-pointer.
{
  const scratch = exports.cabol_crypto_scratch_size();
  let threw = false;
  try {
    hash1("cabol_sha2_256", new Uint8Array(scratch - 16), 32);
  } catch (e) { threw = true; }
  check("oversized hash out-alloc fails checked", threw, true);
  // reg: a normal small hash still works after the failure above.
  check("small hash after oversized failure",
    hash1("cabol_sha2_256", utf8("abc"), 32),
    "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
}

console.log(`cabol_crypto.wasm: ${passed} passed, ${failed} failed (${bytes.length} bytes, ${imports.length} imports)`);
if (failed > 0) process.exit(1);
