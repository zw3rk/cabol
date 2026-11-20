(* Residual-closure 2026-10-05, lane AD: the initialized datum-module DIM
   (ABAS-E2279 gate closure). Value-level tests through the real compiler —
   no structural smoke:

   - positive semantics: the locked ABA-27 skeleton shape (USES module +
     `DIM ClaimDatum AS VestingDatum = Ctx.Datum` + legs over the qualified
     local) compiles through the lane T-A signer+fence route, and the
     reference CEK accepts/rejects concrete ScriptContext Data: signer
     present/absent, fence boundary ticks (the non-strict `<=` at the
     datum deadline), infinite upper bound (fail closed), wrong-tag datum,
     and positionally swapped fields (the decode is positional, fields
     byte-typed at 0 / integer-typed at 1).
   - equivalence: the module-DIM program and the same policy spelled with
     an in-source TYPE RECORD + WITH DATUM decide every concrete case the
     same way — the rewrite lands on the WITH shape, so the semantics are
     the WITH semantics.
   - located diagnostics: exact code + 1-based line/column for the new
     module-set refusals (ABAS-E2285 unmined module at the USES line,
     E2286 shape-unrecorded, E2287 type not declared by the USES modules,
     E2288 field type outside the decode surface, E2289 nonzero Constr
     tag), the record checker's E2218 for an unknown field of the
     synthesized record, the pre-existing E2201 for a type with no USES
     line at all, and the sharpened E2279 gate for every initialized-DIM
     shape the lane does not lower (builtin-typed initializer, source
     record type, non-datum initializer, non-first-item datum DIM).

   The frozen locked fixture is invoked by path elsewhere (QR-A route
   landing); it is never rewritten here. *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Parser = Cabol_adabasic.Syntax_parser
module Syntax = Cabol_adabasic.Syntax
module Check = Cabol_adabasic.Basic_check
module Core = Cabol_adabasic.Basic_core
module Diagnostic = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module Eval = Cabol_backend.Eval_reference
module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast
module Sc = Cabol_kernel.Sc_fixture

let owner = String.make 28 'O'
let other_party = String.make 28 'X'

(* The datum deadline the fence compares against. *)
let close_ms = 9_000

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

(* ------------------------------------------------------------------ *)
(* Sources — the locked ABA-27 skeleton shape                          *)

(* The module-DIM policy: signer leg over field 0 (Beneficiary,
   PaymentKeyHash) and a validity-end fence over field 1 (Deadline,
   PosixTime). [comparison] switches the fence strictness. *)
let module_source ?(uses = "VestingDatumV1") ?(datum_type = "VestingDatum")
    ?(comparison = "<=") ?(dim_line = "") ?(lead_items = []) ?(extra_items = [])
    () =
  let dim_line =
    if dim_line = "" then
      Printf.sprintf "  DIM ClaimDatum AS %s = Ctx.Datum" datum_type
    else dim_line
  in
  let uses_lines = if uses = "" then [] else [ "USES " ^ uses; "" ] in
  String.concat "\n"
    ([ "CONTRACT ModuleVestingClaim";
       "TARGET PlutusV3" ]
    @ uses_lines
    @ [ "VALIDATOR Claim";
        "  SPENDING CONTEXT Ctx" ]
    @ List.map (fun item -> "  " ^ item) lead_items
    @ [ dim_line ]
    @ List.map (fun item -> "  " ^ item) extra_items
    @ [ "  REQUIRE TRANSACTION_SIGNED_BY(ClaimDatum.Beneficiary)";
        Printf.sprintf "  REQUIRE Ctx.ValidityEnd %s ClaimDatum.Deadline" comparison;
        "  ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ])

(* The same policy spelled the pre-lane way: an in-source TYPE RECORD and
   the WITH-DATUM decode with opened field names. *)
let with_source comparison =
  String.concat "\n"
    [ "CONTRACT ModuleVestingClaim";
      "TARGET PlutusV3";
      "TYPE VestingDatum AS RECORD";
      "  Beneficiary AS PaymentKeyHash";
      "  Deadline AS PosixTime";
      "END TYPE";
      "VALIDATOR Claim";
      "  SPENDING CONTEXT Ctx";
      "  WITH DATUM AS VestingDatum";
      "    REQUIRE TRANSACTION_SIGNED_BY(Beneficiary)";
      Printf.sprintf "    REQUIRE Ctx.ValidityEnd %s Deadline" comparison;
      "    ACCEPT";
      "  END WITH";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

(* ------------------------------------------------------------------ *)
(* Concrete ScriptContext Data                                         *)

let d_b s = U.B (Bytes.of_string s)
let d_i n = U.I (Z.of_int n)
let d_constr tag fields = U.Constr (Z.of_int tag, fields)

(* Extended = NegInf (Constr 0 []) | Finite (Constr 1 [POSIXTime])
   | PosInf (Constr 2 []). *)
let ext_finite t = d_constr P.Interval.Extended.finite_tag [ d_i t ]
let ext_pos_inf = d_constr P.Interval.Extended.pos_inf_tag []

(* Bound = Constr 0 [Extended, Closure]; Closure = True (Constr 1 []). *)
let bound ext = d_constr P.Interval.Bound.constr_tag [ ext; d_constr 1 [] ]

(* Interval = Constr 0 [LowerBound, UpperBound]. *)
let interval upper =
  d_constr P.Interval.constr_tag
    [ bound (ext_finite 0); upper ]

(* The mined VestingDatumV1 shape: Constr 0 [beneficiary : bytes;
   deadline : int]. *)
let datum ~beneficiary ~deadline = d_constr 0 [ d_b beneficiary; d_i deadline ]

let spending_script_info d =
  d_constr P.ScriptInfo.spending_tag
    [ d_constr 0 [ d_b (String.make 32 't'); d_i 0 ]; d_constr 0 [ d ] ]

let base_context ~signatories =
  Sc.to_script_context_data ~signatories ~validity_lower:0
    (Sc.Spending
       { tx_id = "ad-dim-tx-id";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "" })

let with_datum d ctx =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; spending_script_info d ])
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let with_validity upper ctx =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) -> (
      match txinfo with
      | U.Constr (t, fields) when List.length fields = 16 ->
          let fields' =
            List.mapi
              (fun i f -> if i = P.TxInfo.valid_range then interval upper else f)
              fields
          in
          U.Constr (tag, [ U.Constr (t, fields'); redeemer; script_info ])
      | _ -> assert_failure "expected 16-field TxInfo")
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let ctx_of ~signatories ~datum ~upper =
  base_context ~signatories |> with_validity upper |> with_datum datum

(* ------------------------------------------------------------------ *)
(* Compile / evaluate helpers                                          *)

let compile_artifacts ~label source =
  let outcome = Canonical.compile_source ~filename:"ad_dim.abas" source in
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) -> arts
  | _ ->
      let text =
        String.concat "; " (List.map Diagnostic.to_string outcome.diagnostics)
      in
      assert_failure (label ^ ": expected compile artifacts; diags=[" ^ text ^ "]")

let assert_accept ~label arts ctx =
  assert_bool (label ^ ": expected accept")
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx))

let assert_reject ~label arts ctx =
  assert_bool (label ^ ": expected reject")
    (Eval.is_failure (Eval.evaluate_validator_with_data arts ctx))

let check_error ~label source =
  match Parser.parse ~filename:"ad_dim.abas" source with
  | Error error -> assert_failure (label ^ ": parse refused: " ^ error.code)
  | Ok program -> (
      match Check.check program with
      | Ok _contract -> assert_failure (label ^ ": check unexpectedly accepted")
      | Error error -> error)

let expect_located_check_error ~label ~code ~line ~column source =
  let error = check_error ~label source in
  assert_equal ~msg:(label ^ ": code") ~printer:(fun s -> s) code error.code;
  assert_equal ~msg:(label ^ ": line") ~printer:string_of_int line
    error.span.start.line;
  assert_equal ~msg:(label ^ ": column") ~printer:string_of_int column
    error.span.start.column

(* ------------------------------------------------------------------ *)
(* Value-level semantics (the lowered field reads on concrete datums)  *)

let test_value_level_signer_leg _ =
  let arts = compile_artifacts ~label:"signer leg" (module_source ()) in
  let good_datum = datum ~beneficiary:owner ~deadline:close_ms in
  (* Owner signs, the validity window closes at the deadline (eff 9000,
     non-strict fence through): accept. *)
  assert_accept ~label:"owner-signed/fence-passed" arts
    (ctx_of ~signatories:[ owner ] ~datum:good_datum
       ~upper:(bound (ext_finite close_ms)));
  (* The beneficiary is not among the signatories: reject (the leg reads
     field 0 of the datum — the bytes decode). *)
  assert_reject ~label:"other-signed" arts
    (ctx_of ~signatories:[ other_party ] ~datum:good_datum
       ~upper:(bound (ext_finite close_ms)));
  (* No signatories at all: reject. *)
  assert_reject ~label:"empty-signers" arts
    (ctx_of ~signatories:[] ~datum:good_datum
       ~upper:(bound (ext_finite close_ms)))

let test_value_level_fence_leg _ =
  let arts = compile_artifacts ~label:"fence leg" (module_source ()) in
  let good_datum = datum ~beneficiary:owner ~deadline:close_ms in
  let ctx upper = ctx_of ~signatories:[ owner ] ~datum:good_datum ~upper in
  (* Boundary ticks of the non-strict fence `ValidityEnd <= Deadline`
     (closed upper t -> effective t): accept through the deadline, reject
     the tick after. *)
  assert_accept ~label:"upper = deadline - 1" arts
    (ctx (bound (ext_finite (close_ms - 1))));
  assert_accept ~label:"upper = deadline (<= through)" arts
    (ctx (bound (ext_finite close_ms)));
  assert_reject ~label:"upper = deadline + 1" arts
    (ctx (bound (ext_finite (close_ms + 1))));
  (* Infinite upper bound: any fence demanding a finite upper bound is
     FALSE — fail closed (the lane T-A law), never wall-clock. *)
  assert_reject ~label:"PosInf upper" arts (ctx (bound ext_pos_inf));
  (* The fence reads field 1 — the INTEGER decode — so the deadline value
     moves the boundary: a later datum deadline accepts a window that
     rejects the smaller one. *)
  let late = datum ~beneficiary:owner ~deadline:(close_ms + 10) in
  assert_accept ~label:"late deadline at close_ms upper" arts
    (ctx_of ~signatories:[ owner ] ~datum:late
       ~upper:(bound (ext_finite close_ms)))

let test_value_level_positional_shape _ =
  let arts = compile_artifacts ~label:"positional shape" (module_source ()) in
  let ctx datum upper =
    ctx_of ~signatories:[ owner ] ~datum ~upper
  in
  (* Wrong constructor tag: the decode refuses the shape (fail closed). *)
  assert_reject ~label:"tag-1 datum" arts
    (ctx (d_constr 1 [ d_b owner; d_i close_ms ])
       (bound (ext_finite close_ms)));
  (* Positionally swapped fields (integer at 0, bytes at 1): the field
     decodes refuse the wrong-typed shapes (fail closed) — the reads are
     positional, never name-guided. *)
  assert_reject ~label:"swapped fields" arts
    (ctx (d_constr 0 [ d_i close_ms; d_b owner ])
       (bound (ext_finite close_ms)))

(* The rewrite lands on the WITH shape: the module-DIM program and the
   in-source TYPE RECORD + WITH DATUM spelling decide every concrete case
   identically. *)
let test_equivalence_with_with_datum _ =
  let module_arts = compile_artifacts ~label:"module form" (module_source ()) in
  let with_arts = compile_artifacts ~label:"with form" (with_source "<=") in
  let good_datum = datum ~beneficiary:owner ~deadline:close_ms in
  List.iter
    (fun (label, expect_accept, ctx) ->
      let module_accept =
        Eval.is_unit_success (Eval.evaluate_validator_with_data module_arts ctx)
      in
      let with_accept =
        Eval.is_unit_success (Eval.evaluate_validator_with_data with_arts ctx)
      in
      assert_bool
        (Printf.sprintf "%s: module form and WITH form disagree (%b vs %b)"
           label module_accept with_accept)
        (Bool.equal module_accept with_accept);
      assert_bool
        (Printf.sprintf "%s: expected %s" label
           (if expect_accept then "accept" else "reject"))
        (Bool.equal module_accept expect_accept))
    [ "owner-signed/pass", true,
      ctx_of ~signatories:[ owner ] ~datum:good_datum
        ~upper:(bound (ext_finite close_ms));
      "other-signed", false,
      ctx_of ~signatories:[ other_party ] ~datum:good_datum
        ~upper:(bound (ext_finite close_ms));
      "past-fence", false,
      ctx_of ~signatories:[ owner ] ~datum:good_datum
        ~upper:(bound (ext_finite (close_ms + 5))) ];
  (* The strict fence discriminates the boundary tick in BOTH spellings:
     at the deadline itself (eff 9000) strict `<` rejects where `<=`
     accepted above. *)
  let strict_module =
    compile_artifacts ~label:"strict module" (module_source ~comparison:"<" ())
  in
  let strict_with = compile_artifacts ~label:"strict with" (with_source "<") in
  let at_bound =
    ctx_of ~signatories:[ owner ] ~datum:good_datum
      ~upper:(bound (ext_finite close_ms))
  in
  assert_reject ~label:"strict module at bound" strict_module at_bound;
  assert_reject ~label:"strict with at bound" strict_with at_bound

(* ------------------------------------------------------------------ *)
(* WP2 (lane 50 r3): the appended DIM constructors resolve and check.
   One check-positive per (USES module, DIM type, legs) triple, plus the
   E2218 cell for the shared-name collision (CU-210's Helios fields are
   not in the CU-138 EscrowDatum record — one spelling, one shape). *)

let wp2_source ~uses ~datum_type ~dim legs =
  String.concat "\n"
    ([ "CONTRACT T";
       "TARGET PlutusV3";
       "USES " ^ uses;
       "VALIDATOR V";
       "  SPENDING CONTEXT Ctx";
       Printf.sprintf "  DIM %s AS %s = Ctx.Datum" dim datum_type ]
    @ List.map (fun leg -> "  " ^ leg) legs
    @ [ "END VALIDATOR";
        "END CONTRACT";
        "" ])

let test_wp2_authored_dims_check _ =
  let check_ok ~label ~uses ~datum_type ~dim legs =
    let source = wp2_source ~uses ~datum_type ~dim legs in
    let program =
      match Parser.parse ~filename:"ad_dim.abas" source with
      | Ok program -> program
      | Error error -> assert_failure (label ^ ": parse refused: " ^ error.code)
    in
    match Check.check program with
    | Error error ->
        assert_failure
          (label ^ ": check refused: " ^ Syntax.error_to_string error)
    | Ok _ -> ()
  in
  check_ok ~label:"CU-212 TwoPartyEscrowDatum" ~uses:"TwoPartyEscrowDatumV1"
    ~datum_type:"TwoPartyEscrowDatum" ~dim:"EscrowState"
    [ "REQUIRE EscrowState.Buyer IN Ctx.Signers";
      "REQUIRE Ctx.ValidityStart > EscrowState.Deadline";
      "ACCEPT" ];
  check_ok ~label:"CU-138 EscrowDatum" ~uses:"EscrowDatumV1"
    ~datum_type:"EscrowDatum" ~dim:"DepositDatum"
    [ "REQUIRE DepositDatum.Contributor IN Ctx.Signers";
      "REQUIRE Ctx.ValidityStart >= DepositDatum.Deadline";
      "ACCEPT" ];
  check_ok ~label:"CU-117 VestingParams" ~uses:"VestingParamsV1"
    ~datum_type:"VestingParams" ~dim:"VestingDatum"
    [ "REQUIRE VestingDatum.Source IN Ctx.Signers";
      "REQUIRE Ctx.ValidityStart >= VestingDatum.Deadline";
      "ACCEPT" ];
  check_ok ~label:"CU-057 FluidSwapDatum" ~uses:"FluidSwapDatumV1"
    ~datum_type:"FluidSwapDatum" ~dim:"SwapTerms"
    [ "REQUIRE SwapTerms.OwnerAdaPubkeyHash IN Ctx.Signers";
      "REQUIRE Ctx.ValidityStart > SwapTerms.Deadline";
      "ACCEPT" ];
  check_ok ~label:"CU-147 IDState" ~uses:"IDStateV1" ~datum_type:"IDState"
    ~dim:"CredentialDatum"
    [ "REQUIRE CredentialDatum.HolderAddress IN Ctx.Signers"; "ACCEPT" ];
  check_ok ~label:"CU-232 SignerDatum" ~uses:"SignerDatumV1"
    ~datum_type:"SignerDatum" ~dim:"SpendDatum"
    [ "REQUIRE SpendDatum.RequiredSigner IN Ctx.Signers"; "ACCEPT" ];
  check_ok ~label:"CU-025 PaymentSplitterDatum" ~uses:"PaymentSplitterDatumV1"
    ~datum_type:"PaymentSplitterDatum" ~dim:"SplitDatum" [ "ACCEPT" ];
  check_ok ~label:"CU-022 HtlcConfig" ~uses:"HtlcConfigV1"
    ~datum_type:"HtlcConfig" ~dim:"Config"
    [ "REQUIRE Config.Committer IN Ctx.Signers";
      "REQUIRE Ctx.ValidityStart >= Config.Timeout";
      "ACCEPT" ];
  check_ok ~label:"CU-030 PartiesDatum" ~uses:"PartiesDatumV1"
    ~datum_type:"PartiesDatum" ~dim:"Parties"
    [ "REQUIRE Parties.Recipient IN Ctx.Signers"; "ACCEPT" ];
  (* The shared EscrowDatum name carries only the CU-138 record: CU-210's
     Helios field is unknown there (located E2218 at the field). *)
  let helios_read =
    wp2_source ~uses:"EscrowDatumV1" ~datum_type:"EscrowDatum"
      ~dim:"EscrowState"
      [ "REQUIRE EscrowState.BeneficiaryPkh IN Ctx.Signers"; "ACCEPT" ]
  in
  expect_located_check_error ~label:"E2218 Helios field not in EscrowDatum"
    ~code:"ABAS-E2218" ~line:7 ~column:23 helios_read

(* ------------------------------------------------------------------ *)
(* Check-positive: the synthesized record is the declared type         *)

let test_check_positive_synth_record _ =
  let source = module_source () in
  let program =
    match Parser.parse ~filename:"ad_dim.abas" source with
    | Ok program -> program
    | Error error -> assert_failure ("parse refused: " ^ error.code)
  in
  match Check.check program with
  | Error error -> assert_failure ("check refused: " ^ Syntax.error_to_string error)
  | Ok contract -> (
      let named name =
        List.exists
          (function
            | Core.Record_declaration record ->
                String.equal (String.lowercase_ascii record.Core.record_name)
                  (String.lowercase_ascii name)
            | _ -> false)
          contract.Core.type_declarations
      in
      assert_bool "the synthesized VestingDatum record is declared" (named "VestingDatum");
      match contract.Core.validators with
      | [ validator ] -> (
          (* The body is the WITH-DATUM shape: the decode wraps the legs. *)
          match validator.Core.body with
          | [ { Core.node = Core.With_as (_, Core.Record reference, inner); _ } ] ->
              assert_equal ~msg:"decoded record name" ~printer:(fun s -> s)
                "VestingDatum" reference.Core.name;
              let rec count_requires = function
                | [] -> 0
                | { Core.node = Core.Require _; _ } :: rest -> 1 + count_requires rest
                | _ :: rest -> count_requires rest
              in
              assert_equal ~msg:"with-body legs" 2 (count_requires inner)
          | _ -> assert_failure "validator body is not the WITH-DATUM shape")
      | validators ->
          assert_failure
            (Printf.sprintf "expected one validator, got %d" (List.length validators)))

(* ------------------------------------------------------------------ *)
(* Located diagnostics                                                 *)

let test_located_module_refusals _ =
  (* E2285 — the USES line names a module the mined set does not carry;
     located at the USES spelling (line 3, column 6). *)
  expect_located_check_error ~label:"E2285 unmined module" ~code:"ABAS-E2285"
    ~line:3 ~column:6
    (module_source ~uses:"NoSuchModuleV1" ());
  (* E2287 — a mined module that does not declare the type; located at the
     DIM's type position (line 7, column 21). *)
  expect_located_check_error ~label:"E2287 type undeclared" ~code:"ABAS-E2287"
    ~line:7 ~column:21
    (module_source ~uses:"MarketplaceDatumV1" ());
  (* E2201 — no USES line at all: the type is simply unknown (the
     pre-existing diagnostic, unchanged). *)
  expect_located_check_error ~label:"E2201 no uses" ~code:"ABAS-E2201" ~line:5
    ~column:21
    (module_source ~uses:"" ());
  (* E2218 — an unknown field of the synthesized record; located at the
     field spelling. The legs below put it on line 9 column 37. *)
  let unknown_field =
    module_source ~extra_items:
      [ "REQUIRE TRANSACTION_SIGNED_BY(ClaimDatum.Nosuch)" ] ()
  in
  expect_located_check_error ~label:"E2218 unknown field" ~code:"ABAS-E2218"
    ~line:8 ~column:44 unknown_field

let test_located_shape_refusals _ =
  (* E2286 — mined but shape-unrecorded (FactoryDatumV1 carries no unit
     record's field list); located at the USES spelling. *)
  expect_located_check_error ~label:"E2286 shape-unrecorded" ~code:"ABAS-E2286"
    ~line:3 ~column:6
    (module_source ~uses:"FactoryDatumV1" ~datum_type:"FactoryDatum" ());
  (* E2289 — the declared constructor's recorded tag is not 0; located at
     the DIM's type position. *)
  expect_located_check_error ~label:"E2289 nonzero tag" ~code:"ABAS-E2289"
    ~line:7 ~column:21
    (module_source ~uses:"CfdOracleStateV1"
       ~datum_type:"Cfd_Oracle_State_Awaiting_Counterparty_Margin" ());
  (* E2288 — a recorded field type outside the decode surface
     (CrowdfundDatumV1.wallets is a list); located at the DIM's type
     position, naming the field and its recorded type. *)
  let error =
    check_error ~label:"E2288 field type"
      (module_source ~uses:"CrowdfundDatumV1" ~datum_type:"CrowdfundDatum" ())
  in
  assert_equal ~msg:"E2288: code" ~printer:(fun s -> s) "ABAS-E2288" error.code;
  assert_bool
    ("E2288: message names the field: " ^ error.message)
    (contains ~needle:"wallets" error.message)

let test_gate_keeps_unlowered_shapes _ =
  (* The sharpened ABAS-E2279 gate: a builtin-typed initializer. *)
  expect_located_check_error ~label:"E2279 builtin init" ~code:"ABAS-E2279"
    ~line:7 ~column:3
    (module_source ~dim_line:"  DIM Fee AS INT = 3" ());
  (* A source-declared RECORD type keeps the existing spellings and the
     gate (the module set is for USES-module types). *)
  let source_record =
    String.concat "\n"
      [ "CONTRACT T";
        "TARGET PlutusV3";
        "TYPE Local AS RECORD";
        "  Owner AS PaymentKeyHash";
        "END TYPE";
        "USES VestingDatumV1";
        "VALIDATOR V";
        "  SPENDING CONTEXT Ctx";
        "  DIM X AS Local = Ctx.Datum";
        "  ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  expect_located_check_error ~label:"E2279 source record" ~code:"ABAS-E2279"
    ~line:9 ~column:3 source_record;
  (* A non-datum initializer over a module type: the gate, at the DIM. *)
  expect_located_check_error ~label:"E2279 non-datum init" ~code:"ABAS-E2279"
    ~line:7 ~column:3
    (module_source ~dim_line:"  DIM ClaimDatum AS VestingDatum = 3" ());
  (* A datum DIM that is not the first body item: the gate (the decoded
     scope of the sanctioned form starts at the first body item). *)
  expect_located_check_error ~label:"E2279 non-first datum DIM"
    ~code:"ABAS-E2279" ~line:8 ~column:3
    (module_source
       ~dim_line:"  DIM ClaimDatum AS VestingDatum = Ctx.Datum"
       ~extra_items:[ "DIM Other AS INT = 3" ] ());
  (* A datum DIM that is not the first body item: the gate, at the DIM
     (the decoded scope of the sanctioned form starts at the first body
     item). The DIM sits on line 8 here. *)
  expect_located_check_error ~label:"E2279 datum DIM after a leg"
    ~code:"ABAS-E2279" ~line:8 ~column:3
    (module_source ~lead_items:[ "REQUIRE 1 < 2" ] ());
  (* No CONTEXT purpose line: the type still resolves through the USES
     module, so the module-aware gate classifies the shape (the decode
     needs the purpose line's context), located at the DIM. *)
  let no_context =
    String.concat "\n"
      [ "CONTRACT T";
        "TARGET PlutusV3";
        "USES VestingDatumV1";
        "VALIDATOR V SPENDING";
        "  DIM X AS VestingDatum = Ctx.Datum";
        "  ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  expect_located_check_error ~label:"no context line" ~code:"ABAS-E2279" ~line:5
    ~column:3 no_context

(* Lane 50 (A2, W2): a scalar DIM whose initializer has the wrong scalar
   type is a type error (ABAS-E2206, the legacy ABAS-COERCE no-coercion law),
   not the ABAS-E2279 datum-shape gate. Matching scalars, module types, and
   datum reads keep the gate (pinned in the gate test above). *)
let test_scalar_dim_mismatch_is_coercion_error _ =
  let error =
    check_error ~label:"E2206 scalar mismatch"
      (module_source ~dim_line:"  DIM Flag AS Bool = 5" ())
  in
  assert_equal ~msg:"E2206: code" ~printer:(fun s -> s) "ABAS-E2206" error.code;
  assert_equal ~msg:"E2206: line" 7 error.span.start.line;
  assert_equal ~msg:"E2206: column" 3 error.span.start.column;
  assert_equal ~msg:"E2206: exact message"
    "DIM Flag declares Boolean but the initializer has type Integer — no \
     implicit coercion"
    error.message

(* ------------------------------------------------------------------ *)
(* Merge law for two validators DIMming one datum spelling (fix round)  *)

(* Two validators DIMming the SAME type spelling resolve through the same
   first-hit USES module, so their synthesized records always carry the
   same mined fields; the records differ only in per-validator spans. The
   merge compares shape-relevant fields only (record name spelling and the
   ordered field spellings/types — never spans), so the second same-shape
   DIM merges as one declaration instead of refusing ABAS-E2213 with the
   old false "different mined shapes" message. A genuinely different
   mined shape under one spelling-key is unreachable by the resolution
   law (one spelling-key hits one module+constructor), and the merge
   stays fail-closed for it by construction (any field difference
   refuses). The live refusal left to the merge is the case-colliding
   spelling pair — the surface's own duplicate/case-folded law. *)
let two_validator_source ~second_dim_type =
  String.concat "\n"
    [ "CONTRACT TwoDim";
      "TARGET PlutusV3";
      "USES VestingDatumV1";
      "VALIDATOR First";
      "  SPENDING CONTEXT Ctx";
      "  DIM ClaimDatum AS VestingDatum = Ctx.Datum";
      "  ACCEPT";
      "END VALIDATOR";
      "VALIDATOR Second";
      "  SPENDING CONTEXT Ctx";
      Printf.sprintf "  DIM ClaimDatum AS %s = Ctx.Datum" second_dim_type;
      "  ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let parse_checked ~label source =
  match Parser.parse ~filename:"ad_dim.abas" source with
  | Error error -> assert_failure (label ^ ": parse refused: " ^ error.code)
  | Ok program -> (
      (* Lane 99 r4 B2: the contract route's check entry admits
         multi-validator contracts (the contract and factory routes decide
         them downstream); plain [Check.check] refuses them with E2401. *)
      match Check.check ~skip_single_validator_rule:true program with
      | Error error -> Error error
      | Ok contract -> Ok contract)

let check_error_contract ~label source =
  match Parser.parse ~filename:"ad_dim.abas" source with
  | Error error -> assert_failure (label ^ ": parse refused: " ^ error.code)
  | Ok program -> (
      match Check.check ~skip_single_validator_rule:true program with
      | Ok _contract -> assert_failure (label ^ ": check unexpectedly accepted")
      | Error error -> error)

let test_merge_same_shape_second_dim_accepted _ =
  match parse_checked ~label:"same-shape merge" (two_validator_source ~second_dim_type:"VestingDatum") with
  | Error error ->
      assert_failure
        ("same-shape second DIM refused: " ^ Syntax.error_to_string error)
  | Ok contract -> (
      let vesting_records =
        List.filter
          (function
            | Core.Record_declaration record ->
                String.equal (String.lowercase_ascii record.Core.record_name)
                  "vestingdatum"
            | _ -> false)
          contract.Core.type_declarations
      in
      (* The two shape-identical injections merged as ONE declaration. *)
      assert_equal ~msg:"one merged record" 1 (List.length vesting_records);
      assert_equal ~msg:"two validators" 2
        (List.length contract.Core.validators);
      (* Both validators lowered to the WITH-DATUM shape over the merged
         record. *)
      List.iter
        (fun validator ->
          match validator.Core.body with
          | [ { Core.node = Core.With_as (_, Core.Record reference, _); _ } ] ->
              assert_equal ~msg:"decoded record name" ~printer:(fun s -> s)
                "VestingDatum" reference.Core.name
          | _ -> assert_failure "validator body is not the WITH-DATUM shape")
        contract.Core.validators)

let test_merge_case_folded_spelling_refuses _ =
  (* The one live merge refusal: two spellings colliding case-insensitively
     synthesize two case-folded-equal type names — the surface's own
     duplicate-type law, at the second DIM's type position (11:21). *)
  let error =
    check_error_contract ~label:"E2213 case-folded DIM type"
      (two_validator_source ~second_dim_type:"VESTINGDATUM")
  in
  assert_equal ~msg:"E2213: code" ~printer:(fun s -> s) "ABAS-E2213" error.code;
  assert_equal ~msg:"E2213: line" ~printer:string_of_int 11 error.span.start.line;
  assert_equal ~msg:"E2213: column" ~printer:string_of_int 21
    error.span.start.column;
  assert_bool
    ("E2213: message names the collision law: " ^ error.message)
    (contains ~needle:"case-insensitively" error.message
    && contains ~needle:"one case-folded name carries one declaration"
         error.message)

(* Lane 99 r5 N2: plain [Check.check] reports the same E2213 at the same
   span before the multi-validator E2401 — the merge refusal fires first.
   The contract-route pin above stays (that entry skips the
   single-validator rule downstream). *)
let test_merge_case_folded_plain_check_reports_e2213 _ =
  match
    Parser.parse ~filename:"ad_dim.abas"
      (two_validator_source ~second_dim_type:"VESTINGDATUM")
  with
  | Error error ->
      assert_failure ("plain E2213: parse refused: " ^ error.code)
  | Ok program -> (
      match Check.check program with
      | Ok _contract ->
          assert_failure "plain E2213: plain check unexpectedly accepted"
      | Error error ->
          assert_equal ~msg:"plain E2213: code" ~printer:(fun s -> s)
            "ABAS-E2213" error.code;
          assert_equal ~msg:"plain E2213: line" ~printer:string_of_int 11
            error.span.start.line;
          assert_equal ~msg:"plain E2213: column" ~printer:string_of_int 21
            error.span.start.column;
          assert_bool
            ("plain E2213: message names the collision law: " ^ error.message)
            (contains ~needle:"case-insensitively" error.message
            && contains ~needle:"one case-folded name carries one declaration"
                 error.message))

(* Lane 99 r4 B2: the decided check == compile law — plain [Check.check]
   (like plain [compile]) refuses every multi-validator contract with the
   CLI's E2401 diagnostic at the first validator's span. The CLI wraps the
   same triple as [ABAS-LOWER] [ABAS-E2401] (see the contract-route cells
   in evidence); the library error carries the inner triple. *)
let test_multi_validator_plain_check_refuses_e2401 _ =
  match
    Parser.parse ~filename:"ad_dim.abas"
      (two_validator_source ~second_dim_type:"VestingDatum")
  with
  | Error error -> assert_failure ("multi E2401: parse refused: " ^ error.code)
  | Ok program -> (
      match Check.check program with
      | Ok _contract ->
          assert_failure "multi E2401: plain check unexpectedly accepted"
      | Error error ->
          assert_equal ~msg:"E2401: code" ~printer:(fun s -> s) "ABAS-E2401"
            error.code;
          assert_equal ~msg:"E2401: line" 4 error.span.start.line;
          assert_equal ~msg:"E2401: column" 1 error.span.start.column;
          assert_equal ~msg:"E2401: exact message" ~printer:(fun s -> s)
            "plain `compile` compiles one validator; contract `TwoDim` \
             declares 2 validators (First, Second): there is no contract \
             route for these validators"
            error.message)

(* ------------------------------------------------------------------ *)

let suite =
  "AD initialized datum-module DIM (ABAS-E2279 gate closure)"
  >::: [
         "value-level signer leg (field 0, bytes)" >::
         test_value_level_signer_leg;
         "value-level fence leg (field 1, integer)" >::
         test_value_level_fence_leg;
         "value-level positional shape (tag + field order)" >::
         test_value_level_positional_shape;
         "equivalence with the WITH-DATUM spelling" >::
         test_equivalence_with_with_datum;
         "check-positive: synthesized record + WITH body" >::
         test_check_positive_synth_record;
         "located module-set refusals" >:: test_located_module_refusals;
         "located shape refusals" >:: test_located_shape_refusals;
         "the gate keeps every unlowered shape" >::
         test_gate_keeps_unlowered_shapes;
         "scalar DIM mismatch is a coercion error, not E2279" >::
         test_scalar_dim_mismatch_is_coercion_error;
         "merge: same-shape same-spelling second DIM accepted" >::
         test_merge_same_shape_second_dim_accepted;
         "merge: case-colliding spelling refuses E2213" >::
         test_merge_case_folded_spelling_refuses;
         "merge: plain check reports E2213 before E2401" >::
         test_merge_case_folded_plain_check_reports_e2213;
         "multi-validator plain check refuses E2401" >::
         test_multi_validator_plain_check_refuses_e2401;
         "WP2 appended DIM constructors resolve and check" >::
         test_wp2_authored_dims_check;
       ]

let () = run_test_tt_main suite
