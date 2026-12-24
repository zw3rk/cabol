#!/usr/bin/env node
// Node smoke test for the unified 13-language browser engine
// (v0.5.0 Lane C Part 2, src/wasm).
//
// Loads the js_of_ocaml bundle built by
//   nix develop .#wasm -c dune build --profile=browser -j 1 \
//     src/wasm/cabol_browser_worker.bc.js
// and verifies, for every language (cabol, pascard, adabasic,
// cardalog, karda, cardaql, uplc-c, spada, forthano, lamada, linada,
// adatalk, obj-uplc): compile, check (valid + invalid), eval,
// test (passing inline tests + a buggy property shrinking to a
// counterexample), and the dapStep (cabol-dap) hook.
//
// Run: nix develop .#wasm -c node src/wasm/test_worker.mjs
// Exits 0 only if every check passes.

import { createRequire } from "node:module";
import { existsSync, readFileSync } from "node:fs";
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
// Wave-5A 1b: install fake Worker globals BEFORE requiring the bundle
// so its message handler registers and can be exercised below.
let workerHandler = null;
const workerReplies = [];
globalThis.addEventListener = (type, fn) => { if (type === "message") workerHandler = fn; };
globalThis.importScripts = () => {};
globalThis.postMessage = (s) => { workerReplies.push(String(s)); };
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
  cardaql: `TARGET CARDANO_UPLC_V3;
CREATE VALIDATOR FeeGuard (SPENDING) AS
  ASSERT fee_positive: tx_info.fee > 0;
`,
  "uplc-c": `[[plutus::validator(spending)]]
bool positive_redeemer(const ScriptContext *ctx, data_t datum, plutus_int_t redeemer) {
    return redeemer > 0;
}
`,
  spada: `-- Vesting: shootout ABI exact. Datum Constr 0 [Beneficiary, Deadline];
-- any redeemer. Accept iff beneficiary signed and validity starts
-- strictly after the deadline.
package Vesting is
   type Vesting_Datum is record
      Beneficiary : Pub_Key_Hash;
      Deadline    : Posix_Time;
   end record with Plutus_Tag => 0;

   function Validate (Datum : in Vesting_Datum; Redeemer : in Opaque_Data)
     return Boolean
     with Pre             => (Datum.Deadline > 0),
          Post            => (if Validate'Result then Signed_By (Datum.Beneficiary) and then Starts_After (Datum.Deadline) else True),
          Global          => (Input => (Tx_Signatories, Tx_Validity_Range)),
          Depends         => (Validate'Result => (Datum, Tx_Signatories, Tx_Validity_Range), null => Redeemer),
          Validator_Entry => (Purpose => Spending);
end Vesting;

package body Vesting is
   function Validate (Datum : in Vesting_Datum; Redeemer : in Opaque_Data)
     return Boolean is
   begin
      if not Signed_By (Datum.Beneficiary) then
         return False;
      end if;
      return Starts_After (Datum.Deadline);
   end Validate;
end Vesting;
`,
  forthano: `\\ Vesting: shootout ABI exact. Accept iff beneficiary signed AND
\\ validity starts strictly after deadline. Redeemer: any (dropped).
RECORD VESTING-DATUM 0 BENEFICIARY:PKH DEADLINE:POSIX END

: VALIDATE ( vesting-datum data -- bool )
  DROP
  DUP >BENEFICIARY SIGNED-BY?
  SWAP >DEADLINE STARTS-AFTER?
  AND ;
ENTRY SPENDING VALIDATE
`,
  lamada: `;; Vesting: beneficiary signed and validity starts strictly after the
;; deadline. Datum Constr 0 [Beneficiary, Deadline]; any redeemer.
(module vesting
  (define-record vesting-datum 0
    (beneficiary pkh) (deadline posix-time))

  ;; Hygienic helper macro: the template binder can never capture, and
  ;; the injected require! cannot be captured by a use-site \`require!\`.
  (define-syntax-rule (require-signed-by who)
    (require! (signed-by? who) "signatory missing"))

  (define-validator vesting spending
    ((datum vesting-datum) (redeemer data))
    (require-signed-by (vesting-datum-beneficiary datum))
    (starts-after? (vesting-datum-deadline datum))))
`,
  linada: `// Vesting: shootout ABI exact. Datum Constr 0 [Beneficiary, Deadline];
// any redeemer. The OwnInput must be discharged on every path:
// strictly after deadline authorizes the spend (authorize_spend
// itself scans the signatories, so no duplicate fold here), anything
// else explicitly rejects while consuming the handle.
// @test vesting
validator Vesting {
  datum record VestingDatum @0 {
    beneficiary: Pkh,
    deadline: PosixTime
  }
  redeemer opaque OpaqueRedeemer;
  invariant beneficiary_authorized(beneficiary: Pkh) -> Bool {
    return tx.signed_by(beneficiary);
  }
  spending validate(own: OwnInput, datum: VestingDatum, redeemer: OpaqueRedeemer) -> Bool {
    if tx.starts_strictly_after(datum.deadline) {
      authorize_spend(own, datum.beneficiary);
      return true;
    } else {
      reject(own, "vesting conditions not met");
    }
  }
}
`,
  "obj-uplc": `// Vesting: shootout ABI exact. Datum Constr 0 [beneficiary, deadline];
// any redeemer. Strictly after deadline, the beneficiary must sign.
@record VestingDatum { Pkh beneficiary; PosixTime deadline; }
@opaque OpaqueRedeemer;
@validator(spending) Vesting
@implementation Vesting
- (Bool)validate:(VestingDatum)datum redeeming:(OpaqueRedeemer)redeemer {
  TxInfo tx = [self txInfo];
  if ([tx validityStartsAfter:datum.deadline]) {
    require([tx isSignedBy:datum.beneficiary]);
    return true;
  }
  return false;
}
@end
`,
  adatalk: `"Vesting: beneficiary signed and validity starts strictly after deadline.
Datum ABI (SPADA shootout parity): Constr 0 [Beneficiary Pkh, Deadline PosixTime].
Any redeemer (opaque). @test vesting accept/reject vectors in test/adatalk."
Validator subclass: Vesting [
    datum VestingDatum tag: 0 [
        beneficiary : Pkh.
        deadline : PosixTime.
    ]
    redeemer VestingRedeemer opaque.
    validate: datum redeeming: redeemer [
        "Answer true iff signed by beneficiary and range starts strictly after deadline."
        | tx |
        tx := self txInfo.
        ^ (tx signatories includes: datum beneficiary)
            and: [ tx validityRange startsStrictlyAfter: datum deadline ]
    ]
]
`,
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
  // CardaQL inline tests are SQL-comment annotations (unit tests only;
  // the CardaQL extractor has no property form).
  cardaql: `-- @test 'positive fee accepts'
-- @set fee = 2
-- @expect accept
-- @end
-- @test 'zero fee rejects'
-- @set fee = 0
-- @expect reject
-- @end
`,
  // uplC inline tests are #pragma test directives (unit tests only;
  // the uplC pragma-test form has no property syntax).
  "uplc-c": `#pragma test "positive redeemer accepts": SET redeemer = 7; EXPECT ACCEPT
#pragma test "zero redeemer rejects": SET redeemer = 0; EXPECT REJECT
`,
  spada: `-- @test 'after deadline accepts'
-- @set beneficiary = 0x${BENP}
-- @set signatory = 0x${BENP}
-- @set deadline = 1000
-- @set validity-lower = 2000
-- @expect accept
-- @end
-- @test 'before deadline rejects'
-- @set beneficiary = 0x${BENP}
-- @set signatory = 0x${BENP}
-- @set deadline = 1000
-- @set validity-lower = 500
-- @expect reject
-- @end
`,
  forthano: `\\ @test 'after deadline accepts'
\\ @set beneficiary = 0x${BENP}
\\ @set signatory = 0x${BENP}
\\ @set deadline = 1000
\\ @set validity-lower = 2000
\\ @expect accept
\\ @end
\\ @test 'before deadline rejects'
\\ @set beneficiary = 0x${BENP}
\\ @set signatory = 0x${BENP}
\\ @set deadline = 1000
\\ @set validity-lower = 500
\\ @expect reject
\\ @end
`,
  lamada: `; @test 'after deadline accepts'
; @set beneficiary = 0x${BENP}
; @set signatory = 0x${BENP}
; @set deadline = 1000
; @set validity-lower = 2000
; @expect accept
; @end
; @test 'before deadline rejects'
; @set beneficiary = 0x${BENP}
; @set signatory = 0x${BENP}
; @set deadline = 1000
; @set validity-lower = 500
; @expect reject
; @end
`,
  linada: `// @test 'after deadline accepts'
// @set beneficiary = 0x${BENP}
// @set signatory = 0x${BENP}
// @set deadline = 1000
// @set validity-lower = 2000
// @expect accept
// @end
// @test 'before deadline rejects'
// @set beneficiary = 0x${BENP}
// @set signatory = 0x${BENP}
// @set deadline = 1000
// @set validity-lower = 500
// @expect reject
// @end
`,
  "obj-uplc": `// @test 'after deadline accepts'
// @set beneficiary = 0x${BENP}
// @set signatory = 0x${BENP}
// @set deadline = 1000
// @set validity-lower = 2000
// @expect accept
// @end
// @test 'before deadline rejects'
// @set beneficiary = 0x${BENP}
// @set signatory = 0x${BENP}
// @set deadline = 1000
// @set validity-lower = 500
// @expect reject
// @end
`,
  adatalk: `" @test 'after deadline accepts' "
" @set beneficiary = 0x${BENP} "
" @set signatory = 0x${BENP} "
" @set deadline = 1000 "
" @set validity-lower = 2000 "
" @expect accept "
" @end "
" @test 'before deadline rejects' "
" @set beneficiary = 0x${BENP} "
" @set signatory = 0x${BENP} "
" @set deadline = 1000 "
" @set validity-lower = 500 "
" @expect reject "
" @end "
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
  cardaql: `-- @test 'zero fee accepts'
-- @set fee = 0
-- @expect accept
-- @end
`,
  "uplc-c": `#pragma test "zero redeemer accepts": SET redeemer = 0; EXPECT ACCEPT
`,
  spada: `-- @test 'early validity accepts'
-- @set beneficiary = 0x${BENP}
-- @set signatory = 0x${BENP}
-- @set deadline = 1000
-- @set validity-lower = 500
-- @expect accept
-- @end
`,
  forthano: `\\ @test 'early validity accepts'
\\ @set beneficiary = 0x${BENP}
\\ @set signatory = 0x${BENP}
\\ @set deadline = 1000
\\ @set validity-lower = 500
\\ @expect accept
\\ @end
`,
  lamada: `; @test 'early validity accepts'
; @set beneficiary = 0x${BENP}
; @set signatory = 0x${BENP}
; @set deadline = 1000
; @set validity-lower = 500
; @expect accept
; @end
`,
  linada: `// @test 'early validity accepts'
// @set beneficiary = 0x${BENP}
// @set signatory = 0x${BENP}
// @set deadline = 1000
// @set validity-lower = 500
// @expect accept
// @end
`,
  "obj-uplc": `// @test 'early validity accepts'
// @set beneficiary = 0x${BENP}
// @set signatory = 0x${BENP}
// @set deadline = 1000
// @set validity-lower = 500
// @expect accept
// @end
`,
  adatalk: `" @test 'early validity accepts' "
" @set beneficiary = 0x${BENP} "
" @set signatory = 0x${BENP} "
" @set deadline = 1000 "
" @set validity-lower = 500 "
" @expect accept "
" @end "
`,
};

const INVALID = "this is not valid source @@@";
const LANGS = ["cabol", "pascard", "adabasic", "cardalog", "karda", "cardaql", "uplc-c", "spada", "forthano", "lamada", "linada", "adatalk", "obj-uplc"];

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
check("ping lists 13 languages",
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
  check("compile flatHex matches flatBytes*2",
    typeof compiled.flatHex === "string"
    && /^[0-9a-f]+$/.test(compiled.flatHex)
    && compiled.flatHex.length === compiled.flatBytes * 2,
    `flatBytes=${compiled.flatBytes} flatHexLen=${compiled.flatHex?.length}`);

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

// --- unchecked plumbing (wave-5A 1a) ---------------------------------------
console.log("unchecked plumbing (adabasic/cardalog/karda):");
for (const lang of ["adabasic", "cardalog", "karda", "cabol"]) {
  const src = CONTRACTS[lang];
  const checked = engine.compile(lang, src, { optLevel: 1, unchecked: false });
  const off = engine.compile(lang, src, { optLevel: 1, unchecked: ["ledger-context"] });
  check(`${lang} unchecked compile ok`, off.ok === true,
    JSON.stringify(off.diagnostics ?? off.error ?? "").slice(0, 300));
  // The browser sourceMap v3 payload does not carry the CLI's
  // `"unchecked":[...]` annotation field (even for cabol, the control
  // that always forwarded the policy); the plumbing proof here is
  // the differing artifact plus the valid v3 map. The annotation
  // itself is pinned natively (test_*_check_policy).
  let mapOk = false;
  try { mapOk = JSON.parse(off.sourceMap).version === 3; } catch (e) { /* false */ }
  check(`${lang} unchecked sourceMap valid v3`, mapOk);
  check(`${lang} unchecked artifact differs`,
    checked.ok === true && off.ok === true && off.uplc !== checked.uplc);
  const all = engine.compile(lang, src, { optLevel: 1, unchecked: true });
  check(`${lang} unchecked:true compile ok`, all.ok === true,
    JSON.stringify(all.diagnostics ?? all.error ?? "").slice(0, 300));
}

// --- worker pre-dispatch guard (wave-5A 1b) --------------------------------
console.log("worker message handler:");
check("worker handler registered", typeof workerHandler === "function");
if (typeof workerHandler === "function") {
  workerReplies.length = 0;
  workerHandler({ data: JSON.stringify({ method: "ping" }) });
  const okReply = workerReplies.length === 1
    ? JSON.parse(workerReplies[0]) : null;
  check("worker valid message replies ok",
    !!okReply && okReply.ok === true && okReply.engine === "cabol-browser-worker",
    JSON.stringify(workerReplies).slice(0, 200));
  // Malformed pre-dispatch payloads must reply structured errors, not throw.
  for (const [label, payload] of [
    ["circular", (() => { const o = {}; o.self = o; return o; })()],
    ["bigint", 10n],
  ]) {
    workerReplies.length = 0;
    let threw = false;
    try { workerHandler({ data: payload }); } catch (e) { threw = true; }
    let reply = null;
    try { reply = workerReplies.length === 1 ? JSON.parse(workerReplies[0]) : null; } catch (e) { /* leave null */ }
    check(`worker ${label} pre-dispatch structured error reply`,
      !threw && !!reply && reply.ok === false && !!reply.error,
      `threw=${threw} replies=${JSON.stringify(workerReplies).slice(0, 200)}`);
  }
}

// --- real example contracts (escrow shootout ABI) --------------------------
console.log("examples (escrow):");
for (const [lang, file] of [
  ["forthano", "examples/forthano/escrow.4th"],
  ["lamada", "examples/lamada/escrow.lama"],
  ["lamada", "examples/lamada/defmacro_escrow.lama"],
  ["linada", "examples/linada/escrow.lina"],
  ["adatalk", "examples/adatalk/escrow.atalk"],
  ["obj-uplc", "examples/obj_uplc/escrow.m"],
]) {
  const src = readFileSync(join(root, file), "utf8");
  const compiled = engine.compile(lang, src, { optLevel: 3, unchecked: false });
  check(`${lang} escrow. example compiles`,
    compiled.ok === true && isNonEmptyString(compiled.uplc)
      && compiled.uplc.startsWith("(program"),
    JSON.stringify(compiled.diagnostics ?? compiled.error ?? compiled).slice(0, 300));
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


console.log("dapStep (cardaql):");
const cqlInit = engine.dapStep({ op: "init", lang: "cardaql", source: CONTRACTS.cardaql });
check("dapStep cardaql init ok", cqlInit.ok === true && Number.isInteger(cqlInit.session),
  JSON.stringify(cqlInit).slice(0, 300));
if (cqlInit.ok === true) {
  const cqlStepped = engine.dapStep({ op: "stepIn", session: cqlInit.session });
  check("dapStep cardaql stepIn ok", cqlStepped.ok === true,
    JSON.stringify(cqlStepped.error ?? cqlStepped).slice(0, 300));
  const cqlContinued = engine.dapStep({ op: "continue", session: cqlInit.session });
  check("dapStep cardaql continue finished",
    cqlContinued.ok === true && cqlContinued.finished === true &&
      isPosNumber(cqlContinued.budget?.cpu) && isPosNumber(cqlContinued.budget?.mem) &&
      isPosNumber(cqlContinued.budget?.steps),
    JSON.stringify(cqlContinued.budget ?? cqlContinued).slice(0, 300));
  const cqlClosed = engine.dapStep({ op: "close", session: cqlInit.session });
  check("dapStep cardaql close ok", cqlClosed.ok === true && cqlClosed.closed === true);
}

console.log("dapStep (uplc-c):");
const uplcInit = engine.dapStep({ op: "init", lang: "uplc-c", source: CONTRACTS["uplc-c"] });
check("dapStep uplc-c init ok", uplcInit.ok === true && Number.isInteger(uplcInit.session),
  JSON.stringify(uplcInit).slice(0, 300));
if (uplcInit.ok === true) {
  const uplcStepped = engine.dapStep({ op: "stepIn", session: uplcInit.session });
  check("dapStep uplc-c stepIn ok", uplcStepped.ok === true,
    JSON.stringify(uplcStepped.error ?? uplcStepped).slice(0, 300));
  const uplcContinued = engine.dapStep({ op: "continue", session: uplcInit.session });
  check("dapStep uplc-c continue finished",
    uplcContinued.ok === true && uplcContinued.finished === true &&
      isPosNumber(uplcContinued.budget?.cpu) && isPosNumber(uplcContinued.budget?.mem) &&
      isPosNumber(uplcContinued.budget?.steps),
    JSON.stringify(uplcContinued.budget ?? uplcContinued).slice(0, 300));
  const uplcClosed = engine.dapStep({ op: "close", session: uplcInit.session });
  check("dapStep uplc-c close ok", uplcClosed.ok === true && uplcClosed.closed === true);
}


console.log("dapStep (spada):");
const spadaInit = engine.dapStep({ op: "init", lang: "spada", source: CONTRACTS.spada });
check("dapStep spada init ok", spadaInit.ok === true && Number.isInteger(spadaInit.session),
  JSON.stringify(spadaInit).slice(0, 300));
if (spadaInit.ok === true) {
  const spadaStepped = engine.dapStep({ op: "stepIn", session: spadaInit.session });
  check("dapStep spada stepIn ok", spadaStepped.ok === true,
    JSON.stringify(spadaStepped.error ?? spadaStepped).slice(0, 300));
  const spadaContinued = engine.dapStep({ op: "continue", session: spadaInit.session });
  check("dapStep spada continue finished",
    spadaContinued.ok === true && spadaContinued.finished === true &&
      isPosNumber(spadaContinued.budget?.cpu) && isPosNumber(spadaContinued.budget?.mem) &&
      isPosNumber(spadaContinued.budget?.steps),
    JSON.stringify(spadaContinued.budget ?? spadaContinued).slice(0, 300));
  const spadaClosed = engine.dapStep({ op: "close", session: spadaInit.session });
  check("dapStep spada close ok", spadaClosed.ok === true && spadaClosed.closed === true);
}

for (const lang of ["forthano", "lamada", "linada", "adatalk", "obj-uplc"]) {
  console.log(`dapStep (${lang}):`);
  const langInit = engine.dapStep({ op: "init", lang, source: CONTRACTS[lang] });
  check(`dapStep ${lang} init ok`, langInit.ok === true && Number.isInteger(langInit.session),
    JSON.stringify(langInit).slice(0, 300));
  if (langInit.ok === true) {
    const langStepped = engine.dapStep({ op: "stepIn", session: langInit.session });
    check(`dapStep ${lang} stepIn ok`, langStepped.ok === true,
      JSON.stringify(langStepped.error ?? langStepped).slice(0, 300));
    const langContinued = engine.dapStep({ op: "continue", session: langInit.session });
    check(`dapStep ${lang} continue finished`,
      langContinued.ok === true && langContinued.finished === true &&
        isPosNumber(langContinued.budget?.cpu) && isPosNumber(langContinued.budget?.mem) &&
        isPosNumber(langContinued.budget?.steps),
      JSON.stringify(langContinued.budget ?? langContinued).slice(0, 300));
    const langClosed = engine.dapStep({ op: "close", session: langInit.session });
    check(`dapStep ${lang} close ok`, langClosed.ok === true && langClosed.closed === true);
  }
}

// --- Plutus V3 / PV11 crypto parity (evalUplc) -------------------------
// Every hash, signature-verification, BLS12-381 and pairing builtin,
// valid and invalid, evaluated through cabol_browser_worker.bc.js
// (cabol_crypto.wasm provider) and compared byte-for-byte with the
// native Eval_reference outcome above (PV11_EXPECTED, probed from
// the native harness; vectors mirror
// test/backend/test_eval_crypto_parity.ml, pinned against pluc).
const PV11_EXPECTED = {
  "sha2_256 abc": "bytes:ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
  "sha3_256 abc": "bytes:3a985da74fe225b2045c172d6bd390bd855f086e3e9d525b46bfe24511431532",
  "keccak_256 abc": "bytes:4e03657aea45a94fc7d47ba826c8d667c0d1e6e33a64a036ec44f58fa12d6c45",
  "blake2b_256 abc": "bytes:bddd813c634239723171ef3fee98579b94964e3bb1cb3e427262c8c068d52319",
  "blake2b_224 abc": "bytes:9bd237b02a29e43bdd6738afa5b53ff0eee178d6210b618e4511aec8",
  "ripemd160 empty": "bytes:9c1185a5c5e9fc54612808977ee8f548b2258d31",
  "ripemd160 abc": "bytes:8eb208f7e05d987a9b044a8e98c6b087f15a0bfc",
  "ripemd160 nul": "bytes:742dcba5d24837058e3fa56f1c36f9878484d1c2",
  "ed25519 valid": "bool:true",
  "ed25519 wrong msg": "bool:false",
  "ed25519 short pk 31 fails": "failure",
  "ed25519 short sig 63 fails": "failure",
  "ed25519 torsion forgery": "bool:false",
  "ed25519 zero pk+sig": "bool:true",
  "ecdsa valid": "bool:true",
  "ecdsa high-S": "bool:false",
  "ecdsa wrong msg": "bool:false",
  "ecdsa msg 31 fails": "failure",
  "ecdsa pk not on curve fails": "failure",
  "ecdsa r=n fails": "failure",
  "ecdsa s=0": "bool:false",
  "schnorr valid 32B msg": "bool:true",
  "schnorr valid arb msg": "bool:true",
  "schnorr wrong msg": "bool:false",
  "schnorr pk 31 fails": "failure",
  "schnorr pk x=0": "failure",
  "schnorr s=0": "bool:false",
  "g1 compress(uncompress(gen))": "bytes:97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb",
  "g1 neg(gen) compress": "bytes:b7f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb",
  "g1 neg(neg(gen)) compress": "bytes:97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb",
  "g1 add(gen,inf) compress": "bytes:97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb",
  "g1 add(gen,neg) compress=inf": "bytes:c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
  "g1 add(gen,gen)=2gen compress": "bytes:a572cbea904d67468808c8eb50a9450c9721db309128012543902d0ac358a62ae28f75bb8f1c7c42c39a8c5529bf0f4e",
  "g1 equal(gen,gen)": "bool:true",
  "g1 equal(gen,neg)": "bool:false",
  "g1 hashToGroup(msg,dst) compress": "bytes:86bd0cb10e2f3978b234d9777f32d066da46cfa1731126dec1463a2e42d7b901227a7c6cda15fda1a5b94800bb89f64f",
  "g1 hashToGroup(dst,msg) compress": "bytes:8eb0144f5a9a2307691acdc6462db092545a50e4f7360bdd996655a842fdeeabe822d0666a75d60fed6fc69a38b35636",
  "g1 hashToGroup empty dst compress": "bytes:8da809c865be08eaff441233e42363126ad1e63db6f1741d0b3c908f1c9aedf1c1d7c915604fc4f9f8f0e463e6304136",
  "g1 hashToGroup dst 255 compress": "bytes:87ce4054d1939f5e378c67b7ea3acf7c96374c6f51c338f1a05ba50870f3a3ad870ae76cfc60abf76c7776713100998d",
  "g1 hashToGroup dst 256 fails": "failure",
  "g1 scalarMul 0 compress=inf": "bytes:c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
  "g1 scalarMul 1 compress=gen": "bytes:97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb",
  "g1 scalarMul 2 compress": "bytes:a572cbea904d67468808c8eb50a9450c9721db309128012543902d0ac358a62ae28f75bb8f1c7c42c39a8c5529bf0f4e",
  "g1 scalarMul -1 compress=neg": "bytes:b7f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb",
  "g1 scalarMul r compress=inf": "bytes:c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
  "g1 scalarMul 3r+5 compress": "bytes:b0e7791fb972fe014159aa33a98622da3cdc98ff707965e536d8636b5fcc5ac7a91a8c46e59a00dca575af0f18fb13dc",
  "g1 uncompress short fails": "failure",
  "g1 uncompress 49B fails": "failure",
  "g1 uncompress zeros48 fails": "failure",
  "g1 uncompress inf compress": "bytes:c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
  "g1 uncompress neg-gen compress": "bytes:b7f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb",
  "g2 hashToGroup(msg,dst) compress": "bytes:a008cc43bebd7c3b6c20dbfb3f290826452829d718ef3f44f5d4b41ba6bd6527df9e5deb82da6bf143835ba52f6928940ad9811a027a807179a6d9e6b3c3f7bb21bf7220023f74b87f8c4bce7c72400eb257b93452e2a6a81160c9f3026265db",
  "g2 hashToGroup(dst,msg) compress": "bytes:b87adf81a411dbacab9e9998f0c1badb0353fe3f53db6b7c37f50fc56117aef6eedd4a91dd12320e66ffa7b1f51419350f3372ebecf6af94ee7b8eedfc7c0b699be82103066d58c418d91776b47987710dcf1e19e951ca981b0c9bbfabe0dab1",
  "g2 roundtrip compress(uncompress(compress(hash)))": "bytes:a008cc43bebd7c3b6c20dbfb3f290826452829d718ef3f44f5d4b41ba6bd6527df9e5deb82da6bf143835ba52f6928940ad9811a027a807179a6d9e6b3c3f7bb21bf7220023f74b87f8c4bce7c72400eb257b93452e2a6a81160c9f3026265db",
  "g2 scalarMul r compress=inf": "bytes:c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
  "g2 scalarMul 0 compress=inf": "bytes:c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
  "g2 scalarMul 2 compress": "bytes:a959cd581110d4de2960e35b934c50d9f7483c3ba3b93a8d1c3ea122bb8827d24f435d32a0405ec5d46ebd19e6ddf47e17844ee7fca82e833b2c3137dde557815634563bb9a146172fca863e4bfab974a192405687400ebeae2cfb03cbe96c01",
  "g2 neg(neg(hash)) compress": "bytes:a008cc43bebd7c3b6c20dbfb3f290826452829d718ef3f44f5d4b41ba6bd6527df9e5deb82da6bf143835ba52f6928940ad9811a027a807179a6d9e6b3c3f7bb21bf7220023f74b87f8c4bce7c72400eb257b93452e2a6a81160c9f3026265db",
  "g2 add(hash,hash)=2hash compress": "bytes:a959cd581110d4de2960e35b934c50d9f7483c3ba3b93a8d1c3ea122bb8827d24f435d32a0405ec5d46ebd19e6ddf47e17844ee7fca82e833b2c3137dde557815634563bb9a146172fca863e4bfab974a192405687400ebeae2cfb03cbe96c01",
  "g2 equal self": "bool:true",
  "g2 equal other hash": "bool:false",
  "g2 hashToGroup dst 256 fails": "failure",
  "g2 uncompress short fails": "failure",
  "g2 uncompress inf96 compress": "bytes:c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
  "finalVerify(ml,ml)": "bool:true",
  "finalVerify(ml,ml_other)": "bool:false",
  "finalVerify(mulMl(ml,ml),mulMl(ml,ml))": "bool:true",
  "finalVerify(mulMl(ml,ml),ml)": "bool:false",
  "finalVerify(a^(r+1),a) post-exp equality": "bool:true",
};

const bs = (h) => `(con bytestring #${h})`;
export const int = (s) => `(con integer ${s})`;
export const app = (f, ...args) =>
  args.reduce((t, a) => `(apply ${t} ${a})`, `(builtin ${f})`);
const prog = (t) => `(program 1.1.0 ${t})`;
const B = (h) => bs(h);

const ED_PK = "03a107bff3ce10be1d70dd18e74bc09967e4d6309ba50d5f1ddc8664125531b8";
const ED_MSG = "68656c6c6f206361626f6c";
const ED_SIG =
  "0cd85ddee1afe83c9e4599f21b7a060a3cdd2892edaef01cbe24241e6f4213c58ed8521bf" +
  "59593ec903d4e2e9e6179c4e8726a57abf437416b4faadd86811d08";
const ED_SIG_TORSION =
  "e127a2211e5017c361ba660de485f9f5c322d76d12510fe341dbdbe190bdec3a8ed8521bf" +
  "59593ec903d4e2e9e6179c4e8726a57abf437416b4faadd86811d08";
const SECP_PK = "03b2b9ae7d540d29a4551e439a5449d6a74044795316257e58b527db7fa552fde3";
const SECP_MSG32 = "76b0db8be40611fb3a41fd6e196d54f1d60510d7048a46bff9d70dea1a1502cd";
const ECDSA_LOW =
  "ce16a2e63935d1d5edfa99660d023a266ff4995821a80ea0d41200c11ff67b6454a38bf" +
  "8329515b9129e9f4be57533403b8d939938992717bde862068031ae1f";
const ECDSA_HIGH =
  "ce16a2e63935d1d5edfa99660d023a266ff4995821a80ea0d41200c11ff67b64ab5c740" +
  "7cd6aea46ed6160b41a8accbe7f21494d76af792401e9fc8650049322";
const SCHNORR_PK = "b2b9ae7d540d29a4551e439a5449d6a74044795316257e58b527db7fa552fde3";
const SCHNORR_SIG =
  "259d88f038784446a5e9617a9342974abc695c88a4d38b06e5092fc5b2c86c5247b3b9b" +
  "7df410161fcfba3f129b4d6813d0d5ee901cb66047a161031106a73e6";
const SCHNORR_ARB_MSG = "6172626974726172792d6c656e677468206d657373616765";
const SCHNORR_ARB_SIG =
  "eb00d095fb7ae53c9565ded7eeac14f4068d3d30e6373febc6f735d4c654c67b419f2fb" +
  "847341b71cfef43ed7b17e65e6a2ab1292f84ee25d1c99d2c297ace4d";
const SECP_N_HEX =
  "fffffffffffffffffffffffffffffffebaaedce6af48a03bbfd25e8cd0364141";

const G1_GEN =
  "97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb";
const G1_NEG_GEN =
  "b7f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb";
const G1_INF = "c0" + "00".repeat(47);
const G2_INF = "c0" + "00".repeat(95);
const BLS_R = "52435875175126190479447740508185965837690552500527637822603658699938581184513";
const BLS_MSG = "6d657373616765";
const BLS_DST = "44455354";

const ed = (pk, m, s) => app("verifyEd25519Signature", B(pk), B(m), B(s));
const ecdsa = (pk, m, s) => app("verifyEcdsaSecp256k1Signature", B(pk), B(m), B(s));
const schnorr = (pk, m, s) => app("verifySchnorrSecp256k1Signature", B(pk), B(m), B(s));
const g1Of = (h) => app("bls12_381_G1_uncompress", B(h));
const g1Gen = g1Of(G1_GEN);
const g2Hash = app("bls12_381_G2_hashToGroup", B(BLS_MSG), B(BLS_DST));
const g2HashRev = app("bls12_381_G2_hashToGroup", B(BLS_DST), B(BLS_MSG));
const g2OfC = app("bls12_381_G2_compress", g2Hash);
const ml = app("bls12_381_millerLoop", g1Gen, g2Hash);
const mlOther = app("bls12_381_millerLoop", g1Gen,
  app("bls12_381_G2_hashToGroup", B("6f74686572"), B(BLS_DST)));

function powFinalVerifyText() {
  let counter = 0;
  const fresh = (p) => `${p}${++counter}`;
  const mulml = (a, b) => app("bls12_381_mulMlResult", a, b);
  const square = (t) => {
    const v = fresh("sq");
    return `(apply (lam ${v} ${mulml(`(var ${v})`, `(var ${v})`)}) ${t})`;
  };
  const mulby = (t) => {
    const a = fresh("a"), b = fresh("b");
    const inner = `(apply (lam ${b} ${mulml(`(var ${a})`, `(var ${b})`)}) ${ml})`;
    return `(apply (lam ${a} ${inner}) ${t})`;
  };
  const one = app("bls12_381_millerLoop", g1Of(G1_INF),
    app("bls12_381_G2_uncompress", B(G2_INF)));
  let acc = one, first = true;
  for (const ch of (BigInt(BLS_R) + 1n).toString(2)) {
    if (!first) acc = square(acc);
    first = false;
    if (ch === "1") acc = mulby(acc);
  }
  return app("bls12_381_finalVerify", acc, ml);
}

function pv11CaseTexts() {
  const cases = [];
  const add = (label, term) => cases.push([label, prog(term), PV11_EXPECTED[label]]);
  // hashes
  add("sha2_256 abc", app("sha2_256", B("616263")));
  add("sha3_256 abc", app("sha3_256", B("616263")));
  add("keccak_256 abc", app("keccak_256", B("616263")));
  add("blake2b_256 abc", app("blake2b_256", B("616263")));
  add("blake2b_224 abc", app("blake2b_224", B("616263")));
  add("ripemd160 empty", app("ripemd_160", B("")));
  add("ripemd160 abc", app("ripemd_160", B("616263")));
  add("ripemd160 nul", app("ripemd_160", B("00ff")));
  // Ed25519
  add("ed25519 valid", ed(ED_PK, ED_MSG, ED_SIG));
  add("ed25519 wrong msg", ed(ED_PK, "00", ED_SIG));
  add("ed25519 short pk 31 fails", ed(ED_PK.slice(0, 62), ED_MSG, ED_SIG));
  add("ed25519 short sig 63 fails", ed(ED_PK, ED_MSG, ED_SIG.slice(0, 126)));
  add("ed25519 torsion forgery", ed(ED_PK, ED_MSG, ED_SIG_TORSION));
  add("ed25519 zero pk+sig", ed("00".repeat(32), ED_MSG, "00".repeat(64)));
  // ECDSA
  add("ecdsa valid", ecdsa(SECP_PK, SECP_MSG32, ECDSA_LOW));
  add("ecdsa high-S", ecdsa(SECP_PK, SECP_MSG32, ECDSA_HIGH));
  add("ecdsa wrong msg", ecdsa(SECP_PK, "00".repeat(32), ECDSA_LOW));
  add("ecdsa msg 31 fails", ecdsa(SECP_PK, SECP_MSG32.slice(0, 62), ECDSA_LOW));
  add("ecdsa pk not on curve fails", ecdsa("02" + "ff".repeat(32), SECP_MSG32, ECDSA_LOW));
  add("ecdsa r=n fails", ecdsa(SECP_PK, SECP_MSG32, SECP_N_HEX + ECDSA_LOW.slice(64)));
  add("ecdsa s=0", ecdsa(SECP_PK, SECP_MSG32, ECDSA_LOW.slice(0, 64) + "00".repeat(32)));
  // Schnorr
  add("schnorr valid 32B msg", schnorr(SCHNORR_PK, SECP_MSG32, SCHNORR_SIG));
  add("schnorr valid arb msg", schnorr(SCHNORR_PK, SCHNORR_ARB_MSG, SCHNORR_ARB_SIG));
  add("schnorr wrong msg", schnorr(SCHNORR_PK, "00", SCHNORR_SIG));
  add("schnorr pk 31 fails", schnorr(SCHNORR_PK.slice(0, 62), SECP_MSG32, SCHNORR_SIG));
  add("schnorr pk x=0", schnorr("00".repeat(32), SECP_MSG32, SCHNORR_SIG));
  add("schnorr s=0", schnorr(SCHNORR_PK, SECP_MSG32, SCHNORR_SIG.slice(0, 64) + "00".repeat(32)));
  // G1
  const g1c = (t) => app("bls12_381_G1_compress", t);
  add("g1 compress(uncompress(gen))", g1c(g1Gen));
  add("g1 neg(gen) compress", g1c(app("bls12_381_G1_neg", g1Gen)));
  add("g1 neg(neg(gen)) compress", g1c(app("bls12_381_G1_neg", app("bls12_381_G1_neg", g1Gen))));
  add("g1 add(gen,inf) compress", g1c(app("bls12_381_G1_add", g1Gen, g1Of(G1_INF))));
  add("g1 add(gen,neg) compress=inf", g1c(app("bls12_381_G1_add", g1Gen, g1Of(G1_NEG_GEN))));
  add("g1 add(gen,gen)=2gen compress", g1c(app("bls12_381_G1_add", g1Gen, g1Gen)));
  add("g1 equal(gen,gen)", app("bls12_381_G1_equal", g1Gen, g1Gen));
  add("g1 equal(gen,neg)", app("bls12_381_G1_equal", g1Gen, g1Of(G1_NEG_GEN)));
  add("g1 hashToGroup(msg,dst) compress", g1c(app("bls12_381_G1_hashToGroup", B(BLS_MSG), B(BLS_DST))));
  add("g1 hashToGroup(dst,msg) compress", g1c(app("bls12_381_G1_hashToGroup", B(BLS_DST), B(BLS_MSG))));
  add("g1 hashToGroup empty dst compress", g1c(app("bls12_381_G1_hashToGroup", B(BLS_MSG), B(""))));
  add("g1 hashToGroup dst 255 compress", g1c(app("bls12_381_G1_hashToGroup", B("6d"), B("aa".repeat(255)))));
  add("g1 hashToGroup dst 256 fails", g1c(app("bls12_381_G1_hashToGroup", B("6d"), B("aa".repeat(256)))));
  add("g1 scalarMul 0 compress=inf", g1c(app("bls12_381_G1_scalarMul", int("0"), g1Gen)));
  add("g1 scalarMul 1 compress=gen", g1c(app("bls12_381_G1_scalarMul", int("1"), g1Gen)));
  add("g1 scalarMul 2 compress", g1c(app("bls12_381_G1_scalarMul", int("2"), g1Gen)));
  add("g1 scalarMul -1 compress=neg", g1c(app("bls12_381_G1_scalarMul", int("-1"), g1Gen)));
  add("g1 scalarMul r compress=inf", g1c(app("bls12_381_G1_scalarMul", int(BLS_R), g1Gen)));
  add("g1 scalarMul 3r+5 compress", g1c(app("bls12_381_G1_scalarMul", int((BigInt(BLS_R) * 3n + 5n).toString()), g1Gen)));
  add("g1 uncompress short fails", g1c(g1Of("97f1d3a7")));
  add("g1 uncompress 49B fails", g1c(g1Of(G1_GEN + "aa")));
  add("g1 uncompress zeros48 fails", g1c(g1Of("00".repeat(48))));
  add("g1 uncompress inf compress", g1c(g1Of(G1_INF)));
  add("g1 uncompress neg-gen compress", g1c(g1Of(G1_NEG_GEN)));
  // G2
  const g2c = (t) => app("bls12_381_G2_compress", t);
  add("g2 hashToGroup(msg,dst) compress", g2c(g2Hash));
  add("g2 hashToGroup(dst,msg) compress", g2c(g2HashRev));
  add("g2 roundtrip compress(uncompress(compress(hash)))", g2c(app("bls12_381_G2_uncompress", g2OfC)));
  add("g2 scalarMul r compress=inf", g2c(app("bls12_381_G2_scalarMul", int(BLS_R), g2Hash)));
  add("g2 scalarMul 0 compress=inf", g2c(app("bls12_381_G2_scalarMul", int("0"), g2Hash)));
  add("g2 scalarMul 2 compress", g2c(app("bls12_381_G2_scalarMul", int("2"), g2Hash)));
  add("g2 neg(neg(hash)) compress", g2c(app("bls12_381_G2_neg", app("bls12_381_G2_neg", g2Hash))));
  add("g2 add(hash,hash)=2hash compress", g2c(app("bls12_381_G2_add", g2Hash, g2Hash)));
  add("g2 equal self", app("bls12_381_G2_equal", g2Hash, g2Hash));
  add("g2 equal other hash", app("bls12_381_G2_equal", g2Hash, g2HashRev));
  add("g2 hashToGroup dst 256 fails", g2c(app("bls12_381_G2_hashToGroup", B("6d"), B("aa".repeat(256)))));
  add("g2 uncompress short fails", g2c(app("bls12_381_G2_uncompress", B("aabb"))));
  add("g2 uncompress inf96 compress", g2c(app("bls12_381_G2_uncompress", B(G2_INF))));
  // Pairing
  add("finalVerify(ml,ml)", app("bls12_381_finalVerify", ml, ml));
  add("finalVerify(ml,ml_other)", app("bls12_381_finalVerify", ml, mlOther));
  add("finalVerify(mulMl(ml,ml),mulMl(ml,ml))",
    app("bls12_381_finalVerify", app("bls12_381_mulMlResult", ml, ml), app("bls12_381_mulMlResult", ml, ml)));
  add("finalVerify(mulMl(ml,ml),ml)",
    app("bls12_381_finalVerify", app("bls12_381_mulMlResult", ml, ml), ml));
  add("finalVerify(a^(r+1),a) post-exp equality", powFinalVerifyText());
  return cases;
}

console.log("PV11 crypto (evalUplc):");
let pv11Count = 0;
for (const [label, uplc, expected] of pv11CaseTexts()) {
  const r = engine.evalUplc(uplc);
  const got = !r.ok ? `ERROR:${JSON.stringify(r.error ?? r)}`
    : r.kind === "bool" ? `bool:${r.value}`
    : r.kind === "bytes" ? `bytes:${r.hex}`
    : r.kind === "failure" ? "failure"
    : `${r.kind}:${r.message ?? r.value ?? ""}`;
  pv11Count += 1;
  check(`pv11 ${label}`, got === expected, `expected ${expected} got ${got}`);
}
console.log(`  PV11: ${pv11Count} cases`);

// --- verdict ---------------------------------------------------------------
if (failures > 0) {
  console.log(`\nFAIL: ${failures} check(s) failed`);
  process.exit(1);
}
console.log("\nPASS: all 13 languages (compile/check/eval/test/dapStep) verified in the browser bundle");
