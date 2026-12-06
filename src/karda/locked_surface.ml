(* Karda locked-surface route (gap-closure QR lane, WO-QR-karda 2026-10-03).

   Route landing: the base [karda check] route accepts the locked FC01
   surface.  The locked artifacts are q/K-shaped (KRD-01..KRD-19, the locked
   fixture test/family/locked_fc01/family_vesting_claim.karda):

     / slash comments (KRD-02) — % is NOT a comment here;
     imports:`PlutusV3`VestingDatumV1;                     (the module form:
     name:{[tx;datum] require["m";cond]; ...; 1b };         KRD-03's four
     c:PlutusV3.spendingValidator[M.T; logic];              locked parts —
     PlutusV3.exportValidator[`c;c];                        imports:, the pure
                                                            policy lambda, the
                                                            purpose combinator,
                                                            the exportValidator
                                                            registration)

   Rewarding boundary (gap-closure X-R lane, 2026-10-03): the same four-part
   module form extends additively with the rewardingValidator combinator —
   name:{[tx;cred] ...}; c:PlutusV3.rewardingValidator[M.T; logic];.  The
   declared record is the DATUM-DECLARED CREDENTIAL: the module declares the
   reward credential's shape (the V3 Credential is PubKeyCredential Constr 0
   [B] / ScriptCredential Constr 1 [B], so a tag-0 single-PubKeyHash record
   declares exactly the stake-key credential), the combinator fixes its
   Constr tag + exact arity at runtime, and the policy's second parameter
   cred reads the declared fields through the datum-field machinery (typed
   views, unknown-key refusals, decode-at-use).  ScriptInfo must be the
   rewarding shape Constr 2 [Credential]; a wrong purpose or malformed
   shape rejects fail-closed, and the boundary never fabricates identity
   (FAM-2).

   Minting policy leg (residual-closure R3 lane MK, 2026-10-08): the locked
   TxInfo views gain the MINT VALUE VIEW —
   tx[`mint;`asset(`script;"<even-length-hex token name>")>] — the minted
   quantity of one token under the CONTEXT-DERIVED own policy id (FAM-2:
   identity comes from the ScriptInfo — the minting currency symbol, or the
   spending own-reference resolution — never a literal; KRD-12's literal
   posture stands, and a literal policy slot refuses located).  Absent
   assets read 0 (the KRD-20 value law); the view is an Integer width
   consumed by the existing comparison/arithmetic machinery, and the
   own-policy id is derived only when the policy body actually reads a mint
   view (programs without one lower exactly as before).

   Minting boundary (residual-closure R3 lane MK, 2026-10-08, step 2): the
   purpose combinator family gains the mintingValidator spelling —
   name:{[tx;policy] ...}; c:PlutusV3.mintingValidator[M.T; logic];.  The
   declared record is the DATUM-DECLARED POLICY ID: the minting ScriptInfo
   is itself a Constr (Constr 0 [CurrencySymbol]), the combinator fixes its
   tag + exact arity against the imported record (a wrong-purpose shape or
   a declared arity the minting shape cannot have rejects fail-closed), and
   the policy's second parameter reads the declared fields off the
   ScriptInfo's own field list (field 0 = the currency symbol — the own
   policy id, FAM-2; unknown keys refuse KARD-E2826 with the policy noun).
   Exactly one purpose combinator per artifact (KRD-05); the backend
   purpose stamps Script_context.Minting.

   Certifying / Voting / Proposing boundaries (residual-closure R3 lane XK,
   2026-10-08): the purpose combinator family gains the certifyingValidator
   / votingValidator / proposingValidator spellings — the same four-part
   module form, each combinator fixing ITS purpose's ScriptInfo shape
   (certifying: Constr 3 [Integer; TxCert], exact arity 2; voting: Constr 4
   [Voter], exact arity 1; proposing: Constr 5 [Integer;
   ProposalProcedure], exact arity 2 — src/common/plutus_v3.ml
   ScriptInfo.certifying_tag/voting_tag/proposing_tag) and declaring the
   ScriptInfo's SUBJECT CELL with the imported record: the declared
   record's Constr tag + exact arity are fixed at runtime against the
   certifying TxCert (field 1), the voting Voter (field 0), and the
   proposing ProposalProcedure (field 1) — a wrong-purpose ScriptInfo, a
   wrong ScriptInfo arity, or a subject shape the declared record cannot
   have all reject fail-closed (the declared shape IS the runtime
   predicate, the rewarding credential law).  The policy's second
   parameter reads the subject cell's declared fields through the
   datum-field machinery (the certifying pool keys / retirement epoch and
   DRep deposit; the voting voter key — the context-only signatory
   membership leg; the proposing deposit, return-address key, and the
   unchecked governance-action slot whose concrete use fails the CEK
   fail-closed).  Wrong-purpose and FAM-2 laws are unchanged: the mint
   view under these purposes still derives no own policy id (fail-closed
   CEK), and no identity literal is fabricated.

   Ownership is PER-FORM (the WO's method constraint 2): [owns] gates on the
   locked spellings themselves — an [imports:] line, the
   PlutusV3.spendingValidator / rewardingValidator / mintingValidator /
   certifyingValidator / votingValidator / proposingValidator /
   exportValidator combinator spellings, or a
   top-level q lambda definition [name:{[…].  A canonical (pre-lock)
   program carries none of these, so dispatch is additive: every program
   that parsed before keeps its exact route; a program rejected before
   either still rejects (canonical route, unchanged diagnostics) or — when
   it uses the locked spellings — rejects with a located locked-route
   diagnostic instead of the pre-lock lexer error.

   Ground truth for every accepted form is the corpus census (all 154
   locked-surface karda artifacts under examples/corpus-idiomatic/, read
   only, verified 2026-10-03 in this lane):

     - comments: / at line start or after whitespace; // after whitespace
       (KRD-02).  % never comments on the locked surface.
     - imports:`PlutusV3`<Module>; — the module resolves through the
       installed module set (Family_datums, lane D-S); unknown modules and
       unknown declared types refuse located (KRD-14: datum types come from
       imported modules, never inline).
     - lambdas: {[p1;…;pn] stmts }; with bindings name:expr;, two-argument
       require["msg";cond];, and a final expression (or the last binding)
       as the lambda's value.
     - policy (exported) lambda: exactly [tx;datum] — first parameter is the
       checked TxInfo, second the combinator's typed datum (KRD-03/KRD-04).
     - expressions (census-bounded): backtick symbol-key lookup
       (datum`field, tx`signatories — KRD-06), the index-at-depth validity
       views tx[`validity;`from] and tx[`validity;`to] (KRD-06/KRD-09/T-K),
       membership in (KRD-10; list-left membership is the KRD-08/KRD-10
       threshold vector), comparisons > >= < <= = <> (ordering is
       integer-family only — byte-array ordering has no locked comparison,
       CU-043's recorded note; equality is attested bytewise, CU-165),
       & | conjunction/disjunction, +/ &/ reductions (KRD-08), integer
       addition (CU-039:88's waitTime+lockTime fence), 1b/0b Boolean atoms
       (KRD-12), integer and string literals.
     - user-lambda APPLICATION inlines where applied (M2: no recursion,
       no closures; a lambda is typed from its call-site arguments).
       Arguments may be data, lambdas or declared types; a trailing
       elided slot projects (f[a;]), and `f x` applies one argument.
       Unapplied helpers stay checked records (the corpus's own words:
       "contract records, not entries").

   Checking laws (each refusal is a located structured error, KARD-E28xx):
   require takes ONE scalar Boolean and aborts on false (KRD-07 — a Boolean
   vector refuses: reduce it first, KRD-08); the exported policy's result is
   a Boolean (KRD-04); unknown names/keys refuse with no fallback (KRD-06);
   comparisons type-check (PosixTime never compares with bytes, KRD-09);
   imports resolve; the combinator names an imported module's declared type
   (tag + exact arity checked at runtime — "the combinator fixes … datum
   type"); the export names the combinator binding (KRD-05: entry selection
   is explicit and name-blind).

   Lowering: one purpose residual per exported policy — ScriptContext
   decode, the ScriptInfo shape the combinator fixed (spending: Constr 1
   with the required-Just datum, Nothing/wrong shape = CEK failure,
   fail-closed; rewarding: Constr 2 [Credential] with the declared
   record's tag + arity; certifying/voting/proposing (R3-XK): the
   purpose's ScriptInfo Constr shape + the declared record's tag + arity
   on the purpose's subject cell — the TxCert, the Voter, the
   ProposalProcedure), then the policy statements in order (require
   aborts = error with the message) and the Boolean→Unit boundary (1b
   accepts, 0b rejects).  Membership walks the complete signatory list with
   every element validated (KRD-10, no numeric cap); the validity endpoint
   walk mirrors value_view.ml's documented view (closed t→t, open t→t+1,
   infinite/malformed bounds reject on access — KRD-06/KRD-09). *)

(** Route entry (M2 split): the pipeline lives in Locked_lex,
    Locked_parse, Locked_check, Locked_resolve, Locked_program, Locked_emit
    and Locked_decode; this module keeps the route overview above and the
    entry points. *)
open Locked_ast

(** Re-exported ownership gate (see Locked_parse). *)
let owns = Locked_parse.owns

(* ------------------------------------------------------------------ *)
(* Wave 0 SQL-drift guard                                               *)
(* ------------------------------------------------------------------ *)

(** Exact-uppercase SQL/`q` English query words (Wave 0 hard ban,
    [KARD-E1008]). Only the uppercase SQL spellings refuse here: lowercase
    [in] (membership, KRD-10) and [where] (extension-F masked selection)
    stay valid K, and ordinary lowercase identifiers are untouched — so no
    valid locked program changes route. This runs on locked-lexer tokens
    (comments and string literals already skipped), after [Migration]'s
    case-insensitive tabular gate, and only on locked-owned sources (see
    [owns]): retired sources keep [KARD-SURFACE-RETIRED]. *)
let sql_drift_words =
  [
    "SELECT"; "FROM"; "WHERE"; "BY"; "GROUP"; "ORDER"; "JOIN"; "TABLE";
    "ROW"; "SCHEMA"; "IN";
  ]

let sql_drift_message word =
  let rewrite =
    if String.equal word "WHERE" then
      " Rewrite `xs WHERE mask` with K-idiomatic `xs @ & mask` (indices \
       of matching rows) or `+/ xs * mask` (masked sum)."
    else if String.equal word "IN" then
      " Rewrite membership with lowercase `x in list` or the golden \
       `(tx.sigs ? k) < #tx.sigs` idiom."
    else
      " Rewrite the query with K vector algebra over the SoA ledger \
       columns (see examples/karda/README.md)."
  in
  Printf.sprintf
    "SQL is not Karda: `%s` belongs to a SQL/table query language, which \
     the locked Karda route does not accept. Karda is pure Arthur Whitney \
     K3/K4 vector algebra.%s" word rewrite

(** First exact-uppercase SQL word in the locked token stream, if any. *)
let detect_sql_drift (toks : Locked_lex.ltoken list) : (S.span * string) option =
  let rec go = function
    | [] -> None
    | (t : Locked_lex.ltoken) :: rest -> (
        match t.Locked_lex.tok with
        | Locked_lex.TIdent word when List.mem word sql_drift_words ->
            Some
              ( span_of ~line:t.Locked_lex.line ~start_col:t.Locked_lex.col
                  ~end_col:t.Locked_lex.end_col,
                sql_drift_message word )
        | _ -> go rest)
  in
  go toks

(* ------------------------------------------------------------------ *)
(* Classification entry                                                *)
(* ------------------------------------------------------------------ *)

(** What the checker made of a locked source: the combinator it applies,
    the purpose kind its library declaration fixes, and the declared
    [Module.Type] (named purposes). [None] when the source does not lex,
    parse and check — [karda eval] and [karda cost] classify from this, not
    from the source text. [dir] locates a sibling library, as for compile. *)
let inspect ?(dir = ".") (src : string) : (string * kind * string option) option =
  match Locked_lex.lex src with
  | Error _ -> None
  | Ok toks -> (
      try
        let prog =
          Locked_parse.parse_program { toks = Array.of_list toks; idx = 0 }
        in
        let checked = Locked_program.check_program ~dir prog in
        Some
          ( checked.cp_combinator,
            checked.cp_kind,
            if checked.cp_declared = "" then None
            else Some checked.cp_declared )
      with Locked_parse.Parse_fail _ | Sr.Controlled _ | Invalid_argument _ -> None)

(* ------------------------------------------------------------------ *)
(* Compile entry                                                       *)
(* ------------------------------------------------------------------ *)

(** The locked-surface route: lex, parse, check, lower.  Refusals raise the
    structured controlled error with the code, the located span, and the
    legacy rendering — the same diagnostic shape as every karda route. *)
let compile_with ?requested_optimization ?(output_file : string option)
    ?(check_policy : Cabol_common.Check_policy.t option) ~(path : string)
    (src : string) : Compile.compile_outcome =
  (* Lane 90 r4: reset fresh-name generation per locked compile, so the
     emitted binders number deterministically from zero whether the
     compiler runs fresh (CLI) or in-process after other compiles
     (API/test). The pretty UPLC then matches byte-for-byte across
     both paths (the public profile's CLI-vs-API identity); a fresh
     CLI process starts at zero anyway, so published artifacts are
     unchanged. *)
  Cabol_cps.Transform_utils.reset_var_counter ();
  let policy =
    match check_policy with
    | Some policy -> policy
    | None -> (
        match Locked_parse.scan_unchecked ~filename:path src with
        | Error (span, message) -> refuse code_parse span message
        | Ok directives ->
            let policy =
              Cabol_common.Check_policy.merge
                ~cli:Cabol_common.Check_policy.empty_cli ~source:directives
            in
            Cabol_common.Check_policy.report policy;
            policy)
  in
  match Locked_lex.lex src with
  | Error (span, message) -> refuse code_lex span message
  | Ok toks -> (
      match detect_sql_drift toks with
      | Some (span, message) -> refuse Migration.code span message
      | None ->
          let parsed =
            try
              Ok
                (Locked_parse.parse_program
                   { toks = Array.of_list toks; idx = 0 })
            with Locked_parse.Parse_fail (span, message) ->
              Error (span, message)
          in
          match parsed with
          | Error (span, message) -> refuse code_parse span message
          | Ok prog ->
              let checked =
                Locked_program.check_program ~dir:(Filename.dirname path)
                  prog
              in
              let outcome =
                Locked_decode.build_policy_with ?requested_optimization ~path
                  ~source:src ?output_file ~check_policy:policy checked
              in
              match outcome.Compile.artifacts with
              | None ->
                  let backend_message =
                    String.concat "; "
                      (List.map Cabol_backend.Diagnostic.to_string
                         outcome.diagnostics)
                  in
                  refuse ~origin:Cabol_backend.Diagnostic.Lowering code_parse
                    checked.cp_policy_span
                    (if backend_message = "" then
                       "the locked-surface backend produced no artifact"
                     else backend_message)
              | Some _ ->
                  (* ADDENDUM 13(6): the R1 always-accept warning is
                     additive: it rides the outcome's diagnostics (stderr,
                     exit 0) and never touches the artifact. *)
                  if checked.cp_r1_warn then
                    {
                      outcome with
                      Compile.diagnostics =
                        outcome.Compile.diagnostics
                        @ [
                            Locked_program.r1_warning_at ~path
                              checked.cp_combinator_span;
                          ];
                    }
                  else outcome)
let compile ?output_file ~path __p1 =
  compile_with ?output_file ~path __p1

