(* VP lane (gap-closure 2026-10-03) — value/token predicate tests.

   Lane 88 r22 pass-2: the retired route is gone. What stays: the
   twin-4/twin-12/twin-15b locked batteries (twin-off/twin-on verdicts
   on concrete Plutus V3 ScriptContext fixtures), the locked refusal
   laws, and retirement pins for every retired source in this file.
   Everything else went with the route:
   - parse positivity, residual-structure/source-map pins, diagnostics,
     purpose and additive legs are retired-route shapes;
   - the mint/exact/spend/output/asset-paid verdicts, the duplicate-entry
     rejections, and the negative/existence-bound guards are covered by
     the twin batteries (same accept/reject cells, named per test). *)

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

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

(* Lane 88 r12 (BL-1/B2): envelope mutants shared by the twin
   batteries. TxInfo tag/arity/kind mutants off the battery accept
   context; ScriptInfo purpose/arity/kind mutants off its Spending
   ScriptInfo. *)
let vp_verdict ~what ev =
  if Eval.is_unit_success ev then `Accept
  else if Eval.is_failure ev then `Reject
  else
    assert_failure
      (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)

(* Lane 88 r22 pass-2: the older artifact is gone (its source retires,
   pinned at the twin call site); only the twin-off/twin-on expectations
   apply. The [old] row literal stays as the retired route's documented
   verdict. *)
let vp_check3 ~what ~old:_ ~off ~on (f_arts, n_arts) ctx =
  let show = function `Accept -> "accept" | `Reject -> "reject" in
  assert_equal ~msg:("twin-off/" ^ what) ~printer:show off
    (vp_verdict ~what:("twin-off/" ^ what) (eval f_arts ctx));
  assert_equal ~msg:("twin-on/" ^ what) ~printer:show on
    (vp_verdict ~what:("twin-on/" ^ what) (eval n_arts ctx))

let vp_check2 ~what ~off ~on (f_arts, n_arts) ctx =
  let show = function `Accept -> "accept" | `Reject -> "reject" in
  assert_equal ~msg:("twin-off/" ^ what) ~printer:show off
    (vp_verdict ~what:("twin-off/" ^ what) (eval f_arts ctx));
  assert_equal ~msg:("twin-on/" ^ what) ~printer:show on
    (vp_verdict ~what:("twin-on/" ^ what) (eval n_arts ctx))

let vp_txinfo_fields = function
  | U.Constr (_, U.Constr (_, fields) :: _) -> fields
  | _ -> assert_failure "vp: TxInfo not Constr"

let vp_with_txinfo tx = function
  | U.Constr (sc_tag, _ :: sc_rest) -> U.Constr (sc_tag, tx :: sc_rest)
  | _ -> assert_failure "vp: ScriptContext not Constr"

let vp_si_fields = function
  | U.Constr (_, [ _; _; U.Constr (_, fields) ]) -> fields
  | _ -> assert_failure "vp: ScriptInfo not Constr"

let vp_with_si si = function
  | U.Constr (sc_tag, [ tx; rd; _ ]) -> U.Constr (sc_tag, [ tx; rd; si ])
  | _ -> assert_failure "vp: ScriptContext not Constr"

let vp_drop_last fields =
  match List.rev fields with _ :: rest -> List.rev rest | [] -> []

(* Envelope rows for a Spending-cast value twin (twins 4-8, 12,
   15b): the value walks check the TxInfo tag themselves and accept
   arity variance exactly like the older route (tag mistarget rejects
   on every artifact; arity mutants accept on every artifact; a
   non-Constr TxInfo faults every artifact); wrong-purpose ScriptInfo
   rejects on every artifact (the Spending cast; the tag gate stays
   under ledger-context off); malformed ScriptInfo arity rejects on
   the checked artifacts and accepts ledger-off (arity legs are
   ledger-envelope checks); a non-Constr ScriptInfo faults every
   artifact. Each row: (name, older, twin-off, twin-on, context). *)
(* Envelope rows for the Spending-cast mint tag-leg twin
   (twin15b_new_mint_req, twin-only; r13 ADDENDUM 8(1)): the mint walk
   checks the TxInfo tag itself (mistarget rejects; arity mutants
   accept; a non-Constr TxInfo faults), while the Spending cast
   rejects every non-Spending ScriptInfo (the older Spending-default
   value route agrees; the r12 no-cast R2 rows accepted any purpose
   and are removed). Arity mutants of the Spending ScriptInfo accept
   ledger-off (arity legs are ledger-envelope checks) and reject
   ledger-on; a non-Constr ScriptInfo faults the cast on every
   artifact. Each row: (name, twin-off, twin-on, context). *)
let vp_cast_mint_tag_envelope_rows accept_ctx =
  let tfields = vp_txinfo_fields accept_ctx in
  let tx tag fs =
    vp_with_txinfo (U.Constr (Z.of_int tag, fs)) accept_ctx
  in
  let si tag fs = vp_with_si (U.Constr (Z.of_int tag, fs)) accept_ctx in
  let policy28 = U.B (Bytes.make 28 'p') in
  let cred28 = U.Constr (Z.zero, [ U.B (Bytes.make 28 'q') ]) in
  let sfields = vp_si_fields accept_ctx in
  [
    ("txinfo-tag1", `Reject, `Reject, tx 1 tfields);
    ("txinfo-arity15", `Accept, `Accept, tx 0 (vp_drop_last tfields));
    ("txinfo-arity17", `Accept, `Accept, tx 0 (tfields @ [ U.I Z.zero ]));
    ( "txinfo-int",
      `Reject,
      `Reject,
      vp_with_txinfo (U.I (Z.of_int 7)) accept_ctx );
    ("si-minting", `Reject, `Reject, si 0 [ policy28 ]);
    ("si-rewarding", `Reject, `Reject, si 2 [ cred28 ]);
    ( "si-certifying",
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
      si 4 [ U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]) ] );
    ( "si-proposing",
      `Reject,
      `Reject,
      si 5 [ U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]) ] );
    ("si-spending", `Accept, `Accept, si 1 sfields);
    ("si-arity-plus1", `Accept, `Reject, si 1 (sfields @ [ U.I Z.zero ]));
    ("si-arity-minus1", `Accept, `Reject, si 1 (vp_drop_last sfields));
    ( "si-int",
      `Reject,
      `Reject,
      vp_with_si (U.I (Z.of_int 7)) accept_ctx );
  ]

(* [~datum] marks the datum-bound twins (twin15b_new_datum(_req)):
   their Spending ScriptInfo carries the datum, so dropping a field
   faults the datum walk even ledger-off (reject on every artifact);
   appending a field keeps the datum projection (accept ledger-off). *)
let vp_cast_envelope_rows ?(datum = false) accept_ctx =
  let tfields = vp_txinfo_fields accept_ctx in
  let sfields = vp_si_fields accept_ctx in
  let tx tag fs =
    vp_with_txinfo (U.Constr (Z.of_int tag, fs)) accept_ctx
  in
  let si tag fs = vp_with_si (U.Constr (Z.of_int tag, fs)) accept_ctx in
  let policy28 = U.B (Bytes.make 28 'p') in
  let cred28 = U.Constr (Z.zero, [ U.B (Bytes.make 28 'q') ]) in
  [
    ("txinfo-tag1", `Reject, `Reject, `Reject, tx 1 tfields);
    ( "txinfo-arity15",
      `Accept,
      `Accept,
      `Accept,
      tx 0 (vp_drop_last tfields) );
    ( "txinfo-arity17",
      `Accept,
      `Accept,
      `Accept,
      tx 0 (tfields @ [ U.I Z.zero ]) );
    ("txinfo-int", `Reject, `Reject, `Reject, vp_with_txinfo (U.I (Z.of_int 7)) accept_ctx);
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
      si 1 (vp_drop_last sfields) );
    ( "si-int",
      `Reject,
      `Reject,
      `Reject,
      vp_with_si (U.I (Z.of_int 7)) accept_ctx );
  ]

(** Rebuild SC→TxInfo outputs, replacing each TxOut Value (field 1). *)
let map_output_values (f : unit -> U.data) (ctx : U.data) : U.data =
  let swap_txout (o : U.data) : U.data =
    match o with
    | U.Constr (tag, addr :: _value :: rest) ->
        U.Constr (tag, addr :: f () :: rest)
    | _ -> assert_failure "vp: TxOut not Constr[addr; Value; …]"
  in
  let swap_outputs (field : U.data) : U.data =
    match field with
    | U.DataList outs -> U.DataList (List.map swap_txout outs)
    | _ -> assert_failure "vp: outputs not DataList"
  in
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) ->
          let fields =
            List.mapi
              (fun i field -> if i = 2 then swap_outputs field else field)
              fields
          in
          U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest)
      | _ -> assert_failure "vp: TxInfo not Constr")
  | _ -> assert_failure "vp: ScriptContext not Constr"

(** Set TxInfo field 2 (outputs) wholesale. *)
let set_outputs (outs : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) ->
          let fields =
            List.mapi (fun i field -> if i = 2 then outs else field) fields
          in
          U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest)
      | _ -> assert_failure "vp: TxInfo not Constr")
  | _ -> assert_failure "vp: ScriptContext not Constr"

(** Replace TxInfo field 0 (inputs) wholesale. *)
let set_inputs (ins : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) ->
          let fields =
            List.mapi (fun i field -> if i = 0 then ins else field) fields
          in
          U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest)
      | _ -> assert_failure "vp: TxInfo not Constr")
  | _ -> assert_failure "vp: ScriptContext not Constr"

(** Replace the spending datum's field 1 (the vesting Integer). *)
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
        | _ -> assert_failure "vp: datum not Constr with 2+ fields")
    | _ -> assert_failure "vp: Maybe datum not Just"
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
      | _ -> assert_failure "vp: ScriptInfo not Spending")
  | _ -> assert_failure "vp: ScriptContext not 3-field Constr"

(* FAM-2 (user decision 2026-11-03): the symbol/token/party placeholders
   are declared consts in both shells below, spelling these frozen
   28-byte keys (clearly synthetic, injective across the suite).
   Fixture vectors on an accept path carry the same decoded bytes;
   fixtures on a mismatch path keep distinct literals. *)
let policyA_hex = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
let tokenA_hex = "cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
let out_addr0_hex = "e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0"
let out_addr9_hex = "e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9"

let decode_frozen_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad frozen hex " ^ hex)

(* [policyB]/[tokenB]/"out_addr1" stay literals: they only ever name a
   FOREIGN policy/token/party in fixtures (never a declared const), and
   their UTF-8 bytes already differ from every frozen key above. *)
let policyA = decode_frozen_hex policyA_hex
let tokenA = decode_frozen_hex tokenA_hex
let out_addr0 = decode_frozen_hex out_addr0_hex
(* [out_addr9] needs no decoded binding: it only names a declared const
   in sources (a party no fixture pays to). *)

let mint_value cs tns = Fix.data_mint_value [ (cs, tns) ]

let asset_10 = mint_value policyA [ (tokenA, 10) ]
let asset_3 = mint_value policyA [ (tokenA, 3) ]

(** FAM-2: rewrite every TxOut address in [ctx] to the frozen party key
    (TxInfo.outputs only; values and datum untouched). *)
let with_output_party pkh ctx =
  let swap_txout = function
    | U.Constr (tag, _ :: value :: rest) ->
        U.Constr (tag, Fix.data_ledger_address ~pkh :: value :: rest)
    | _ -> assert_failure "vp: TxOut not Constr[addr; Value; …]"
  in
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) ->
          let fields =
            List.mapi
              (fun i field ->
                if i = 2 then
                  match field with
                  | U.DataList outs -> U.DataList (List.map swap_txout outs)
                  | _ -> assert_failure "vp: outputs not DataList"
                else field)
              fields
          in
          U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest)
      | _ -> assert_failure "vp: TxInfo not Constr")
  | _ -> assert_failure "vp: ScriptContext not Constr"

(** FAM-2: the c01 default output pays the stale UTF-8 placeholder label;
    rewrite it to the frozen party key so output-reading programs match. *)
let base_ctx () =
  with_output_party out_addr0
    (Fix.to_script_context_data (Fix.c01_accept_fixture ()))

(** FAM-2: explicit outputs over the frozen party keys (replaces the
    stale-placeholder default outputs). *)
let keyed_outputs addrs =
  Fix.to_script_context_data ~output_addrs:addrs (Fix.c01_accept_fixture ())

(* ------------------------------------------------------------------ *)
(* Sources (PAS-17 shell 1, clauseless route register)                 *)
(* ------------------------------------------------------------------ *)

let shell_consts =
  Printf.sprintf
    "const policyA: PaymentKeyHash = \"%s\";\nconst tokenA: PaymentKeyHash = \
     \"%s\";\nconst out_addr0: PaymentKeyHash = \"%s\";\nconst out_addr9: \
     PaymentKeyHash = \"%s\";\n"
    policyA_hex tokenA_hex out_addr0_hex out_addr9_hex

let shell1 program_body =
  Printf.sprintf
    "program VpProbe;\nparams Context\ntype D record\n  beneficiary: \
     PaymentKeyHash;\n  minimum: Integer;\nend;\n%sbegin\n%s  accept\nend.\n"
    shell_consts program_body

let shell2 program_body =
  Printf.sprintf
    "program VpProbe;\nparams Context\npurpose spending\ntype D record\n  \
     beneficiary: PaymentKeyHash;\n  minimum: Integer;\nend;\n%sbegin\n%s  \
     accept\nend.\n"
    shell_consts program_body

(* ------------------------------------------------------------------ *)
(* 1. Parse positivity — all five forms, both canonical shells, all    *)
(*    evidenced operand spellings.                                     *)
(* ------------------------------------------------------------------ *)

let test_parse_positive_retires _ =
  (* Lane 88 r22 pass-2: the retired parse-positivity cells retire at the
     product route (the V2.parse shapes went with the route). *)
  let cases =
    [
      ("output-pays-asset",
       shell1
         "  require Context.Tx.OutputPaysAssetAtLeast(out_addr0, policyA, tokenA, 5);\n");
      ("asset-paid-to-at-least",
       shell1
         "  require Context.Tx.AssetPaidToAtLeast(out_addr0, policyA, tokenA, 5);\n");
      ("output-pays-lovelace",
       shell1
         "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 5);\n");
      ("mints-asset", shell1 "  require Context.Tx.MintsAssetAtLeast(policyA, tokenA, 1);\n");
      ("spends-asset", shell1 "  require Context.Tx.SpendsAssetAtLeast(policyA, tokenA, 1);\n");
      ("quoted-hex-operands",
       shell1
         "  require Context.Tx.MintsAssetAtLeast(\"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\", \"cccccccccccccccccccccccccccccccccccccccccccccccccccccccc\", 1);\n");
      ("empty-token-name",
       shell1
         "  require Context.Tx.MintsAssetAtLeast(\"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\", \"\", 1);\n");
      ("datum-operand",
       shell1
         "  require Context.Tx.AssetPaidToAtLeast(Datum.beneficiary, policyA, tokenA, Datum.minimum);\n");
      ("composite-two-legs",
       shell1
         "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 5);\n  require Context.Tx.MintsAssetAtLeast(policyA, tokenA, 1);\n");
      ("shell2-params-purpose",
       shell2
         "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 5);\n");
    ]
  in
  List.iter (fun (name, src) -> assert_source_retires ~label:name src) cases

(* ------------------------------------------------------------------ *)
(* 2. OutputPaysAssetAtLeast — existence semantics on concrete outputs *)
(* ------------------------------------------------------------------ *)

(* test_output_pays_asset — deleted lane 88 r22 pass-2 (category (b)):
   the qty10-accept, qty3-reject, foreign-policy/token-reject and
   party-mismatch-reject verdicts are covered by "test_output_pays_asset_twin"
   (same cells); the script-credential accept keeps as a locked twin-7
   row below; the quoted-hex accept has NO locked twin — locked refuses
   quoted strings in key slots (PASC-P5-E005, pinned by
   "test_twin15b_refusals") — so it goes with the route (GAP candidate:
   quoted policy/token operands). The shared sources retire via the
   parse-positivity battery. *)

(* ------------------------------------------------------------------ *)
(* 3. AssetPaidToAtLeast — every-output sum (lane 97: no dedup)        *)
(* ------------------------------------------------------------------ *)

(* test_asset_paid_to_at_least — deleted lane 88 r22 pass-2
   (category (b)): the sum/no-dedup verdicts are covered by
   "test_asset_paid_to_at_least_twin" (same cells); the bound-6 and
   datum-minimum threshold cells follow the pinned threshold/datum-bound
   laws; the negative-datum guard keeps on the locked spelling
   ("test_negative_datum_guard_locked" below). The shared sources retire
   via the parse-positivity battery. *)

(* ------------------------------------------------------------------ *)
(* 4. OutputPaysLovelaceAtLeast — lovelace-only existence variant      *)
(* ------------------------------------------------------------------ *)

(* test_output_pays_lovelace — deleted lane 88 r22 pass-2 (category
   (b)): covered by "test_output_pays_lovelace_twin" (lovelace-10-accept,
   other-party-reject, empty-reject; the bound-11 cell follows the pinned
   inclusive threshold law). The shared sources retire via the
   parse-positivity battery. *)

(* 5. MintsAssetAtLeast pure battery — deleted lane 88 r22 pass-2
   (category (b)): the bound-4 threshold verdicts are covered by
   "test_mints_asset_twin" (same cells); the bound-0 absent-as-zero accept
   keeps on the locked spelling ("test_zero_bound_trivially_met_locked"
   below); the quoted-hex accept has NO locked twin (locked refuses
   quoted strings in key slots — GAP candidate: quoted policy/token
   operands). The shared sources retire via the parse-positivity
   battery. *)

(* ------------------------------------------------------------------ *)
(* 5t. Twin 4 (lane 88 r10): locked MintsAssetAtLeast forward spelling *)
(* ------------------------------------------------------------------ *)

module Twin4_Pc = Cabol_pascard.Pascard
module Twin4_Env = Cabol_pascard.Flagship_envelope
module Twin4_CPt = Cabol_common.Check_policy

let twin4_old_source bound =
  shell1
    (Printf.sprintf "  require Context.Tx.MintsAssetAtLeast(policyA, tokenA, %d);\n"
       bound)

(* Lane 88 r12 (BL-2): the twin carries the Spending cast the older
   flat value route defaults to; the no-cast R2 spelling accepted
   Minting/Rewarding/governance invocations and malformed ScriptInfo
   the older program rejects. *)
let twin4_new_source bound =
  Printf.sprintf
    {|program MintTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  sym: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(MintsAssetAtLeast(ctx.TxInfo, sym, "%s", %d));
  accept
end.|}
    policyA_hex tokenA_hex bound

(* Lane 88 r22 pass-2: the older twin source is pinned retired at the
   product route (no artifact, exactly the single retirement
   diagnostic) — the retired [twin4_compile_old] entry is gone. *)
let twin4_off_policy () =
  match Twin4_CPt.add_unchecked Twin4_CPt.empty_cli "ledger-context" with
  | Error message -> assert_failure message
  | Ok cli -> Twin4_CPt.merge ~cli ~source:[]

let twin4_compile_new ~opt ~ledger src =
  let check_policy = if ledger then Twin4_CPt.all_on else twin4_off_policy () in
  match opt with
  | None -> Twin4_Pc.compile_source ~check_policy src
  | Some level ->
      Twin4_Pc.compile_source_with ~requested_optimization:level ~check_policy
        src

let twin4_arts ~label ~opt ~ledger compile src =
  let outcome = compile ~opt ~ledger src in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts
    when not
           (Diag.has_error outcome.Cabol_backend.Compile.diagnostics) ->
      arts
  | _ ->
      let diags =
        String.concat "; "
          (List.map Diag.to_string
             outcome.Cabol_backend.Compile.diagnostics)
      in
      assert_failure (Printf.sprintf "%s: compile failed: [%s]" label diags)

let rec twin4_render_data = function
  | U.Constr (tag, fields) ->
      Printf.sprintf "Constr %s [%s]" (Z.to_string tag)
        (String.concat ", " (List.map twin4_render_data fields))
  | U.I n -> Printf.sprintf "I %s" (Z.to_string n)
  | U.B bytes ->
      let buf = Buffer.create 8 in
      Bytes.iter
        (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
        bytes;
      "B #" ^ Buffer.contents buf
  | U.DataList ds ->
      Printf.sprintf "List [%s]" (String.concat ", " (List.map twin4_render_data ds))
  | U.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat ", "
           (List.map
              (fun (k, v) ->
                Printf.sprintf "(%s, %s)" (twin4_render_data k)
                  (twin4_render_data v))
              pairs))

let test_mints_asset_twin _ =
  let run_twin ~label ~opt =
    (* Lane 88 r22 pass-2: the older source retires at the product
       route; the parity battery below is twin-off/twin-on. *)
    assert_source_retires ~label:("older/" ^ label) (twin4_old_source 4);
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin4_new_source 4)
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin4_new_source 4)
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
    let ctx_with_mint mint =
      Fix.to_script_context_data ~mint (Fix.c01_accept_fixture ())
    in
    (* Verdict rows: the walk is shared with the older route, so every
       row agrees by construction; rejection kind is check on both
       sides (every walk reject is an error term). *)
    List.iter
      (fun (name, wants, ctx) -> check ~what:name wants ctx)
      [
        ("mint4-accept", `Accept, ctx_with_mint (mint_value policyA [ (tokenA, 4) ]));
        ("mint5-accept", `Accept, ctx_with_mint (mint_value policyA [ (tokenA, 5) ]));
        ("mint3-reject", `Reject, ctx_with_mint (mint_value policyA [ (tokenA, 3) ]));
        ( "empty-reject",
          `Reject,
          Fix.to_script_context_data (Fix.c01_accept_fixture ()) );
        ( "wrong-policy-reject",
          `Reject,
          ctx_with_mint (mint_value "policyB" [ (tokenA, 9) ]) );
        ( "wrong-token-reject",
          `Reject,
          ctx_with_mint (mint_value policyA [ ("tokenB", 9) ]) );
        ( "dup-entry-reject",
          `Reject,
          ctx_with_mint
            (Fix.data_mint_value
               [ (policyA, [ (tokenA, 5) ]); (policyA, [ (tokenA, 7) ]) ]) );
        (* Lane 88 r22 pass-2: the retired duplicate-battery cells keep on
           the locked twin — duplicate token names within ONE token map
           reject, and an unrelated second policy is skipped (own-policy
           quantity still decides). *)
        ( "dup-token-in-one-map-reject",
          `Reject,
          ctx_with_mint
            (Fix.data_mint_value
               [ (policyA, [ (tokenA, 5); (tokenA, 7) ]) ]) );
        ( "unrelated-second-policy-skipped",
          `Accept,
          ctx_with_mint
            (Fix.data_mint_value
               [ (policyA, [ (tokenA, 5) ]); ("policyB", [ (tokenA, 9) ]) ]) );
      ];
    (* Lane 88 r22: envelope rows on the accept context (twin-only;
       the older verdicts are pinned retired above). *)
    let accept_ctx = ctx_with_mint (mint_value policyA [ (tokenA, 4) ]) in
    List.iter
      (fun (name, _old, off, on, ctx) ->
        vp_check3 ~what:name ~old:_old ~off ~on (off_arts, on_arts) ctx)
      (vp_cast_envelope_rows accept_ctx);
    (* Lane 88 r22: the older route has no artifact, so the old-baseline
       cap is gone with it; both twin costs are still measured and
       printed. *)
    let cost_of ~what arts =
      match
        Twin4_Env.cost_with_data
          ~data:(Printf.sprintf "(con data (%s))" (twin4_render_data accept_ctx))
          arts.Arts.uplc_text
      with
      | Twin4_Env.Measured_cost { cpu; memory } -> (cpu, memory)
      | Twin4_Env.Uncosted reason ->
          assert_failure (what ^ ": uncosted: " ^ reason)
    in
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin4-twin cost %s accept: off=%s on=%s\n%!" label
      (show off_cost) (show on_cost)
  in
  run_twin ~label:"default" ~opt:None;
  run_twin ~label:"-O1" ~opt:(Some Cabol_common.Optimization_level.O1)

(* ------------------------------------------------------------------ *)
(* 5t. Twin 5 (lane 88 r10): locked MintsAssetExactly forward spelling *)
(* ------------------------------------------------------------------ *)

let twin5_old_source qty =
  shell1
    (Printf.sprintf "  require Context.Tx.MintsAssetExactly(policyA, tokenA, %d);\n"
       qty)

(* Lane 88 r12 (BL-2): Spending cast, as twin4. *)
let twin5_new_source qty =
  Printf.sprintf
    {|program MintExactTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  sym: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(MintsAssetExactly(ctx.TxInfo, sym, "%s", %d));
  accept
end.|}
    policyA_hex tokenA_hex qty

let test_mints_exact_twin _ =
  let run_twin ~label ~opt ~qty =
    (* Lane 88 r22 pass-2: the older source retires at the product
       route; the parity battery below is twin-off/twin-on. *)
    assert_source_retires ~label:("older/" ^ label) (twin5_old_source qty);
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin5_new_source qty)
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin5_new_source qty)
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
    let ctx_with_mint mint =
      Fix.to_script_context_data ~mint (Fix.c01_accept_fixture ())
    in
    (* Verdict rows: the walk is shared with the older route; a burn
       (-1) is a legitimate negative quantity. *)
    List.iter
      (fun (name, wants, ctx) -> check ~what:name wants ctx)
      (let m q = ctx_with_mint (mint_value policyA [ (tokenA, q) ]) in
       [
         ("exact-accept", `Accept, m qty);
         ("off-by-one-reject", `Reject, m (qty + 1));
         ( "empty-reject",
           `Reject,
           Fix.to_script_context_data (Fix.c01_accept_fixture ()) );
         ( "wrong-policy-reject",
           `Reject,
           ctx_with_mint (mint_value "policyB" [ (tokenA, qty) ]) );
         (* Lane 88 r22 pass-2: the retired exact-battery foreign-token
            cell keeps on the locked twin. *)
         ( "wrong-token-reject",
           `Reject,
           ctx_with_mint (mint_value policyA [ ("tokenB", qty) ]) );
       ]);
    (* Lane 88 r22: envelope rows on the accept context (twin-only;
       the older verdicts are pinned retired above). *)
    let accept_ctx = ctx_with_mint (mint_value policyA [ (tokenA, qty) ]) in
    List.iter
      (fun (name, _old, off, on, ctx) ->
        vp_check3 ~what:name ~old:_old ~off ~on (off_arts, on_arts) ctx)
      (vp_cast_envelope_rows accept_ctx);
    (* Lane 88 r22: the older route has no artifact, so the old-baseline
       cap is gone with it; both twin costs are still measured and
       printed. *)
    let cost_of ~what arts =
      match
        Twin4_Env.cost_with_data
          ~data:(Printf.sprintf "(con data (%s))" (twin4_render_data accept_ctx))
          arts.Arts.uplc_text
      with
      | Twin4_Env.Measured_cost { cpu; memory } -> (cpu, memory)
      | Twin4_Env.Uncosted reason ->
          assert_failure (what ^ ": uncosted: " ^ reason)
    in
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin5-twin cost %s accept: off=%s on=%s\n%!" label
      (show off_cost) (show on_cost)
  in
  run_twin ~label:"default" ~opt:None ~qty:4;
  run_twin ~label:"-O1" ~opt:(Some Cabol_common.Optimization_level.O1) ~qty:4

(** Lane 88 r26 (FAM-1 rule 4, restored from deleted
    test_r4mv_mints_asset_exactly_burn): the -1 burn quantity IS
    spellable on the locked surface — through a [PosixTime] const (the
    locked integer-const spelling; const values admit unary minus while
    inline arithmetic is refused). The value flows to Quantity_lit(-1),
    the same lowering the deleted literal cell pinned. Burn census:
    burn -1 = -1 accepts, mint +1 and the empty mint reject. *)
let twin5_burn_source =
  Printf.sprintf
    {|program MintExactBurn;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  sym: PaymentKeyHash = PaymentKeyHash('%s');
  burn: PosixTime = -1;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(MintsAssetExactly(ctx.TxInfo, sym, "%s", burn));
  accept
end.|}
    policyA_hex tokenA_hex

let test_mints_exact_burn_twin _ =
  let run_burn ~label ~opt =
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        twin5_burn_source
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        twin5_burn_source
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
      assert_equal ~msg:(label ^ "/burn-twin-off/" ^ what) ~printer:show wants
        (verdict (eval off_arts ctx));
      assert_equal ~msg:(label ^ "/burn-twin-on/" ^ what) ~printer:show wants
        (verdict (eval on_arts ctx))
    in
    let ctx_with_mint mint =
      Fix.to_script_context_data ~mint (Fix.c01_accept_fixture ())
    in
    List.iter
      (fun (name, wants, ctx) -> check ~what:name wants ctx)
      [
        ( "burn-minus1-accept",
          `Accept,
          ctx_with_mint (mint_value policyA [ (tokenA, -1) ]) );
        ( "mint-plus1-reject",
          `Reject,
          ctx_with_mint (mint_value policyA [ (tokenA, 1) ]) );
        ( "empty-reject",
          `Reject,
          Fix.to_script_context_data (Fix.c01_accept_fixture ()) );
      ]
  in
  run_burn ~label:"default" ~opt:None;
  run_burn ~label:"-O1" ~opt:(Some Cabol_common.Optimization_level.O1)

(* ------------------------------------------------------------------ *)
(* 6t. Twin 6 (lane 88 r10): locked SpendsAssetAtLeast forward spelling *)
(* ------------------------------------------------------------------ *)

let twin6_old_source bound =
  shell1
    (Printf.sprintf "  require Context.Tx.SpendsAssetAtLeast(policyA, tokenA, %d);\n"
       bound)

(* Lane 88 r12 (BL-2): Spending cast, as twin4. *)
let twin6_new_source bound =
  Printf.sprintf
    {|program SpendsTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  sym: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SpendsAssetAtLeast(ctx.TxInfo, sym, "%s", %d));
  accept
end.|}
    policyA_hex tokenA_hex bound

let twin6_txin qty index =
  U.Constr
    ( Z.of_int 0,
      [
        U.Constr (Z.of_int 0, [ U.B (Bytes.of_string "c01tx"); U.I (Z.of_int index) ]);
        U.Constr
          ( Z.of_int 0,
            [
              Fix.data_ledger_address ~pkh:(Printf.sprintf "in_addr%d" index);
              mint_value policyA [ (tokenA, qty) ];
              U.Constr (Z.of_int 0, []);
              U.Constr (Z.of_int 1, []);
            ] );
      ] )

let test_spends_asset_twin _ =
  let run_twin ~label ~opt ~bound =
    (* Lane 88 r22 pass-2: the older source retires at the
       product route (no artifact, exactly the single
       retirement diagnostic). *)
    assert_source_retires ~label:"older" (twin6_old_source bound);
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin6_new_source bound)
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin6_new_source bound)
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
      assert_equal ~msg:("twin-off/" ^ what) wants (verdict off_ev);
      assert_equal ~msg:("twin-on/" ^ what) wants (verdict on_ev)
    in
    let ctx_inputs a b =
      set_inputs (U.DataList [ twin6_txin a 0; twin6_txin b 1 ]) (base_ctx ())
    in
    (* Verdict rows: the input-side walk is shared with the older route,
       so every row agrees by construction. *)
    List.iter
      (fun (name, wants, ctx) -> check ~what:name wants ctx)
      [
        ("inputs-6+6-accept", `Accept, ctx_inputs 6 6);
        ("inputs-10+0-accept", `Accept, ctx_inputs 10 0);
        ("inputs-3+3-reject", `Reject, ctx_inputs 3 3);
        ("empty-reject", `Reject, base_ctx ());
        ( "wrong-policy-reject",
          `Reject,
          set_inputs
            (U.DataList
               [
                 U.Constr
                   ( Z.of_int 0,
                     [
                       U.Constr
                         (Z.of_int 0,
                          [ U.B (Bytes.of_string "c01tx"); U.I (Z.of_int 0) ]);
                       U.Constr
                         ( Z.of_int 0,
                           [
                             Fix.data_ledger_address ~pkh:"in_addr0";
                             mint_value "policyB" [ (tokenA, 9) ];
                             U.Constr (Z.of_int 0, []);
                             U.Constr (Z.of_int 1, []);
                           ] );
                     ] );
               ])
            (base_ctx ()) );
        ( "wrong-token-reject",
          `Reject,
          set_inputs
            (U.DataList
               [
                 U.Constr
                   ( Z.of_int 0,
                     [
                       U.Constr
                         (Z.of_int 0,
                          [ U.B (Bytes.of_string "c01tx"); U.I (Z.of_int 0) ]);
                       U.Constr
                         ( Z.of_int 0,
                           [
                             Fix.data_ledger_address ~pkh:"in_addr0";
                             mint_value policyA [ ("tokenB", 9) ];
                             U.Constr (Z.of_int 0, []);
                             U.Constr (Z.of_int 1, []);
                           ] );
                     ] );
               ])
            (base_ctx ()) );
      ];
    (* Cost cap on the accept path. *)
    let accept_ctx = ctx_inputs 6 6 in
    List.iter
      (fun (name, _old, off, on, ctx) ->
        vp_check3 ~what:name ~old:_old ~off ~on (off_arts, on_arts) ctx)
      (vp_cast_envelope_rows accept_ctx);
    let cost_of ~what arts =
      match
        Twin4_Env.cost_with_data
          ~data:(Printf.sprintf "(con data (%s))" (twin4_render_data accept_ctx))
          arts.Arts.uplc_text
      with
      | Twin4_Env.Measured_cost { cpu; memory } -> (cpu, memory)
      | Twin4_Env.Uncosted reason ->
          assert_failure (what ^ ": uncosted: " ^ reason)
    in
    (* Lane 88 r22: the older route has no artifact, so the old-baseline
       cap is gone with it; both twin costs are still measured and
       printed. *)
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin6-twin cost %s accept: off=%s on=%s\n%!" label
      (show off_cost) (show on_cost)
  in
  run_twin ~label:"default" ~opt:None ~bound:10;
  run_twin ~label:"-O1" ~opt:(Some Cabol_common.Optimization_level.O1) ~bound:10

(* ------------------------------------------------------------------ *)
(* 7t. Twin 7 (lane 88 r10): locked OutputPaysAssetAtLeast forward     *)
(*     spelling (per-output existence over the outputs list)           *)
(* ------------------------------------------------------------------ *)

let twin7_old_source party bound =
  shell1
    (Printf.sprintf "  require Context.Tx.OutputPaysAssetAtLeast(%s, policyA, tokenA, %d);\n"
       party bound)

let twin7_new_source party_hex bound =
  Printf.sprintf
    {|program PaysTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  sym: PaymentKeyHash = PaymentKeyHash('%s');
  party: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(OutputPaysAssetAtLeast(ctx.TxInfo, party, sym, "%s", %d));
  accept
end.|}
    policyA_hex party_hex tokenA_hex bound

let test_output_pays_asset_twin _ =
  let run_twin ~label ~opt ~bound =
    (* Lane 88 r22 pass-2: the older source retires at the
       product route (no artifact, exactly the single
       retirement diagnostic). *)
    assert_source_retires ~label:"older" (twin7_old_source "out_addr0" bound);
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin7_new_source out_addr0_hex bound)
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin7_new_source out_addr0_hex bound)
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
      assert_equal ~msg:("twin-off/" ^ what) wants (verdict off_ev);
      assert_equal ~msg:("twin-on/" ^ what) wants (verdict on_ev)
    in
    (* Verdict rows: the per-output existence walk is shared with the
       older route, so every row agrees by construction. *)
    (* Lane 88 r22 pass-2: the retired script-credential accept keeps on
       the locked twin — a tag-1 (script) credential carrying the party
       hash matches by raw bytes, exactly like the retired route. *)
    let script_addr_ctx =
      let swap_addr (o : U.data) : U.data =
        match o with
        | U.Constr (tag, _ :: value :: rest) ->
            U.Constr
              ( tag,
                Fix.data_ledger_script_address ~script_hash:out_addr0
                  :: value :: rest )
        | _ -> assert_failure "vp: TxOut not Constr"
      in
      match map_output_values (fun _ -> asset_10) (base_ctx ()) with
      | U.Constr (sc_tag, txinfo :: sc_rest) -> (
          match txinfo with
          | U.Constr (ti_tag, fields) ->
              let fields =
                List.mapi
                  (fun i field ->
                    if i = 2 then
                      match field with
                      | U.DataList outs -> U.DataList (List.map swap_addr outs)
                      | _ -> assert_failure "vp: outputs not DataList"
                    else field)
                  fields
              in
              U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest)
          | _ -> assert_failure "vp: TxInfo not Constr")
      | _ -> assert_failure "vp: ScriptContext not Constr"
    in
    List.iter
      (fun (name, wants, ctx) -> check ~what:name wants ctx)
      [
        ("qty10-accept", `Accept, map_output_values (fun _ -> asset_10) (base_ctx ()));
        ("qty3-reject", `Reject, map_output_values (fun _ -> asset_3) (base_ctx ()));
        ( "foreign-policy-reject",
          `Reject,
          map_output_values
            (fun _ -> mint_value "policyB" [ (tokenA, 10) ])
            (base_ctx ()) );
        ( "foreign-token-reject",
          `Reject,
          map_output_values
            (fun _ -> mint_value policyA [ ("tokenB", 10) ])
            (base_ctx ()) );
        ("script-credential-accept", `Accept, script_addr_ctx);
        (* Lane 88 r26 (FAM-1 rule 4, restored from the deleted
           duplicate-battery output cell): a duplicate cs-identical
           entry in an output Value rejects — never merged. *)
        ( "dup-cs-in-output-reject",
          `Reject,
          map_output_values
            (fun _ ->
              Fix.data_mint_value
                [ (policyA, [ (tokenA, 10) ]); (policyA, [ (tokenA, 7) ]) ])
            (base_ctx ()) );
      ];
    (* Party mismatch: a program paying out_addr9 rejects on out_addr0
       outputs, on both routes. *)
    (* Lane 88 r22 pass-2: the older source retires at the
       product route (no artifact, exactly the single
       retirement diagnostic). *)
    assert_source_retires ~label:"older" (twin7_old_source "out_addr9" bound);
    let off_other =
      twin4_arts ~label:"off-other" ~opt ~ledger:false twin4_compile_new
        (twin7_new_source out_addr9_hex bound)
    in
    let on_other =
      twin4_arts ~label:"on-other" ~opt ~ledger:true twin4_compile_new
        (twin7_new_source out_addr9_hex bound)
    in
    let check_other ~what wants ctx =
      let off_ev = eval off_other ctx in
      let on_ev = eval on_other ctx in
      let verdict ev =
        if Eval.is_unit_success ev then `Accept
        else if Eval.is_failure ev then `Reject
        else
          assert_failure
            (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
      in
      assert_equal ~msg:("twin-off/" ^ what) wants (verdict off_ev);
      assert_equal ~msg:("twin-on/" ^ what) wants (verdict on_ev)
    in
    check_other ~what:"party-mismatch-reject" `Reject
      (map_output_values (fun _ -> asset_10) (base_ctx ()));
    (* Cost cap on the accept path. *)
    (* Lane 88 r12 (BL-1/B2): envelope rows on the main pair; the
       out_addr9 pair shares the walks and the Spending gate, so its
       envelope verdicts agree by construction. *)
    let accept_ctx = map_output_values (fun _ -> asset_10) (base_ctx ()) in
    List.iter
      (fun (name, _old, off, on, ctx) ->
        vp_check3 ~what:name ~old:_old ~off ~on (off_arts, on_arts) ctx)
      (vp_cast_envelope_rows accept_ctx);
    let cost_of ~what arts =
      match
        Twin4_Env.cost_with_data
          ~data:(Printf.sprintf "(con data (%s))" (twin4_render_data accept_ctx))
          arts.Arts.uplc_text
      with
      | Twin4_Env.Measured_cost { cpu; memory } -> (cpu, memory)
      | Twin4_Env.Uncosted reason ->
          assert_failure (what ^ ": uncosted: " ^ reason)
    in
    (* Lane 88 r22: the older route has no artifact, so the old-baseline
       cap is gone with it; both twin costs are still measured and
       printed. *)
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin7-twin cost %s accept: off=%s on=%s\n%!" label
      (show off_cost) (show on_cost)
  in
  run_twin ~label:"default" ~opt:None ~bound:5;
  run_twin ~label:"-O1" ~opt:(Some Cabol_common.Optimization_level.O1) ~bound:5

(* ------------------------------------------------------------------ *)
(* 8t. Twin 8 (lane 88 r10): locked AssetPaidToAtLeast forward         *)
(*     spelling (every-output sum over the outputs list)               *)
(* ------------------------------------------------------------------ *)

let twin8_old_source party bound =
  shell1
    (Printf.sprintf "  require Context.Tx.AssetPaidToAtLeast(%s, policyA, tokenA, %d);\n"
       party bound)

(* Lane 88 r12 (BL-2): Spending cast, as twin4. *)
let twin8_new_source party_hex bound =
  Printf.sprintf
    {|program SumTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  sym: PaymentKeyHash = PaymentKeyHash('%s');
  party: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(AssetPaidToAtLeast(ctx.TxInfo, party, sym, "%s", %d));
  accept
end.|}
    policyA_hex party_hex tokenA_hex bound

let twin8_txout pkh qty =
  U.Constr
    ( Z.of_int 0,
      [
        Fix.data_ledger_address ~pkh;
        mint_value policyA [ (tokenA, qty) ];
        U.Constr (Z.of_int 0, []);
        U.Constr (Z.of_int 1, []);
      ] )

let test_asset_paid_to_at_least_twin _ =
  let run_twin ~label ~opt ~bound =
    (* Lane 88 r22 pass-2: the older source retires at the
       product route (no artifact, exactly the single
       retirement diagnostic). *)
    assert_source_retires ~label:"older" (twin8_old_source "out_addr0" bound);
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin8_new_source out_addr0_hex bound)
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin8_new_source out_addr0_hex bound)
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
      assert_equal ~msg:("twin-off/" ^ what) wants (verdict off_ev);
      assert_equal ~msg:("twin-on/" ^ what) wants (verdict on_ev)
    in
    (* Verdict rows: the every-output sum walk is shared with the older
       route, so every row agrees by construction — including the
       lane-97 no-dedup row (two byte-identical outputs both count). *)
    List.iter
      (fun (name, wants, ctx) -> check ~what:name wants ctx)
      [
        ( "sum-6+7-accept",
          `Accept,
          set_outputs
            (U.DataList [ twin8_txout out_addr0 6; twin8_txout out_addr0 7 ])
            (base_ctx ()) );
        ( "sum-3+4-reject",
          `Reject,
          set_outputs
            (U.DataList [ twin8_txout out_addr0 3; twin8_txout out_addr0 4 ])
            (base_ctx ()) );
        ( "other-party-reject",
          `Reject,
          set_outputs
            (U.DataList [ twin8_txout out_addr0 6; twin8_txout "out_addr1" 6 ])
            (base_ctx ()) );
        ( "identical-sum-accept",
          `Accept,
          set_outputs
            (let o = twin8_txout out_addr0 6 in
             U.DataList [ o; o ])
            (base_ctx ()) );
        ( "foreign-policy-reject",
          `Reject,
          set_outputs
            (U.DataList
               [
                 U.Constr
                   ( Z.of_int 0,
                     [
                       Fix.data_ledger_address ~pkh:out_addr0;
                       mint_value "policyB" [ (tokenA, 10) ];
                       U.Constr (Z.of_int 0, []);
                       U.Constr (Z.of_int 1, []);
                     ] );
               ])
            (base_ctx ()) );
      ];
    (* Cost cap on the accept path. *)
    let accept_ctx =
      set_outputs
        (U.DataList [ twin8_txout out_addr0 6; twin8_txout out_addr0 7 ])
        (base_ctx ())
    in
    List.iter
      (fun (name, _old, off, on, ctx) ->
        vp_check3 ~what:name ~old:_old ~off ~on (off_arts, on_arts) ctx)
      (vp_cast_envelope_rows accept_ctx);
    let cost_of ~what arts =
      match
        Twin4_Env.cost_with_data
          ~data:(Printf.sprintf "(con data (%s))" (twin4_render_data accept_ctx))
          arts.Arts.uplc_text
      with
      | Twin4_Env.Measured_cost { cpu; memory } -> (cpu, memory)
      | Twin4_Env.Uncosted reason ->
          assert_failure (what ^ ": uncosted: " ^ reason)
    in
    (* Lane 88 r22: the older route has no artifact, so the old-baseline
       cap is gone with it; both twin costs are still measured and
       printed. *)
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin8-twin cost %s accept: off=%s on=%s\n%!" label
      (show off_cost) (show on_cost)
  in
  run_twin ~label:"default" ~opt:None ~bound:10;
  run_twin ~label:"-O1" ~opt:(Some Cabol_common.Optimization_level.O1) ~bound:10

(* ------------------------------------------------------------------ *)
(* 5b. Round-2 review F-2: duplicate Value entries reject at BOTH map  *)
(*     levels (the backend mint-walk law), on both routes that share   *)
(*     the walk.                                                       *)
(* ------------------------------------------------------------------ *)

(* test_duplicate_entries — deleted lane 88 r22 pass-2 (category (b)):
   the mint duplicate-entry rejections are covered by
   "test_mints_asset_twin" (dup-entry-reject plus the single-entry
   controls); the unrelated-policy skip follows the pinned walk; the
   output-route duplicate rejection is restored on the locked twin
   ("dup-cs-in-output-reject" in "test_output_pays_asset_twin",
   lane 88 r26). The shared sources retire via the
   parse-positivity battery. *)

(* ------------------------------------------------------------------ *)
(* 5c. Round-2 review F-3: the existence legs carry the negative-bound *)
(*     guard too (a negative live minimum rejects).                    *)
(* ------------------------------------------------------------------ *)

(* test_existence_negative_datum_bound — deleted lane 88 r22 pass-2:
   the positive datum-minimum cells follow the pinned threshold and
   datum-bound laws (twin-8/twin-12 batteries + "test_twin15b_other_legs"
   datum legs); the negative-live-minimum guard keeps on the locked
   spelling ("test_negative_datum_guard_locked" below). The shared
   sources retire via the parse-positivity battery. *)

(* ------------------------------------------------------------------ *)
(* 6. SpendsAssetAtLeast — asset quantity across TxInfo inputs         *)
(* ------------------------------------------------------------------ *)

(* test_spends_asset — deleted lane 88 r22 pass-2 (category (b)):
   covered by "test_spends_asset_twin" (same input-sum cells; the
   bound-0 absent-as-zero cell keeps on the locked spelling in
   "test_zero_bound_trivially_met_locked"). The shared sources retire
   via the parse-positivity battery. *)
(* (The input-shaping helpers went with the battery; the twin-6
   runner below carries its own.) *)

(* ------------------------------------------------------------------ *)
(* 7. Residual structure + source map presence                         *)
(* ------------------------------------------------------------------ *)

(* test_residual_structure — deleted with the route (category (a)):
   V2 residual internals (needle strings, residual-mode/source-map pins).
   The shared source retires via the parse-positivity battery. *)

(* ------------------------------------------------------------------ *)
(* 8. Located diagnostics                                              *)
(* ------------------------------------------------------------------ *)

(* The retired diagnostic sources retire (was precise E010/E005/E009 /
   E025 pins). *)
let arity_src =
  shell1 "  require Context.Tx.AssetPaidToAtLeast(out_addr0, policyA, 5);\n"

let bad_hex_src =
  shell1 "  require Context.Tx.MintsAssetAtLeast(\"xyz\", tokenA, 1);\n"

let odd_hex_src =
  shell1 "  require Context.Tx.MintsAssetAtLeast(\"abc\", tokenA, 1);\n"

let hex_shaped_ident_src =
  shell1 "  require Context.Tx.MintsAssetAtLeast(aabbccdd, tokenA, 1);\n"

let negative_bound_src =
  shell1 "  require Context.Tx.AssetPaidToAtLeast(out_addr0, policyA, tokenA, -5);\n"

(* FAM-2: the placeholders are declared consts; the require moves to
   line 13 (two const lines after the action type). *)
let case_placement_src =
  "program VpProbe;\nparams Context\ntype D record\n  beneficiary: PaymentKeyHash;\n  minimum: Integer;\nend;\ntype A = (Go, Stop);\nconst policyA: PaymentKeyHash = \"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\";\nconst tokenA: PaymentKeyHash = \"cccccccccccccccccccccccccccccccccccccccccccccccccccccccc\";\nbegin\n  case Context.Redeemer of\n  Go: begin\n    require Context.Tx.MintsAssetAtLeast(policyA, tokenA, 1);\n    accept\n  end;\n  Stop: begin\n    accept\n  end\n  end\nend.\n"

let mixed_src =
  shell1
    "  require Context.Tx.SignedBy(out_addr0);\n  require Context.Tx.MintsAssetAtLeast(policyA, tokenA, 1);\n"

let test_diagnostics_retire _ =
  (* Wrong arity (was E010 at the missing-comma position). *)
  assert_source_retires ~label:"3-arg AssetPaidToAtLeast" arity_src;
  (* Bad hex operand (was E005). *)
  assert_source_retires ~label:"non-hex symbol" bad_hex_src;
  assert_source_retires ~label:"odd-length hex" odd_hex_src;
  (* Hex-shaped bare identifier (was E005 — no teaching-atom fallback). *)
  assert_source_retires ~label:"hex-shaped ident" hex_shaped_ident_src;
  (* Negative literal bound (was E009). *)
  assert_source_retires ~label:"negative literal bound" negative_bound_src;
  (* Case placement (was fail-closed E025). *)
  assert_source_retires ~label:"value predicate under case" case_placement_src;
  (* Mixed legacy + value legs (was the lane's E025 placement code). *)
  assert_source_retires ~label:"mixed SignedBy + value predicate" mixed_src

(* ------------------------------------------------------------------ *)
(* 8b. Round-2 review F-1: the DECLARED purpose rides the value route  *)
(*     under the source-wins convention — a non-Spending declaration   *)
(*     refuses located (PASC-P5-E013) instead of silently compiling a  *)
(*     Spending-gated residual.                                        *)
(* ------------------------------------------------------------------ *)

let test_purpose_declaration_retire _ =
  (* Lane 88 r22 pass-2: the declared-minting-purpose source retires (was
     located E013 at the line-1 program span); the declared-Spending
     control evaluates on every twin battery's Spending accept context. *)
  let minting_src =
    Printf.sprintf
      "program VpProbe;\nparams Context\npurpose minting\ntype D record\n  \
       beneficiary: PaymentKeyHash;\n  minimum: Integer;\nend;\nconst policyA: \
       PaymentKeyHash = \
       \"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\";\nconst \
       tokenA: PaymentKeyHash = \
       \"cccccccccccccccccccccccccccccccccccccccccccccccccccccccc\";\nbegin\n  \
       require Context.Tx.MintsAssetAtLeast(policyA, tokenA, 1);\n  \
       accept\nend.\n"
  in
  assert_source_retires ~label:"declared minting purpose" minting_src

(* ------------------------------------------------------------------ *)
(* 9. Additivity: the existing route-register surface is unchanged     *)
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

let test_additive_fc05_retires _ =
  (* Lane 88 r22 pass-2: the FC05 vault source retires at the product
     route (family behavior is covered on the locked surface). *)
  assert_source_retires ~label:"FC05 vault" fc05_vault_source

(* ------------------------------------------------------------------ *)
(* R4MV: MintsAssetExactly — the exact-quantity equality twin of        *)
(* MintsAssetAtLeast on the spending surface.  A negative quantity is   *)
(* a burn; the absent asset reads 0 (so EXACTLY 0 is the no-mint leg).  *)

(* test_r4mv_mints_asset_exactly — deleted lane 88 r22 pass-2
   (category (b)): the bound-4 equality verdicts are covered by
   "test_mints_exact_twin" (exact-accept, off-by-one-reject,
   empty-reject, wrong-policy-reject, plus the wrong-token row added
   below); the bound-0 absent-as-zero accept keeps on the locked
   spelling ("test_zero_bound_trivially_met_locked" below). The shared
   sources retire via the parse-positivity battery. *)

(* test_r4mv_mints_asset_exactly_burn — deleted lane 88 r22 pass-2;
   restored lane 88 r26 on the locked surface ("test_mints_exact_burn_twin"
   above): the -1 burn quantity IS spellable through a [PosixTime] const
   (the locked integer-const spelling; only inline arithmetic is refused
   with PASC-EP-E008). The retired inline-literal source retires via the
   parse-positivity battery. *)

let test_r4mv_mints_asset_exactly_diagnostics_retire _ =
  (* Lane 88 r22 pass-2: the exact-arity/bad-literal sources retire (was
     the family's expected-<token> refusal shapes). *)
  let src_bad =
    shell1 "  require Context.Tx.MintsAssetExactly(policyA, tokenA);\n"
  in
  assert_source_retires ~label:"mints-exactly arity" src_bad;
  let src_lit =
    shell1 "  require Context.Tx.MintsAssetExactly(\"xyz\", tokenA, 1);\n"
  in
  assert_source_retires ~label:"mints-exactly bad literal" src_lit

(* ------------------------------------------------------------------ *)
(* 12t. Twin 12 (lane 88 r10): locked OutputPaysLovelaceAtLeast       *)
(* forward spelling (lovelace existence over the outputs list)         *)
(* ------------------------------------------------------------------ *)

let twin12_old_source party bound =
  shell1
    (Printf.sprintf "  require Context.Tx.OutputPaysLovelaceAtLeast(%s, %d);\n"
       party bound)

let twin12_new_source party_hex bound =
  Printf.sprintf
    {|program LovelaceTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  party: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(OutputPaysLovelaceAtLeast(ctx.TxInfo, party, %d));
  accept
end.|}
    party_hex bound

let test_output_pays_lovelace_twin _ =
  let run_twin ~label ~opt ~bound =
    (* Lane 88 r22 pass-2: the older source retires at the
       product route (no artifact, exactly the single
       retirement diagnostic). *)
    assert_source_retires ~label:"older" (twin12_old_source "out_addr0" bound);
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin12_new_source out_addr0_hex bound)
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin12_new_source out_addr0_hex bound)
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
      assert_equal ~msg:("twin-off/" ^ what) wants (verdict off_ev);
      assert_equal ~msg:("twin-on/" ^ what) wants (verdict on_ev)
    in
    (* Verdict rows: the lovelace existence walk is shared with the
       older route, so every row agrees by construction. *)
    let keyed10 = keyed_outputs [ (out_addr0, 10) ] in
    List.iter
      (fun (name, wants, ctx) -> check ~what:name wants ctx)
      [
        ("lovelace-10-accept", `Accept, keyed10);
        ("other-party-reject", `Reject, keyed_outputs [ ("out_addr1", 10) ]);
        ("empty-reject", `Reject, keyed_outputs []);
      ];
    (* Bound discrimination on a second pinned pair (bound 11 over
       the same 10-lovelace outputs rejects on both routes). *)
    (* Lane 88 r22 pass-2: the older source retires at the
       product route (no artifact, exactly the single
       retirement diagnostic). *)
    assert_source_retires ~label:"older" (twin12_old_source "out_addr0" 11);
    let off_arts11 =
      twin4_arts ~label:"off-11" ~opt ~ledger:false twin4_compile_new
        (twin12_new_source out_addr0_hex 11)
    in
    let on_arts11 =
      twin4_arts ~label:"on-11" ~opt ~ledger:true twin4_compile_new
        (twin12_new_source out_addr0_hex 11)
    in
    let check11 ~what wants ctx =
      let off_ev = eval off_arts11 ctx in
      let on_ev = eval on_arts11 ctx in
      let verdict ev =
        if Eval.is_unit_success ev then `Accept
        else if Eval.is_failure ev then `Reject
        else
          assert_failure
            (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
      in
      assert_equal ~msg:("twin-off/" ^ what) wants (verdict off_ev);
      assert_equal ~msg:("twin-on/" ^ what) wants (verdict on_ev)
    in
    check11 ~what:"lovelace-10-below-11" `Reject keyed10;
    (* Lane 88 r12 (BL-1/B2): envelope rows on the bound-10 pair. *)
    List.iter
      (fun (name, _old, off, on, ctx) ->
        vp_check3 ~what:name ~old:_old ~off ~on (off_arts, on_arts) ctx)
      (vp_cast_envelope_rows keyed10);
    (* Cost cap on the accept path. *)
    let cost_of ~what arts =
      match
        Twin4_Env.cost_with_data
          ~data:(Printf.sprintf "(con data (%s))" (twin4_render_data keyed10))
          arts.Arts.uplc_text
      with
      | Twin4_Env.Measured_cost { cpu; memory } -> (cpu, memory)
      | Twin4_Env.Uncosted reason ->
          assert_failure (what ^ ": uncosted: " ^ reason)
    in
    (* Lane 88 r22: the older route has no artifact, so the old-baseline
       cap is gone with it; both twin costs are still measured and
       printed. *)
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    Printf.printf "twin12-twin uplc %s: off_len=%d on_len=%d\n%!" label
      (String.length off_arts.Arts.uplc_text)
      (String.length on_arts.Arts.uplc_text);
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin12-twin cost %s accept: off=%s on=%s\n%!" label
      (show off_cost) (show on_cost)
  in
  run_twin ~label:"default" ~opt:None ~bound:10;
  run_twin ~label:"-O1" ~opt:(Some Cabol_common.Optimization_level.O1) ~bound:10

(* ------------------------------------------------------------------ *)
(* 15b. Twin 15b (lane 88 r10): call-form integer arithmetic in value *)
(* legs (Mul/Div/Mod — the locked idiom for the older route's infix   *)
(* operators; the twin spelling decision is recorded in the r10       *)
(* report). Only the value-builder legs admit arithmetic bounds       *)
(* (mirroring the older admission set, which refuses arithmetic on    *)
(* every other leg); fences keep literal-or-datum bounds (E008).      *)
(* Literal-only trees fold at check time with exact Z arithmetic      *)
(* (the older static-fold law); a literal zero divisor refuses at     *)
(* check time (E008, the older E026 law); dynamic Div/Mod guard a     *)
(* computed zero at run time with a located reject (the older         *)
(* runtime div-by-zero law). A negative live bound rejects            *)
(* fail-closed on both routes (the shared guard_non_negative walk,    *)
(* pinned by the run_neg rows below and "test_negative_datum_guard_locked"). *)
(* ------------------------------------------------------------------ *)

(** Replace the ScriptContext redeemer (field 1) with [Constr tag []]: *)
let twin15b_set_redeemer_tag tag ctx =
  match ctx with
  | U.Constr (t, [ txinfo; _; script_info ]) ->
      U.Constr (t, [ txinfo; U.Constr (Z.of_int tag, []); script_info ])
  | _ -> assert_failure "vp15b: ScriptContext not Constr"

(** Locked compile must fail with [code] located at [line]. *)
let assert_locked_refuses15b ~msg ~code ~line src =
  let outcome = twin4_compile_new ~opt:None ~ledger:false src in
  assert_bool
    (msg ^ ": locked source must report an error")
    (Diag.has_error outcome.Cabol_backend.Compile.diagnostics);
  (match
     List.find_opt
       (fun (d : Diag.t) -> String.equal d.Diag.code code)
       outcome.Cabol_backend.Compile.diagnostics
   with
  | None ->
      assert_failure
        (Printf.sprintf "%s: expected %s in [%s]" msg code
           (String.concat "; "
              (List.map Diag.to_string
                 outcome.Cabol_backend.Compile.diagnostics)))
  | Some d -> (
      match d.Diag.primary with
      | Some primary ->
          assert_bool
            (Printf.sprintf "%s: expected primary at line %d; got %s:%d (%s)"
               msg line primary.Diag.filename primary.Diag.line_start
               d.Diag.message)
            (primary.Diag.line_start = line)
      | None ->
          assert_failure
            (Printf.sprintf "%s: diagnostic has no primary" msg)))

(** Locked lovelace program with a flat (datum-free) bound. *)
(* Lane 88 r12 (BL-2): Spending cast, as twin4. *)
let twin15b_new_flat bound_text =
  Printf.sprintf
    {|program ArithTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  party: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(OutputPaysLovelaceAtLeast(ctx.TxInfo, party, %s));
  accept
end.|}
    out_addr0_hex bound_text

(** Locked lovelace program with a datum-bound ([Dd.x]) bound. *)
let twin15b_new_datum bound_text =
  Printf.sprintf
    {|program ArithTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  D = record
    beneficiary: PaymentKeyHash;
    x: Integer;
  end;
const
  party: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
  Dd: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Dd :=
    Spend.Datum as D;
  require(OutputPaysLovelaceAtLeast(ctx.TxInfo, party, %s));
  accept
end.|}
    out_addr0_hex bound_text

(** Locked datum-bound program with an arbitrary require line. *)
let twin15b_new_datum_req req_text =
  Printf.sprintf
    {|program ArithTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  D = record
    beneficiary: PaymentKeyHash;
    x: Integer;
  end;
const
  party: PaymentKeyHash = PaymentKeyHash('%s');
  sym: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
  Dd: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Dd :=
    Spend.Datum as D;
  require(%s);
  accept
end.|}
    out_addr0_hex policyA_hex req_text

let twin15b_old_lovelace bound_text =
  shell1
    (Printf.sprintf
       "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, %s);\n"
       bound_text)

let test_twin15b_fold _ =
  let run_fold ~label ~opt ~old_expr ~new_expr ~value =
    (* Lane 88 r22 pass-2: the older source retires at the
       product route (no artifact, exactly the single
       retirement diagnostic). *)
    assert_source_retires ~label:"older" (twin15b_old_lovelace old_expr);
    let off_fold =
      twin4_arts ~label:"off-fold" ~opt ~ledger:false twin4_compile_new
        (twin15b_new_flat new_expr)
    in
    let on_fold =
      twin4_arts ~label:"on-fold" ~opt ~ledger:true twin4_compile_new
        (twin15b_new_flat new_expr)
    in
    let off_lit =
      twin4_arts ~label:"off-lit" ~opt ~ledger:false twin4_compile_new
        (twin15b_new_flat (string_of_int value))
    in
    let on_lit =
      twin4_arts ~label:"on-lit" ~opt ~ledger:true twin4_compile_new
        (twin15b_new_flat (string_of_int value))
    in
    let uplc_size s = Printf.sprintf "<uplc %d bytes>" (String.length s) in
    (* The check-time fold: a literal-only tree compiles byte-identical
       to the folded literal, off and on. *)
    assert_equal
      ~msg:(label ^ ": off fold is byte-identical to the literal bound")
      ~printer:uplc_size off_lit.Arts.uplc_text off_fold.Arts.uplc_text;
    assert_equal
      ~msg:(label ^ ": on fold is byte-identical to the literal bound")
      ~printer:uplc_size on_lit.Arts.uplc_text on_fold.Arts.uplc_text;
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
        (verdict (eval off_fold ctx));
      assert_equal ~msg:("twin-on/" ^ what) ~printer:show wants
        (verdict (eval on_fold ctx))
    in
    List.iter
      (fun (name, wants, ctx) -> check ~what:name wants ctx)
      [
        ( "fold-accept",
          `Accept,
          keyed_outputs [ (out_addr0, value) ] );
        ( "fold-reject",
          `Reject,
          keyed_outputs [ (out_addr0, value - 1) ] );
      ];
    (* Cost cap on the accept path. *)
    (* Lane 88 r12 (BL-1/B2): envelope rows on the fold pair. *)
    let accept_ctx = keyed_outputs [ (out_addr0, value) ] in
    List.iter
      (fun (name, _old, off, on, ctx) ->
        vp_check3 ~what:name ~old:_old ~off ~on (off_fold, on_fold) ctx)
      (vp_cast_envelope_rows accept_ctx);
    let cost_of ~what arts =
      match
        Twin4_Env.cost_with_data
          ~data:(Printf.sprintf "(con data (%s))" (twin4_render_data accept_ctx))
          arts.Arts.uplc_text
      with
      | Twin4_Env.Measured_cost { cpu; memory } -> (cpu, memory)
      | Twin4_Env.Uncosted reason ->
          assert_failure (what ^ ": uncosted: " ^ reason)
    in
    (* Lane 88 r22: the older route has no artifact, so the old-baseline
       cap is gone with it; the fold cost is still measured and
       printed. *)
    let off_cost = cost_of ~what:"off" off_fold in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin15b-fold %s accept: off=%s\n%!" label
      (show off_cost)
  in
  run_fold ~label:"mul-default" ~opt:None ~old_expr:"6 * 7" ~new_expr:"Mul(6, 7)"
    ~value:42;
  run_fold ~label:"mul-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)
    ~old_expr:"6 * 7" ~new_expr:"Mul(6, 7)" ~value:42;
  run_fold ~label:"div-default" ~opt:None ~old_expr:"41 div 5"
    ~new_expr:"Div(41, 5)" ~value:8;
  run_fold ~label:"div-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)
    ~old_expr:"41 div 5" ~new_expr:"Div(41, 5)" ~value:8;
  run_fold ~label:"mod-default" ~opt:None ~old_expr:"43 mod 5"
    ~new_expr:"Mod(43, 5)" ~value:3;
  run_fold ~label:"mod-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)
    ~old_expr:"43 mod 5" ~new_expr:"Mod(43, 5)" ~value:3

let test_twin15b_dynamic_datum _ =
  let run_dyn ~label ~opt ~old_op ~new_op ~x ~bound =
    (* Lane 88 r22 pass-2: the older source retires at the
       product route (no artifact, exactly the single
       retirement diagnostic). *)
    assert_source_retires ~label:"older" (twin15b_old_lovelace (Printf.sprintf "Datum.minimum %s 2" old_op));
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin15b_new_datum (Printf.sprintf "%s(Dd.x, 2)" new_op))
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin15b_new_datum (Printf.sprintf "%s(Dd.x, 2)" new_op))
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
    let ctx_at n = set_datum_int x (keyed_outputs [ (out_addr0, n) ]) in
    List.iter
      (fun (name, wants, n) -> check ~what:name wants (ctx_at n))
      [
        ("dyn-accept", `Accept, bound);
        ("dyn-reject", `Reject, bound - 1);
      ];
    let accept_ctx = ctx_at bound in
    (* Lane 88 r12 (BL-1/B2): envelope rows on the dynamic pair. *)
    List.iter
      (fun (name, _old, off, on, ctx) ->
        vp_check3 ~what:name ~old:_old ~off ~on (off_arts, on_arts) ctx)
      (vp_cast_envelope_rows ~datum:true accept_ctx);
    let cost_of ~what arts =
      match
        Twin4_Env.cost_with_data
          ~data:(Printf.sprintf "(con data (%s))" (twin4_render_data accept_ctx))
          arts.Arts.uplc_text
      with
      | Twin4_Env.Measured_cost { cpu; memory } -> (cpu, memory)
      | Twin4_Env.Uncosted reason ->
          assert_failure (what ^ ": uncosted: " ^ reason)
    in
    (* Lane 88 r22: the older route has no artifact, so the old-baseline
       cap is gone with it; the dynamic cost is still measured and
       printed (-O1 costs remain figures pending ADDENDUM 6(2)). *)
    let off_cost = cost_of ~what:"off" off_arts in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin15b-dyn %s accept: off=%s\n%!" label
      (show off_cost)
  in
  run_dyn ~label:"mul-default" ~opt:None ~old_op:"*" ~new_op:"Mul" ~x:7
    ~bound:14;
  run_dyn ~label:"mul-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)
    ~old_op:"*" ~new_op:"Mul" ~x:7 ~bound:14;
  run_dyn ~label:"div-default" ~opt:None ~old_op:"div" ~new_op:"Div" ~x:7
    ~bound:3;
  run_dyn ~label:"div-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)
    ~old_op:"div" ~new_op:"Div" ~x:7 ~bound:3;
  run_dyn ~label:"mod-default" ~opt:None ~old_op:"mod" ~new_op:"Mod" ~x:7
    ~bound:1;
  run_dyn ~label:"mod-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)
    ~old_op:"mod" ~new_op:"Mod" ~x:7 ~bound:1;
  (* Truncation toward zero and the sign-of-dividend remainder, dynamic:
     7 div 2 = 3 and 7 mod 2 = 1 are covered above; the negative rows
     below pin the guard: a negative live bound rejects fail-closed on
     both routes (the shared guard_non_negative walk). *)
  let run_neg ~label ~opt ~old_op ~new_op =
    (* Lane 88 r22 pass-2: the older source retires at the
       product route (no artifact, exactly the single
       retirement diagnostic). *)
    assert_source_retires ~label:"older" (twin15b_old_lovelace (Printf.sprintf "Datum.minimum %s 2" old_op));
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin15b_new_datum (Printf.sprintf "%s(Dd.x, 2)" new_op))
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin15b_new_datum (Printf.sprintf "%s(Dd.x, 2)" new_op))
    in
    let ctx = set_datum_int (-7) (keyed_outputs [ (out_addr0, 10) ]) in
    let verdict ev =
      if Eval.is_unit_success ev then `Accept
      else if Eval.is_failure ev then `Reject
      else assert_failure (label ^ ": unsupported outcome")
    in
    let show = function `Accept -> "accept" | `Reject -> "reject" in
    assert_equal ~msg:("twin-off/" ^ label) ~printer:show `Reject
      (verdict (eval off_arts ctx));
    assert_equal ~msg:("twin-on/" ^ label) ~printer:show `Reject
      (verdict (eval on_arts ctx))
  in
  run_neg ~label:"div-neg-guard" ~opt:None ~old_op:"div" ~new_op:"Div";
  run_neg ~label:"mod-neg-guard" ~opt:None ~old_op:"mod" ~new_op:"Mod"

let test_twin15b_tag _ =
  (* Twin-only rows: no older program expresses a tag-indexed value
     bound — value legs refuse under case (PASC-P5-E025) and the flat
     older tag read refuses (E022, survey row R). The rows pin the
     walk totals per tag, including the computed-zero guard at tag 0. *)
  let run_tag ~label ~opt ~new_expr rows =
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin15b_new_flat new_expr)
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin15b_new_flat new_expr)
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
    List.iter
      (fun (name, wants, tag, n) ->
        check ~what:name wants
          (twin15b_set_redeemer_tag tag (keyed_outputs [ (out_addr0, n) ])))
      rows;
    (* No older artifact exists to cap against; record the accept cost
       as a figure for the report. *)
    let _, tag0, n0 =
      match rows with
      | (_, `Accept, tag, n) :: _ -> ((), tag, n)
      | _ -> assert_failure (label ^ ": no accept row for the cost figure")
    in
    let accept_ctx =
      twin15b_set_redeemer_tag tag0 (keyed_outputs [ (out_addr0, n0) ])
    in
    (* Lane 88 r12 (BL-1/B2): envelope rows, twin-only (no older
       mirror exists for tag-indexed bounds); the cast twin agrees
       with its fold pair by construction. *)
    List.iter
      (fun (name, _old, off, on, ctx) ->
        vp_check2 ~what:name ~off ~on (off_arts, on_arts) ctx)
      (vp_cast_envelope_rows accept_ctx);
    (match
       Twin4_Env.cost_with_data
         ~data:
           (Printf.sprintf "(con data (%s))" (twin4_render_data accept_ctx))
         off_arts.Arts.uplc_text
     with
    | Twin4_Env.Measured_cost { cpu; memory } ->
        Printf.printf "twin15b-tag %s accept figure: %d/%d\n%!" label cpu
          memory
    | Twin4_Env.Uncosted reason ->
        assert_failure (label ^ ": uncosted: " ^ reason))
  in
  run_tag ~label:"mul-default" ~opt:None ~new_expr:"Mul(ctx.Redeemer.Tag, 10)"
    [
      ("tag0-bound0-accept", `Accept, 0, 10);
      ("tag1-bound10-accept", `Accept, 1, 10);
      ("tag1-bound10-reject", `Reject, 1, 9);
      ("tag2-bound20-accept", `Accept, 2, 20);
      ("tag2-bound20-reject", `Reject, 2, 19);
    ];
  run_tag ~label:"mul-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)
    ~new_expr:"Mul(ctx.Redeemer.Tag, 10)"
    [
      ("tag0-bound0-accept", `Accept, 0, 10);
      ("tag1-bound10-accept", `Accept, 1, 10);
      ("tag1-bound10-reject", `Reject, 1, 9);
      ("tag2-bound20-accept", `Accept, 2, 20);
      ("tag2-bound20-reject", `Reject, 2, 19);
    ];
  run_tag ~label:"div-default" ~opt:None ~new_expr:"Div(20, ctx.Redeemer.Tag)"
    [
      ("tag1-20-accept", `Accept, 1, 20);
      ("tag1-20-reject", `Reject, 1, 19);
      ("tag2-10-accept", `Accept, 2, 10);
      ("tag0-zero-reject", `Reject, 0, 100);
    ];
  run_tag ~label:"div-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)
    ~new_expr:"Div(20, ctx.Redeemer.Tag)"
    [
      ("tag1-20-accept", `Accept, 1, 20);
      ("tag1-20-reject", `Reject, 1, 19);
      ("tag2-10-accept", `Accept, 2, 10);
      ("tag0-zero-reject", `Reject, 0, 100);
    ]

let test_twin15b_zero _ =
  (* Literal zero divisors refuse at check time (the older E026 law;
     the locked code is E008), located at the divisor. *)
  assert_locked_refuses15b ~msg:"literal zero divisor refuses"
    ~code:"PASC-EP-E008" ~line:12
    (twin15b_new_flat "Div(7, 0)");
  assert_locked_refuses15b ~msg:"literal zero modulus refuses"
    ~code:"PASC-EP-E008" ~line:12
    (twin15b_new_flat "Mod(7, 0)");
  assert_locked_refuses15b ~msg:"dynamic dividend, literal zero divisor refuses"
    ~code:"PASC-EP-E008" ~line:20
    (twin15b_new_datum "Div(Dd.x, 0)");
  assert_locked_refuses15b ~msg:"dynamic dividend, literal zero modulus refuses"
    ~code:"PASC-EP-E008" ~line:20
    (twin15b_new_datum "Mod(Dd.x, 0)");
  (* The older literal-zero source retires (was the PASC-P5-E026 law at
     the divisor; the locked code is E008, pinned above). *)
  assert_source_retires ~label:"older literal zero divisor"
    (twin15b_old_lovelace "Datum.minimum div 0");
  (* A computed zero divisor rejects at run time, fail-closed, on both
     routes (the older runtime div-by-zero law). *)
  let run_zero ~opt ~new_expr ~old_expr ~x rows =
    (* Lane 88 r22 pass-2: the older source retires at the
       product route (no artifact, exactly the single
       retirement diagnostic). *)
    assert_source_retires ~label:"older" (twin15b_old_lovelace old_expr);
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin15b_new_datum new_expr)
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin15b_new_datum new_expr)
    in
    let check ~what wants n =
      let ctx = set_datum_int x (keyed_outputs [ (out_addr0, n) ]) in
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
    List.iter (fun (name, wants, n) -> check ~what:name wants n) rows;
    (* Lane 88 r12 (BL-1/B2): envelope rows on the first accept row, if
       any (the zero-reject calls have no accepting base). *)
    (match
       List.find_opt (fun (_, wants, _) -> wants = `Accept) rows
     with
    | None -> ()
    | Some (_, _, n) ->
        let base = set_datum_int x (keyed_outputs [ (out_addr0, n) ]) in
        List.iter
          (fun (name, _old, off, on, ctx) ->
            vp_check3 ~what:name ~old:_old ~off ~on (off_arts, on_arts)
              ctx)
          (vp_cast_envelope_rows ~datum:true base))
  in
  run_zero ~opt:None ~new_expr:"Div(42, Dd.x)"
    ~old_expr:"42 div Datum.minimum" ~x:0 [ ("zero-reject", `Reject, 100) ];
  run_zero ~opt:None ~new_expr:"Mod(42, Dd.x)"
    ~old_expr:"42 mod Datum.minimum" ~x:0 [ ("zero-reject", `Reject, 100) ];
  run_zero ~opt:(Some Cabol_common.Optimization_level.O1)
    ~new_expr:"Div(42, Dd.x)" ~old_expr:"42 div Datum.minimum" ~x:0
    [ ("zero-reject", `Reject, 100) ];
  run_zero ~opt:(Some Cabol_common.Optimization_level.O1)
    ~new_expr:"Mod(42, Dd.x)" ~old_expr:"42 mod Datum.minimum" ~x:0
    [ ("zero-reject", `Reject, 100) ];
  (* Controls: a non-zero datum divisor divides (42 div 2 = 21). *)
  run_zero ~opt:None ~new_expr:"Div(42, Dd.x)"
    ~old_expr:"42 div Datum.minimum" ~x:2
    [ ("div-accept", `Accept, 21); ("div-reject", `Reject, 20) ];
  run_zero ~opt:None ~new_expr:"Mod(42, Dd.x)"
    ~old_expr:"42 mod Datum.minimum" ~x:5
    [ ("mod-accept", `Accept, 2); ("mod-reject", `Reject, 1) ]

let test_twin15b_refusals _ =
  (* Fences keep literal-or-datum bounds: call-form arithmetic in a
     fence bound refuses (the upper-bound law). *)
  assert_locked_refuses15b ~msg:"fence arithmetic bound refuses"
    ~code:"PASC-EP-E008" ~line:6
    {|program FenceArith;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(EndsBefore(ctx.TxInfo, Mul(6, 7)));
  accept
end.|};
  (* A byte-string literal is not an integer bound (the operand law). *)
  assert_locked_refuses15b ~msg:"bytes bound refuses" ~code:"PASC-EP-E008"
    ~line:12
    (twin15b_new_flat "\"abc\"");
  (* The locked surface has no infix operators (E002 at [*]). *)
  assert_locked_refuses15b ~msg:"infix star refuses" ~code:"PASC-EP-E002"
    ~line:12
    (twin15b_new_flat "2 * 3");
  (* Unary minus is not a locked integer literal. *)
  assert_locked_refuses15b ~msg:"negative literal refuses" ~code:"PASC-EP-E008"
    ~line:12
    (twin15b_new_flat "-5");
  (* Lane 88 r13 (ADDENDUM 8(2)): the policy-id slot is a key slot —
     a quoted string refuses PASC-P5-E005 at the leg (default level;
     the scratch cells pin -O1 too). The Spending cast is present so
     the slot rule is what fires. *)
  let key_slot_src sym =
    Printf.sprintf
      {|program KeySlot;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  tok: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(MintsAssetAtLeast(ctx.TxInfo, %s, tok, 4));
  accept
end.|}
      tokenA_hex sym
  in
  assert_locked_refuses15b ~msg:"quoted 56-hex symbol refuses"
    ~code:"PASC-P5-E005" ~line:12
    (key_slot_src
       (Printf.sprintf "\"%s\""
          "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"));
  assert_locked_refuses15b ~msg:"quoted short symbol refuses"
    ~code:"PASC-P5-E005" ~line:12
    (key_slot_src "\"6e6674\"");
  assert_locked_refuses15b ~msg:"quoted 64-hex symbol refuses"
    ~code:"PASC-P5-E005" ~line:12
    (key_slot_src
       (Printf.sprintf "\"%s\""
          "cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"))

let test_twin15b_other_legs _ =
  (* One dynamic bound per remaining value leg: the quantity_bound path
     is shared, so a single Mul row each (plus caps) covers the legs;
     Div/Mod/zero-guard per-op semantics live in the shared
     with_int_operand walk pinned by the lovelace battery above. *)
  let run_leg ~label ~opt ~old_req ~new_req ~accept_ctx rows =
    (* Lane 88 r22 pass-2: the older source retires at the
       product route (no artifact, exactly the single
       retirement diagnostic). *)
    assert_source_retires ~label:"older" (shell1 old_req);
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin15b_new_datum_req new_req)
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin15b_new_datum_req new_req)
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
    List.iter (fun (name, wants, ctx) -> check ~what:name wants ctx) rows;
    (* Lane 88 r12 (BL-1/B2): envelope rows on the leg accept context
       (datum-bound cast twins agree with the flat pair above). *)
    List.iter
      (fun (name, _old, off, on, ctx) ->
        vp_check3 ~what:name ~old:_old ~off ~on (off_arts, on_arts) ctx)
      (vp_cast_envelope_rows ~datum:true accept_ctx);
    let cost_of ~what arts =
      match
        Twin4_Env.cost_with_data
          ~data:
            (Printf.sprintf "(con data (%s))" (twin4_render_data accept_ctx))
          arts.Arts.uplc_text
      with
      | Twin4_Env.Measured_cost { cpu; memory } -> (cpu, memory)
      | Twin4_Env.Uncosted reason ->
          assert_failure (what ^ ": uncosted: " ^ reason)
    in
    (* Lane 88 r22: the older route has no artifact, so the old-baseline
       cap is gone with it; the leg cost is still measured and
       printed (-O1 costs remain figures pending ADDENDUM 6(2)). *)
    let off_cost = cost_of ~what:"off" off_arts in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin15b-leg %s accept: off=%s\n%!" label
      (show off_cost)
  in
  let mints_new op =
    Printf.sprintf "MintsAssetAtLeast(ctx.TxInfo, sym, \"%s\", %s)" tokenA_hex op
  in
  let exact_new op =
    Printf.sprintf "MintsAssetExactly(ctx.TxInfo, sym, \"%s\", %s)" tokenA_hex op
  in
  let spends_old op =
    Printf.sprintf "  require Context.Tx.SpendsAssetAtLeast(policyA, tokenA, %s);\n" op
  in
  let spends_new op =
    Printf.sprintf "SpendsAssetAtLeast(ctx.TxInfo, sym, \"%s\", %s)" tokenA_hex op
  in
  let pays_old op =
    Printf.sprintf
      "  require Context.Tx.OutputPaysAssetAtLeast(out_addr0, policyA, tokenA, %s);\n"
      op
  in
  let pays_new op =
    Printf.sprintf
      "OutputPaysAssetAtLeast(ctx.TxInfo, party, sym, \"%s\", %s)"
      tokenA_hex op
  in
  let paid_old op =
    Printf.sprintf
      "  require Context.Tx.AssetPaidToAtLeast(out_addr0, policyA, tokenA, %s);\n"
      op
  in
  let paid_new op =
    Printf.sprintf
      "AssetPaidToAtLeast(ctx.TxInfo, party, sym, \"%s\", %s)"
      tokenA_hex op
  in
  (* The agreement mint twins (twin4/twin5 above, the datum-bound
     mint legs below) carry the Spending cast the older value route
     defaults to (lane 88 r12, BL-2); a Minting cast would make
     old/twin agreement impossible, and the no-cast spelling accepts
     Minting/Rewarding/governance invocations the older program
     rejects. The tag rows that follow are twin-only (no older mirror
     exists for tag-indexed value bounds) and pin Div/Mul on the mint
     walks; their Spending-cast envelope rows (lane 88 r13,
     ADDENDUM 8(1)) reject wrong-purpose ScriptInfo exactly like the
     older Spending-default programs. *)
  let twin15b_new_mint_req req_text =
    Printf.sprintf
      {|program ArithMintTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  sym: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(%s);
  accept
end.|}
      policyA_hex req_text
  in
  let with_redeemer_tag tag ctx =
    match ctx with
    | U.Constr (t, [ txinfo; _; script_info ]) ->
        U.Constr (t, [ txinfo; U.Constr (Z.of_int tag, []); script_info ])
    | _ -> assert_failure "vp15b: ScriptContext not Constr"
  in
  let spending_tag_ctx entries tag =
    with_redeemer_tag tag
      (Fix.to_script_context_data ~mint:(mint_value policyA entries)
         (Fix.c01_accept_fixture ()))
  in
  let run_tag_leg ~label ~opt ~new_req rows =
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin15b_new_mint_req new_req)
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin15b_new_mint_req new_req)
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
    List.iter (fun (name, wants, ctx) -> check ~what:name wants ctx) rows;
    (* Lane 88 r13 (ADDENDUM 8(1)): envelope rows on the tag-2 accept
       shape (twin-only mint tag legs, Spending-cast envelope). *)
    List.iter
      (fun (name, off, on, ctx) ->
        vp_check2 ~what:name ~off ~on (off_arts, on_arts) ctx)
      (vp_cast_mint_tag_envelope_rows (spending_tag_ctx [ (tokenA, 4) ] 2));
    (match
       Twin4_Env.cost_with_data
         ~data:
           (Printf.sprintf "(con data (%s))"
              (twin4_render_data (spending_tag_ctx [ (tokenA, 4) ] 2)))
         off_arts.Arts.uplc_text
     with
    | Twin4_Env.Measured_cost { cpu; memory } ->
        Printf.printf "twin15b-minttag %s figure: %d/%d\n%!" label cpu memory
    | Twin4_Env.Uncosted reason ->
        assert_failure (label ^ ": uncosted: " ^ reason))
  in
  let ctx_with_mint mint =
    Fix.to_script_context_data ~mint (Fix.c01_accept_fixture ())
  in
  let mints_old op =
    Printf.sprintf "  require Context.Tx.MintsAssetAtLeast(policyA, tokenA, %s);\n" op
  in
  let exact_old op =
    Printf.sprintf "  require Context.Tx.MintsAssetExactly(policyA, tokenA, %s);\n" op
  in
  let run_all ~tag ~opt =
    let x = 2 in
    let bound = 4 in
    run_leg ~label:(tag ^ "-mints") ~opt
      ~old_req:(mints_old "Datum.minimum * 2")
      ~new_req:(mints_new "Mul(Dd.x, 2)")
      ~accept_ctx:
        (set_datum_int x
           (ctx_with_mint (mint_value policyA [ (tokenA, bound) ])))
      [
        ( "mints-accept",
          `Accept,
          set_datum_int x
            (ctx_with_mint (mint_value policyA [ (tokenA, bound) ])) );
        ( "mints-reject",
          `Reject,
          set_datum_int x
            (ctx_with_mint (mint_value policyA [ (tokenA, bound - 1) ])) );
      ];
    run_leg ~label:(tag ^ "-exact") ~opt
      ~old_req:(exact_old "Datum.minimum * 2")
      ~new_req:(exact_new "Mul(Dd.x, 2)")
      ~accept_ctx:
        (set_datum_int x
           (ctx_with_mint (mint_value policyA [ (tokenA, bound) ])))
      [
        ( "exact-accept",
          `Accept,
          set_datum_int x
            (ctx_with_mint (mint_value policyA [ (tokenA, bound) ])) );
        ( "exact-reject",
          `Reject,
          set_datum_int x
            (ctx_with_mint (mint_value policyA [ (tokenA, bound + 1) ])) );
      ];
    run_tag_leg ~label:(tag ^ "-mints-mul") ~opt
      ~new_req:(mints_new "Mul(ctx.Redeemer.Tag, 2)")
      [
        ("mints-tag2-accept", `Accept, spending_tag_ctx [ (tokenA, 4) ] 2);
        ("mints-tag2-reject", `Reject, spending_tag_ctx [ (tokenA, 3) ] 2);
        ("mints-tag1-accept", `Accept, spending_tag_ctx [ (tokenA, 2) ] 1);
        ("mints-tag0-trivial", `Accept, spending_tag_ctx [ (tokenA, 5) ] 0);
      ];
    run_tag_leg ~label:(tag ^ "-mints-div") ~opt
      ~new_req:(mints_new "Div(8, ctx.Redeemer.Tag)")
      [
        ("mints-div1-accept", `Accept, spending_tag_ctx [ (tokenA, 8) ] 1);
        ("mints-div1-reject", `Reject, spending_tag_ctx [ (tokenA, 7) ] 1);
        ("mints-div2-accept", `Accept, spending_tag_ctx [ (tokenA, 4) ] 2);
        ("mints-div0-reject", `Reject, spending_tag_ctx [ (tokenA, 8) ] 0);
      ];
    run_tag_leg ~label:(tag ^ "-exact-mul") ~opt
      ~new_req:(exact_new "Mul(ctx.Redeemer.Tag, 2)")
      [
        ("exact-tag2-accept", `Accept, spending_tag_ctx [ (tokenA, 4) ] 2);
        ("exact-tag2-reject", `Reject, spending_tag_ctx [ (tokenA, 5) ] 2);
        ("exact-tag1-accept", `Accept, spending_tag_ctx [ (tokenA, 2) ] 1);
        ("exact-tag0-reject", `Reject, spending_tag_ctx [ (tokenA, 5) ] 0);
      ];
    run_tag_leg ~label:(tag ^ "-exact-div") ~opt
      ~new_req:(exact_new "Div(8, ctx.Redeemer.Tag)")
      [
        ("exact-div1-accept", `Accept, spending_tag_ctx [ (tokenA, 8) ] 1);
        ("exact-div1-reject", `Reject, spending_tag_ctx [ (tokenA, 7) ] 1);
        ("exact-div2-accept", `Accept, spending_tag_ctx [ (tokenA, 4) ] 2);
        ("exact-div0-reject", `Reject, spending_tag_ctx [ (tokenA, 8) ] 0);
      ];
    run_leg ~label:(tag ^ "-spends") ~opt
      ~old_req:(spends_old "Datum.minimum * 2")
      ~new_req:(spends_new "Mul(Dd.x, 2)")
      ~accept_ctx:
        (set_datum_int x
           (set_inputs
              (U.DataList [ twin6_txin 2 0; twin6_txin 2 1 ])
              (base_ctx ())))
      [
        ( "spends-accept",
          `Accept,
          set_datum_int x
            (set_inputs
               (U.DataList [ twin6_txin 2 0; twin6_txin 2 1 ])
               (base_ctx ())) );
        ( "spends-reject",
          `Reject,
          set_datum_int x
            (set_inputs
               (U.DataList [ twin6_txin 1 0; twin6_txin 1 1 ])
               (base_ctx ())) );
      ];
    run_leg ~label:(tag ^ "-pays") ~opt
      ~old_req:(pays_old "Datum.minimum * 2")
      ~new_req:(pays_new "Mul(Dd.x, 2)")
      ~accept_ctx:
        (set_datum_int x
           (map_output_values
              (fun _ -> mint_value policyA [ (tokenA, bound) ])
              (base_ctx ())))
      [
        ( "pays-accept",
          `Accept,
          set_datum_int x
            (map_output_values
               (fun _ -> mint_value policyA [ (tokenA, bound) ])
               (base_ctx ())) );
        ( "pays-reject",
          `Reject,
          set_datum_int x
            (map_output_values
               (fun _ -> mint_value policyA [ (tokenA, bound - 1) ])
               (base_ctx ())) );
      ];
    run_leg ~label:(tag ^ "-paid") ~opt
      ~old_req:(paid_old "Datum.minimum * 2")
      ~new_req:(paid_new "Mul(Dd.x, 2)")
      ~accept_ctx:
        (set_datum_int x
           (set_outputs
              (U.DataList [ twin8_txout out_addr0 2; twin8_txout out_addr0 2 ])
              (base_ctx ())))
      [
        ( "paid-accept",
          `Accept,
          set_datum_int x
            (set_outputs
               (U.DataList
                  [ twin8_txout out_addr0 2; twin8_txout out_addr0 2 ])
               (base_ctx ())) );
        ( "paid-reject",
          `Reject,
          set_datum_int x
            (set_outputs
               (U.DataList
                  [ twin8_txout out_addr0 1; twin8_txout out_addr0 2 ])
               (base_ctx ())) );
      ]
  in
  run_all ~tag:"default" ~opt:None;
  run_all ~tag:"O1" ~opt:(Some Cabol_common.Optimization_level.O1)

(* Lane 88 r22 pass-2 (category (c)): the retired negative-live-minimum
   guard keeps on the locked spelling as a compile-time fence. A bare
   datum path ([Dd.minimum]) refuses at check time (PASC-EP-E008) on every
   value leg — fail-closed before any evaluation. Call-form datum
   arithmetic ([Mul(Dd.x, 2)]) IS the dynamic-bound locked spelling: the
   bound slots admit [O_arith] and lower it (pinned by the twin-15b
   batteries in this file). Static bounds keep the runtime verdicts:
   bound == available accepts, bound == available+1 rejects. *)
let test_negative_datum_guard_locked _ =
  let datum_src req =
    Printf.sprintf
      {|program NegGuardTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  D = record
    beneficiary: PaymentKeyHash;
    minimum: Integer;
  end;
const
  party: PaymentKeyHash = PaymentKeyHash('%s');
  sym: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
  Dd: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Dd :=
    Spend.Datum as D;
  require(%s);
  accept
end.|}
      out_addr0_hex policyA_hex req
  in
  let compile_locked ~label src =
    twin4_arts ~label ~opt:None ~ledger:true twin4_compile_new src
  in
  (* A datum-driven bound refuses at check time (E008, located at the
     require on line 21): the program never evaluates. *)
  let assert_bound_refuses ~msg req =
    let outcome = twin4_compile_new ~opt:None ~ledger:true (datum_src req) in
    assert_bool
      (msg ^ ": datum-driven bound must report an error")
      (Diag.has_error outcome.Cabol_backend.Compile.diagnostics);
    (match
       List.find_opt
         (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-EP-E008")
         outcome.Cabol_backend.Compile.diagnostics
     with
    | None ->
        assert_failure
          (Printf.sprintf "%s: expected PASC-EP-E008 in [%s]" msg
             (String.concat "; "
                (List.map Diag.to_string
                   outcome.Cabol_backend.Compile.diagnostics)))
    | Some d -> (
        match d.Diag.primary with
        | Some primary ->
            assert_equal ~msg:(msg ^ ": E008 primary line")
              ~printer:string_of_int 21 primary.Diag.line_start
        | None -> assert_failure (msg ^ ": E008 diagnostic has no primary")))
  in
  let assert_rejects ~msg arts ctx =
    let ev = eval arts ctx in
    assert_bool
      (msg ^ ": expected failure; got " ^ Eval.string_of_outcome ev)
      (Eval.is_failure ev)
  in
  let assert_accepts ~msg arts ctx =
    let ev = eval arts ctx in
    assert_bool
      (msg ^ ": expected unit success; got " ^ Eval.string_of_outcome ev)
      (Eval.is_unit_success ev)
  in
  (* Asset-paid leg: datum-driven bound refuses at compile; static bounds
     keep the runtime verdicts (10 paid: bound 10 accepts, 11 rejects). *)
  assert_bound_refuses ~msg:"paid datum-driven bound refuses"
    (Printf.sprintf "AssetPaidToAtLeast(ctx.TxInfo, party, sym, \"%s\", Dd.minimum)"
       tokenA_hex);
  let paid_ctx = map_output_values (fun _ -> asset_10) (base_ctx ()) in
  let paid_arts bound =
    compile_locked ~label:("neg-guard-paid-" ^ string_of_int bound)
      (datum_src
         (Printf.sprintf "AssetPaidToAtLeast(ctx.TxInfo, party, sym, \"%s\", %d)"
            tokenA_hex bound))
  in
  assert_accepts ~msg:"paid static bound 10, sum 10" (paid_arts 10) paid_ctx;
  assert_rejects ~msg:"paid static bound 11, sum 10 rejects" (paid_arts 11)
    paid_ctx;
  (* Existence (output-pays-asset) leg. *)
  assert_bound_refuses ~msg:"exist datum-driven bound refuses"
    (Printf.sprintf "OutputPaysAssetAtLeast(ctx.TxInfo, party, sym, \"%s\", Dd.minimum)"
       tokenA_hex);
  let exist_ctx = map_output_values (fun _ -> asset_10) (base_ctx ()) in
  let exist_arts bound =
    compile_locked ~label:("neg-guard-exist-" ^ string_of_int bound)
      (datum_src
         (Printf.sprintf "OutputPaysAssetAtLeast(ctx.TxInfo, party, sym, \"%s\", %d)"
            tokenA_hex bound))
  in
  assert_accepts ~msg:"exist static bound 10, output carries 10"
    (exist_arts 10) exist_ctx;
  assert_rejects ~msg:"exist static bound 11 rejects" (exist_arts 11)
    exist_ctx;
  (* Lovelace leg. *)
  assert_bound_refuses ~msg:"lovelace datum-driven bound refuses"
    "OutputPaysLovelaceAtLeast(ctx.TxInfo, party, Dd.minimum)";
  let ll_ctx = keyed_outputs [ (out_addr0, 10) ] in
  let ll_arts bound =
    compile_locked ~label:("neg-guard-ll-" ^ string_of_int bound)
      (datum_src
         (Printf.sprintf
            "OutputPaysLovelaceAtLeast(ctx.TxInfo, party, %d)" bound))
  in
  assert_accepts ~msg:"lovelace static bound 10 <= 10" (ll_arts 10) ll_ctx;
  assert_rejects ~msg:"lovelace static bound 11 rejects" (ll_arts 11) ll_ctx

(* Lane 88 r22 pass-2 (category (c)): the retired absent-as-zero bound-0
   accepts keep on the locked spelling. An absent asset reads 0, so
   bound 0 is trivially met on empty fixtures. *)
let test_zero_bound_trivially_met_locked _ =
  let compile_locked ~label src =
    twin4_arts ~label ~opt:None ~ledger:true twin4_compile_new src
  in
  let assert_accepts ~msg arts ctx =
    let ev = eval arts ctx in
    assert_bool
      (msg ^ ": expected unit success; got " ^ Eval.string_of_outcome ev)
      (Eval.is_unit_success ev)
  in
  assert_accepts ~msg:"mints bound 0 accepts on an empty mint"
    (compile_locked ~label:"zero-mints" (twin4_new_source 0))
    (Fix.to_script_context_data (Fix.c01_accept_fixture ()));
  assert_accepts ~msg:"spends bound 0 accepts with no inputs carrying the asset"
    (compile_locked ~label:"zero-spends" (twin6_new_source 0))
    (base_ctx ());
  assert_accepts ~msg:"exact bound 0 accepts on an empty mint"
    (compile_locked ~label:"zero-exact" (twin5_new_source 0))
    (Fix.to_script_context_data (Fix.c01_accept_fixture ()))

let suite =
  "VP value and token predicates (r22: locked twins + retirements)"
  >::: [
         "parse positive retires at the product route"
         >:: test_parse_positive_retires;
         "twin 4 MintsAssetAtLeast locked twin" >:: test_mints_asset_twin;
         "twin 5 MintsAssetExactly locked twin" >:: test_mints_exact_twin;
         "twin 5 MintsAssetExactly -1 burn twin" >:: test_mints_exact_burn_twin;
         "R4MV exact diagnostics retire at the product route"
         >:: test_r4mv_mints_asset_exactly_diagnostics_retire;
         "twin 6 SpendsAssetAtLeast locked twin" >:: test_spends_asset_twin;
         "twin 7 OutputPaysAssetAtLeast locked twin"
         >:: test_output_pays_asset_twin;
         "twin 8 AssetPaidToAtLeast locked twin"
         >:: test_asset_paid_to_at_least_twin;
         "twin 12 OutputPaysLovelaceAtLeast locked twin"
         >:: test_output_pays_lovelace_twin;
         "twin 15b call-form arithmetic folds + verdicts"
         >:: test_twin15b_fold;
         "twin 15b dynamic datum arithmetic" >:: test_twin15b_dynamic_datum;
         "twin 15b redeemer-tag arithmetic (twin-only)"
         >:: test_twin15b_tag;
         "twin 15b zero laws" >:: test_twin15b_zero;
         "twin 15b bound refusals" >:: test_twin15b_refusals;
         "twin 15b arithmetic on the other value legs"
         >:: test_twin15b_other_legs;
         "negative datum guard on the locked spelling"
         >:: test_negative_datum_guard_locked;
         "zero bound trivially met on the locked spelling"
         >:: test_zero_bound_trivially_met_locked;
         "diagnostics retire at the product route"
         >:: test_diagnostics_retire;
         "declared minting purpose retires at the product route"
         >:: test_purpose_declaration_retire;
         "additive: FC05 vault retires at the product route"
         >:: test_additive_fc05_retires;
       ]

let () = run_test_tt_main suite
