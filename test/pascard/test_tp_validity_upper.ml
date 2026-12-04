(* T-P lane (gap-closure 2026-10-03) — validity upper-bound fence tests.

   Lane 88 r22 pass-2: the retired route is gone. What stays: the
   twin-11/twin-14/twin-15 locked batteries (twin-off/twin-on verdicts on
   concrete Plutus V3 ScriptContext fixtures), the twin-14/twin-15 locked
   refusal laws, and retirement pins for every retired source in this
   file. Everything else went with the route:
   - parse positivity, residual-structure/source-map pins, diagnostics,
     purpose-default and additive legs are retired-route shapes;
   - the boundary-tick verdicts (t-1/t/t+1, strict vs non-strict, closed
     AND open uppers), the infinite-upper fail-closed cells, and the
     datum-bound verdicts are covered by the twin-11 "ends" battery and
     the twin-14 upper-datum battery (same accept/reject cells);
   - the composite two-fence battery and the closure-tag error-term
     batteries are rewritten to the locked spelling (same verdicts). *)

open OUnit2

module Pc = Cabol_pascard.Pascard
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Diag = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Fix = Cabol_kernel.Sc_fixture

(* Lane 88 r22 pass-2: [src] is a retired-route source. It must refuse
   at [Pascard.compile_source] with exactly the single located 1:1
   retirement diagnostic and no artifact. *)
let assert_source_retires ~label src =
  let outcome =
    try Pc.compile_source src
    with exn ->
      assert_failure
        (label ^ ": unexpected exception " ^ Printexc.to_string exn)
  in
  assert_equal ~msg:(label ^ ": no artifacts") None
    outcome.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      outcome.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error") ~printer:string_of_int 1
    (List.length errors);
  let diag = List.hd errors in
  assert_equal ~msg:(label ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) "PASC-SURFACE-RETIRED" diag.Diag.code;
  (match diag.Diag.primary with
  | None -> assert_failure (label ^ ": retirement diagnostic unlocated")
  | Some loc ->
      assert_equal ~msg:(label ^ ": primary line") ~printer:string_of_int 1
        loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": primary column") ~printer:string_of_int 1
        loc.Diag.col_start)

let assert_unit ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected unit success; got %s" msg
       (Eval.string_of_outcome ev))
    (Eval.is_unit_success ev)

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

(* Lane 88 r12 (BL-1/B2): envelope mutants shared by the twin
   batteries. TxInfo tag/arity/kind mutants off the battery accept
   context; ScriptInfo purpose/arity/kind mutants off its Spending
   ScriptInfo. *)
let tp_verdict ~what ev =
  if Eval.is_unit_success ev then `Accept
  else if Eval.is_failure ev then `Reject
  else
    assert_failure
      (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)

(* Lane 88 r22 pass-2: the older artifact is gone (its source retires,
   pinned at the twin call site); only the twin-off/twin-on expectations
   apply. The [old] row literal stays as the retired route's documented
   verdict. *)
let tp_check3 ~what ~old:_ ~off ~on (f_arts, n_arts) ctx =
  let show = function `Accept -> "accept" | `Reject -> "reject" in
  assert_equal ~msg:("twin-off/" ^ what) ~printer:show off
    (tp_verdict ~what:("twin-off/" ^ what) (eval f_arts ctx));
  assert_equal ~msg:("twin-on/" ^ what) ~printer:show on
    (tp_verdict ~what:("twin-on/" ^ what) (eval n_arts ctx))

let tp_txinfo_fields = function
  | U.Constr (_, U.Constr (_, fields) :: _) -> fields
  | _ -> assert_failure "tp: TxInfo not Constr"

let tp_with_txinfo tx = function
  | U.Constr (sc_tag, _ :: sc_rest) -> U.Constr (sc_tag, tx :: sc_rest)
  | _ -> assert_failure "tp: ScriptContext not Constr"

let tp_si_fields = function
  | U.Constr (_, [ _; _; U.Constr (_, fields) ]) -> fields
  | _ -> assert_failure "tp: ScriptInfo not Constr"

let tp_with_si si = function
  | U.Constr (sc_tag, [ tx; rd; _ ]) -> U.Constr (sc_tag, [ tx; rd; si ])
  | _ -> assert_failure "tp: ScriptContext not Constr"

let tp_drop_last fields =
  match List.rev fields with _ :: rest -> List.rev rest | [] -> []

(* Envelope rows for the Spending-cast tag twin
   (twin15_new_tag_lower; r13 ADDENDUM 8(1), audit): the
   StartsAtOrAfter policy stages the TxInfo envelope, so the checked
   twin rejects tag/arity mutants the older case route accepts on
   arity (twin-stricter-by-envelope); the Spending cast rejects every
   non-Spending ScriptInfo exactly like the older Spending case gate
   (the r12 no-cast R2 rows accepted any purpose and are removed).
   Each row: (name, older, twin-off, twin-on, context). *)
let tp_cast_staged_tag_envelope_rows accept_ctx =
  let tfields = tp_txinfo_fields accept_ctx in
  let sfields = tp_si_fields accept_ctx in
  let tx tag fs =
    tp_with_txinfo (U.Constr (Z.of_int tag, fs)) accept_ctx
  in
  let si tag fs = tp_with_si (U.Constr (Z.of_int tag, fs)) accept_ctx in
  let policy28 = U.B (Bytes.make 28 'p') in
  let cred28 = U.Constr (Z.zero, [ U.B (Bytes.make 28 'q') ]) in
  [
    ("txinfo-tag1", `Reject, `Accept, `Reject, tx 1 tfields);
    (* The older case route rejects a resized TxInfo (fault on arity
       15, located reject on arity 17 — verdict Reject either way). *)
    ( "txinfo-arity15",
      `Reject,
      `Accept,
      `Reject,
      tx 0 (tp_drop_last tfields) );
    ( "txinfo-arity17",
      `Reject,
      `Accept,
      `Reject,
      tx 0 (tfields @ [ U.I Z.zero ]) );
    ( "txinfo-int",
      `Reject,
      `Reject,
      `Reject,
      tp_with_txinfo (U.I (Z.of_int 7)) accept_ctx );
    ("si-minting", `Reject, `Reject, `Reject, si 0 [ policy28 ]);
    ("si-rewarding", `Reject, `Reject, `Reject, si 2 [ cred28 ]);
    ( "si-certifying",
      `Reject,
      `Reject,
      `Reject,
      si 3
        [
          U.I Z.zero;
          U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]);
        ] );
    ( "si-voting",
      `Reject,
      `Reject,
      `Reject,
      si 4 [ U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]) ] );
    ( "si-proposing",
      `Reject,
      `Reject,
      `Reject,
      si 5 [ U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]) ] );
    ( "si-arity-plus1",
      `Reject,
      `Accept,
      `Reject,
      si 1 (sfields @ [ U.I Z.zero ]) );
    ( "si-arity-minus1",
      `Reject,
      `Accept,
      `Reject,
      si 1 (tp_drop_last sfields) );
    ( "si-int",
      `Reject,
      `Reject,
      `Reject,
      tp_with_si (U.I (Z.of_int 7)) accept_ctx );
  ]

(* Envelope rows for a Spending-cast fence twin. [staged] marks the
   StartsAtOrAfter lower-bound twins: their policy stages the TxInfo
   envelope (the signer/starts-after staged-field rule), so the
   ledger-off twin accepts tag/arity mutants. [old_tag]/[old_ar]
   record the older route's verdicts (the flat route checks the tag on
   most walks but ignores arity; the StartsAtOrAfter lower route
   accepts a mistagged TxInfo; the menhir narrow route rejects both —
   so the checked twin is stricter-by-envelope there, the twin-1
   precedent). [datum] marks datum-bound twins: dropping a ScriptInfo
   field faults the datum walk even ledger-off. Each row:
   (name, older, twin-off, twin-on, context). *)
let tp_cast_envelope_rows ~staged ~datum ~old_tag ~old_ar accept_ctx =
  let tfields = tp_txinfo_fields accept_ctx in
  let sfields = tp_si_fields accept_ctx in
  let tx tag fs =
    tp_with_txinfo (U.Constr (Z.of_int tag, fs)) accept_ctx
  in
  let si tag fs = tp_with_si (U.Constr (Z.of_int tag, fs)) accept_ctx in
  let policy28 = U.B (Bytes.make 28 'p') in
  let cred28 = U.Constr (Z.zero, [ U.B (Bytes.make 28 'q') ]) in
  let tx_old = old_tag in
  let tx_on = `Reject in
  let tx_off = if staged then `Accept else `Reject in
  let ar_old = old_ar in
  let ar_on = if staged then `Reject else `Accept in
  let ar_off = `Accept in
  [
    ("txinfo-tag1", tx_old, tx_off, tx_on, tx 1 tfields);
    ("txinfo-arity15", ar_old, ar_off, ar_on, tx 0 (tp_drop_last tfields));
    ("txinfo-arity17", ar_old, ar_off, ar_on, tx 0 (tfields @ [ U.I Z.zero ]));
    ( "txinfo-int",
      `Reject,
      `Reject,
      `Reject,
      tp_with_txinfo (U.I (Z.of_int 7)) accept_ctx );
    ("si-minting", `Reject, `Reject, `Reject, si 0 [ policy28 ]);
    ("si-rewarding", `Reject, `Reject, `Reject, si 2 [ cred28 ]);
    ( "si-certifying",
      `Reject,
      `Reject,
      `Reject,
      si 3
        [
          U.I Z.zero;
          U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]);
        ] );
    ( "si-voting",
      `Reject,
      `Reject,
      `Reject,
      si 4 [ U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]) ] );
    ( "si-proposing",
      `Reject,
      `Reject,
      `Reject,
      si 5 [ U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]) ] );
    ( "si-arity-plus1",
      `Reject,
      `Accept,
      `Reject,
      si 1 (sfields @ [ U.I Z.zero ]) );
    ( "si-arity-minus1",
      `Reject,
      (if datum then `Reject else `Accept),
      `Reject,
      si 1 (tp_drop_last sfields) );
    ( "si-int",
      `Reject,
      `Reject,
      `Reject,
      tp_with_si (U.I (Z.of_int 7)) accept_ctx );
  ]

(* ------------------------------------------------------------------ *)
(* Context surgery: TxInfo field 7 (valid range) and datum field 1     *)
(* ------------------------------------------------------------------ *)

type upper = Finite of int * bool (* value, closed *) | PosInf | NegInf

(** REAL Plutus V3 interval: Interval = Constr 0 [LowerBound, UpperBound];
    Bound = Constr 0 [Extended, Closure]; Extended = NegInf (0, []),
    Finite (1, [I t]), PosInf (2, []); Closure False = Constr 0, True =
    Constr 1. The lower bound stays finite closed (chain default); the
    test controls the upper bound and its closure. *)
let interval ~(upper : upper) : U.data =
  let closure c = U.Constr (Z.of_int (if c then 1 else 0), []) in
  let finite_ext t = U.Constr (Z.one, [ U.I (Z.of_int t) ]) in
  let bound ext cl = U.Constr (Z.zero, [ ext; cl ]) in
  let lower = bound (finite_ext 0) (closure true) in
  let upper_data =
    match upper with
    | Finite (t, closed) -> bound (finite_ext t) (closure closed)
    | PosInf -> bound (U.Constr (Z.of_int 2, [])) (closure false)
    | NegInf -> bound (U.Constr (Z.zero, [])) (closure false)
  in
  U.Constr (Z.zero, [ lower; upper_data ])

(** Replace TxInfo field 7 (valid range) wholesale. *)
let set_valid_range (iv : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) ->
          let fields =
            List.mapi (fun i field -> if i = 7 then iv else field) fields
          in
          U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest)
      | _ -> assert_failure "tp: TxInfo not Constr")
  | _ -> assert_failure "tp: ScriptContext not Constr"

(** Replace the spending datum's field 1 (the test record's [expiry]
    Integer). *)
let set_datum_int (v : int) (ctx : U.data) : U.data =
  let swap_datum (maybe_datum : U.data) : U.data =
    match maybe_datum with
    | U.Constr (just_tag, [ datum ]) -> (
        match datum with
        | U.Constr (d_tag, fields) when List.length fields >= 2 ->
            let fields =
              List.mapi
                (fun i field -> if i = 1 then U.I (Z.of_int v) else field)
                fields
            in
            U.Constr (just_tag, [ U.Constr (d_tag, fields) ])
        | _ -> assert_failure "tp: datum not Constr with 2+ fields")
    | _ -> assert_failure "tp: Maybe datum not Just"
  in
  match ctx with
  | U.Constr (sc_tag, [ txinfo; redeemer; script_info ]) -> (
      match script_info with
      | U.Constr (si_tag, [ ref; maybe_datum ]) ->
          U.Constr
            ( sc_tag,
              [
                txinfo;
                redeemer;
                U.Constr (si_tag, [ ref; swap_datum maybe_datum ]);
              ] )
      | _ -> assert_failure "tp: ScriptInfo not Spending")
  | _ -> assert_failure "tp: ScriptContext not 3-field Constr"

let base_ctx () = Fix.to_script_context_data (Fix.c01_accept_fixture ())

(** Replace the lower bound's closure, leaving its Extended point alone. *)
let set_lower_closure (closure : U.data) (ctx : U.data) : U.data =
  let idx = Cabol_common.Plutus_v3.TxInfo.valid_range in
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) ->
          let fields =
            List.mapi
              (fun i field ->
                if i <> idx then field
                else
                  match field with
                  | U.Constr (iv_tag, [ lower; upper ]) -> (
                      match lower with
                      | U.Constr (b_tag, ext :: _) ->
                          U.Constr
                            ( iv_tag,
                              [ U.Constr (b_tag, [ ext; closure ]); upper ] )
                      | _ -> assert_failure "tp: lower bound is not a Constr")
                  | _ -> assert_failure "tp: validity range is not a 2-field Constr")
              fields
          in
          U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest)
      | _ -> assert_failure "tp: TxInfo not Constr")
  | _ -> assert_failure "tp: ScriptContext not Constr"

let ctx_with upper = set_valid_range (interval ~upper) (base_ctx ())

(* ------------------------------------------------------------------ *)
(* Sources (PAS-17 shells 1 and 2, the route-register shells)          *)
(* ------------------------------------------------------------------ *)

(* FAM-2 (user decision 2026-11-03): the party placeholder is a declared
   const spelling a frozen 28-byte key; shell bodies move to line 9. *)
let shell1 program_body =
  Printf.sprintf
    "program TpProbe;\nparams Context\ntype D record\n  beneficiary: \
     PaymentKeyHash;\n  expiry: Integer;\nend;\nconst out_addr0: PaymentKeyHash = \
     \"e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0\";\nbegin\n%s  \
     accept\nend.\n"
    program_body

let shell2 program_body =
  Printf.sprintf
    "program TpProbe;\nparams Context\npurpose spending\ntype D record\n  \
     beneficiary: PaymentKeyHash;\n  expiry: Integer;\nend;\nbegin\n%s  \
     accept\nend.\n"
    program_body

let ends_at_or_before_lit bound =
  shell1
    (Printf.sprintf "  require Context.Validity.EndsAtOrBefore(%d);\n" bound)

let ends_before_lit bound =
  shell1 (Printf.sprintf "  require Context.Validity.EndsBefore(%d);\n" bound)

(* ------------------------------------------------------------------ *)
(* 1. Parse positivity — both spellings, both shells, both operand     *)
(*    shapes (literal + Datum.<field>), composite programs.            *)
(* ------------------------------------------------------------------ *)

let test_parse_positive_retires _ =
  let cases =
    [ ("ends-at-or-before literal", ends_at_or_before_lit 5000);
      ("ends-before literal", ends_before_lit 5000);
      ("ends-at-or-before datum",
       shell1 "  require Context.Validity.EndsAtOrBefore(Datum.expiry);\n");
      ("ends-before datum",
       shell1 "  require Context.Validity.EndsBefore(Datum.expiry);\n");
      ("composite two fences",
       shell1
         "  require Context.Validity.EndsAtOrBefore(Datum.expiry);\n  require Context.Validity.EndsBefore(9000);\n");
      ("shell2 params-purpose",
       shell2 "  require Context.Validity.EndsAtOrBefore(5000);\n");
    ]
  in
  List.iter (fun (name, src) -> assert_source_retires ~label:name src) cases

(* ------------------------------------------------------------------ *)
(* 2. EndsAtOrBefore ticks — covered by the twin-11 "at-or-before"     *)
(*    batteries (same boundary-tick verdicts); the older sources       *)
(*    retire.                                                          *)
(* ------------------------------------------------------------------ *)

let test_ends_at_or_before_closed_retires _ =
  assert_source_retires ~label:"aob closed t-1" (ends_at_or_before_lit 4999);
  assert_source_retires ~label:"aob closed t" (ends_at_or_before_lit 5000);
  assert_source_retires ~label:"aob closed t+1" (ends_at_or_before_lit 5001)
  [@@ocaml.doc "non-strict fence on a closed upper bound"]

(* ------------------------------------------------------------------ *)
(* 3. EndsBefore — strict: effective upper < bound. Same closed upper  *)
(*    5000: 4999 reject / 5000 reject / 5001 accept. The exact tick    *)
(*    DISCRIMINATES the two spellings (the one-tick corner class).     *)
(* ------------------------------------------------------------------ *)

let test_ends_before_closed_retires _ =
  (* Covered by the twin-11 "before-closed" battery (same strict-tick
     verdicts); the older sources retire. *)
  assert_source_retires ~label:"before closed t-1" (ends_before_lit 4999);
  assert_source_retires ~label:"before closed t" (ends_before_lit 5000);
  assert_source_retires ~label:"before closed t+1" (ends_before_lit 5001)

(* ------------------------------------------------------------------ *)
(* 4. Open (strict) upper bounds — the chain default. An open upper t  *)
(*    ends the interval at t-1, so the effective endpoint moves one    *)
(*    tick down: closed-5000 vs open-5000 disagree at exactly one      *)
(*    bound per spelling.                                              *)
(* ------------------------------------------------------------------ *)

let test_open_upper_retires _ =
  (* Covered by the twin-11 "before-open" battery (same open-upper shift
     verdicts); the older sources retire. *)
  assert_source_retires ~label:"aob open 4999" (ends_at_or_before_lit 4999);
  assert_source_retires ~label:"aob open 4998" (ends_at_or_before_lit 4998);
  assert_source_retires ~label:"before open 4999" (ends_before_lit 4999);
  assert_source_retires ~label:"before open 5000" (ends_before_lit 5000)

(* ------------------------------------------------------------------ *)
(* 5. The infinite-upper-bound corner — leg-false (lane 88 r33). A   *)
(*    fence demands a finite upper bound: with a PosInf upper (the      *)
(*    default open-ended transaction interval) BOTH spellings are      *)
(*    leg-false at any bound — the bare require rejects at the top     *)
(*    level while `or`/`not` compose (proved in test_ep_lazy_reads) —  *)
(*    never wall-clock, never a sentinel. The degenerate NegInf upper  *)
(*    rejects too.                                                     *)
(* ------------------------------------------------------------------ *)

let test_infinite_upper_retires _ =
  (* Covered by the twin-11 "before-posinf" rows and the twin-14
     non-strict datum PosInf row (same fail-closed verdicts); the older
     sources retire. *)
  assert_source_retires ~label:"aob infinite" (ends_at_or_before_lit 5000);
  assert_source_retires ~label:"before infinite" (ends_before_lit 5000);
  assert_source_retires ~label:"aob huge bound"
    (ends_at_or_before_lit 1000000000000)

(* ------------------------------------------------------------------ *)
(* 6. Datum-bound fence — the one-tick corner class the lane closes:   *)
(*    an expiry field from the datum drives the comparison, so the     *)
(*    same compiled program enforces whatever expiry the output        *)
(*    carries.                                                         *)
(* ------------------------------------------------------------------ *)

let test_datum_bound_retires _ =
  (* Covered by the twin-14 upper-datum battery (same datum-bound
     verdicts, non-strict and strict); the older sources retire. *)
  let src =
    shell1 "  require Context.Validity.EndsAtOrBefore(Datum.expiry);\n"
  in
  assert_source_retires ~label:"datum-bound aob" src;
  let strict_src =
    shell1 "  require Context.Validity.EndsBefore(Datum.expiry);\n"
  in
  assert_source_retires ~label:"datum-bound before" strict_src

(* ------------------------------------------------------------------ *)
(* 7. Composite fences lower as one residual in order.                 *)
(* ------------------------------------------------------------------ *)

let test_composite_locked _ =
  (* Lane 88 r22 pass-2 (category (c)): the retired two-fence composite
     rewritten to the locked spelling (Spending cast, datum-bound
     non-strict leg, literal strict leg). Same verdicts. *)
  let src =
    {|program CompositeTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  D = record
    beneficiary: PaymentKeyHash;
    expiry: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  Dd: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Dd :=
    Spend.Datum as D;
  require(EndsAtOrBefore(ctx.TxInfo, Dd.expiry));
  require(EndsBefore(ctx.TxInfo, 9000));
  accept
end.|}
  in
  let arts =
    (* Ledger-on: the Spending cast gates ScriptInfo exactly like the
       retired flat route's Spending default. *)
    let outcome =
      Pc.compile_source ~check_policy:Cabol_common.Check_policy.all_on src
    in
    match outcome.Cabol_backend.Compile.artifacts with
    | Some arts
      when not (Diag.has_error outcome.Cabol_backend.Compile.diagnostics) ->
        arts
    | _ ->
        let diags =
          String.concat "; "
            (List.map Diag.to_string outcome.Cabol_backend.Compile.diagnostics)
        in
        assert_failure ("composite locked: compile failed: [" ^ diags ^ "]")
  in
  let assert_rejects ~msg ev =
    assert_bool
      (msg ^ ": expected failure; got " ^ Eval.string_of_outcome ev)
      (Eval.is_failure ev)
  in
  (* expiry 5000 (non-strict, exact) AND closed 5000 < strict 9000 holds. *)
  assert_unit ~msg:"both fences met"
    (eval arts (set_datum_int 5000 (ctx_with (Finite (5000, true)))));
  (* eff 12000 meets the first fence (12000 <= 12000) but breaks the
     strict second fence: 12000 is not < 9000. *)
  assert_rejects ~msg:"second fence unmet (12000 not < 9000)"
    (eval arts (set_datum_int 12000 (ctx_with (Finite (12000, true)))));
  (* PosInf upper breaks the first fence even with expiry 1. *)
  assert_rejects ~msg:"PosInf upper fails the first fence"
    (eval arts (set_datum_int 1 (ctx_with PosInf)))

(* ------------------------------------------------------------------ *)
(* 8. Residual structure + source map presence.                        *)
(* ------------------------------------------------------------------ *)

(* Residual-structure + source-map pins — deleted with the route
   (V2 residual internals, category (a)). The shared source retires via
   the parse-positivity battery. *)

(* ------------------------------------------------------------------ *)
(* 9. Located diagnostics.                                             *)
(* ------------------------------------------------------------------ *)

(* The retired diagnostic sources retire (was precise E009/E025/E023 /
   E005 / E013 pins). *)
let negative_bound_src =
  shell1 "  require Context.Validity.EndsAtOrBefore(-5);\n"

let mixed_legacy_src =
  shell1
    "  require Context.Tx.SignedBy(out_addr0);\n  require Context.Validity.EndsBefore(5000);\n"

let mixed_value_src =
  shell1
    "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 5);\n  require Context.Validity.EndsBefore(5000);\n"

let case_placement_src =
  "program TpProbe;\nparams Context\ntype D record\n  beneficiary: PaymentKeyHash;\n  expiry: Integer;\nend;\ntype A = (Go, Stop);\nbegin\n  case Context.Redeemer of\n  Go: begin\n    require Context.Validity.EndsBefore(5000);\n    accept\n  end;\n  Stop: begin\n    accept\n  end\n  end\nend.\n"

let undeclared_datum_field_src =
  shell1 "  require Context.Validity.EndsBefore(Datum.nonesuch);\n"

let wrong_typed_field_src =
  shell1 "  require Context.Validity.EndsBefore(Datum.beneficiary);\n"

let redeemer_operand_src =
  shell1
    "  require Context.Validity.EndsBefore(Context.Redeemer.IntField(0));\n"

let minting_purpose_src =
  Printf.sprintf
    "program TpProbe;\nparams Context\npurpose minting\ntype D record\n  \
     beneficiary: PaymentKeyHash;\n  expiry: Integer;\nend;\nbegin\n  \
     require Context.Validity.EndsAtOrBefore(5000);\n  accept\nend.\n"

let test_diagnostics_retire _ =
  (* Negative literal bound (was the PASC-P5-E009 law at the bound). *)
  assert_source_retires ~label:"negative literal bound" negative_bound_src;
  (* Mixed legacy + fence (was E025 at the offending leg). *)
  assert_source_retires ~label:"mixed SignedBy + fence" mixed_legacy_src;
  (* Mixed value predicate + fence (was E025 naming the value leg). *)
  assert_source_retires ~label:"mixed value predicate + fence" mixed_value_src;
  (* Fence under case dispatch (was flat-body E025 at the fence). *)
  assert_source_retires ~label:"fence under case" case_placement_src;
  (* Undeclared datum field (was resolve-time E023 at the field). *)
  assert_source_retires ~label:"undeclared datum field"
    undeclared_datum_field_src;
  (* PaymentKeyHash bound (was resolve-time E005). *)
  assert_source_retires ~label:"wrong-typed datum field" wrong_typed_field_src;
  (* Redeemer operand read (was E025, the V-P posture). *)
  assert_source_retires ~label:"redeemer operand" redeemer_operand_src;
  (* Declared minting purpose (was E013 at the program). *)
  assert_source_retires ~label:"declared minting purpose" minting_purpose_src

(* ------------------------------------------------------------------ *)
(* 10. Purpose handling — covered by the twin-11 batteries (every      *)
(*     accept context evaluates on Spending ScriptInfo); the older    *)
(*     default-purpose and declared-spending sources retire.           *)
(* ------------------------------------------------------------------ *)

let test_purpose_default_retires _ =
  assert_source_retires ~label:"default purpose"
    (ends_at_or_before_lit 5000);
  assert_source_retires ~label:"declared spending"
    (shell2 "  require Context.Validity.EndsAtOrBefore(5000);\n")

(* ------------------------------------------------------------------ *)
(* 11. Additivity — the pre-lane surface is byte-for-byte on its own   *)
(*     routes: legacy validity legs, the FC05/FC06 family programs,    *)
(*     and the V-P value route all keep working; fence-free programs   *)
(*     never enter the fence route.                                    *)
(* ------------------------------------------------------------------ *)

let fc05_vault_source =
  {|program VaultClaimCancelV2;
params Context
type VaultDatum record
  beneficiary: PaymentKeyHash;
  custodian: PaymentKeyHash;
  deadline: Integer;
  minimum: Integer;
end;
type RecoveryAction = (Claim, Cancel);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Tx.SignedBy(Datum.beneficiary);
    require Context.Validity.StartsAtOrAfter(Datum.deadline);
    require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum);
    accept
  end;
  Cancel: begin
    require Context.Tx.SignedBy(Datum.custodian);
    accept
  end
  end
end.|}

let test_additivity_retires _ =
  (* Lane 88 r22 pass-2: the legacy lower-bound leg and the FC05 vault
     retire (the StartsAtOrAfter verdicts keep on the twin-14 lower
     battery; family behavior is covered on the locked surface). *)
  let legacy_src =
    shell1 "  require Context.Validity.StartsAtOrAfter(5000);\n"
  in
  assert_source_retires ~label:"legacy StartsAtOrAfter" legacy_src;
  assert_source_retires ~label:"FC05 vault" fc05_vault_source

(* ------------------------------------------------------------------ *)
(* 12. Closure is a Bool on this lane. Constr 0 [] stays open          *)
(*     (effective endpoint t - 1) and Constr 1 [] stays closed         *)
(*     (effective endpoint t). Any other tag is the script error       *)
(*     term. Tags 2 and 7 to 126 stay out of this suite: the pinned    *)
(*     pluc misclassifies them in chooseData.                          *)
(* ------------------------------------------------------------------ *)

let test_closure_tag_is_bool_locked _ =
  (* Lane 88 r22 pass-2 (category (c)): the closure-Bool battery
     rewritten to the locked EndsAtOrBefore spelling (Spending cast,
     literal bound 4999). Same hand-built contexts, same unit vs
     error-term verdicts. *)
  let locked_src =
    {|program EndsTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(EndsAtOrBefore(ctx.TxInfo, 4999));
  accept
end.|}
  in
  let arts =
    let outcome =
      Pc.compile_source ~check_policy:Cabol_common.Check_policy.all_on
        locked_src
    in
    match outcome.Cabol_backend.Compile.artifacts with
    | Some arts
      when not (Diag.has_error outcome.Cabol_backend.Compile.diagnostics) ->
        arts
    | _ ->
        let diags =
          String.concat "; "
            (List.map Diag.to_string outcome.Cabol_backend.Compile.diagnostics)
        in
        assert_failure
          ("closure-tag locked: compile failed: [" ^ diags ^ "]")
  in
  let ctx ~time ~tag =
    let closure = U.Constr (Z.of_int tag, []) in
    let finite_ext t = U.Constr (Z.one, [ U.I (Z.of_int t) ]) in
    let bound ext cl = U.Constr (Z.zero, [ ext; cl ]) in
    let lower = bound (finite_ext 0) (U.Constr (Z.one, [])) in
    let upper_data = bound (finite_ext time) closure in
    set_valid_range (U.Constr (Z.zero, [ lower; upper_data ])) (base_ctx ())
  in
  let error_term ~msg data =
    match eval arts data with
    | Eval.Failure "error term" -> ()
    | other ->
        assert_failure
          (Printf.sprintf "%s: expected the error term; got %s" msg
             (Eval.string_of_outcome other))
  in
  (* Open 5000 → eff 4999, which meets EndsAtOrBefore(4999). *)
  assert_unit ~msg:"tag 0 open 5000 (eff 4999) meets EndsAtOrBefore(4999)"
    (eval arts (ctx ~time:5000 ~tag:0));
  (* Closed 5000 → eff 5000, which misses the same fence. *)
  error_term ~msg:"tag 1 closed 5000 (eff 5000) misses EndsAtOrBefore(4999)"
    (ctx ~time:5000 ~tag:1);
  assert_unit ~msg:"tag 1 closed 4999 (eff 4999) meets EndsAtOrBefore(4999)"
    (eval arts (ctx ~time:4999 ~tag:1));
  error_term ~msg:"tag 0 open 5001 (eff 5000) misses EndsAtOrBefore(4999)"
    (ctx ~time:5001 ~tag:0);
  (* These two were read as open before the check, so the fence accepted. *)
  error_term ~msg:"tag 3 is not a Bool" (ctx ~time:5000 ~tag:3);
  error_term ~msg:"tag 200 is not a Bool" (ctx ~time:5000 ~tag:200);
  (* A field or a non-constructor, at an endpoint a real Bool would accept. *)
  let shaped ~time closure =
    let finite_ext t = U.Constr (Z.one, [ U.I (Z.of_int t) ]) in
    let bound ext cl = U.Constr (Z.zero, [ ext; cl ]) in
    let lower = bound (finite_ext 0) (U.Constr (Z.one, [])) in
    let upper_data = bound (finite_ext time) closure in
    set_valid_range (U.Constr (Z.zero, [ lower; upper_data ])) (base_ctx ())
  in
  error_term ~msg:"open Constr 0 [I 5] is not a Bool"
    (shaped ~time:5000 (U.Constr (Z.zero, [ U.I (Z.of_int 5) ])));
  error_term ~msg:"closed Constr 1 [I 5] is not a Bool"
    (shaped ~time:4999 (U.Constr (Z.one, [ U.I (Z.of_int 5) ])));
  (* A bare integer at the upper closure is the fence's error term (the
     upper decoder rejects before unConstrData): still fail-closed. *)
  error_term ~msg:"an integer closure is not a Bool"
    (shaped ~time:5000 (U.I (Z.of_int 0)))

(* ------------------------------------------------------------------ *)
(* 13. Public canonical lower bound. This is the StartsAtOrAfter       *)
(*     program, which reaches the shared fragment decoder. Constr 0    *)
(*     stays open (effective t + 1) and Constr 1 stays closed          *)
(*     (effective t). Tags 3 and 200 are the error term. Tags 2 and    *)
(*     7 to 126 stay out of this suite.                                *)
(* ------------------------------------------------------------------ *)

let test_canonical_lower_closure_tag_locked _ =
  (* Lane 88 r22 pass-2 (category (c)): the lower-closure battery
     rewritten to the locked StartsAtOrAfter spelling (Spending cast,
     literal bound 1000). Same hand-built lower-closure contexts, same
     unit vs error-term verdicts (a bare-integer closure faults at
     unConstrData, pinned exactly — still fail-closed). *)
  let locked_src =
    {|program LowerTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, 1000));
  accept
end.|}
  in
  let arts =
    let outcome =
      Pc.compile_source ~check_policy:Cabol_common.Check_policy.all_on
        locked_src
    in
    match outcome.Cabol_backend.Compile.artifacts with
    | Some arts
      when not (Diag.has_error outcome.Cabol_backend.Compile.diagnostics) ->
        arts
    | _ ->
        let diags =
          String.concat "; "
            (List.map Diag.to_string outcome.Cabol_backend.Compile.diagnostics)
        in
        assert_failure
          ("lower-closure locked: compile failed: [" ^ diags ^ "]")
  in
  let ctx ~time ~tag =
    let base =
      Fix.to_script_context_data ~validity_lower:time (Fix.c01_accept_fixture ())
    in
    set_lower_closure (U.Constr (Z.of_int tag, [])) base
  in
  let error_term ~msg data =
    match eval arts data with
    | Eval.Failure "error term" -> ()
    | other ->
        assert_failure
          (Printf.sprintf "%s: expected the error term; got %s" msg
             (Eval.string_of_outcome other))
  in
  (* A non-constructor closure faults inside the decoder builtin (not the
     fence's error term): still fail-closed, with the builtin's message. *)
  let error_string ~msg ~expected data =
    match eval arts data with
    | Eval.Failure actual when String.equal actual expected -> ()
    | other ->
        assert_failure
          (Printf.sprintf "%s: expected failure %S; got %s" msg expected
             (Eval.string_of_outcome other))
  in
  assert_unit ~msg:"closed 1000 (eff 1000) meets StartsAtOrAfter(1000)"
    (eval arts (ctx ~time:1000 ~tag:1));
  assert_unit ~msg:"open 999 (eff 1000) meets StartsAtOrAfter(1000)"
    (eval arts (ctx ~time:999 ~tag:0));
  error_term ~msg:"closed 999 (eff 999) misses StartsAtOrAfter(1000)"
    (ctx ~time:999 ~tag:1);
  error_term ~msg:"tag 3 is not a Bool" (ctx ~time:1000 ~tag:3);
  error_term ~msg:"tag 200 is not a Bool" (ctx ~time:1000 ~tag:200);
  (* A field or a non-constructor, at an endpoint a real Bool would accept. *)
  let shaped ~time closure =
    let base =
      Fix.to_script_context_data ~validity_lower:time (Fix.c01_accept_fixture ())
    in
    set_lower_closure closure base
  in
  error_term ~msg:"open Constr 0 [I 5] is not a Bool"
    (shaped ~time:999 (U.Constr (Z.zero, [ U.I (Z.of_int 5) ])));
  error_term ~msg:"closed Constr 1 [I 5] is not a Bool"
    (shaped ~time:1000 (U.Constr (Z.one, [ U.I (Z.of_int 5) ])));
  error_string ~msg:"an integer closure is not a Bool"
    ~expected:"unConstrData: expected Constr Data"
    (shaped ~time:1000 (U.I (Z.of_int 0)))

(* ------------------------------------------------------------------ *)
(* 11t. Twin 11 (lane 88 r10): locked EndsBefore/EndsAtOrBefore       *)
(* forward spellings (upper-bound fences over TxInfo.validity)         *)
(* ------------------------------------------------------------------ *)

module Twin11_Pc = Cabol_pascard.Pascard
module Twin11_CPt = Cabol_common.Check_policy
module Twin11_Env = Cabol_pascard.Flagship_envelope

let twin11_old_before bound =
  shell1 (Printf.sprintf "  require Context.Validity.EndsBefore(%d);\n" bound)

let twin11_old_at_or_before bound =
  shell1
    (Printf.sprintf "  require Context.Validity.EndsAtOrBefore(%d);\n" bound)

(* Lane 88 r12 (BL-2): the twins carry the Spending cast the older
   flat validity route defaults to; the no-cast R2 spelling accepted
   Minting/Rewarding/governance invocations and malformed ScriptInfo
   the older program rejects. *)
let twin11_new_before bound =
  Printf.sprintf
    {|program EndsTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(EndsBefore(ctx.TxInfo, %d));
  accept
end.|}
    bound

let twin11_new_at_or_before bound =
  Printf.sprintf
    {|program EndsTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(EndsAtOrBefore(ctx.TxInfo, %d));
  accept
end.|}
    bound

let twin11_new_datum_before =
  {|program EndsDatumTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  D = record
    beneficiary: PaymentKeyHash;
    expiry: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  Dd: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Dd :=
    Spend.Datum as D;
  require(EndsBefore(ctx.TxInfo, Dd.expiry));
  accept
end.|}

let twin11_off_policy () =
  match Twin11_CPt.add_unchecked Twin11_CPt.empty_cli "ledger-context" with
  | Error message -> assert_failure message
  | Ok cli -> Twin11_CPt.merge ~cli ~source:[]

(* Lane 88 r22 pass-2: the older twin source is pinned retired at the
   product route (no artifact, exactly the single retirement
   diagnostic) — the retired [twin11_compile_old] entry is gone. *)
let twin11_compile_new ~opt ~ledger src =
  let check_policy = if ledger then Twin11_CPt.all_on else twin11_off_policy () in
  match opt with
  | None -> Twin11_Pc.compile_source ~check_policy src
  | Some level ->
      Twin11_Pc.compile_source_with ~requested_optimization:level ~check_policy
        src

let twin11_arts ~label ~opt ~ledger compile src =
  let outcome = compile ~opt ~ledger src in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts when not (Diag.has_error outcome.Cabol_backend.Compile.diagnostics) ->
      arts
  | _ ->
      let diags =
        String.concat "; "
          (List.map Diag.to_string outcome.Cabol_backend.Compile.diagnostics)
      in
      assert_failure (Printf.sprintf "%s: compile failed: [%s]" label diags)

let rec twin11_render_data = function
  | U.Constr (tag, fields) ->
      Printf.sprintf "Constr %s [%s]" (Z.to_string tag)
        (String.concat ", " (List.map twin11_render_data fields))
  | U.I n -> Printf.sprintf "I %s" (Z.to_string n)
  | U.B bytes ->
      let buf = Buffer.create 8 in
      Bytes.iter
        (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
        bytes;
      "B #" ^ Buffer.contents buf
  | U.DataList ds ->
      Printf.sprintf "List [%s]"
        (String.concat ", " (List.map twin11_render_data ds))
  | U.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat ", "
           (List.map
              (fun (k, v) ->
                Printf.sprintf "(%s, %s)" (twin11_render_data k)
                  (twin11_render_data v))
              pairs))

(* Lane 88 r12 (BL-1/B2): [~staged] marks the StartsAtOrAfter
   lower-bound twins (staged TxInfo envelope); [~datum] marks
   datum-bound twins (the datum walk faults a short ScriptInfo even
   ledger-off); [~old_tag]/[~old_ar] record the older route's
   tag/arity verdicts. Defaults cover the self-validating upper-fence
   twins (older route rejects mistagged TxInfo, accepts arity). *)
let twin11_run_pair ~staged ~datum ~old_tag ~old_ar ~label ~opt ~old_src
    ~new_src ~rows ~accept_ctx =
  (* Lane 88 r22 pass-2: the older source retires at the product route;
     the parity battery below is twin-off/twin-on. *)
  assert_source_retires ~label:("older/" ^ label) old_src;
  let off_arts =
    twin11_arts ~label:"off" ~opt ~ledger:false twin11_compile_new new_src
  in
  let on_arts =
    twin11_arts ~label:"on" ~opt ~ledger:true twin11_compile_new new_src
  in
  let check ~what wants ctx =
    let off_ev = eval off_arts ctx in
    let on_ev = eval on_arts ctx in
    let verdict ev =
      if Eval.is_unit_success ev then `Accept
      else if Eval.is_failure ev then `Reject
      else
        assert_failure
          (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
    in
    let show = function `Accept -> "accept" | `Reject -> "reject" in
    assert_equal ~msg:("twin-off/" ^ what) ~printer:show wants
      (verdict off_ev);
    assert_equal ~msg:("twin-on/" ^ what) ~printer:show wants
      (verdict on_ev)
  in
  List.iter (fun (name, wants, ctx) -> check ~what:name wants ctx) rows;
  (* Lane 88 r22: envelope rows on the pair accept context (twin-only;
     the older verdicts are pinned retired above). *)
  List.iter
    (fun (name, _old, off, on, ctx) ->
      tp_check3 ~what:name ~old:_old ~off ~on (off_arts, on_arts) ctx)
    (tp_cast_envelope_rows ~staged ~datum ~old_tag ~old_ar accept_ctx);
  let cost_of ~what arts =
    match
      Twin11_Env.cost_with_data
        ~data:(Printf.sprintf "(con data (%s))" (twin11_render_data accept_ctx))
        arts.Arts.uplc_text
    with
    | Twin11_Env.Measured_cost { cpu; memory } -> (cpu, memory)
    | Twin11_Env.Uncosted reason ->
        assert_failure (what ^ ": uncosted: " ^ reason)
  in
  (* Lane 88 r22: the older route has no artifact, so the old-baseline
     cap is gone with it; both twin costs are still measured and
     printed. *)
  let off_cost = cost_of ~what:"off" off_arts in
  let on_cost = cost_of ~what:"on" on_arts in
  Printf.printf "twin11-twin uplc %s: off_len=%d on_len=%d\n%!" label
    (String.length off_arts.Arts.uplc_text)
    (String.length on_arts.Arts.uplc_text);
  let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
  Printf.printf "twin11-twin cost %s accept: off=%s on=%s\n%!" label
    (show off_cost) (show on_cost)

let test_ends_twin _ =
  (* Strict closed upper 5000 (eff 5000): boundary discriminates. *)
  twin11_run_pair ~staged:false ~datum:false ~old_tag:`Reject ~old_ar:`Accept ~label:"before-closed-default" ~opt:None
    ~old_src:(twin11_old_before 5000) ~new_src:(twin11_new_before 5000)
    ~accept_ctx:(ctx_with (Finite (4999, true)))
    ~rows:
      [
        ("eff-below-accept", `Accept, ctx_with (Finite (4999, true)));
        ("eff-at-reject", `Reject, ctx_with (Finite (5000, true)));
        ("eff-above-reject", `Reject, ctx_with (Finite (5001, true)));
      ];
  (* Non-strict closed upper 5000: exact tick accepts. *)
  twin11_run_pair ~staged:false ~datum:false ~old_tag:`Reject ~old_ar:`Accept ~label:"at-or-before-closed-default" ~opt:None
    ~old_src:(twin11_old_at_or_before 5000)
    ~new_src:(twin11_new_at_or_before 5000)
    ~accept_ctx:(ctx_with (Finite (5000, true)))
    ~rows:
      [
        ("eff-below-accept", `Accept, ctx_with (Finite (4999, true)));
        ("eff-at-accept", `Accept, ctx_with (Finite (5000, true)));
        ("eff-above-reject", `Reject, ctx_with (Finite (5001, true)));
        (* Lane 88 r26 (FAM-1 rule 4, restored from the deleted
           infinite-upper cells): infinite uppers fail closed on the
           non-strict leg too — never a finite bound. *)
        ("posinf-reject", `Reject, ctx_with PosInf);
        ("neginf-reject", `Reject, ctx_with NegInf);
      ];
  (* Open upper 5000 (eff 4999): the strict fence shifts down a tick. *)
  twin11_run_pair ~staged:false ~datum:false ~old_tag:`Reject ~old_ar:`Accept ~label:"before-open-default" ~opt:None
    ~old_src:(twin11_old_before 5000) ~new_src:(twin11_new_before 5000)
    ~accept_ctx:(ctx_with (Finite (5000, false)))
    ~rows:
      [
        ("open-eff-below-accept", `Accept, ctx_with (Finite (4999, false)));
        ("open-eff-at-accept", `Accept, ctx_with (Finite (5000, false)));
        ("open-above-reject", `Reject, ctx_with (Finite (5001, false)));
      ];
  (* Infinite upper bounds fail closed on both routes. *)
  twin11_run_pair ~staged:false ~datum:false ~old_tag:`Reject ~old_ar:`Accept ~label:"before-posinf-default" ~opt:None
    ~old_src:(twin11_old_before 5000) ~new_src:(twin11_new_before 5000)
    ~accept_ctx:(ctx_with (Finite (4999, true)))
    ~rows:
      [
        ("posinf-reject", `Reject, ctx_with PosInf);
        ("neginf-reject", `Reject, ctx_with NegInf);
      ];
  (* -O1 verdict agreement + caps on both legs. *)
  twin11_run_pair ~staged:false ~datum:false ~old_tag:`Reject ~old_ar:`Accept ~label:"before-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)
    ~old_src:(twin11_old_before 5000) ~new_src:(twin11_new_before 5000)
    ~accept_ctx:(ctx_with (Finite (4999, true)))
    ~rows:
      [
        ("eff-below-accept", `Accept, ctx_with (Finite (4999, true)));
        ("eff-at-reject", `Reject, ctx_with (Finite (5000, true)));
      ];
  twin11_run_pair ~staged:false ~datum:false ~old_tag:`Reject ~old_ar:`Accept ~label:"at-or-before-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)
    ~old_src:(twin11_old_at_or_before 5000)
    ~new_src:(twin11_new_at_or_before 5000)
    ~accept_ctx:(ctx_with (Finite (5000, true)))
    ~rows:
      [
        ("eff-at-accept", `Accept, ctx_with (Finite (5000, true)));
        ("eff-above-reject", `Reject, ctx_with (Finite (5001, true)));
      ]
(* ------------------------------------------------------------------ *)
(* 11t2. Twin 14 (lane 88 r10): datum-bound fences. The older fence   *)
(* route admits datum bounds (test_datum_bound above); the locked     *)
(* twin mirrors the literal form (twin 11) plus integer datum fields  *)
(* (twin 14): lower-bound legs already admitted them (battery below), *)
(* upper-bound legs learn them through Fence_datum.                   *)
(* ------------------------------------------------------------------ *)

let twin14_new_datum_at_or_before =
  {|program EndsDatumTwinAoB;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  D = record
    beneficiary: PaymentKeyHash;
    expiry: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  Dd: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Dd :=
    Spend.Datum as D;
  require(EndsAtOrBefore(ctx.TxInfo, Dd.expiry));
  accept
end.|}

(* The older lower-bound datum walk keys on a PosixTime-typed field
   (an Integer-typed lower bound has no teaching lowerer, E022); the
   twin reads the same value through VestingDatumV1.deadline (decoded
   exactly like a plain integer, so the verdicts coincide). *)
let twin14_new_datum_lower =
  {|program LowerDatumTwin;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    Spend.Datum as VestingDatumV1.VestingDatum;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  accept
end.|}

let twin14_old_lower_datum =
  {|program OldLowerDatumPosix;
params Context
type D record
  beneficiary: PaymentKeyHash;
  deadline: PosixTime;
end;
begin
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

let twin14_old_before_datum =
  shell1 "  require Context.Validity.EndsBefore(Datum.expiry);\n"

let twin14_old_at_or_before_datum =
  shell1 "  require Context.Validity.EndsAtOrBefore(Datum.expiry);\n"

let run_twin14_upper_datum ~label ~opt =
  (* Non-strict datum bound first: its figures print even if the
     strict -O1 cell below records OPEN. *)
  twin11_run_pair ~staged:false ~datum:true ~old_tag:`Reject ~old_ar:`Accept
    ~label:(label ^ "-non-strict") ~opt
    ~old_src:twin14_old_at_or_before_datum
    ~new_src:twin14_new_datum_at_or_before
    ~accept_ctx:(set_datum_int 5000 (ctx_with (Finite (5000, true))))
    ~rows:
      [
        ( "datum expiry 5000, closed 5000 accepts",
          `Accept,
          set_datum_int 5000 (ctx_with (Finite (5000, true))) );
        ( "datum expiry 4999, closed 5000 rejects",
          `Reject,
          set_datum_int 4999 (ctx_with (Finite (5000, true))) );
        ( "datum expiry 5001, closed 5000 accepts",
          `Accept,
          set_datum_int 5001 (ctx_with (Finite (5000, true))) );
        ( "datum expiry 5000, PosInf upper rejects",
          `Reject,
          set_datum_int 5000 (ctx_with PosInf) );
      ];
  (* Strict datum bound: exact tick rejects, above accepts. *)
  twin11_run_pair ~staged:false ~datum:true ~old_tag:`Reject ~old_ar:`Accept
    ~label:(label ^ "-strict") ~opt
    ~old_src:twin14_old_before_datum ~new_src:twin11_new_datum_before
    ~accept_ctx:(set_datum_int 5001 (ctx_with (Finite (5000, true))))
    ~rows:
      [
        ( "strict datum expiry 5000, closed 5000 rejects",
          `Reject,
          set_datum_int 5000 (ctx_with (Finite (5000, true))) );
        ( "strict datum expiry 5001, closed 5000 accepts",
          `Accept,
          set_datum_int 5001 (ctx_with (Finite (5000, true))) );
        ( "strict datum expiry 5000, PosInf upper rejects",
          `Reject,
          set_datum_int 5000 (ctx_with PosInf) );
      ]

let test_twin14_upper_datum _ =
  run_twin14_upper_datum ~label:"upper-datum-default" ~opt:None

let test_twin14_upper_datum_o1 _ =
  run_twin14_upper_datum ~label:"upper-datum-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)

let run_twin14_lower_datum ~label ~opt =
  (* The fixture lower bound is finite 0 closed: the datum bound holds
     exactly at 0, rejects above. The strict lower-bound datum form is
     covered by construction (same datum-operand path as the
     non-strict leg; strict/non-strict parity is twin-11's). *)
  twin11_run_pair ~staged:true ~datum:true ~old_tag:`Accept
    ~old_ar:`Accept ~label ~opt ~old_src:twin14_old_lower_datum
    ~new_src:twin14_new_datum_lower
    ~accept_ctx:(set_datum_int 0 (ctx_with (Finite (5000, true))))
    ~rows:
      [
        ( "datum expiry 0, lower 0 accepts",
          `Accept,
          set_datum_int 0 (ctx_with (Finite (5000, true))) );
        ( "datum expiry 1, lower 0 rejects",
          `Reject,
          set_datum_int 1 (ctx_with (Finite (5000, true))) );
        ( "datum expiry 0, PosInf upper accepts (lower leg reads lower)",
          `Accept,
          set_datum_int 0 (ctx_with PosInf) );
      ]

let test_twin14_lower_datum _ =
  run_twin14_lower_datum ~label:"lower-datum-default" ~opt:None

let test_twin14_lower_datum_o1 _ =
  run_twin14_lower_datum ~label:"lower-datum-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)

let assert_locked_refuses14 ~msg ~code src =
  let outcome = twin11_compile_new ~opt:None ~ledger:false src in
  assert_bool
    (msg ^ ": locked source must report an error")
    (Diag.has_error outcome.Cabol_backend.Compile.diagnostics);
  assert_bool
    (Printf.sprintf "%s: expected %s in [%s]" msg code
       (String.concat "; "
          (List.map Diag.to_string
             outcome.Cabol_backend.Compile.diagnostics)))
    (List.exists
       (fun (d : Diag.t) -> String.equal d.Diag.code code)
       outcome.Cabol_backend.Compile.diagnostics)

let test_twin14_operand_laws _ =
  (* A key-typed bound refuses (the twin-14 message names both shapes). *)
  assert_locked_refuses14 ~msg:"key-typed bound" ~code:"PASC-EP-E008"
    {|program LawKey14;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  key: PaymentKeyHash = PaymentKeyHash('11111111111111111111111111111111111111111111111111111111');
begin
  require(EndsBefore(ctx.TxInfo, key));
  accept
end.|};
  (* An output-datum tag bound refuses like the older fence route. *)
  assert_locked_refuses14 ~msg:"output-tag bound" ~code:"PASC-EP-E008"
    {|program LawTag14;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  BareDatum = record end;
var
  D: BareDatum;
begin
  D :=
    OutputDatum(ctx.TxInfo, 0) as BareDatum;
  require(EndsBefore(ctx.TxInfo, D.Tag));
  accept
end.|};
  (* A non-TxInfo first operand refuses at the context root. *)
  assert_locked_refuses14 ~msg:"validity root" ~code:"PASC-EP-E008"
    {|program LawRoot14;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(EndsBefore(ctx.TxInfo.Validity, 5000));
  accept
end.|};
  (* Wrong arity refuses at the schema linkage. *)
  assert_locked_refuses14 ~msg:"ends-before arity" ~code:"PASC-EP-E008"
    {|program LawArity14;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(EndsBefore(ctx.TxInfo));
  accept
end.|}

(* ------------------------------------------------------------------ *)
(* 11t3. Twin 15 (lane 88 r10): the redeemer Constr tag as an integer *)
(* operand ([ctx.Redeemer.Tag], mirroring twin-1's output-datum Tag).  *)
(* The older read only lowers under case dispatch (survey row R); a   *)
(* flat older read refuses E022. The battery pairs the older           *)
(* case-program (Mint fixtures) with the flat twin at verdict level.  *)
(* ------------------------------------------------------------------ *)

let twin15_old_tag_case =
  {|program TagGate;
params Context
purpose spending;
type Act = (Seed, Mint);
begin
  case Context.Redeemer of
  Seed: begin
    require Context.Tx.SignedBy(Context.Redeemer.BytesField(0));
    accept
  end;
  Mint: begin
    require Context.Validity.StartsAtOrAfter(Context.Redeemer.Tag);
    accept
  end
  end
end.|}

(* Lane 88 r13 (ADDENDUM 8(1), audit): the lower-bound tag twin
   carries the Spending cast; the no-cast spelling is a located
   refusal. *)
let twin15_new_tag_lower =
  {|program TagTwinLower;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ctx.Redeemer.Tag));
  accept
end.|}

(* The interval with a parameterized lower endpoint (the shared [lower]
   is finite 0 closed; the tag battery needs lowers at and above the
   Mint tag 1). Same encoding as [interval]. *)
let interval_lower lo ~(upper : upper) : U.data =
  let closure c = U.Constr (Z.of_int (if c then 1 else 0), []) in
  let finite_ext t = U.Constr (Z.one, [ U.I (Z.of_int t) ]) in
  let bound ext cl = U.Constr (Z.zero, [ ext; cl ]) in
  let lower = bound (finite_ext lo) (closure true) in
  let upper_data =
    match upper with
    | Finite (t, closed) -> bound (finite_ext t) (closure closed)
    | PosInf -> bound (U.Constr (Z.of_int 2, [])) (closure false)
    | NegInf -> bound (U.Constr (Z.zero, [])) (closure false)
  in
  U.Constr (Z.zero, [ lower; upper_data ])

(* Replace the ScriptContext redeemer (field 1) with [Constr tag []]: a
   Mint redeemer is tag 1, a Seed-shaped redeemer tag 0. *)
let set_redeemer_tag tag ctx =
  match ctx with
  | U.Constr (t, [ txinfo; _; script_info ]) ->
      U.Constr (t, [ txinfo; U.Constr (Z.of_int tag, []); script_info ])
  | _ -> assert_failure "tp15: ScriptContext not Constr"

let ctx_with_lower lo upper =
  set_valid_range (interval_lower lo ~upper) (base_ctx ())

let run_twin15_tag ~label ~opt =
  (* Lane 88 r22 pass-2: the older tag-case source retires at the
     product route; the parity battery below is twin-off/twin-on. *)
  assert_source_retires ~label:("older/tag-" ^ label) twin15_old_tag_case;
  let off_arts =
    twin11_arts ~label:(label ^ "-off") ~opt ~ledger:false
      twin11_compile_new twin15_new_tag_lower
  in
  let on_arts =
    twin11_arts ~label:(label ^ "-on") ~opt ~ledger:true twin11_compile_new
      twin15_new_tag_lower
  in
  let check ~what wants ctx =
    let verdict ev =
      if Eval.is_unit_success ev then `Accept
      else if Eval.is_failure ev then `Reject
      else
        assert_failure
          (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
    in
    let show = function `Accept -> "accept" | `Reject -> "reject" in
    assert_equal ~msg:("twin-off/" ^ what) ~printer:show wants
      (verdict (eval off_arts ctx));
    assert_equal ~msg:("twin-on/" ^ what) ~printer:show wants
      (verdict (eval on_arts ctx))
  in
  let mint lower =
    set_redeemer_tag 1 (ctx_with_lower lower (Finite (5000, true)))
  in
  (* The Mint arm bound is the tag (1): the fixture lower decides. *)
  check ~what:"mint lower 5 accepts" `Accept (mint 5);
  check ~what:"mint lower 1 boundary accepts" `Accept (mint 1);
  check ~what:"mint lower 0 rejects" `Reject (mint 0);
  check ~what:"mint lower 0 posinf rejects" `Reject
    (set_redeemer_tag 1 (ctx_with_lower 0 PosInf));
  (* A non-Constr redeemer faults fail-closed on both routes (the older
     case dispatch cannot match it; the twin unConstrData faults). *)
  check ~what:"non-constr redeemer rejects" `Reject
    (match ctx_with_lower 5 (Finite (5000, true)) with
    | U.Constr (t, [ txinfo; _; script_info ]) ->
        U.Constr (t, [ txinfo; U.I Z.zero; script_info ])
    | _ -> assert_failure "tp15: ScriptContext not Constr");
  (* Tag-0 (Seed-shaped) fixtures have no older counterpart exercising
     the tag read (the older program takes the SignedBy Seed arm —
     redeemer-field key reads are out of BL-1 scope): the twin-only row
     pins the walk total on tag 0 (bound 0 holds against lower 0). *)
  assert_unit ~msg:"twin tag-0 lower 0 accepts"
    (eval off_arts
       (set_redeemer_tag 0 (ctx_with_lower 0 (Finite (5000, true)))));
  (* Cost on the Mint accept fixture. Lane 88 r22: the older route has
     no artifact, so the old-baseline cap is gone with it; both twin
     costs are still measured and printed. *)
  let accept_ctx = mint 5 in
  (* Lane 88 r22: envelope rows on the Mint accept fixture (twin-only;
     the Spending cast gates ScriptInfo exactly like the retired older
     Spending case gate). *)
  List.iter
    (fun (name, _old, off, on, ctx) ->
      tp_check3 ~what:name ~old:_old ~off ~on (off_arts, on_arts) ctx)
    (tp_cast_staged_tag_envelope_rows accept_ctx);
  let cost_of ~which arts =
    match
      Twin11_Env.cost_with_data
        ~data:
          (Printf.sprintf "(con data (%s))"
             (twin11_render_data accept_ctx))
        arts.Arts.uplc_text
    with
    | Twin11_Env.Measured_cost { cpu; memory } -> (cpu, memory)
    | Twin11_Env.Uncosted reason ->
        assert_failure (which ^ ": uncosted: " ^ reason)
  in
  let off_cost = cost_of ~which:"off" off_arts in
  let on_cost = cost_of ~which:"on" on_arts in
  let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
  Printf.printf "twin11-twin uplc tag-%s: off_len=%d on_len=%d\n%!" label
    (String.length off_arts.Arts.uplc_text)
    (String.length on_arts.Arts.uplc_text);
  Printf.printf "twin11-twin cost tag-%s accept: off=%s on=%s\n%!" label
    (show off_cost) (show on_cost)

let test_twin15_tag _ = run_twin15_tag ~label:"tag-default" ~opt:None

let test_twin15_tag_o1 _ =
  run_twin15_tag ~label:"tag-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)

let test_twin15_tag_laws _ =
  (* A tag in a key slot refuses (tags are integers, not keys). *)
  assert_locked_refuses14 ~msg:"tag key" ~code:"PASC-EP-E008"
    {|program TagKey15;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(SignedBy(ctx.TxInfo, ctx.Redeemer.Tag));
  accept
end.|};
  (* A tag in an upper fence bound refuses (upper bounds keep
     literal+datum only, the older law). *)
  assert_locked_refuses14 ~msg:"tag upper bound" ~code:"PASC-EP-E008"
    {|program TagUpper15;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(EndsBefore(ctx.TxInfo, ctx.Redeemer.Tag));
  accept
end.|}

(* ------------------------------------------------------------------ *)
(* Suites                                                              *)
(* ------------------------------------------------------------------ *)

(* ------------------------------------------------------------------ *)
(* 15c. Twin 15 (lane 88 r10 twin, r22 dispatch): narrowing parity   *)
(* (survey row 13). The older menhir `with...as...do` + let-bound     *)
(* predicates + `if not ... then reject` shape has a flattened locked *)
(* twin: spending/datum casts, an inlined `if not ... then reject`,    *)
(* and plain requires (locked `:=` is cast-only, so the let-bound      *)
(* predicate inlines; the dead `unused` let has no twin and no        *)
(* verdict effect). Lane 88 r22: the older shape retires at the       *)
(* product route; the parity battery below is twin-off/twin-on.       *)
(* ------------------------------------------------------------------ *)

let narrow_key = String.make 28 'n'
let narrow_other = String.make 28 'z'

(** Replace TxInfo field 8 (signatories) with [B] keys. *)
let set_signatories keys ctx =
  let sigs =
    U.DataList (List.map (fun k -> U.B (Bytes.of_string k)) keys)
  in
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) ->
          let fields =
            List.mapi (fun i field -> if i = 8 then sigs else field) fields
          in
          U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest)
      | _ -> assert_failure "tp15c: TxInfo not Constr")
  | _ -> assert_failure "tp15c: ScriptContext not Constr"

(** Replace the spending datum's field 0 (beneficiary bytes). *)
let set_datum_beneficiary key ctx =
  let swap_datum (maybe_datum : U.data) : U.data =
    match maybe_datum with
    | U.Constr (just_tag, [ datum ]) -> (
        match datum with
        | U.Constr (d_tag, fields) when List.length fields >= 2 ->
            let fields =
              List.mapi
                (fun i field ->
                  if i = 0 then U.B (Bytes.of_string key) else field)
                fields
            in
            U.Constr (just_tag, [ U.Constr (d_tag, fields) ])
        | _ -> assert_failure "tp15c: datum not Constr with 2+ fields")
    | _ -> assert_failure "tp15c: Maybe datum not Just"
  in
  match ctx with
  | U.Constr (sc_tag, [ txinfo; redeemer; script_info ]) -> (
      match script_info with
      | U.Constr (si_tag, [ ref; maybe_datum ]) ->
          U.Constr
            ( sc_tag,
              [
                txinfo;
                redeemer;
                U.Constr (si_tag, [ ref; swap_datum maybe_datum ]);
              ] )
      | _ -> assert_failure "tp15c: ScriptInfo not Spending")
  | _ -> assert_failure "tp15c: ScriptContext not 3-field Constr"

let twin15_old_narrow =
  {|program NarrowOccurrences;
plutus v3
type VestingDatum record beneficiary:PubKeyHash deadline:Integer
params ctx: ScriptContext
begin
  with ctx.script as Spending do
    with datum as VestingDatum do
    begin
      let unused := ctx.tx.SignedBy(beneficiary);
      let chosen := ctx.tx.SignedBy(beneficiary);
      if not chosen then reject;
      require ctx.tx.Validity.StartsAtOrAfter(deadline);
      accept
    end;
end.|}

let twin15_new_narrow =
  {|program NarrowTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VestingDatum = record
    beneficiary: PaymentKeyHash;
    deadline: PosixTime;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: VestingDatum;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as VestingDatum;
  if not SignedBy(ctx.TxInfo, R.beneficiary) then reject;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, R.deadline));
  accept
end.|}

(** The survey menhir shell (`with...as...do`) is not a canonical-v2
    shell: the older program goes through the singular product route
    (the same entry the CLI binds) — where lane 88 r22 retires it with
    the single located retirement diagnostic and no artifact. *)
let twin15c_compile_old ~opt src =
  match opt with
  | None -> Twin11_Pc.compile_source src
  | Some level ->
      Twin11_Pc.compile_source_with ~requested_optimization:level src

let test_twin15_narrow _ =
  let run_narrow ~label ~opt =
    (* Lane 88 r22: the older narrow program retires at the product
       route — no artifact, exactly the single retirement diagnostic. *)
    let old_outcome = twin15c_compile_old ~opt twin15_old_narrow in
    assert_equal ~msg:"old: no artifacts" None
      old_outcome.Cabol_backend.Compile.artifacts;
    let old_errors =
      List.filter
        (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
        old_outcome.Cabol_backend.Compile.diagnostics
    in
    assert_equal ~msg:"old: exactly one Error" ~printer:string_of_int 1
      (List.length old_errors);
    assert_equal ~msg:"old: the retirement diagnostic"
      ~printer:(fun s -> s) "PASC-SURFACE-RETIRED"
      (List.hd old_errors).Diag.code;
    let off_arts =
      twin11_arts ~label:"off" ~opt ~ledger:false twin11_compile_new
        twin15_new_narrow
    in
    let on_arts =
      twin11_arts ~label:"on" ~opt ~ledger:true twin11_compile_new
        twin15_new_narrow
    in
    let verdict ~what ev =
      if Eval.is_unit_success ev then `Accept
      else if Eval.is_failure ev then `Reject
      else
        assert_failure
          (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
    in
    let show = function `Accept -> "accept" | `Reject -> "reject" in
    let check ~what wants ctx =
      assert_equal ~msg:("twin-off/" ^ what) ~printer:show wants
        (verdict ~what (eval off_arts ctx));
      assert_equal ~msg:("twin-on/" ^ what) ~printer:show wants
        (verdict ~what (eval on_arts ctx))
    in
    (* The c01 datum carries deadline 1000; the accept context sets a
       closed lower of 1000, the beneficiary key, and its signature. *)
    let accept_ctx =
      set_signatories [ narrow_key ]
        (set_datum_beneficiary narrow_key
           (ctx_with_lower 1000 (Finite (5000, true))))
    in
    List.iter
      (fun (name, wants, ctx) -> check ~what:name wants ctx)
      [
        ("narrow-accept", `Accept, accept_ctx);
        ( "unsigned-reject",
          `Reject,
          set_signatories []
            (set_datum_beneficiary narrow_key
               (ctx_with_lower 1000 (Finite (5000, true)))) );
        ( "wrong-signer-reject",
          `Reject,
          set_signatories [ narrow_other ]
            (set_datum_beneficiary narrow_key
               (ctx_with_lower 1000 (Finite (5000, true)))) );
        ( "datum-mismatch-reject",
          `Reject,
          set_signatories [ narrow_key ]
            (set_datum_beneficiary narrow_other
               (ctx_with_lower 1000 (Finite (5000, true)))) );
        ( "early-validity-reject",
          `Reject,
          set_signatories [ narrow_key ]
            (set_datum_beneficiary narrow_key
               (ctx_with_lower 0 (Finite (5000, true)))) );
      ];
    (* Lane 88 r22: envelope rows on the narrow accept context. The
       narrow twin stages the envelope (signer/starts legs); the older
       route has no verdicts (pinned retired above), so only the
       twin-off/twin-on expectations apply — the checked twin stays
       stricter-by-envelope on arity, and the Spending+datum cast gates
       ScriptInfo on every artifact. *)
    List.iter
      (fun (name, _old, off, on, ctx) ->
        assert_equal ~msg:("twin-off/" ^ name) ~printer:show off
          (verdict ~what:("twin-off/" ^ name) (eval off_arts ctx));
        assert_equal ~msg:("twin-on/" ^ name) ~printer:show on
          (verdict ~what:("twin-on/" ^ name) (eval on_arts ctx)))
      (tp_cast_envelope_rows ~staged:true ~datum:true ~old_tag:`Reject
         ~old_ar:`Reject accept_ctx);
    (* Cost on the accept path. Lane 88 r22: the older route has no
       artifact, so the old-baseline cap is gone with it; both twin
       costs are still measured and printed. *)
    let cost_of ~what arts =
      match
        Twin11_Env.cost_with_data
          ~data:
            (Printf.sprintf "(con data (%s))"
               (twin11_render_data accept_ctx))
          arts.Arts.uplc_text
      with
      | Twin11_Env.Measured_cost { cpu; memory } -> (cpu, memory)
      | Twin11_Env.Uncosted reason ->
          assert_failure (what ^ ": uncosted: " ^ reason)
    in
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin15c-narrow %s accept: off=%s on=%s\n%!" label
      (show off_cost) (show on_cost)
  in
  run_narrow ~label:"default" ~opt:None;
  run_narrow ~label:"-O1" ~opt:(Some Cabol_common.Optimization_level.O1)

let suite =
  "TP validity upper fences (r22: locked twins + retirements)"
  >::: [
         "parse positive retires at the product route"
         >:: test_parse_positive_retires;
         "EndsAtOrBefore closed ticks retire (covered by twin 11)"
         >:: test_ends_at_or_before_closed_retires;
         "EndsBefore closed ticks retire (covered by twin 11)"
         >:: test_ends_before_closed_retires;
         "open upper bounds retire (covered by twin 11)"
         >:: test_open_upper_retires;
         "infinite upper bounds retire (covered by twins 11/14)"
         >:: test_infinite_upper_retires;
         "datum-bound fences retire (covered by twin 14)"
         >:: test_datum_bound_retires;
         "twin 11 EndsBefore/EndsAtOrBefore locked twin"
         >:: test_ends_twin;
         "twin 14 datum-bound upper fences locked twin"
         >:: test_twin14_upper_datum;
         "twin 14 datum-bound upper fences locked twin -O1"
         >:: test_twin14_upper_datum_o1;
         "twin 14 datum-bound lower fence locked twin"
         >:: test_twin14_lower_datum;
         "twin 14 datum-bound lower fence locked twin -O1"
         >:: test_twin14_lower_datum_o1;
         "twin 14 fence bound operand laws"
         >:: test_twin14_operand_laws;
         "twin 15 Redeemer.Tag locked twin"
         >:: test_twin15_tag;
         "twin 15 Redeemer.Tag locked twin -O1"
         >:: test_twin15_tag_o1;
         "twin 15 redeemer tag operand laws"
         >:: test_twin15_tag_laws;
         "twin 15 narrowing parity locked twin" >:: test_twin15_narrow;
         "composite fences on the locked spelling"
         >:: test_composite_locked;
         "diagnostics retire at the product route"
         >:: test_diagnostics_retire;
         "purpose sources retire (covered by twin 11)"
         >:: test_purpose_default_retires;
         "additive legs retire at the product route"
         >:: test_additivity_retires;
         "closure tag is a bool on the locked spelling"
         >:: test_closure_tag_is_bool_locked;
         "lower closure tag is a bool on the locked spelling"
         >:: test_canonical_lower_closure_tag_locked;
       ]

let () = run_test_tt_main suite
