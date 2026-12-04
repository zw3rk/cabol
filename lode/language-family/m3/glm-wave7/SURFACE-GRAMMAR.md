# PasCard surface grammar — current vs. target

**Date:** 2026-08-06
**Wave:** glm-wave7 (surface spike documentation)
**Scope:** the line-oriented `.pascard` parse surface in
`src/pascard/parse.{mli,ml}`, its host IR (`src/pascard/ast.{mli,ml}`),
and how it maps to the long-term Pascal-like surface defined in
`lode/language-family/dossier/07-PASCARD-LANGUAGE-PLAN.md`.
**Authority for current state:** the live parser (`parse.ml`); the
dossier is the authority for the *target*. Where they disagree, the
parser wins for "what is true today" and the dossier wins for "what we
are building toward".

This document exists to make the gap explicit so the next work package
(PASC-0 syntax spike → Menhir) has a precise delta to close. It is
**descriptive, not a spec**: the dossier §7 remains the frozen target.

---

## 1. Where we are today (C01 step 5)

`Parse.of_string` implements a deliberately minimal **line-oriented**
surface — not the dossier Pascal-like grammar. It is just enough to drive
`Lower.to_cps` → `compile_from_cps` end-to-end from a `.pascard` file and
prove the product-track frontend without a real parser. The roadmap labels
this "Minimal surface syntax (optional)" and it is shipped
(`PASCARD-C01-ROADMAP.md` step 5 ✅).

### 1.1 Lexical model (current)

| Aspect | Current behaviour |
|---|---|
| Line model | **Physical lines** are the unit. `src` is split on `\n`; each line is comment-stripped and trimmed; empty lines dropped (`logical_lines`). There is **no** multi-line construct and **no** token can span lines. |
| Comments | `#` to end of line only (`strip_comment`). **Not** the dossier `{ }`, `(* *)`, `//`. |
| Tokens | Whitespace split, empty tokens dropped (`tokens`). No quoting, no escapes, no byte literals. |
| Case | Keywords matched `lowercase_ascii` — **case-insensitive keywords**. Identifiers (program/param names) are *not* otherwise normalized. |
| Literals | Integers via `int_of_string_opt` only. No negatives-as-literal (the `-` is a separate token in the dossier, not here), no hex, no byte/string literals beyond free-form reject messages. |
| Spans | **None.** Errors are strings with no source location — `Printf.sprintf "PasCard parse: %s: ..."` with the offending token text but no line/column. This is a known gap vs. the dossier's "source primary span" requirement and AGENTS.md memory #5 (exact-location error messages). |

### 1.2 Current grammar (BNF, as implemented)

A program is exactly **three** things in this fixed order, one per line:

```ebnf
program_text = program_line, [ params_line ], body_line ;
program_line = "program", identifier ;            (* exactly one name *)
params_line  = "params", { identifier } ;         (* optional; default ["ctx"] *)
body_line    = "accept"
             | "reject", { message_token }        (* message = joined tokens, default "reject" *)
             | "require-true"
             | "require-false"
             | "if-true-accept"
             | "require-eq", integer, integer
             | "require-lt", integer, integer
             | "lovelace-leq", integer, integer ; (* <need> <have> *)
```

Hard constraints enforced in `of_string`:

- First non-empty line **must** be `program <Name>` (single name; extras → error).
- `params` is optional and, if present, must be the **second** logical line. Empty `params` line falls back to `["ctx"]`. No params line at all → `["ctx"]`.
- **Exactly one body statement** (`_ :: _ :: _` → "v1 allows exactly one body statement"). There is no sequencing in the surface; `Seq` exists in the IR but is only reachable via host-AST fixtures in `smoke.ml`, not from parsed source.
- Body keywords are the **only** recognised verbs (see error message at `parse.ml:111`): `accept | reject | require-eq | require-lt | require-true | require-false | if-true-accept | lovelace-leq`.

### 1.3 What each body form lowers to

| Surface form | `Ast.stmt` produced | Notes |
|---|---|---|
| `accept` | `Accept` | no args allowed |
| `reject <msg...>` | `Reject (joined\|"reject")` | message is free text tokens |
| `require-true` | `Require (Bool true, "require-true")` | |
| `require-false` | `Require (Bool false, "require-false")` | |
| `if-true-accept` | `If (Bool true, Accept, Reject "else")` | degenerate; exists to exercise `If` shape |
| `require-eq a b` | `Require (Eq (Int a, Int b), "require-eq")` | **host-folded** at lower time; no UPLC prim |
| `require-lt a b` | `Require (Lt (Int a, Int b), "require-lt")` | host-folded |
| `lovelace-leq need have` | `RequireLovelaceLeq {need; have; message="lovelace-insufficient"}` | host `Value.leq` on ADA-only fixtures |

Important: the parser exposes **only the constant-folding subset** of the
IR. `Var`, `Let`, `Le`, multi-asset `RequireValueLeq`, and general
`Seq`/`If` are reachable only through `smoke.ml` host-AST fixtures
(`param_ctx_mentioned_ast`, `value_leq_ok`, `require_true_then_accept`,
…). So the *parsed* surface is strictly narrower than the *IR* — a fact
worth keeping front-of-mind when reading `ast.mli`.

### 1.4 What the parser cannot express today

- **Multiple body statements** / sequencing — surface is a single line.
- **Purpose line** — there is no `on Spending(...)`; purpose is stamped
  by `smoke.ml` (`make_input ~purpose:(Some Spending)`), defaulting to
  Spending. The source has no way to request Minting/Certifying/etc.
- **Param typing or ordering** — `params` are opaque names; no datum /
  redeemer / context types, no `on Purpose(Datum; Action; Context)`.
- **Real conditions** — only literal-int `require-eq`/`require-lt` and
  the degenerate `require-true`/`require-false`/`if-true-accept`. No
  `Var` operands, no field access, no `Value` comparison from source.
- **User-supplied reject codes** — `reject` takes free text, not the
  dossier's `reject(code, 'message')` integer-code + text pair.
- **Comments beyond `#`**, **block constructs**, **types**, **records**,
  **variants**, **`case`**, **loops**, **functions**, **`unit`/`interface`/
  `implementation`** — none present.

---

## 2. Where we are going (dossier target)

The target is the Pascal-like grammar in dossier §7 ("Working grammar
sketch") and §5 (source files and modules). It is explicitly "an
implementable design target, not yet a frozen standard". The headlines:

### 2.1 Target file shape (dossier §5, §7)

```pascal
unit Qualified.Name;

target Cardano.PlutusV3;

interface
  uses ...;
  { public types, constants, validator signatures }

implementation
  { private helpers and validator bodies }
end.
```

- One unit per file (v1); qualified names use `.`; imports explicit and
  content-hash locked; no textual macros / source inclusion.
- Extensions: `.pascard` (source), `.pasci` (generated interface),
  `.schema.lock` (ABI lock).

### 2.2 Target lexical model (dossier §6)

| Aspect | Target |
|---|---|
| Case | Keywords case-insensitive; **identifier case-sensitivity is an open question** (dossier §6.1, §25.1) — prototype both diagnostics before freezing. Formatter emits lowercase keywords. |
| Comments | `{ block }`, `(* nested *)`, `// line` (dossier §6.2). One canonical block form chosen by the formatter. |
| Literals | `42`, `-7`, `0xdeadbeef`, `b"raw bytes"`, `"diagnostic text"`, `true`, `false` (dossier §6.3). No locale-dependent numeric format. |

### 2.3 Target grammar (dossier §7, abridged)

```ebnf
unit          = "unit" qualified_name ";"
                target_clause
                "interface" interface_decl*
                "implementation" implementation_decl*
                "end" "." ;

target_clause = "target" "Cardano.PlutusV3" ";" ;

validator_signature = "validator" identifier
                      "on" purpose "(" type_list ")" ";" ;
validator_body      = "validator" identifier
                      "on" purpose "(" identifier_list ")"
                      block ";" ;
block               = "begin" statement* "end" ;

statement    = assignment | if_statement | case_statement
              | for_statement | require_statement
              | accept_statement | reject_statement
              | local_declaration | expression_statement ;
```

Plus the type system (§8): primitives (`Integer`, `Natural`, `Bool`,
`ByteString`, `Text`, `Unit`, `Data`), Cardano nominal types
(`PosixTime`, `Lovelace`, `Value`, `TxInfo`, …), `record` / `data record`,
`data variant` (with ABI constructor tags), enums `(A, B, C)`, subranges
`1..16`, bounded `set of T max N` / `list of T max N`, option types.

### 2.4 Target statement forms that matter for the gap analysis

From dossier §10 — these are the constructs the current parser is missing
and the order in which PASC-0…PASC-2 (dossier §22) are likely to add them:

```pascal
(* assignment — local rebinding, lowered to SSA (§10.1) *)
Paid := Paid + Output.Value;

(* if (§10.2) *)
if Condition then begin ... end else begin ... end;

(* case — exhaustive over data variants (§10.3) *)
case Action of Claim: ... ; Refund: ... end;

(* require — condition once, else reject(code,'msg') (§10.4) *)
require Context.Tx.SignedBy(Datum.Beneficiary)
  otherwise reject(1002, 'beneficiary signature missing');

(* accept/reject — code after is unreachable (§10.5) *)
accept;
reject(1001, 'claim interval begins before deadline');

(* bounded for (§10.6) — while is NOT v1 *)
for Output in Context.Tx.Outputs bounded by 64 do begin ... end;
for I := 0 to Signers.Count - 1 do begin ... end;
```

And validator declarations carrying the purpose (dossier §12):

```pascal
validator SpendVesting
  on Spending(Datum; Action; Context)
begin ... end;

validator MintTicket on Minting(MintAction);   (* §12.2 *)
validator CheckVote  on Voting(VoteAction);     (* §12.3 *)
```

---

## 3. The delta — current → target, mapped

This is the actionable part. Each row is a feature the parser must gain
to move from the C01-step-5 line surface toward the dossier surface.
"Reachable in IR today?" means a host-AST fixture in `smoke.ml` can
already exercise the lowering even though the parser cannot spell it.

| # | Target feature | Current parser | IR today? | Work package |
|---|---|---|---|---|
| 1 | `unit Q.Name;` header + `target Cardano.PlutusV3;` | `program <Name>` only | — (name only) | PASC-0 |
| 2 | `interface` / `implementation` / `end.` sections | absent | no | PASC-0 |
| 3 | `validator V on Purpose(...)` declaration + purpose line | absent (purpose set in `smoke.ml`) | purpose ADT exists (`Script_context.*`) | PASC-0/1 |
| 4 | Multi-statement `begin ... end` blocks | single body line | yes (`Seq`) | PASC-0 |
| 5 | `require COND otherwise reject(code,'msg')` | `require-eq/lt/true/false` literals | yes (`Require (expr,msg)`) | PASC-0/2 |
| 6 | Integer-code + text `reject(code,'msg')` | `reject <free text>` | `Reject of string` only | PASC-0/2 |
| 7 | Field/method access (`Datum.Deadline`, `Context.Tx.SignedBy(...)`) | absent | **no** (Gate 3: `No_fields`, no `TSelect`) | PASC-1/3 |
| 8 | `type` records / `data record` / `data variant` | absent | no | PASC-1 |
| 9 | `case ... of ... end` exhaustiveness | absent | no (`Match` is PasCore, not host IR) | PASC-2 |
| 10 | Bounded `for ... bounded by N do` | absent | no (`For_bounded` is PasCore) | PASC-4 |
| 11 | `if E then begin .. end else begin .. end` | `if-true-accept` only | yes (`If`) | PASC-0/2 |
| 12 | Operators `+ - * div mod = <> < <= > >= and or xor not in` | none in surface | `Eq`/`Lt`/`Le` host-fold only | PASC-2 |
| 13 | `{ }`, `(* *)`, `//` comments | `#` only | — | PASC-0 |
| 14 | Literals: `-7`, `0x..`, `b".."`, `".."` | non-negative `int` only | `Int`/`Bool`/`Unit` | PASC-0 |
| 15 | Source spans / line:col diagnostics | none (string errors) | — | PASC-0 (AGENTS.md #5) |

### 3.1 Purpose line — the single most important near-term gap

Today the script purpose is invisible to the source: `smoke.ml` hard-codes
`Some Spending`. The dossier makes purpose a **first-class declaration**
(`validator V on Spending(...)`). Closing row #3 is what unblocks non-
Spending contracts (C06 one-shot mint, dossier ex. 3) and is the
prerequisite for the M4 purpose-matrix work. Until the parser can emit a
purpose, multi-purpose testing is fixture-only.

A minimal interim shape (not in the dossier, but a plausible bridge
before full `validator ... on ...`) could be a purpose line analogous to
the current `params` line:

```text
program Vesting
purpose spending          (* spending | minting | certifying | rewarding | voting | proposing *)
params ctx
begin
  require-eq 1 1
  accept
end
```

This keeps the line-oriented substrate while making purpose source-visible.
It is **not** the target grammar — only a stepping stone so purpose can
flow from source before the Menhir `validator ... on ...` form lands.

### 3.2 Multi-line `require` and `begin/end`

Rows #4–#5 together: the jump from "exactly one body line" to "a block of
statements with a real `require`" is the largest semantic step. The IR
already supports `Seq` and `Require (expr, msg)`; the parser does not.
The bridge is to (a) accept `begin ... end` as a statement list and
(b) generalise `require-eq`/`require-lt` into `require <expr> otherwise
reject(<code>, '<msg>')` once `<expr>` can name operands beyond literals
(which in turn needs at least `Var`/param operands — row #7 lite).

---

## 4. Principles to preserve during the transition

These are invariants of the *current* design that the dossier endorses
and that should not be silently dropped when the grammar grows:

1. **`No_fields` / no `TSelect`** (`lower.mli`, ADR-039). Field access
   (row #7) must lower to known tuple/Data extraction or local binding,
   never raw `TSelect`. This gates *when* row #7 can land.
2. **Keywords case-insensitive; identifiers preserve spelling.** Both the
   current parser and the dossier agree on keyword case-insensitivity;
   identifier case policy is the dossier's open question §25.1.
3. **Every control path ends in `accept`/`reject`** (dossier goal §3.3).
   The current single-body design trivially satisfies this; multi-
   statement blocks (row #4) must keep it as a check, not just a hope.
4. **Host-fold vs. prim is a lower-time decision, invisible to the
   parser.** `require-eq` today host-folds; tomorrow's `require (Eq …)`
   may lower an `equalsInteger` prim. The surface should not commit to
   which — `parse.ml` builds `Ast.expr`, `lower.ml` decides.
5. **Diagnostics with spans (AGENTS.md memory #5).** The move to Menhir
   (PASC-0) is the moment to fix the "string error, no location" gap
   (#15); do not carry it forward into the real grammar.

---

## 5. References

- Current parser: `src/pascard/parse.ml`, `src/pascard/parse.mli`
- Current IR: `src/pascard/ast.mli`, `src/pascard/ast.ml`
- Lowering rules: `src/pascard/lower.mli`, `src/pascard/lower.ml`
- Surface → compile path + host fixtures: `src/pascard/smoke.ml`
- Fixtures: `test/pascard/fixtures/{accept,reject,require_eq_ok}.pascard`
- Target grammar (frozen): `lode/language-family/dossier/07-PASCARD-LANGUAGE-PLAN.md` §5, §6, §7, §10, §12
- Roadmap / shipped status: `lode/language-family/m3/PASCARD-C01-ROADMAP.md` (steps 1–5 ✅)
- Work packages: dossier §22 (PASC-0 syntax spike → PASC-6 audit preview)
- Acceptance criteria: dossier §23
