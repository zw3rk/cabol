(* VP lane (gap-closure 2026-10-03) — value/token predicate tests.

   Value-level, per COMMON-LAWS: every new predicate is compiled through the
   shipped public route ([Pascard.Canonical_v2.compile_source]) and evaluated
   on concrete Plutus V3 ScriptContext fixtures ([Sc_fixture] chain shapes +
   [Eval_reference]), not merely parsed. Also pins the located diagnostics
   (parse arity, resolve operand shapes, PASC-P5-E025 placement refusals),
   the emitted-residual structure markers, and the additive behavior of the
   existing route-register surface (FC05 vault still compiles). *)

open OUnit2

module B = Cabol_pascard.Surface_bridge
module CV2 = Cabol_pascard.Canonical_v2
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Diag = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Fix = Cabol_kernel.Sc_fixture

let filename = "test-vp.pascard"

let assert_unit ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected unit success; got %s" msg
       (Eval.string_of_outcome ev))
    (Eval.is_unit_success ev)

let assert_failure_outcome ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected failure; got %s" msg
       (Eval.string_of_outcome ev))
    (Eval.is_failure ev)

(** Compile [src]; fail the test with the diagnostics if it does not admit. *)
let compile_ok ~msg src =
  let outcome = CV2.compile_source ~filename src in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts when not (Diag.has_error outcome.Cabol_backend.Compile.diagnostics)
    ->
        assert_bool
          (Printf.sprintf "%s: expected a UPLC residual" msg)
          (String.length arts.Arts.uplc_text > 0);
        arts
  | _ ->
      let diags =
        String.concat "; "
          (List.map Diag.to_string outcome.Cabol_backend.Compile.diagnostics)
      in
      assert_failure (Printf.sprintf "%s: compile failed: [%s]" msg diags)

let parse_ok ~msg src =
  match CV2.parse ~filename src with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: expected parse success; got %s" msg
           (B.error_to_string error))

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

let vp_check3 ~what ~old ~off ~on (o_arts, f_arts, n_arts) ctx =
  let show = function `Accept -> "accept" | `Reject -> "reject" in
  assert_equal ~msg:("older/" ^ what) ~printer:show old
    (vp_verdict ~what:("older/" ^ what) (eval o_arts ctx));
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

let test_parse_positive _ =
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
  List.iter (fun (name, src) -> parse_ok ~msg:name src) cases

(* ------------------------------------------------------------------ *)
(* 2. OutputPaysAssetAtLeast — existence semantics on concrete outputs *)
(* ------------------------------------------------------------------ *)

let test_output_pays_asset _ =
  let src =
    shell1 "  require Context.Tx.OutputPaysAssetAtLeast(out_addr0, policyA, tokenA, 5);\n"
  in
  let arts = compile_ok ~msg:"output-pays-asset" src in
  (* Positive: the single c01 output (address out_addr0) carries 10 tokenA. *)
  assert_unit ~msg:"qty 10 >= 5 to out_addr0"
    (eval arts (map_output_values (fun _ -> asset_10) (base_ctx ())));
  (* Quantity opposite. *)
  assert_failure_outcome ~msg:"qty 3 < 5"
    (eval arts (map_output_values (fun _ -> asset_3) (base_ctx ())));
  (* Policy opposite: the quantity lives under a foreign symbol. *)
  assert_failure_outcome ~msg:"foreign policy"
    (eval arts
       (map_output_values (fun _ -> mint_value "policyB" [ (tokenA, 10) ])
          (base_ctx ())));
  (* Token opposite. *)
  assert_failure_outcome ~msg:"foreign token"
    (eval arts
       (map_output_values (fun _ -> mint_value policyA [ ("tokenB", 10) ])
          (base_ctx ())));
  (* Party opposite: an address no output pays to. *)
  let src_other =
    shell1
      "  require Context.Tx.OutputPaysAssetAtLeast(out_addr9, policyA, tokenA, 5);\n"
  in
  let arts_other = compile_ok ~msg:"output-pays-asset other party" src_other in
  assert_failure_outcome ~msg:"party mismatch"
    (eval arts_other (map_output_values (fun _ -> asset_10) (base_ctx ())));
  (* Quoted-hex operands decode to the same bytes as the declared consts
     (FAM-2 placeholders, not teaching labels). *)
  let src_hex =
    shell1
      "  require Context.Tx.OutputPaysAssetAtLeast(out_addr0, \"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\", \"cccccccccccccccccccccccccccccccccccccccccccccccccccccccc\", 5);\n"
  in
  let arts_hex = compile_ok ~msg:"output-pays-asset quoted hex" src_hex in
  assert_unit ~msg:"quoted hex matches raw fixture bytes"
    (eval arts_hex (map_output_values (fun _ -> asset_10) (base_ctx ())));
  (* Script credential (tag 1) matches by raw bytes too — the party may be
     a script hash. *)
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
  assert_unit ~msg:"script credential party match"
    (eval arts script_addr_ctx)

(* ------------------------------------------------------------------ *)
(* 3. AssetPaidToAtLeast — every-output sum (lane 97: no dedup)        *)
(* ------------------------------------------------------------------ *)

let test_asset_paid_to_at_least _ =
  let src =
    shell1 "  require Context.Tx.AssetPaidToAtLeast(out_addr0, policyA, tokenA, 10);\n"
  in
  let arts = compile_ok ~msg:"asset-paid-to-at-least" src in
  (* A TxOut carrying the asset: Constr 0 [Address; Value; NoOutputDatum; Nothing]. *)
  let txout pkh qty =
    U.Constr
      ( Z.of_int 0,
        [
          Fix.data_ledger_address ~pkh;
          mint_value policyA [ (tokenA, qty) ];
          U.Constr (Z.of_int 0, []);
          U.Constr (Z.of_int 1, []);
        ] )
  in
  (* Two DISTINCT outputs (different quantities → distinct serialization)
     BOTH paid to out_addr0: 6 + 7 = 13 ≥ 10. A distinct-serialization
     output paying a DIFFERENT address contributes nothing — the sum is
     scoped to the party. *)
  let ctx_two =
    set_outputs (U.DataList [ txout out_addr0 6; txout out_addr0 7 ])
      (base_ctx ())
  in
  assert_unit ~msg:"6+7 to the party >= 10" (eval arts ctx_two);
  let ctx_other_party =
    set_outputs (U.DataList [ txout out_addr0 6; txout "out_addr1" 6 ])
      (base_ctx ())
  in
  assert_failure_outcome ~msg:"second output pays another party: 6 < 10"
    (eval arts ctx_other_party);
  let ctx_three =
    set_outputs (U.DataList [ txout out_addr0 3; txout out_addr0 4 ])
      (base_ctx ())
  in
  assert_failure_outcome ~msg:"3+4 to the party < 10" (eval arts ctx_three);
  (* Lane 97: two byte-identical TxOuts BOTH count (6 + 6 = 12 ≥ 10) —
     the ledger's outputs form a list, not a set. *)
  let identical = txout out_addr0 6 in
  let ctx_dup = set_outputs (U.DataList [ identical; identical ]) (base_ctx ()) in
  assert_unit ~msg:"identical outputs sum: 6 + 6 = 12 >= 10"
    (eval arts ctx_dup);
  let src6 =
    shell1 "  require Context.Tx.AssetPaidToAtLeast(out_addr0, policyA, tokenA, 6);\n"
  in
  let arts6 = compile_ok ~msg:"asset-paid bound 6" src6 in
  assert_unit ~msg:"sum 12 >= 6" (eval arts6 ctx_dup);
  (* Datum-bound bound: Datum.minimum drives the comparison. *)
  let src_datum =
    shell1
      "  require Context.Tx.AssetPaidToAtLeast(out_addr0, policyA, tokenA, Datum.minimum);\n"
  in
  let arts_datum = compile_ok ~msg:"asset-paid datum bound" src_datum in
  let ctx_min10 = set_datum_int 10 ctx_two in
  let ctx_min13 = set_datum_int 13 ctx_two in
  let ctx_min14 = set_datum_int 14 ctx_two in
  assert_unit ~msg:"datum minimum 10, sum 13" (eval arts_datum ctx_min10);
  assert_unit ~msg:"datum minimum 13, sum 13 (inclusive >=)"
    (eval arts_datum ctx_min13);
  assert_failure_outcome ~msg:"datum minimum 14, sum 13"
    (eval arts_datum ctx_min14);
  (* Negative datum bound rejects (a negative live minimum is never met). *)
  assert_failure_outcome ~msg:"datum minimum -5 rejects"
    (eval arts_datum (set_datum_int (-5) ctx_two))

(* ------------------------------------------------------------------ *)
(* 4. OutputPaysLovelaceAtLeast — lovelace-only existence variant      *)
(* ------------------------------------------------------------------ *)

let test_output_pays_lovelace _ =
  let src =
    shell1 "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 10);\n"
  in
  let arts = compile_ok ~msg:"output-pays-lovelace" src in
  (* FAM-2: the keyed output pays the frozen party key 10 lovelace
     (the c01 default output still pays the stale placeholder label). *)
  let keyed10 = keyed_outputs [ (out_addr0, 10) ] in
  assert_unit ~msg:"lovelace 10 >= 10" (eval arts keyed10);
  let src11 =
    shell1 "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 11);\n"
  in
  let arts11 = compile_ok ~msg:"output-pays-lovelace 11" src11 in
  assert_failure_outcome ~msg:"lovelace 10 < 11" (eval arts11 keyed10);
  let src_other =
    shell1 "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr9, 1);\n"
  in
  let arts_other = compile_ok ~msg:"output-pays-lovelace other" src_other in
  assert_failure_outcome ~msg:"no output to out_addr9"
    (eval arts_other keyed10)

(* ------------------------------------------------------------------ *)
(* 5. MintsAssetAtLeast — the spending-context view of TxInfo.mint     *)
(* ------------------------------------------------------------------ *)

let test_mints_asset _ =
  let src =
    shell1 "  require Context.Tx.MintsAssetAtLeast(policyA, tokenA, 4);\n"
  in
  let arts = compile_ok ~msg:"mints-asset" src in
  let ctx_with_mint mint =
    Fix.to_script_context_data ~mint (Fix.c01_accept_fixture ())
  in
  let m4 = mint_value policyA [ (tokenA, 4) ] in
  let m5 = mint_value policyA [ (tokenA, 5) ] in
  assert_unit ~msg:"mint 4 >= 4" (eval arts (ctx_with_mint m4));
  let src5 =
    shell1 "  require Context.Tx.MintsAssetAtLeast(policyA, tokenA, 5);\n"
  in
  let arts5 = compile_ok ~msg:"mints-asset bound 5" src5 in
  assert_failure_outcome ~msg:"mint 4 < 5" (eval arts5 (ctx_with_mint m4));
  assert_unit ~msg:"mint 5 >= 5" (eval arts5 (ctx_with_mint m5));
  (* Absent mint map entry counts as 0: bound 0 accepts on an empty mint. *)
  let src0 =
    shell1 "  require Context.Tx.MintsAssetAtLeast(policyA, tokenA, 0);\n"
  in
  let arts0 = compile_ok ~msg:"mints-asset bound 0" src0 in
  assert_unit ~msg:"absent asset = 0 >= 0"
    (eval arts0 (Fix.to_script_context_data (Fix.c01_accept_fixture ())));
  (* Quoted-hex symbol spelling. *)
  let srchex =
    shell1
      "  require Context.Tx.MintsAssetAtLeast(\"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\", \"cccccccccccccccccccccccccccccccccccccccccccccccccccccccc\", 4);\n"
  in
  let artshex = compile_ok ~msg:"mints-asset hex" srchex in
  let m4b = mint_value policyA [ (tokenA, 4) ] in
  assert_unit ~msg:"hex symbol matches raw key" (eval artshex (ctx_with_mint m4b))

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

let twin4_compile_old ~opt src =
  match opt with
  | None -> CV2.compile_source ~filename:"twin4-old.pascard" src
  | Some level ->
      CV2.compile_source_with ~requested_optimization:level
        ~filename:"twin4-old.pascard" src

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
    let old_arts =
      twin4_arts ~label:"old" ~opt ~ledger:true
        (fun ~opt ~ledger:_ src -> twin4_compile_old ~opt src)
        (twin4_old_source 4)
    in
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin4_new_source 4)
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin4_new_source 4)
    in
    let check ~what wants ctx =
      let want_ev = eval old_arts ctx in
      let off_ev = eval off_arts ctx in
      let on_ev = eval on_arts ctx in
      let verdict ev =
        if Eval.is_unit_success ev then `Accept
        else if Eval.is_failure ev then `Reject
        else
          assert_failure
            (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
      in
      assert_equal ~msg:("older/" ^ what)
        ~printer:(function `Accept -> "accept" | `Reject -> "reject")
        wants (verdict want_ev);
      assert_equal ~msg:("twin-off/" ^ what) wants (verdict off_ev);
      assert_equal ~msg:("twin-on/" ^ what) wants (verdict on_ev)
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
      ];
    (* Lane 88 r12 (BL-1/B2): TxInfo envelope and ScriptInfo
       purpose/arity rows (default and -O1 share the row list; the
       ledger-off twin drops the envelope checks by definition). *)
    let accept_ctx = ctx_with_mint (mint_value policyA [ (tokenA, 4) ]) in
    List.iter
      (fun (name, old, off, on, ctx) ->
        vp_check3 ~what:name ~old ~off ~on (old_arts, off_arts, on_arts) ctx)
      (vp_cast_envelope_rows accept_ctx);
    (* Cost cap on the accept path. *)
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
    let old_cost = cost_of ~what:"old" old_arts in
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin4-twin cost %s accept: old=%s off=%s on=%s\n%!" label
      (show old_cost) (show off_cost) (show on_cost);
    assert_bool
      (Printf.sprintf "twin4 %s: twin CPU %d <= old CPU %d" label (fst off_cost)
         (fst old_cost))
      (fst off_cost <= fst old_cost);
    assert_bool
      (Printf.sprintf "twin4 %s: twin mem %d <= old mem %d" label
         (snd off_cost) (snd old_cost))
      (snd off_cost <= snd old_cost)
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
    let old_arts =
      twin4_arts ~label:"old" ~opt ~ledger:true
        (fun ~opt ~ledger:_ src -> twin4_compile_old ~opt src)
        (twin5_old_source qty)
    in
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin5_new_source qty)
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin5_new_source qty)
    in
    let check ~what wants ctx =
      let want_ev = eval old_arts ctx in
      let off_ev = eval off_arts ctx in
      let on_ev = eval on_arts ctx in
      let verdict ev =
        if Eval.is_unit_success ev then `Accept
        else if Eval.is_failure ev then `Reject
        else
          assert_failure
            (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
      in
      assert_equal ~msg:("older/" ^ what)
        ~printer:(function `Accept -> "accept" | `Reject -> "reject")
        wants (verdict want_ev);
      assert_equal ~msg:("twin-off/" ^ what) wants (verdict off_ev);
      assert_equal ~msg:("twin-on/" ^ what) wants (verdict on_ev)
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
       ]);
    let accept_ctx = ctx_with_mint (mint_value policyA [ (tokenA, qty) ]) in
    List.iter
      (fun (name, old, off, on, ctx) ->
        vp_check3 ~what:name ~old ~off ~on (old_arts, off_arts, on_arts) ctx)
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
    let old_cost = cost_of ~what:"old" old_arts in
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin5-twin cost %s accept: old=%s off=%s on=%s\n%!" label
      (show old_cost) (show off_cost) (show on_cost);
    assert_bool
      (Printf.sprintf "twin5 %s: twin CPU %d <= old CPU %d" label (fst off_cost)
         (fst old_cost))
      (fst off_cost <= fst old_cost);
    assert_bool
      (Printf.sprintf "twin5 %s: twin mem %d <= old mem %d" label
         (snd off_cost) (snd old_cost))
      (snd off_cost <= snd old_cost)
  in
  run_twin ~label:"default" ~opt:None ~qty:4;
  run_twin ~label:"-O1" ~opt:(Some Cabol_common.Optimization_level.O1) ~qty:4
(* Twin gap (not a verdict flip): the locked surface has no negative
   integer literals (arithmetic is refused), so a -1 burn quantity is
   inexpressible on the twin while the older route accepts it at
   quantity -1. Exact non-negative quantities agree above. *)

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
    let old_arts =
      twin4_arts ~label:"old" ~opt ~ledger:true
        (fun ~opt ~ledger:_ src -> twin4_compile_old ~opt src)
        (twin6_old_source bound)
    in
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin6_new_source bound)
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin6_new_source bound)
    in
    let check ~what wants ctx =
      let want_ev = eval old_arts ctx in
      let off_ev = eval off_arts ctx in
      let on_ev = eval on_arts ctx in
      let verdict ev =
        if Eval.is_unit_success ev then `Accept
        else if Eval.is_failure ev then `Reject
        else
          assert_failure
            (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
      in
      assert_equal ~msg:("older/" ^ what)
        ~printer:(function `Accept -> "accept" | `Reject -> "reject")
        wants (verdict want_ev);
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
      (fun (name, old, off, on, ctx) ->
        vp_check3 ~what:name ~old ~off ~on (old_arts, off_arts, on_arts) ctx)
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
    let old_cost = cost_of ~what:"old" old_arts in
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin6-twin cost %s accept: old=%s off=%s on=%s\n%!" label
      (show old_cost) (show off_cost) (show on_cost);
    assert_bool
      (Printf.sprintf "twin6 %s: twin CPU %d <= old CPU %d" label (fst off_cost)
         (fst old_cost))
      (fst off_cost <= fst old_cost);
    assert_bool
      (Printf.sprintf "twin6 %s: twin mem %d <= old mem %d" label
         (snd off_cost) (snd old_cost))
      (snd off_cost <= snd old_cost)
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
    let old_arts =
      twin4_arts ~label:"old" ~opt ~ledger:true
        (fun ~opt ~ledger:_ src -> twin4_compile_old ~opt src)
        (twin7_old_source "out_addr0" bound)
    in
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin7_new_source out_addr0_hex bound)
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin7_new_source out_addr0_hex bound)
    in
    let check ~what wants ctx =
      let want_ev = eval old_arts ctx in
      let off_ev = eval off_arts ctx in
      let on_ev = eval on_arts ctx in
      let verdict ev =
        if Eval.is_unit_success ev then `Accept
        else if Eval.is_failure ev then `Reject
        else
          assert_failure
            (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
      in
      assert_equal ~msg:("older/" ^ what)
        ~printer:(function `Accept -> "accept" | `Reject -> "reject")
        wants (verdict want_ev);
      assert_equal ~msg:("twin-off/" ^ what) wants (verdict off_ev);
      assert_equal ~msg:("twin-on/" ^ what) wants (verdict on_ev)
    in
    (* Verdict rows: the per-output existence walk is shared with the
       older route, so every row agrees by construction. *)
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
      ];
    (* Party mismatch: a program paying out_addr9 rejects on out_addr0
       outputs, on both routes. *)
    let old_other =
      twin4_arts ~label:"old-other" ~opt ~ledger:true
        (fun ~opt ~ledger:_ src -> twin4_compile_old ~opt src)
        (twin7_old_source "out_addr9" bound)
    in
    let off_other =
      twin4_arts ~label:"off-other" ~opt ~ledger:false twin4_compile_new
        (twin7_new_source out_addr9_hex bound)
    in
    let on_other =
      twin4_arts ~label:"on-other" ~opt ~ledger:true twin4_compile_new
        (twin7_new_source out_addr9_hex bound)
    in
    let check_other ~what wants ctx =
      let want_ev = eval old_other ctx in
      let off_ev = eval off_other ctx in
      let on_ev = eval on_other ctx in
      let verdict ev =
        if Eval.is_unit_success ev then `Accept
        else if Eval.is_failure ev then `Reject
        else
          assert_failure
            (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
      in
      assert_equal ~msg:("older/" ^ what)
        ~printer:(function `Accept -> "accept" | `Reject -> "reject")
        wants (verdict want_ev);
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
      (fun (name, old, off, on, ctx) ->
        vp_check3 ~what:name ~old ~off ~on (old_arts, off_arts, on_arts) ctx)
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
    let old_cost = cost_of ~what:"old" old_arts in
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin7-twin cost %s accept: old=%s off=%s on=%s\n%!" label
      (show old_cost) (show off_cost) (show on_cost);
    assert_bool
      (Printf.sprintf "twin7 %s: twin CPU %d <= old CPU %d" label (fst off_cost)
         (fst old_cost))
      (fst off_cost <= fst old_cost);
    assert_bool
      (Printf.sprintf "twin7 %s: twin mem %d <= old mem %d" label
         (snd off_cost) (snd old_cost))
      (snd off_cost <= snd old_cost)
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
    let old_arts =
      twin4_arts ~label:"old" ~opt ~ledger:true
        (fun ~opt ~ledger:_ src -> twin4_compile_old ~opt src)
        (twin8_old_source "out_addr0" bound)
    in
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin8_new_source out_addr0_hex bound)
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin8_new_source out_addr0_hex bound)
    in
    let check ~what wants ctx =
      let want_ev = eval old_arts ctx in
      let off_ev = eval off_arts ctx in
      let on_ev = eval on_arts ctx in
      let verdict ev =
        if Eval.is_unit_success ev then `Accept
        else if Eval.is_failure ev then `Reject
        else
          assert_failure
            (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
      in
      assert_equal ~msg:("older/" ^ what)
        ~printer:(function `Accept -> "accept" | `Reject -> "reject")
        wants (verdict want_ev);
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
      (fun (name, old, off, on, ctx) ->
        vp_check3 ~what:name ~old ~off ~on (old_arts, off_arts, on_arts) ctx)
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
    let old_cost = cost_of ~what:"old" old_arts in
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin8-twin cost %s accept: old=%s off=%s on=%s\n%!" label
      (show old_cost) (show off_cost) (show on_cost);
    assert_bool
      (Printf.sprintf "twin8 %s: twin CPU %d <= old CPU %d" label (fst off_cost)
         (fst old_cost))
      (fst off_cost <= fst old_cost);
    assert_bool
      (Printf.sprintf "twin8 %s: twin mem %d <= old mem %d" label
         (snd off_cost) (snd old_cost))
      (snd off_cost <= snd old_cost)
  in
  run_twin ~label:"default" ~opt:None ~bound:10;
  run_twin ~label:"-O1" ~opt:(Some Cabol_common.Optimization_level.O1) ~bound:10

(* ------------------------------------------------------------------ *)
(* 5b. Round-2 review F-2: duplicate Value entries reject at BOTH map  *)
(*     levels (the backend mint-walk law), on both routes that share   *)
(*     the walk.                                                       *)
(* ------------------------------------------------------------------ *)

let test_duplicate_entries _ =
  let src =
    shell1 "  require Context.Tx.MintsAssetAtLeast(policyA, tokenA, 5);\n"
  in
  let arts = compile_ok ~msg:"dup-entry walk" src in
  let ctx_with_mint mint =
    Fix.to_script_context_data ~mint (Fix.c01_accept_fixture ())
  in
  (* Controls: ledger-legal single-entry mints accept at their quantity —
     no first-match truncation, no merging. *)
  assert_unit ~msg:"single entry 5 >= 5"
    (eval arts (ctx_with_mint (mint_value policyA [ (tokenA, 5) ])));
  assert_unit ~msg:"single entry 7 >= 5"
    (eval arts (ctx_with_mint (mint_value policyA [ (tokenA, 7) ])));
  (* A second cs-identical symbol entry is a malformed Value: rejected,
     not merged and not first-match-wins (round-1 review F-2; the backend
     mint walk's "a second entry for our own policy is rejected rather
     than merged"). *)
  assert_failure_outcome ~msg:"second cs-identical entry rejects"
    (eval arts
       (ctx_with_mint
          (Fix.data_mint_value
             [ (policyA, [ (tokenA, 5) ]); (policyA, [ (tokenA, 7) ]) ])));
  (* Duplicate matching token names within ONE token map reject too. *)
  assert_failure_outcome ~msg:"duplicate token entry in one map rejects"
    (eval arts
       (ctx_with_mint
          (Fix.data_mint_value
             [ (policyA, [ (tokenA, 5); (tokenA, 7) ]) ])));
  (* An unrelated second policy is skipped, not rejected. *)
  assert_unit ~msg:"unrelated second policy skipped"
    (eval arts
       (ctx_with_mint
          (Fix.data_mint_value
             [ (policyA, [ (tokenA, 5) ]); ("policyB", [ (tokenA, 9) ]) ])));
  (* The same walk serves the output route: a duplicate-cs output Value
     rejects there too. *)
  let src_out =
    shell1
      "  require Context.Tx.OutputPaysAssetAtLeast(out_addr0, policyA, tokenA, 5);\n"
  in
  let arts_out = compile_ok ~msg:"dup-entry output walk" src_out in
  assert_failure_outcome ~msg:"duplicate cs entry in an output Value rejects"
    (eval arts_out
       (map_output_values
          (fun _ ->
            Fix.data_mint_value
              [ (policyA, [ (tokenA, 5) ]); (policyA, [ (tokenA, 7) ]) ])
          (base_ctx ())))

(* ------------------------------------------------------------------ *)
(* 5c. Round-2 review F-3: the existence legs carry the negative-bound *)
(*     guard too (a negative live minimum rejects).                    *)
(* ------------------------------------------------------------------ *)

let test_existence_negative_datum_bound _ =
  let src =
    shell1
      "  require Context.Tx.OutputPaysAssetAtLeast(out_addr0, policyA, tokenA, Datum.minimum);\n"
  in
  let arts = compile_ok ~msg:"existence datum bound" src in
  let ctx_min v =
    set_datum_int v (map_output_values (fun _ -> asset_10) (base_ctx ()))
  in
  (* Controls: a positive datum minimum keeps the existence semantics. *)
  assert_unit ~msg:"datum minimum 5, output carries 10" (eval arts (ctx_min 5));
  assert_failure_outcome ~msg:"datum minimum 11, output carries 10"
    (eval arts (ctx_min 11));
  (* A negative live minimum rejects instead of holding trivially
     (bound <= have with absent-as-0 quantities). *)
  assert_failure_outcome ~msg:"datum minimum -5 rejects" (eval arts (ctx_min (-5)));
  (* Lovelace twin (the second existence leg, same guard). *)
  let src_ll =
    shell1 "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, Datum.minimum);\n"
  in
  let arts_ll = compile_ok ~msg:"lovelace datum bound" src_ll in
  (* FAM-2: keyed output pays the frozen party key 10 lovelace. *)
  let keyed10 = keyed_outputs [ (out_addr0, 10) ] in
  assert_unit ~msg:"lovelace datum minimum 5 <= 10"
    (eval arts_ll (set_datum_int 5 keyed10));
  assert_failure_outcome ~msg:"lovelace datum minimum -5 rejects"
    (eval arts_ll (set_datum_int (-5) keyed10))

(* ------------------------------------------------------------------ *)
(* 6. SpendsAssetAtLeast — asset quantity across TxInfo inputs         *)
(* ------------------------------------------------------------------ *)

let test_spends_asset _ =
  let src =
    shell1 "  require Context.Tx.SpendsAssetAtLeast(policyA, tokenA, 10);\n"
  in
  let arts = compile_ok ~msg:"spends-asset" src in
  let txin_with_asset qty index =
    U.Constr
      ( Z.of_int 0,
        [
          U.Constr (Z.of_int 0, [ Fix.data_ledger_address ~pkh:"irrelevant" ]);
          U.Constr
            ( Z.of_int 0,
              [
                Fix.data_ledger_address ~pkh:(Printf.sprintf "in_addr%d" index);
                mint_value policyA [ (tokenA, qty) ];
                U.Constr (Z.of_int 0, []);
                U.Constr (Z.of_int 1, []);
              ] );
        ] )
    |> fun _ ->
    (* Real TxInInfo = Constr 0 [TxOutRef, TxOut] *)
    U.Constr
      ( Z.of_int 0,
        [
          U.Constr (Z.of_int 0, [ U.B (Bytes.of_string "c01tx"); U.I (Z.of_int index) ]);
          U.Constr
            ( Z.of_int 0,
              [
                Fix.data_ledger_address
                  ~pkh:(Printf.sprintf "in_addr%d" index);
                mint_value policyA [ (tokenA, qty) ];
                U.Constr (Z.of_int 0, []);
                U.Constr (Z.of_int 1, []);
              ] );
        ] )
  in
  let wrong_first =
    U.Constr
      ( Z.of_int 0,
        [
          Fix.data_ledger_address ~pkh:"placeholder";
          mint_value policyA [ (tokenA, 99) ];
          U.Constr (Z.of_int 0, []);
          U.Constr (Z.of_int 1, []);
        ] )
  in
  ignore wrong_first;
  let ctx_inputs a b =
    set_inputs (U.DataList [ txin_with_asset a 0; txin_with_asset b 1 ])
      (base_ctx ())
  in
  assert_unit ~msg:"inputs 6+6 >= 10" (eval arts (ctx_inputs 6 6));
  assert_failure_outcome ~msg:"inputs 3+3 < 10" (eval arts (ctx_inputs 3 3));
  (* Bound 0 accepts even with no inputs carrying the asset (absent = 0). *)
  let src0 =
    shell1 "  require Context.Tx.SpendsAssetAtLeast(policyA, tokenA, 0);\n"
  in
  let arts0 = compile_ok ~msg:"spends-asset bound 0" src0 in
  assert_unit ~msg:"no inputs at all, bound 0" (eval arts0 (base_ctx ()))

(* ------------------------------------------------------------------ *)
(* 7. Residual structure + source map presence                         *)
(* ------------------------------------------------------------------ *)

let test_residual_structure _ =
  let src =
    shell1
      "  require Context.Tx.OutputPaysAssetAtLeast(out_addr0, policyA, tokenA, 5);\n"
  in
  let arts = compile_ok ~msg:"structure" src in
  let text = arts.Arts.uplc_text in
  List.iter
    (fun needle ->
      assert_bool
        (Printf.sprintf "residual must mention %s (real ledger walk)" needle)
        (let n = String.length text and m = String.length needle in
         let rec scan i = i + m <= n && (String.sub text i m = needle || scan (i + 1)) in
         scan 0))
    [ "unMapData"; "unBData"; "equalsByteString"; "unIData"; "unConstrData" ];
  (* The residual is stamped pascard / residual mode. *)
  (match arts.Arts.residual_mode with
   | Some mode ->
       assert_bool "residual mode is Residual" (mode = Arts.Residual)
   | None -> assert_failure "expected a residual-mode artifact");
  (* Source map v3 present (derived from the per-leg TLocated spans). *)
  (match arts.Arts.source_map_v3 with
   | Some map -> assert_bool "source map v3 non-empty" (String.length map > 2)
   | None -> assert_failure "expected a source map alongside the residual")

(* ------------------------------------------------------------------ *)
(* 8. Located diagnostics                                              *)
(* ------------------------------------------------------------------ *)

let assert_diagnostic ~msg ~code ~line src =
  let outcome = CV2.compile_source ~filename src in
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.code = code)
      outcome.Cabol_backend.Compile.diagnostics
  in
  match errors with
  | [] ->
      let all =
        String.concat "; "
          (List.map Diag.to_string outcome.Cabol_backend.Compile.diagnostics)
      in
      assert_failure
        (Printf.sprintf "%s: expected %s; got [%s]" msg code all)
  | d :: _ -> (
      match d.Diag.primary with
      | Some primary ->
          assert_bool
            (Printf.sprintf
               "%s: expected primary at line %d; got %s:%d (%s)" msg line
               primary.Diag.filename primary.Diag.line_start d.Diag.message)
            (primary.Diag.line_start = line)
      | None ->
          assert_failure (Printf.sprintf "%s: diagnostic has no primary" msg))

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

let test_diagnostics _ =
  (* Wrong arity: the bridge names the exact missing-comma position.
     FAM-2: the shell consts move bodies to line 12. *)
  assert_diagnostic ~msg:"3-arg AssetPaidToAtLeast must refuse" ~code:"PASC-P5-E010"
    ~line:12 arity_src;
  (* Bad hex operand. *)
  assert_diagnostic ~msg:"non-hex symbol must refuse" ~code:"PASC-P5-E005"
    ~line:12 bad_hex_src;
  assert_diagnostic ~msg:"odd-length hex must refuse" ~code:"PASC-P5-E005"
    ~line:12 odd_hex_src;
  (* Hex-shaped bare identifier refuses (quote it) — FAM-2 leaves no
     teaching-atom fallback. *)
  assert_diagnostic ~msg:"hex-shaped ident must refuse" ~code:"PASC-P5-E005"
    ~line:12 hex_shaped_ident_src;
  (* Negative literal bound. *)
  assert_diagnostic ~msg:"negative literal bound must refuse" ~code:"PASC-P5-E009"
    ~line:12 negative_bound_src;
  (* Case placement refusal (fail-closed, located). *)
  assert_diagnostic ~msg:"value predicate under case must refuse"
    ~code:"PASC-P5-E025" ~line:13 case_placement_src;
  (* Mixed legacy + value legs refuse with the lane's placement code. *)
  assert_diagnostic ~msg:"mixed SignedBy + value predicate must refuse"
    ~code:"PASC-P5-E025" ~line:12 mixed_src

(* ------------------------------------------------------------------ *)
(* 8b. Round-2 review F-1: the DECLARED purpose rides the value route  *)
(*     under the source-wins convention — a non-Spending declaration   *)
(*     refuses located (PASC-P5-E013) instead of silently compiling a  *)
(*     Spending-gated residual.                                        *)
(* ------------------------------------------------------------------ *)

let test_purpose_declaration _ =
  (* FAM-2: the placeholders are declared consts (the E013 purpose
     refusal stays at the line-1 program span). *)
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
  (* Located at the program span (the program keyword, line 1). *)
  assert_diagnostic ~msg:"declared minting purpose refuses located"
    ~code:"PASC-P5-E013" ~line:1 minting_src;
  let outcome = CV2.compile_source ~filename minting_src in
  assert_bool "declared minting purpose compiles no artifacts"
    (Option.is_none outcome.Cabol_backend.Compile.artifacts);
  (* Control: the same shape declaring Spending admits and evaluates. *)
  let spending_src =
    shell2 "  require Context.Tx.MintsAssetAtLeast(policyA, tokenA, 4);\n"
  in
  let arts = compile_ok ~msg:"declared spending purpose admits" spending_src in
  assert_unit ~msg:"declared spending evaluates"
    (eval arts
       (Fix.to_script_context_data ~mint:asset_10 (Fix.c01_accept_fixture ())))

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

let test_additive_fc05_still_compiles _ =
  let outcome = CV2.compile_source ~filename:"vault.pascard" fc05_vault_source in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts when not (Diag.has_error outcome.Cabol_backend.Compile.diagnostics)
    ->
        assert_bool "FC05 residual non-empty"
          (String.length arts.Arts.uplc_text > 0)
  | _ ->
      let diags =
        String.concat "; "
          (List.map Diag.to_string outcome.Cabol_backend.Compile.diagnostics)
      in
      assert_failure (Printf.sprintf "FC05 vault regressed: [%s]" diags)

(* ------------------------------------------------------------------ *)
(* R4MV: MintsAssetExactly — the exact-quantity equality twin of        *)
(* MintsAssetAtLeast on the spending surface.  A negative quantity is   *)
(* a burn; the absent asset reads 0 (so EXACTLY 0 is the no-mint leg).  *)

let test_r4mv_mints_asset_exactly _ =
  let src =
    shell1 "  require Context.Tx.MintsAssetExactly(policyA, tokenA, 4);\n"
  in
  let arts = compile_ok ~msg:"mints-exactly" src in
  let ctx_with_mint mint =
    Fix.to_script_context_data ~mint (Fix.c01_accept_fixture ())
  in
  assert_unit ~msg:"mint 4 = 4"
    (eval arts (ctx_with_mint (mint_value policyA [ (tokenA, 4) ])));
  assert_failure_outcome ~msg:"mint 3 <> 4"
    (eval arts (ctx_with_mint (asset_3)));
  assert_failure_outcome ~msg:"mint 5 <> 4"
    (eval arts (ctx_with_mint (mint_value policyA [ (tokenA, 5) ])));
  (* Foreign policy and token opposites. *)
  assert_failure_outcome ~msg:"foreign policy"
    (eval arts (ctx_with_mint (mint_value "policyB" [ (tokenA, 4) ])));
  assert_failure_outcome ~msg:"foreign token"
    (eval arts (ctx_with_mint (mint_value policyA [ ("tokenB", 4) ])));
  (* Absent asset reads 0: EXACTLY 0 over an empty mint accepts. *)
  let src0 =
    shell1 "  require Context.Tx.MintsAssetExactly(policyA, tokenA, 0);\n"
  in
  let arts0 = compile_ok ~msg:"mints-exactly bound 0" src0 in
  assert_unit ~msg:"absent asset = 0 = 0"
    (eval arts0 (Fix.to_script_context_data (Fix.c01_accept_fixture ())))

let test_r4mv_mints_asset_exactly_burn _ =
  (* The exact -1 burn census (a negative literal quantity — the form
     the at-least family's non-negative bound law cannot state). *)
  let src =
    shell1 "  require Context.Tx.MintsAssetExactly(policyA, tokenA, -1);\n"
  in
  let arts = compile_ok ~msg:"mints-exactly burn" src in
  let ctx_with_mint mint =
    Fix.to_script_context_data ~mint (Fix.c01_accept_fixture ())
  in
  assert_unit ~msg:"burn -1 = -1"
    (eval arts (ctx_with_mint (mint_value policyA [ (tokenA, -1) ])));
  assert_failure_outcome ~msg:"mint +1 is not the -1 burn"
    (eval arts (ctx_with_mint (mint_value policyA [ (tokenA, 1) ])));
  assert_failure_outcome ~msg:"empty mint reads 0, not -1"
    (eval arts (Fix.to_script_context_data (Fix.c01_accept_fixture ())))

let test_r4mv_mints_asset_exactly_diagnostics _ =
  (* Wrong arity falls through to the expected-<token> diagnostics, the
     family's shared shape. *)
  let src_bad =
    shell1 "  require Context.Tx.MintsAssetExactly(policyA, tokenA);\n"
  in
  (match CV2.compile_source ~filename src_bad with
   | outcome when outcome.Cabol_backend.Compile.artifacts = None
                  || Diag.has_error outcome.Cabol_backend.Compile.diagnostics
     -> ()
   | _ -> assert_failure "mints-exactly arity: expected refusal");
  (* A string-literal policy operand keeps the family's operand law
     (no literal policy spelling for hex-identifiers — quoted hex only
     when it decodes; 'policyA' as a bare identifier is fine, a quoted
     non-hex string refuses at resolve). *)
  let src_lit =
    shell1 "  require Context.Tx.MintsAssetExactly(\"xyz\", tokenA, 1);\n"
  in
  (match CV2.compile_source ~filename src_lit with
   | outcome when outcome.Cabol_backend.Compile.artifacts = None
                  || Diag.has_error outcome.Cabol_backend.Compile.diagnostics
     -> ()
   | _ -> assert_failure "mints-exactly bad literal: expected refusal")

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
    let old_arts =
      twin4_arts ~label:"old" ~opt ~ledger:true
        (fun ~opt ~ledger:_ src -> twin4_compile_old ~opt src)
        (twin12_old_source "out_addr0" bound)
    in
    let off_arts =
      twin4_arts ~label:"off" ~opt ~ledger:false twin4_compile_new
        (twin12_new_source out_addr0_hex bound)
    in
    let on_arts =
      twin4_arts ~label:"on" ~opt ~ledger:true twin4_compile_new
        (twin12_new_source out_addr0_hex bound)
    in
    let check ~what wants ctx =
      let want_ev = eval old_arts ctx in
      let off_ev = eval off_arts ctx in
      let on_ev = eval on_arts ctx in
      let verdict ev =
        if Eval.is_unit_success ev then `Accept
        else if Eval.is_failure ev then `Reject
        else
          assert_failure
            (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
      in
      assert_equal ~msg:("older/" ^ what)
        ~printer:(function `Accept -> "accept" | `Reject -> "reject")
        wants (verdict want_ev);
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
    let old_arts11 =
      twin4_arts ~label:"old-11" ~opt ~ledger:true
        (fun ~opt ~ledger:_ src -> twin4_compile_old ~opt src)
        (twin12_old_source "out_addr0" 11)
    in
    let off_arts11 =
      twin4_arts ~label:"off-11" ~opt ~ledger:false twin4_compile_new
        (twin12_new_source out_addr0_hex 11)
    in
    let on_arts11 =
      twin4_arts ~label:"on-11" ~opt ~ledger:true twin4_compile_new
        (twin12_new_source out_addr0_hex 11)
    in
    let check11 ~what wants ctx =
      let want_ev = eval old_arts11 ctx in
      let off_ev = eval off_arts11 ctx in
      let on_ev = eval on_arts11 ctx in
      let verdict ev =
        if Eval.is_unit_success ev then `Accept
        else if Eval.is_failure ev then `Reject
        else
          assert_failure
            (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
      in
      assert_equal ~msg:("older/" ^ what)
        ~printer:(function `Accept -> "accept" | `Reject -> "reject")
        wants (verdict want_ev);
      assert_equal ~msg:("twin-off/" ^ what) wants (verdict off_ev);
      assert_equal ~msg:("twin-on/" ^ what) wants (verdict on_ev)
    in
    check11 ~what:"lovelace-10-below-11" `Reject keyed10;
    (* Lane 88 r12 (BL-1/B2): envelope rows on the bound-10 pair. *)
    List.iter
      (fun (name, old, off, on, ctx) ->
        vp_check3 ~what:name ~old ~off ~on (old_arts, off_arts, on_arts) ctx)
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
    let old_cost = cost_of ~what:"old" old_arts in
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    Printf.printf "twin12-twin uplc %s: old_len=%d off_len=%d on_len=%d\n%!" label
      (String.length old_arts.Arts.uplc_text)
      (String.length off_arts.Arts.uplc_text)
      (String.length on_arts.Arts.uplc_text);
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin12-twin cost %s accept: old=%s off=%s on=%s\n%!" label
      (show old_cost) (show off_cost) (show on_cost);
    assert_bool
      (Printf.sprintf "twin12 %s: twin CPU %d <= old CPU %d" label (fst off_cost)
         (fst old_cost))
      (fst off_cost <= fst old_cost);
    assert_bool
      (Printf.sprintf "twin12 %s: twin mem %d <= old mem %d" label
         (snd off_cost) (snd old_cost))
      (snd off_cost <= snd old_cost)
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
(* pinned by test_existence_negative_datum_bound).                    *)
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
    let old_arts =
      twin4_arts ~label:"old" ~opt ~ledger:true
        (fun ~opt ~ledger:_ src -> twin4_compile_old ~opt src)
        (twin15b_old_lovelace old_expr)
    in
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
      assert_equal ~msg:("older/" ^ what) ~printer:show wants
        (verdict (eval old_arts ctx));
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
      (fun (name, old, off, on, ctx) ->
        vp_check3 ~what:name ~old ~off ~on (old_arts, off_fold, on_fold) ctx)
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
    let old_cost = cost_of ~what:"old" old_arts in
    let off_cost = cost_of ~what:"off" off_fold in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin15b-fold %s accept: old=%s off=%s\n%!" label
      (show old_cost) (show off_cost);
    assert_bool
      (Printf.sprintf "twin15b-fold %s: twin CPU %d <= old CPU %d" label
         (fst off_cost) (fst old_cost))
      (fst off_cost <= fst old_cost);
    assert_bool
      (Printf.sprintf "twin15b-fold %s: twin mem %d <= old mem %d" label
         (snd off_cost) (snd old_cost))
      (snd off_cost <= snd old_cost)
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
    let old_arts =
      twin4_arts ~label:"old" ~opt ~ledger:true
        (fun ~opt ~ledger:_ src -> twin4_compile_old ~opt src)
        (twin15b_old_lovelace (Printf.sprintf "Datum.minimum %s 2" old_op))
    in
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
      assert_equal ~msg:("older/" ^ what) ~printer:show wants
        (verdict (eval old_arts ctx));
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
      (fun (name, old, off, on, ctx) ->
        vp_check3 ~what:name ~old ~off ~on (old_arts, off_arts, on_arts) ctx)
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
    let old_cost = cost_of ~what:"old" old_arts in
    let off_cost = cost_of ~what:"off" off_arts in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin15b-dyn %s accept: old=%s off=%s\n%!" label
      (show old_cost) (show off_cost);
    (* The -O1 cap is met by the ADDENDUM 6(2) lowering work (prepass
       removal + re-baseline); until then -O1 costs are figures. *)
    (match opt with
    | None ->
        assert_bool
          (Printf.sprintf "twin15b-dyn %s: twin CPU %d <= old CPU %d" label
             (fst off_cost) (fst old_cost))
          (fst off_cost <= fst old_cost);
        assert_bool
          (Printf.sprintf "twin15b-dyn %s: twin mem %d <= old mem %d" label
             (snd off_cost) (snd old_cost))
          (snd off_cost <= snd old_cost)
    | Some _ ->
        Printf.printf
          "twin15b-dyn %s -O1 figure only (cap pending ADDENDUM 6(2))\n%!"
          label)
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
    let old_arts =
      twin4_arts ~label:"old" ~opt ~ledger:true
        (fun ~opt ~ledger:_ src -> twin4_compile_old ~opt src)
        (twin15b_old_lovelace (Printf.sprintf "Datum.minimum %s 2" old_op))
    in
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
    assert_equal ~msg:("older/" ^ label) ~printer:show `Reject
      (verdict (eval old_arts ctx));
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
  (* The older literal-zero law keeps its own code (parity of law,
     distinct surface codes). *)
  assert_diagnostic ~msg:"older literal zero divisor refuses"
    ~code:"PASC-P5-E026" ~line:12
    (twin15b_old_lovelace "Datum.minimum div 0");
  (* A computed zero divisor rejects at run time, fail-closed, on both
     routes (the older runtime div-by-zero law). *)
  let run_zero ~opt ~new_expr ~old_expr ~x rows =
    let old_arts =
      twin4_arts ~label:"old" ~opt ~ledger:true
        (fun ~opt ~ledger:_ src -> twin4_compile_old ~opt src)
        (twin15b_old_lovelace old_expr)
    in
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
      assert_equal ~msg:("older/" ^ what) ~printer:show wants
        (verdict (eval old_arts ctx));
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
          (fun (name, old, off, on, ctx) ->
            vp_check3 ~what:name ~old ~off ~on (old_arts, off_arts, on_arts)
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
    let old_arts =
      twin4_arts ~label:"old" ~opt ~ledger:true
        (fun ~opt ~ledger:_ src -> twin4_compile_old ~opt src)
        (shell1 old_req)
    in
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
      assert_equal ~msg:("older/" ^ what) ~printer:show wants
        (verdict (eval old_arts ctx));
      assert_equal ~msg:("twin-off/" ^ what) ~printer:show wants
        (verdict (eval off_arts ctx));
      assert_equal ~msg:("twin-on/" ^ what) ~printer:show wants
        (verdict (eval on_arts ctx))
    in
    List.iter (fun (name, wants, ctx) -> check ~what:name wants ctx) rows;
    (* Lane 88 r12 (BL-1/B2): envelope rows on the leg accept context
       (datum-bound cast twins agree with the flat pair above). *)
    List.iter
      (fun (name, old, off, on, ctx) ->
        vp_check3 ~what:name ~old ~off ~on (old_arts, off_arts, on_arts) ctx)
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
    let old_cost = cost_of ~what:"old" old_arts in
    let off_cost = cost_of ~what:"off" off_arts in
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin15b-leg %s accept: old=%s off=%s\n%!" label
      (show old_cost) (show off_cost);
    (* The -O1 cap is met by the ADDENDUM 6(2) lowering work (prepass
       removal + re-baseline); until then -O1 costs are figures. *)
    (match opt with
    | None ->
        assert_bool
          (Printf.sprintf "twin15b-leg %s: twin CPU %d <= old CPU %d" label
             (fst off_cost) (fst old_cost))
          (fst off_cost <= fst old_cost);
        assert_bool
          (Printf.sprintf "twin15b-leg %s: twin mem %d <= old mem %d" label
             (snd off_cost) (snd old_cost))
          (snd off_cost <= snd old_cost)
    | Some _ ->
        Printf.printf
          "twin15b-leg %s -O1 figure only (cap pending ADDENDUM 6(2))\n%!"
          label)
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

let suite =
  "VP value and token predicates"
  >::: [
         "parse positive (5 forms, 2 shells, operand spellings)"
         >:: test_parse_positive;
         "OutputPaysAssetAtLeast existence semantics" >:: test_output_pays_asset;
         "AssetPaidToAtLeast every-output sum + datum bound"
         >:: test_asset_paid_to_at_least;
         "OutputPaysLovelaceAtLeast" >:: test_output_pays_lovelace;
         "MintsAssetAtLeast mint-field view" >:: test_mints_asset;
         "twin 4 MintsAssetAtLeast locked twin" >:: test_mints_asset_twin;
         "twin 5 MintsAssetExactly locked twin" >:: test_mints_exact_twin;
         "R4MV MintsAssetExactly exact-quantity view" >::
         test_r4mv_mints_asset_exactly;
         "R4MV MintsAssetExactly burn census (negative quantity)" >::
         test_r4mv_mints_asset_exactly_burn;
         "R4MV MintsAssetExactly located diagnostics" >::
         test_r4mv_mints_asset_exactly_diagnostics;
         "duplicate Value entries reject at both map levels"
         >:: test_duplicate_entries;
         "existence legs negative datum bound"
         >:: test_existence_negative_datum_bound;
         "SpendsAssetAtLeast input-side sum" >:: test_spends_asset;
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
         "residual structure + source map" >:: test_residual_structure;
         "located diagnostics" >:: test_diagnostics;
         "declared purpose source-wins (PASC-P5-E013)"
         >:: test_purpose_declaration;
         "additive: FC05 vault still compiles"
         >:: test_additive_fc05_still_compiles;
       ]

let () = run_test_tt_main suite
