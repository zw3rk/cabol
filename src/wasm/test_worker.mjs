#!/usr/bin/env node
// Node smoke test for the unified 5-language browser engine
// (v0.5.0 Lane C Part 2, src/wasm).
//
// Loads the js_of_ocaml bundle built by
//   nix develop .#wasm -c dune build --profile=browser -j 1 \
//     src/wasm/cabol_browser_worker.bc.js
// and verifies, for every language (cabol, pascard, adabasic,
// cardalog, karda): compile, check (valid + invalid), eval,
// test (passing inline tests + a buggy property shrinking to a
// counterexample), and the dapStep (cabol-dap) hook.
//
// Run: nix develop .#wasm -c node src/wasm/test_worker.mjs
// Exits 0 only if every check passes.

import { createRequire } from "node:module";
import { existsSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, "..", "..");
// `--profile=browser` changes dune flags, not the build directory:
// the bundle lands in _build/default/. Accept the _build/browser/
// spelling too, and CABOL_BROWSER_BUNDLE overrides both.
const candidates = [
  process.env.CABOL_BROWSER_BUNDLE,
  join(root, "_build/browser/src/wasm/cabol_browser_worker.bc.js"),
  join(root, "_build/default/src/wasm/cabol_browser_worker.bc.js"),
].filter(Boolean);
const bundle = candidates.find((p) => existsSync(p));
if (!bundle) {
  console.error(`FAIL bundle not found; tried:\n  ${candidates.join("\n  ")}`);
  console.error("Build it with: nix develop .#wasm -c dune build " +
    "--profile=browser -j 1 src/wasm/cabol_browser_worker.bc.js");
  process.exit(1);
}
console.log(`bundle: ${bundle}`);

const require = createRequire(import.meta.url);
require(bundle);
const engine = globalThis.CabolWasmEngine;
if (!engine) {
  console.error("FAIL globalThis.CabolWasmEngine was not installed by the bundle");
  process.exit(1);
}

// Frozen credentials from test/testing/test_testing.ml.
const BENP = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
const BENK = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3";
const BENC = "62656e5f" + "5f".repeat(24); // 28 bytes
const ZERO28 = "0".repeat(56);

const CONTRACTS = {
  cabol: `       IDENTIFICATION DIVISION.
       CONTRACT-ID. T-VESTING.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 SCRIPT-TRANSACTION.
          10 FILLER PIC X(1).
       05 VESTING-REDEEMER.
          10 FILLER PIC X(1).
       05 SCRIPT-INFO.
       10 VESTING-DATUM.
          15 BENEFICIARY PIC X(28).
          15 DEADLINE PIC S9(18) COMP-5.
       PROCEDURE DIVISION.
       VALIDATE-VESTING.
           VALIDATE SIGNATURE OF BENEFICIARY.
           VALIDATE TIME-RANGE IS AFTER DEADLINE.
           ACCEPT.
       END CONTRACT T-VESTING.
`,
  pascard: `program TClaim;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash = PaymentKeyHash('${BENP}');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend := ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, ben));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, 1000));
  require(ValuePaidToAtLeast(ctx.TxInfo, ben, 40));
  accept;
end.
`,
  adabasic: `CONTRACT SpendingSigner
TARGET Cardano.PlutusV3

CONST Owner AS PaymentKeyHash = PaymentKeyHash("${BENP}")

VALIDATOR Main SPENDING CONTEXT Ctx
  REQUIRE Owner IN Ctx.Signers
  ACCEPT
END VALIDATOR
END CONTRACT
`,
  cardalog: `:- module(spending_paid_to, [spend/1]).
:- use_module(cardano_plutus_v3).

spend(script_context(Tx, _, spending_script(_, _))) :-
    paid_to(Tx, pkh('${BENC}'), Paid),
    Paid >= 40.

paid_to(Tx, Who, Total) :-
    sum_all(Ada, (tx_output(Tx, _, Out), out_pkh(Out, Who), out_lovelace(Out, Ada)), Total).
`,
  karda: "imports:`PlutusV3;\n" +
    `ben: 0x${BENK};\n` +
    "paidAda: {[tx;who] +/ tx.out.lovelace * tx.out.pkh = who};\n" +
    "paidLogic: {[tx;d;r;own] paidAda[tx;ben] >= 40};\n" +
    "validator: PlutusV3.spending[`data; `data; paidLogic];\n" +
    "PlutusV3.export[`validator; validator];\n",
};

const INLINE_TESTS = {
  cabol: `       TEST DIVISION.
       UNIT-TEST "after-deadline accepts".
           SET beneficiary = 0x${BENP}.
           SET signatory = 0x${BENP}.
           SET deadline = 1000.
           SET validity-lower = 2000.
           EXPECT ACCEPT.
       UNIT-TEST "before-deadline rejects".
           SET beneficiary = 0x${BENP}.
           SET signatory = 0x${BENP}.
           SET deadline = 1000.
           SET validity-lower = 500.
           EXPECT REJECT.
       PROPERTY "validity after deadline accepts" FORALL validity-lower : int(1001, 5000).
           SET beneficiary = 0x${BENP}.
           SET signatory = 0x${BENP}.
           SET deadline = 1000.
           EXPECT ACCEPT.
       END TEST DIVISION.
`,
  pascard: `test 'claim accepts' begin
  set beneficiary = 0x${BENP};
  set signatory = 0x${BENP};
  set validity-lower = 2000;
  set lovelace = 100;
  expect accept;
end;
test 'early claim rejects' begin
  set beneficiary = 0x${BENP};
  set signatory = 0x${BENP};
  set validity-lower = 500;
  set lovelace = 100;
  expect reject;
end;
property 'paid amounts accept' (lovelace: int(40, 1000)) begin
  set beneficiary = 0x${BENP};
  set signatory = 0x${BENP};
  expect accept;
end;
`,
  adabasic: `TEST "owner signs accepts"
SET signatory = 0x${BENP}
EXPECT ACCEPT
END TEST
TEST "stranger rejects"
SET signatory = 0x${ZERO28}
EXPECT REJECT
END TEST
PROPERTY "any lovelace accepts for owner" FORALL lovelace : int(0, 1000)
SET signatory = 0x${BENP}
EXPECT ACCEPT
END PROPERTY
`,
  cardalog: `test(paid_accepts) :- set(beneficiary, 0x${BENC}), set(lovelace, 100), expect(accept).
test(underpaid_rejects) :- set(beneficiary, 0x${BENC}), set(lovelace, 10), expect(reject).
property(enough_paid, [lovelace:int(40, 500)]) :- set(beneficiary, 0x${BENC}), expect(accept).
`,
  karda: `/test[paid_accepts;set[beneficiary;0x${BENK}];set[lovelace;100];expect[accept]]
/test[underpaid_rejects;set[beneficiary;0x${BENK}];set[lovelace;0];expect[reject]]
/prop[enough_paid;lovelace:int(40,500);set[beneficiary;0x${BENK}];expect[accept]]
`,
};

// Buggy properties: each must FAIL and shrink to a counterexample.
// Ranges are chosen so failure is certain within 20 cases.
const BUGGY_TESTS = {
  cabol: `       TEST DIVISION.
       PROPERTY "any validity accepts" FORALL validity-lower : int(0, 500).
           SET beneficiary = 0x${BENP}.
           SET signatory = 0x${BENP}.
           SET deadline = 1000.
           EXPECT ACCEPT.
       END TEST DIVISION.
`,
  pascard: `property 'any start accepts' (validity-lower: int(0, 500)) begin
  set beneficiary = 0x${BENP};
  set signatory = 0x${BENP};
  set lovelace = 100;
  expect accept;
end;
`,
  adabasic: `PROPERTY "everyone is owner" FORALL signatory : hash28
EXPECT ACCEPT
END PROPERTY
`,
  cardalog: `property(any_paid, [lovelace:int(0, 39)]) :- set(beneficiary, 0x${BENC}), expect(accept).
`,
  karda: `/prop[any_paid;lovelace:int(0,39);set[beneficiary;0x${BENK}];expect[accept]]
`,
};

const INVALID = "this is not valid source @@@";
const LANGS = ["cabol", "pascard", "adabasic", "cardalog", "karda"];

let failures = 0;
function check(label, cond, detail = "") {
  if (cond) {
    console.log(`  PASS ${label}`);
  } else {
    failures += 1;
    console.log(`  FAIL ${label}${detail ? ` -- ${detail}` : ""}`);
  }
}
const isNonEmptyString = (v) => typeof v === "string" && v.length > 0;
const isPosNumber = (v) => typeof v === "number" && Number.isFinite(v) && v > 0;

// --- ping / dispatch surface -------------------------------------------
const ping = JSON.parse(engine.dispatch(JSON.stringify({ method: "ping" })));
check("ping ok", ping.ok === true && ping.engine === "cabol-browser-worker",
  JSON.stringify(ping).slice(0, 200));
check("ping lists 5 languages",
  LANGS.every((l) => Array.isArray(ping.languages) && ping.languages.includes(l)),
  JSON.stringify(ping.languages));

// --- per-language checks -------------------------------------------------
for (const lang of LANGS) {
  const src = CONTRACTS[lang];
  console.log(`${lang}:`);

  const compiled = engine.compile(lang, src, { optLevel: 3, unchecked: false });
  check("compile ok", compiled.ok === true,
    JSON.stringify(compiled.diagnostics ?? compiled.error ?? compiled).slice(0, 300));
  check("compile uplc non-empty (program ...)",
    isNonEmptyString(compiled.uplc) && compiled.uplc.startsWith("(program"));
  check("compile sourceMap non-empty", isNonEmptyString(compiled.sourceMap));
  check("compile flatBytes > 0", isPosNumber(compiled.flatBytes));

  const good = engine.check(lang, src);
  check("check(valid) ok", good.ok === true,
    JSON.stringify(good.diagnostics ?? good).slice(0, 300));
  const bad = engine.check(lang, INVALID);
  const d0 = Array.isArray(bad.diagnostics) ? bad.diagnostics[0] : undefined;
  check("check(invalid) not ok", bad.ok === false);
  check("check(invalid) located diagnostics",
    !!d0 && isNonEmptyString(d0.code) && isNonEmptyString(d0.message) &&
      !!d0.loc && d0.loc.lineStart >= 1,
    JSON.stringify(bad.diagnostics ?? bad).slice(0, 300));

  const evaluated = engine.eval(lang, src, { optLevel: 3, unchecked: false });
  check("eval ok", evaluated.ok === true,
    JSON.stringify(evaluated.diagnostics ?? evaluated.error ?? evaluated).slice(0, 300));
  check("eval verdict present",
    ["accept", "reject", "unsupported"].includes(evaluated.verdict),
    String(evaluated.verdict));
  check("eval cpu/mem > 0", isPosNumber(evaluated.cpu) && isPosNumber(evaluated.mem),
    `cpu=${evaluated.cpu} mem=${evaluated.mem}`);
  console.log(`    verdict=${evaluated.verdict} cpu=${evaluated.cpu} mem=${evaluated.mem} flatBytes=${compiled.flatBytes}`);

  const tested = engine.test(lang, src + INLINE_TESTS[lang],
    { cases: 20, seed: 42, unchecked: false });
  check("test(inline) ok, none failed",
    tested.ok === true && tested.failed === 0 && tested.passed > 0 &&
      tested.counterexample === null,
    JSON.stringify(tested).slice(0, 300));
  check("test(inline) every result pass",
    Array.isArray(tested.results) && tested.results.length > 0 &&
      tested.results.every((r) => r.status === "pass"),
    JSON.stringify(tested.results ?? tested).slice(0, 300));

  const buggy = engine.test(lang, src + BUGGY_TESTS[lang],
    { cases: 20, seed: 42, unchecked: false });
  check("test(buggy) not ok", buggy.ok === false && buggy.failed > 0,
    JSON.stringify(buggy).slice(0, 300));
  const cex = buggy.counterexample;
  check("test(buggy) shrunk counterexample",
    !!cex && Array.isArray(cex.assignments) && cex.assignments.length > 0 &&
      typeof cex.shrunkSteps === "number" && cex.shrunkSteps >= 0,
    JSON.stringify(cex).slice(0, 300));
  if (cex) {
    console.log(`    counterexample shrunkSteps=${cex.shrunkSteps} ` +
      cex.assignments.map((a) => `${a.field}=${a.value}`).join(" "));
  }
}

// --- dapStep (cabol-dap engine hook) -------------------------------------
console.log("dapStep (cabol):");
const init = engine.dapStep({ op: "init", lang: "cabol", source: CONTRACTS.cabol });
check("dapStep init ok", init.ok === true && Number.isInteger(init.session),
  JSON.stringify(init).slice(0, 300));
if (init.ok === true) {
  const stepped = engine.dapStep({ op: "stepIn", session: init.session });
  check("dapStep stepIn ok", stepped.ok === true,
    JSON.stringify(stepped.error ?? stepped).slice(0, 300));
  const continued = engine.dapStep({ op: "continue", session: init.session });
  check("dapStep continue finished",
    continued.ok === true && continued.finished === true &&
      isPosNumber(continued.budget?.cpu) && isPosNumber(continued.budget?.mem) &&
      isPosNumber(continued.budget?.steps),
    JSON.stringify(continued.budget ?? continued).slice(0, 300));
  const closed = engine.dapStep({ op: "close", session: init.session });
  check("dapStep close ok", closed.ok === true && closed.closed === true);
}

// --- verdict ---------------------------------------------------------------
if (failures > 0) {
  console.log(`\nFAIL: ${failures} check(s) failed`);
  process.exit(1);
}
console.log("\nPASS: all 5 languages (compile/check/eval/test/dapStep) verified in the browser bundle");


