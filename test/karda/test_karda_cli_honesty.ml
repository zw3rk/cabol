(** Final-review remediation: Refusal boundary + CLI honesty Z-safety.

    - [Surface.compile_located] keeps exact Narrowing / Script_argument codes
      and spans through the private {!Typed_refusal_boundary}.
    - [Karda_cli_honesty] builds Z-safe fixtures (no host-[int] truncation),
      exact four-field FC05 datum, huge-Z fixture construction, and fitted
      evaluation. *)

open OUnit2
open Cabol_karda
open Cabol_backend

module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let pkh name = Cabol_kernel.Types.Pub_key_hash.of_string name

let first_error outcome =
  match
    List.filter
      (fun (d : Diagnostic.t) -> d.Diagnostic.severity = Diagnostic.Error)
      outcome.Compile.diagnostics
  with
  | [ diag ] -> diag
  | [] -> assert_failure "expected one Error diagnostic"
  | _ -> assert_failure "expected exactly one Error diagnostic"

let contains ~sub text =
  let n = String.length sub in
  let m = String.length text in
  let rec loop i =
    i + n <= m && (String.sub text i n = sub || loop (i + 1))
  in
  n = 0 || loop 0

let narrowing_bad =
  "plutus: v3\n\
   ctx: ScriptContext\n\
   s: Spending $ ctx`script\n\
   signed: \"ben\" in signatories\n\
   require[\"x\"] signed"

let script_argument_bad =
  "plutus: v3\n\
   purpose: spending\n\
   datum: _\n\
   redeemer: _\n\
   \n\
   signed: \"ben\" in signatories\n\
   require[\"x\"] signed"

let string_of_primary_span (loc : Diagnostic.loc) =
  Printf.sprintf "line %d, column %d-line %d, column %d" loc.line_start
    loc.col_start loc.line_end loc.col_end

let test_compile_located_narrowing_refusal _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the narrowing surface is retired; the located refusal carries
       KARD-SURFACE-RETIRED instead of the old KARD-E2612 leg diagnostic. *)
    let outcome =
      Surface.compile_located ~path:"honesty-narrowing-bad.karda" narrowing_bad
    in
    assert_equal ~msg:"narrowing located no artifacts" None outcome.Compile.artifacts;
    let diag = first_error outcome in
    assert_equal ~msg:"narrowing located code" "KARD-SURFACE-RETIRED"
      diag.Diagnostic.code;
    assert_bool
      ("narrowing located names the retired shape, got: "
     ^ diag.Diagnostic.message)
      (contains ~sub:"narrowing surface" diag.Diagnostic.message)
  ) else (

    let outcome =
      Surface.compile_located ~path:"honesty-narrowing-bad.karda" narrowing_bad
    in
    assert_equal ~msg:"narrowing located no artifacts" None outcome.Compile.artifacts;
    let diag = first_error outcome in
    assert_equal ~msg:"narrowing located code" "KARD-E2612" diag.Diagnostic.code;
    (match diag.Diagnostic.primary with
     | None -> assert_failure "narrowing located missing primary"
     | Some loc ->
         assert_equal ~msg:"narrowing located span"
           "line 4, column 18-line 4, column 29" (string_of_primary_span loc))
  )


let test_compile_located_script_argument_refusal _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the script-argument surface is retired; the located refusal
       carries KARD-SURFACE-RETIRED instead of the old KARD-E2001 diagnostic. *)
    let outcome =
      Surface.compile_located ~path:"honesty-script-arg-bad.karda"
        script_argument_bad
    in
    assert_equal ~msg:"script_argument located no artifacts" None
      outcome.Compile.artifacts;
    let diag = first_error outcome in
    assert_equal ~msg:"script_argument located code" "KARD-SURFACE-RETIRED"
      diag.Diagnostic.code;
    assert_bool
      ("script_argument located names the retired shape, got: "
     ^ diag.Diagnostic.message)
      (contains ~sub:"script-argument surface" diag.Diagnostic.message)
  ) else (

    let outcome =
      Surface.compile_located ~path:"honesty-script-arg-bad.karda"
        script_argument_bad
    in
    assert_equal ~msg:"script_argument located no artifacts" None
      outcome.Compile.artifacts;
    let diag = first_error outcome in
    assert_equal ~msg:"script_argument located code" "KARD-E2001"
      diag.Diagnostic.code;
    (match diag.Diagnostic.primary with
     | None -> assert_failure "script_argument located missing primary"
     | Some loc ->
         assert_equal ~msg:"script_argument located span"
           "line 6, column 18-line 6, column 29" (string_of_primary_span loc))
  )


let fc01_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let fc05_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   custodian_signed: datum`custodian in tx`signatories\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: beneficiary_signed & unlocked & paid_enough\n\
   claim_action: redeemer`action = \"CLAIM\"\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"

(** R3 (controller decision): the FC01 family port takes the datum-bound route,
    which never reads a probe-only specialization. *)
let fc01_port_source =
  "signed: datum`beneficiary in tx`signatories\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   ok: signed & unlocked\n\
   require[\"vesting claim failed\"] ok"

let general_source =
  if !Surface.retirement_enabled then (

    "purpose: spending\nrequire[\"t\"] tx`validity`from >= 1000"
  ) else (

    "purpose: spending\nrequire[\"t\"] tx`validity`from >= 1000"
  )


(** FAM-1: the FC01/FC05 public sources are retired; [compile_auto] raises
    [Invalid_argument] whose message carries the KARD-SURFACE-RETIRED refusal
    naming the retired shape. *)
let assert_retired ?shape ~path ?fc01_specialization ?fc05_specialization src =
  match
    (try
       Ok
         (Surface.compile_auto ~path ?fc01_specialization ?fc05_specialization
            src)
     with Invalid_argument message -> Error message)
  with
  | Ok _ -> assert_failure (path ^ ": retired route must not compile")
  | Error message ->
      assert_bool (path ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
        (contains ~sub:"KARD-SURFACE-RETIRED" message);
      (match shape with
      | None -> ()
      | Some phrase ->
          assert_bool
            (path ^ ": retirement names the retired shape (" ^ phrase ^ "): "
           ^ message)
            (contains ~sub:phrase message))

(** G2 (class 5): refusal legacy strings name the real problem and the file.
    All cases below still refuse (rc 1, no artifacts); only the text is
    honest. *)
let refusal_string ~path src =
  try
    let outcome = Surface.compile_auto ~path src in
    match outcome.Compile.artifacts with
    | Some _ -> assert_failure (path ^ ": expected refusal, compiled")
    | None ->
        assert_failure
          (path ^ ": expected Invalid_argument, got artifact-less outcome")
  with
  | Invalid_argument message -> message

let g2_or_self_src =
  "unlocked: tx`validity`from >= 1000\n\
   ok: unlocked | unlocked\n\
   require[\"or self\"] ok"

let g2_count_or_src =
  "authorized: [\"mallory\"]\n\
   signed: authorized in tx`signatories\n\
   flags: int' signed\n\
   count: +/ flags\n\
   ok: (count >= 1) | (count >= 1)\n\
   require[\"or count\"] ok"

let g2_no_require_src = "x: 1"
let g2_liteq_src = "ok: 6 = 6\nrequire[\"lit eq\"] ok"
let g2_syntax_src = "ok: 6 =< 6\nrequire[\"t\"] ok"

let assert_g2_retired ~label ~shape ~path src =
  (* FAM-1: a retired source is refused before leg diagnostics run, so the
     old KARD-E2213/KARD-E2304 refusal strings are superseded by
     KARD-SURFACE-RETIRED naming the retired shape. *)
  let message = refusal_string ~path src in
  assert_bool (label ^ " is retired, got: " ^ message)
    (contains ~sub:"KARD-SURFACE-RETIRED" message);
  assert_bool (label ^ " names the retired shape, got: " ^ message)
    (contains ~sub:shape message)

let test_g2_disjunction_names_combination _ =
  if !Surface.retirement_enabled then (

    assert_g2_retired ~label:"or-self" ~shape:"retired canonical array route"
      ~path:"g2-or-self.karda" g2_or_self_src
  ) else (

    assert_equal
      ~msg:"or-self names the disjunction with filename"
      "g2-or-self.karda:KARD-E2213 line 2, column 5-line 2, column 24: \
       disjunction (`|`) of guard legs has no lowering on the canonical route; \
       sequence the legs as separate require[\"msg\"; cond] guards ending 1b \
       (KRD-07)"
      (refusal_string ~path:"g2-or-self.karda" g2_or_self_src)
  )


let test_g2_count_disjunction_names_combination _ =
  if !Surface.retirement_enabled then (

    assert_g2_retired ~label:"count-or" ~shape:"retired canonical array route"
      ~path:"g2-count-or.karda" g2_count_or_src
  ) else (

    assert_equal
      ~msg:"count-or names the disjunction with filename"
      "g2-count-or.karda:KARD-E2213 line 5, column 5-line 5, column 32: \
       disjunction (`|`) of guard legs has no lowering on the canonical route; \
       sequence the legs as separate require[\"msg\"; cond] guards ending 1b \
       (KRD-07)"
      (refusal_string ~path:"g2-count-or.karda" g2_count_or_src)
  )


let test_g2_missing_require_is_actionable _ =
  if !Surface.retirement_enabled then (

    assert_g2_retired ~label:"missing require"
      ~shape:"retired canonical array route" ~path:"g2-no-require.karda"
      g2_no_require_src
  ) else (

    assert_equal
      ~msg:"missing require names the missing guard with filename"
      "g2-no-require.karda:KARD-E2213 line 1, column 1-line 1, column 5: no \
       require guard: the policy states bindings but no condition to enforce; \
       end the policy with require[\"msg\"; cond] and 1b (KRD-07)"
      (refusal_string ~path:"g2-no-require.karda" g2_no_require_src)
  )


let test_g2_scalar_equality_names_route_law _ =
  if !Surface.retirement_enabled then (

    assert_g2_retired ~label:"scalar equality"
      ~shape:"retired canonical array route" ~path:"g2-liteq.karda" g2_liteq_src
  ) else (

    assert_equal
      ~msg:"scalar equality names the route law with filename"
      "g2-liteq.karda:KARD-E2304 line 1, column 5-line 1, column 10: scalar \
       equality is not available on this route; equality needs a bounded \
       Output/Input/Asset vector and a matching scalar"
      (refusal_string ~path:"g2-liteq.karda" g2_liteq_src)
  )


let test_g2_syntax_error_names_file _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: even a malformed retired-route source is retired before parse
       diagnostics run. *)
    assert_g2_retired ~label:"syntax error" ~shape:"not the locked module form"
      ~path:"g2-syntax.karda" g2_syntax_src
  ) else (

    let message = refusal_string ~path:"g2-syntax.karda" g2_syntax_src in
    assert_bool
      ("syntax error names the file, got: " ^ message)
      (String.length message >= String.length "g2-syntax.karda:karda syntax "
      && String.sub message 0 (String.length "g2-syntax.karda:karda syntax ")
         = "g2-syntax.karda:karda syntax ")
  )


let test_probe_only_specialization_predicates _ =
  if !Surface.retirement_enabled then (

    assert_bool "live FC01 consumes fc01 specialization"
      (Karda_cli_honesty.consumes_fc01_specialization fc01_source);
    assert_bool "live FC01 does not consume fc05 specialization"
      (not (Karda_cli_honesty.consumes_fc05_specialization fc01_source));
    assert_bool "live FC05 consumes fc05 specialization"
      (Karda_cli_honesty.consumes_fc05_specialization fc05_source);
    assert_bool "live FC05 does not consume fc01 specialization"
      (not (Karda_cli_honesty.consumes_fc01_specialization fc05_source));
    assert_bool "FC01 port ignores fc01 specialization"
      (not (Karda_cli_honesty.consumes_fc01_specialization fc01_port_source));
    assert_bool "general source ignores fc01 specialization"
      (not (Karda_cli_honesty.consumes_fc01_specialization general_source));
    assert_bool "general source ignores fc05 specialization"
      (not (Karda_cli_honesty.consumes_fc05_specialization general_source))
  ) else (

    assert_bool "live FC01 consumes fc01 specialization"
      (Karda_cli_honesty.consumes_fc01_specialization fc01_source);
    assert_bool "live FC01 does not consume fc05 specialization"
      (not (Karda_cli_honesty.consumes_fc05_specialization fc01_source));
    assert_bool "live FC05 consumes fc05 specialization"
      (Karda_cli_honesty.consumes_fc05_specialization fc05_source);
    assert_bool "live FC05 does not consume fc01 specialization"
      (not (Karda_cli_honesty.consumes_fc01_specialization fc05_source));
    assert_bool "FC01 port ignores fc01 specialization"
      (not (Karda_cli_honesty.consumes_fc01_specialization fc01_port_source));
    assert_bool "general source ignores fc01 specialization"
      (not (Karda_cli_honesty.consumes_fc01_specialization general_source));
    assert_bool "general source ignores fc05 specialization"
      (not (Karda_cli_honesty.consumes_fc05_specialization general_source))
  )


let datum_fields = function
  | U.Constr (tag, fields) when Z.equal tag Z.zero -> fields
  | _ -> assert_failure "expected Constr 0 datum"

let find_datum (ctx : U.data) =
  match ctx with
  | U.Constr (_, [ _txinfo; _redeemer; U.Constr (_, [ _; U.Constr (_, [ datum ]) ]) ])
    -> datum
  | _ -> assert_failure "expected ScriptContext with Just datum"

let find_txinfo (ctx : U.data) =
  match ctx with
  | U.Constr (_, txinfo :: _) -> txinfo
  | _ -> assert_failure "expected ScriptContext Constr [TxInfo; …]"

(** Exact Conway TxInfo field classes matching Sc_fixture.data_txinfo_stub. *)
let assert_conway_txinfo_fields ~label (txinfo : U.data) =
  match txinfo with
  | U.Constr (tag, fields) when Z.equal tag Z.zero ->
      assert_equal ~msg:(label ^ " TxInfo arity") 16 (List.length fields);
      let field i = List.nth fields i in
      let is_list = function U.DataList _ -> true | _ -> false in
      let is_map = function U.Map _ -> true | _ -> false in
      let is_int = function U.I _ -> true | _ -> false in
      let is_bytes = function U.B _ -> true | _ -> false in
      let is_nothing = function
        | U.Constr (t, [])
          when Z.equal t (Z.of_int P.Maybe.nothing_tag) ->
            true
        | _ -> false
      in
      let is_interval = function
        | U.Constr (t, [ _; _ ])
          when Z.equal t (Z.of_int P.Interval.constr_tag) ->
            true
        | _ -> false
      in
      let require i predicate expected =
        assert_bool
          (Printf.sprintf "%s TxInfo field %d: expected %s" label i expected)
          (predicate (field i))
      in
      (* lists at 0,1,5,13; outputs at 2 *)
      require 0 is_list "list";
      require 1 is_list "list";
      require 2 is_list "outputs list";
      require 3 is_int "fee Integer";
      require 4 is_map "mint Map";
      require 5 is_list "list";
      require 6 is_map "wdrl Map";
      require 7 is_interval "valid_range Interval";
      require 8 is_list "signatories list";
      require 9 is_map "redeemers Map";
      require 10 is_map "datums Map";
      require 11 is_bytes "TxId bytes";
      require 12 is_map "votes Map";
      require 13 is_list "list";
      require 14 is_nothing "Nothing";
      require 15 is_nothing "Nothing"
  | _ -> assert_failure (label ^ ": expected Constr 0 TxInfo")

let test_cli_honesty_txinfo_conway_structure _ =
  let fc01 =
    { Fc01_live.beneficiary = pkh "honesty-struct-fc01";
      minimum = Z.of_int 5;
      deadline = Z.of_int 10 }
  in
  let fc05 =
    { Fc05_live.beneficiary = pkh "honesty-struct-ben";
      custodian = pkh "honesty-struct-cus";
      minimum = Z.of_int 5;
      deadline = Z.of_int 10 }
  in
  assert_conway_txinfo_fields ~label:"FC01"
    (find_txinfo
       (Karda_cli_honesty.fixture_data (Karda_cli_honesty.Teaching_fc01 fc01)));
  assert_conway_txinfo_fields ~label:"FC05"
    (find_txinfo
       (Karda_cli_honesty.fixture_data (Karda_cli_honesty.Teaching_fc05 fc05)))

let test_cli_honesty_four_field_fc05_datum _ =
  let spec =
    { Fc05_live.beneficiary = pkh "honesty-ben";
      custodian = pkh "honesty-cus";
      minimum = Z.of_int 5;
      deadline = Z.of_int 10 }
  in
  let route = Karda_cli_honesty.Teaching_fc05 spec in
  let fields = datum_fields (find_datum (Karda_cli_honesty.fixture_data route)) in
  assert_equal ~msg:"FC05 datum arity" 4 (List.length fields);
  (match fields with
   | [ U.B ben; U.B cus; U.I amount; U.I deadline ] ->
       assert_equal ~msg:"FC05 datum beneficiary" "honesty-ben"
         (Bytes.to_string ben);
       assert_equal ~msg:"FC05 datum custodian" "honesty-cus"
         (Bytes.to_string cus);
       assert_equal ~msg:"FC05 datum amount" (Z.of_int 5) amount;
       assert_equal ~msg:"FC05 datum deadline" (Z.of_int 10) deadline
   | _ -> assert_failure "FC05 datum must be [B; B; I; I]")

let test_cli_honesty_huge_z_fixture_no_to_int _ =
  let huge = Z.shift_left Z.one 256 in
  let fc01 =
    { Fc01_live.beneficiary = pkh "honesty-huge-fc01";
      minimum = huge;
      deadline = huge }
  in
  let fc05 =
    { Fc05_live.beneficiary = pkh "honesty-huge-ben";
      custodian = pkh "honesty-huge-cus";
      minimum = huge;
      deadline = huge }
  in
  let fc01_data =
    Karda_cli_honesty.fixture_data (Karda_cli_honesty.Teaching_fc01 fc01)
  in
  let fc05_data =
    Karda_cli_honesty.fixture_data (Karda_cli_honesty.Teaching_fc05 fc05)
  in
  (match datum_fields (find_datum fc01_data) with
   | [ _; U.I amount; U.I deadline ] ->
       assert_equal ~msg:"FC01 huge amount retained" huge amount;
       assert_equal ~msg:"FC01 huge deadline retained" huge deadline
   | _ -> assert_failure "FC01 huge datum shape");
  (match datum_fields (find_datum fc05_data) with
   | [ _; _; U.I amount; U.I deadline ] ->
       assert_equal ~msg:"FC05 huge amount retained" huge amount;
       assert_equal ~msg:"FC05 huge deadline retained" huge deadline
   | _ -> assert_failure "FC05 huge datum shape");
  ignore fc01_data;
  ignore fc05_data

module Eval = Eval_reference

let test_cli_honesty_fitted_evaluation _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the FC01/FC05 public sources are retired, so there is no fitted
       artifact to evaluate; both specializations refuse with
       KARD-SURFACE-RETIRED. *)
    assert_retired ~shape:"retired canonical array route"
      ~path:"honesty-fit-fc01.karda"
      ~fc01_specialization:
        { Fc01_live.beneficiary = pkh "honesty-fit-ben";
          minimum = Z.of_int 5;
          deadline = Z.of_int 10 }
      fc01_source;
    assert_retired ~shape:"retired canonical array route"
      ~path:"honesty-fit-fc05.karda"
      ~fc05_specialization:
        { Fc05_live.beneficiary = pkh "honesty-fit-ben";
          custodian = pkh "honesty-fit-cus";
          minimum = Z.of_int 5;
          deadline = Z.of_int 10 }
      fc05_source
  ) else (

    let spec =
      { Fc01_live.beneficiary = pkh "honesty-fit-ben";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    let outcome =
      Surface.compile_auto ~path:"honesty-fit-fc01.karda"
        ~fc01_specialization:spec fc01_source
    in
    let artifact =
      match outcome.Compile.artifacts with
      | Some a -> a
      | None -> assert_failure "fitted FC01 missing artifacts"
    in
    let route = Karda_cli_honesty.Teaching_fc01 spec in
    let result = Karda_cli_honesty.evaluate_artifact route artifact in
    assert_bool "fitted FC01 teaching fixture accepts"
      (Eval.is_unit_success result);
    let fc05_spec =
      { Fc05_live.beneficiary = pkh "honesty-fit-ben";
        custodian = pkh "honesty-fit-cus";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    let fc05_out =
      Surface.compile_auto ~path:"honesty-fit-fc05.karda"
        ~fc05_specialization:fc05_spec fc05_source
    in
    let fc05_art =
      match fc05_out.Compile.artifacts with
      | Some a -> a
      | None -> assert_failure "fitted FC05 missing artifacts"
    in
    let fc05_route = Karda_cli_honesty.Teaching_fc05 fc05_spec in
    let fc05_result = Karda_cli_honesty.evaluate_artifact fc05_route fc05_art in
    assert_bool "fitted FC05 teaching fixture accepts"
      (Eval.is_unit_success fc05_result)
  )


let suite =
  "karda-cli-honesty-remediation"
  >::: [ "compile_located Narrowing refusal code/span"
         >:: test_compile_located_narrowing_refusal;
         "compile_located Script_argument refusal code/span"
         >:: test_compile_located_script_argument_refusal;
         "FC01/FC05 Conway TxInfo 16-field structure"
         >:: test_cli_honesty_txinfo_conway_structure;
         "FC05 four-field teaching datum" >:: test_cli_honesty_four_field_fc05_datum;
         "huge-Z fixtures retain Z without host int truncation"
         >:: test_cli_honesty_huge_z_fixture_no_to_int;
         "fitted retained-artifact evaluation"
         >:: test_cli_honesty_fitted_evaluation;
         "probe-only specialization predicates"
         >:: test_probe_only_specialization_predicates;
         "G2 disjunction names combination"
         >:: test_g2_disjunction_names_combination;
         "G2 count disjunction names combination"
         >:: test_g2_count_disjunction_names_combination;
         "G2 missing require is actionable"
         >:: test_g2_missing_require_is_actionable;
         "G2 scalar equality names route law"
         >:: test_g2_scalar_equality_names_route_law;
         "G2 syntax error names file" >:: test_g2_syntax_error_names_file ]

let () = run_test_tt_main suite
