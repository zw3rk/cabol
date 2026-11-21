(** Generic Array-IR layout validation and live minting-idiom fusion.

    Proves {!Typed.validate_checked_program_layout} ignores binding names and
    that {!Array_live} fuses by typed idiom (not FC04 markers or Family_policy). *)

open OUnit2
open Cabol_karda
open Cabol_backend

module S = Syntax
module T = Typed
module I = Array_ir

let authority_txid_hex = String.make 64 '1'
let alt_authority_txid_hex = String.make 64 '2'

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

(** FAM-1 note: the decoded fixtures that drove the retired eval
    vectors are gone; the hex literals stay in the sources above. *)

let minting_schema () =
  match T.minting_array_schema ~guard_id:"array-live-test" () with
  | Ok schema -> schema
  | Error e -> assert_failure (T.string_of_schema_error e)

let check src =
  match S.parse src with
  | Error e -> assert_failure (S.string_of_parse_error e)
  | Ok program -> (
      match T.check_program ~schema:(minting_schema ()) program with
      | Ok checked -> checked
      | Error e -> assert_failure (T.string_of_error e))

let minting_program ~txid ~index_line ~body_tail =
  Printf.sprintf
    "by_txid: tx`inputs`txid = \"%s\"\n\
     by_index: tx`inputs`index = %s\n\
     authority_matches: by_txid & by_index\n\
     authority_once: (+/ int' authority_matches) = 1\n\
     under_current: tx`mint`policy = script_info`current_policy\n\
     current_asset_count: (+/ int' under_current) = 1\n\
     selected_qty: tx`mint`quantity where under_current\n\
     current_quantity: +/ selected_qty\n\
     mint_exactly_one: current_asset_count & (current_quantity = 1)\n\
     %s"
    txid index_line body_tail

let canonical_src =
  minting_program ~txid:authority_txid_hex ~index_line:"0"
    ~body_tail:
      "ok: authority_once & mint_exactly_one\n\
       require[\"one-shot mint\"] ok\n"

(** Renamed bindings, reordered conjuncts — same typed ops. *)
let renamed_src =
  "t: tx`inputs`txid = \"" ^ authority_txid_hex
  ^ "\"\n\
   i: tx`inputs`index = 0\n\
   m: t & i\n\
   auth_ok: (+/ int' m) = 1\n\
   u: script_info`current_policy = tx`mint`policy\n\
   n_assets: (+/ int' u) = 1\n\
   q: +/ (tx`mint`quantity where u)\n\
   mint_ok: (q = 1) & n_assets\n\
   require[\"one-shot mint\"] auth_ok & mint_ok\n"

let mint_only_src =
  "under_current: tx`mint`policy = script_info`current_policy\n\
   current_asset_count: (+/ int' under_current) = 1\n\
   selected_qty: tx`mint`quantity where under_current\n\
   current_quantity: +/ selected_qty\n\
   mint_exactly_one: current_asset_count & (current_quantity = 1)\n\
   require[\"mint under current\"] mint_exactly_one\n"

let authority_only_src =
  if !Surface.retirement_enabled then (

    "by_txid: tx`inputs`txid = \"" ^ authority_txid_hex
    ^ "\"\n\
     by_index: tx`inputs`index = 0\n\
     authority_matches: by_txid & by_index\n\
     authority_once: (+/ int' authority_matches) = 1\n\
     require[\"authority once\"] authority_once\n"
  ) else (

    "by_txid: tx`inputs`txid = \"" ^ authority_txid_hex
    ^ "\"\n\
     by_index: tx`inputs`index = 0\n\
     authority_matches: by_txid & by_index\n\
     authority_once: (+/ int' authority_matches) = 1\n\
     require[\"authority once\"] authority_once\n"
  )


(** FAM-1 note: the eval contexts, the success-path compile helper, and
    the old code-pinning refusal helper that drove the retired public
    route are gone. *)

(** FAM-1: the sources below drive the retired canonical array route, so
    each now refuses with KARD-SURFACE-RETIRED. *)
let assert_public_retired ~label ~line src =
  let out = Surface.compile_located ~path:label src in
  assert_equal ~msg:(label ^ ": no artifacts") None out.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diagnostic.t) -> d.Diagnostic.severity = Diagnostic.Error)
      out.diagnostics
  in
  (match errors with
   | [ diag ] ->
       assert_equal ~msg:(label ^ ": code") "KARD-SURFACE-RETIRED"
         diag.Diagnostic.code;
       assert_bool (label ^ ": names the retired canonical array route")
         (includes
            (Diagnostic.to_string diag)
            "retired canonical array route");
       (match diag.Diagnostic.primary with
        | None -> assert_failure (label ^ ": missing primary")
        | Some loc ->
            assert_equal ~msg:(label ^ ": line") line
              loc.Diagnostic.line_start)
   | _ ->
       assert_failure
         (label ^ ": expected one Error, got "
         ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics)))

let layout_ok checked =
  match T.validate_checked_program_layout checked with
  | Ok () -> ()
  | Error e -> assert_failure (T.string_of_error e)

let layout_err ~code checked =
  match T.validate_checked_program_layout checked with
  | Ok () -> assert_failure ("expected " ^ code)
  | Error e -> assert_equal ~msg:"layout code" code e.T.code

(* ---- layout validator -------------------------------------------------- *)

let current_policy_hex = "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"

let decode_hex hex =
  match Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex " ^ hex)

let current_policy = decode_hex current_policy_hex

let test_layout_accepts_arbitrary_names _ =
  layout_ok (check canonical_src);
  layout_ok (check renamed_src);
  let with_count_name =
    "count: (+/ int' (tx`inputs`txid = \"" ^ authority_txid_hex
    ^ "\" & tx`inputs`index = 0)) = 1\n\
       under: tx`mint`policy = script_info`current_policy\n\
       n: (+/ int' under) = 1\n\
       q: +/ (tx`mint`quantity where under)\n\
       mint: n & (q = 1)\n\
       require[\"x\"] count & mint\n"
  in
  layout_ok (check with_count_name);
  let with_authorized_name =
    "authorized: (+/ int' (tx`inputs`txid = \"" ^ authority_txid_hex
    ^ "\" & tx`inputs`index = 0)) = 1\n\
       under: tx`mint`policy = script_info`current_policy\n\
       n: (+/ int' under) = 1\n\
       q: +/ (tx`mint`quantity where under)\n\
       mint: n & (q = 1)\n\
       require[\"x\"] authorized & mint\n"
  in
  layout_ok (check with_authorized_name);
  match T.validate_checked_plan (check canonical_src) with
  | Error e -> assert_equal "KARD-E2213" e.T.code
  | Ok () ->
      assert_failure "FC03 validate_checked_plan must reject minting shape"

let test_layout_missing_require _ =
  let checked = check "x: tx`inputs`index = 0\n" in
  layout_err ~code:"KARD-E2203" checked

let test_layout_nonterminal_require _ =
  let src =
    minting_program ~txid:authority_txid_hex ~index_line:"0"
      ~body_tail:
        "ok: authority_once & mint_exactly_one\n\
         require[\"one-shot mint\"] ok\n\
         trailing: 1\n"
  in
  match S.parse src with
  | Error e -> assert_failure (S.string_of_parse_error e)
  | Ok program -> (
      match T.check_program ~schema:(minting_schema ()) program with
      | Error e -> assert_equal ~msg:"nonterminal code" "KARD-E2205" e.T.code
      | Ok checked -> layout_err ~code:"KARD-E2205" checked)

let test_layout_multiple_require _ =
  let src =
    "under: tx`mint`policy = script_info`current_policy\n\
     n: (+/ int' under) = 1\n\
     require[\"a\"] n\n\
     require[\"b\"] n\n"
  in
  match S.parse src with
  | Error e -> assert_failure (S.string_of_parse_error e)
  | Ok program -> (
      match T.check_program ~schema:(minting_schema ()) program with
      | Ok checked -> layout_err ~code:"KARD-E2204" checked
      | Error e -> assert_equal ~msg:"multiple code" "KARD-E2204" e.T.code)

let test_lower_program_name_insensitive _ =
  match I.lower_program (check canonical_src), I.lower_program (check renamed_src)
  with
  | Ok pa, Ok pb ->
      assert_bool "both lower"
        (List.length (I.operations pa) > 0
        && List.length (I.operations pb) > 0)
  | Error e, _ | _, Error e -> assert_failure (T.string_of_error e)

(* ---- fusion / public route --------------------------------------------- *)

let test_family_policy_declines_exact_shape _ =
  assert_bool "Family_policy must decline exact count/mask shape"
    (Array_live.family_policy_declines canonical_src);
  assert_bool "Family_policy must decline renamed shape"
    (Array_live.family_policy_declines renamed_src)

let authority_txid = decode_hex authority_txid_hex

let minting_ctx ~policy ~entries ~input_refs =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries)
    ~input_refs
    (Cabol_kernel.Sc_fixture.Minting
       {
         currency_symbol = policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let assert_public_arts ~label src =
  let out = Surface.compile_located ~path:label src in
  match out.Compile.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (label ^ ": "
        ^ String.concat "; "
            (List.map Diagnostic.to_string out.Compile.diagnostics))

let test_public_renamed_and_canonical _ =
  if !Surface.retirement_enabled then (

    assert_public_retired ~label:"canonical" ~line:1 canonical_src;
    assert_public_retired ~label:"renamed" ~line:1 renamed_src
  ) else (

    let arts_a = assert_public_arts ~label:"canonical" canonical_src in
    let arts_b = assert_public_arts ~label:"renamed" renamed_src in
    let good = [ (current_policy, [ ("nft", 1) ]) ] in
    let ctx =
      minting_ctx ~policy:current_policy ~entries:good
        ~input_refs:[ (authority_txid, 0) ]
    in
    assert_bool "canonical accept"
      (Eval_reference.is_unit_success
         (Eval_reference.evaluate_validator_with_data arts_a ctx));
    assert_bool "renamed accept"
      (Eval_reference.is_unit_success
         (Eval_reference.evaluate_validator_with_data arts_b ctx))
  )


let alt_authority_txid = decode_hex alt_authority_txid_hex

let test_second_authority_literal _ =
  if !Surface.retirement_enabled then (

    let src =
      minting_program ~txid:alt_authority_txid_hex ~index_line:"0"
        ~body_tail:
          "ok: authority_once & mint_exactly_one\n\
           require[\"one-shot mint\"] ok\n"
    in
    assert_public_retired ~label:"alt-auth" ~line:1 src
  ) else (

    let src =
      minting_program ~txid:alt_authority_txid_hex ~index_line:"0"
        ~body_tail:
          "ok: authority_once & mint_exactly_one\n\
           require[\"one-shot mint\"] ok\n"
    in
    let arts = assert_public_arts ~label:"alt-auth" src in
    let uplc = arts.Backend_artifacts.uplc_text in
    assert_bool "embeds alternate 64-hex TxId" (includes uplc alt_authority_txid_hex);
    assert_bool "does not embed original qualifying TxId"
      (not (includes uplc authority_txid_hex));
    let good = [ (current_policy, [ ("nft", 1) ]) ] in
    assert_bool "alt authority accepts"
      (Eval_reference.is_unit_success
         (Eval_reference.evaluate_validator_with_data arts
            (minting_ctx ~policy:current_policy ~entries:good
               ~input_refs:[ (alt_authority_txid, 0) ])));
    assert_bool "original authority rejects"
      (Eval_reference.is_failure
         (Eval_reference.evaluate_validator_with_data arts
            (minting_ctx ~policy:current_policy ~entries:good
               ~input_refs:[ (authority_txid, 0) ])))
  )


let alternate_policy_hex = String.make 56 'a'

let alternate_policy = decode_hex alternate_policy_hex

let test_dynamic_second_policy _ =
  if !Surface.retirement_enabled then (

    assert_public_retired ~label:"dyn-pol" ~line:1 canonical_src
  ) else (

    let arts = assert_public_arts ~label:"dyn-pol" canonical_src in
    let uplc = arts.Backend_artifacts.uplc_text in
    assert_bool "no hardcoded current-policy digest"
      (not (includes uplc current_policy_hex));
    assert_bool "no hardcoded alternate-policy digest"
      (not (includes uplc alternate_policy_hex));
    assert_bool "policy A"
      (Eval_reference.is_unit_success
         (Eval_reference.evaluate_validator_with_data arts
            (minting_ctx ~policy:current_policy
               ~entries:[ (current_policy, [ ("nft", 1) ]) ]
               ~input_refs:[ (authority_txid, 0) ])));
    assert_bool "policy B"
      (Eval_reference.is_unit_success
         (Eval_reference.evaluate_validator_with_data arts
            (minting_ctx ~policy:alternate_policy
               ~entries:[ (alternate_policy, [ ("nft", 1) ]) ]
               ~input_refs:[ (authority_txid, 0) ])))
  )


let test_gt8_unrelated_policies_noninterference _ =
  if !Surface.retirement_enabled then (

    assert_public_retired ~label:"gt8" ~line:1 canonical_src
  ) else (

    let arts = assert_public_arts ~label:"gt8" canonical_src in
    let unrelated =
      List.init 9 (fun i -> (Printf.sprintf "pol%d" i, [ ("x", 9) ]))
    in
    let entries = unrelated @ [ (current_policy, [ ("nft", 1) ]) ] in
    assert_bool ">8 unrelated policies still accept"
      (Eval_reference.is_unit_success
         (Eval_reference.evaluate_validator_with_data arts
            (minting_ctx ~policy:current_policy ~entries
               ~input_refs:[ (authority_txid, 0) ])))
  )


(** Mint-only idiom compiles; runtime ignores authority, still enforces
    current-policy cardinality / quantity. *)
let test_mint_only_runtime _ =
  if !Surface.retirement_enabled then (

    assert_public_retired ~label:"mint-only" ~line:1 mint_only_src
  ) else (

    let arts = assert_public_arts ~label:"mint-only" mint_only_src in
    let good = [ (current_policy, [ ("nft", 1) ]) ] in
    assert_bool "mint-only accepts without authority"
      (Eval_reference.is_unit_success
         (Eval_reference.evaluate_validator_with_data arts
            (minting_ctx ~policy:current_policy ~entries:good ~input_refs:[])));
    assert_bool "mint-only rejects two token names under current"
      (Eval_reference.is_failure
         (Eval_reference.evaluate_validator_with_data arts
            (minting_ctx ~policy:current_policy
               ~entries:[ (current_policy, [ ("nft", 1); ("x", 1) ]) ]
               ~input_refs:[])));
    assert_bool "mint-only rejects quantity 2 under current"
      (Eval_reference.is_failure
         (Eval_reference.evaluate_validator_with_data arts
            (minting_ctx ~policy:current_policy
               ~entries:[ (current_policy, [ ("nft", 2) ]) ]
               ~input_refs:[])));
    assert_bool "mint-only rejects missing current-policy mint"
      (Eval_reference.is_failure
         (Eval_reference.evaluate_validator_with_data arts
            (minting_ctx ~policy:current_policy
               ~entries:[ (alternate_policy, [ ("nft", 1) ]) ]
               ~input_refs:[])))
  )


(** Authority-only idiom compiles; runtime ignores mint shape, still enforces
    authority cardinality. *)
let test_authority_only_runtime _ =
  if !Surface.retirement_enabled then (

    assert_public_retired ~label:"auth-only" ~line:1 authority_only_src
  ) else (

    let arts = assert_public_arts ~label:"auth-only" authority_only_src in
    let auth = [ (authority_txid, 0) ] in
    assert_bool "authority-only accepts with bad mint quantity"
      (Eval_reference.is_unit_success
         (Eval_reference.evaluate_validator_with_data arts
            (minting_ctx ~policy:current_policy
               ~entries:[ (current_policy, [ ("nft", 2) ]) ]
               ~input_refs:auth)));
    assert_bool "authority-only rejects zero authority refs"
      (Eval_reference.is_failure
         (Eval_reference.evaluate_validator_with_data arts
            (minting_ctx ~policy:current_policy
               ~entries:[ (current_policy, [ ("nft", 1) ]) ]
               ~input_refs:[])));
    assert_bool "authority-only rejects two authority refs"
      (Eval_reference.is_failure
         (Eval_reference.evaluate_validator_with_data arts
            (minting_ctx ~policy:current_policy
               ~entries:[ (current_policy, [ ("nft", 1) ]) ]
               ~input_refs:
                 [ (authority_txid, 0); (authority_txid, 0) ])))
  )


(** Unrelated scalar equality must keep default-schema KARD-E2304 and must
    not classify as Array_live (minting schema alone must not steal it). *)
let assert_public_refusal ~label ~code ~line src =
  let out = Surface.compile_located ~path:label src in
  assert_equal ~msg:(label ^ ": no artifacts") None out.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diagnostic.t) -> d.Diagnostic.severity = Diagnostic.Error)
      out.diagnostics
  in
  match errors with
  | [ diag ] ->
      assert_equal ~msg:(label ^ ": code") code diag.Diagnostic.code;
      (match diag.Diagnostic.primary with
       | None -> assert_failure (label ^ ": missing primary")
       | Some loc ->
           assert_equal ~msg:(label ^ ": line") line loc.Diagnostic.line_start)
  | _ ->
      assert_failure
        (label ^ ": expected one Error, got "
        ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))

let test_unrelated_scalar_keeps_default_e2304 _ =
  if !Surface.retirement_enabled then (

    let src = "x: 1 = 1\nrequire[\"x\"] x\n" in
    (match S.parse src with
     | Error e -> assert_failure (S.string_of_parse_error e)
     | Ok program ->
         assert_bool "recognises_program declines unrelated scalar"
           (not (Array_live.recognises_program program));
         (match
            try Ok (Surface.canonical_route program)
            with Invalid_argument msg -> Error msg
          with
          | Ok `Array_live ->
              assert_failure "unrelated scalar must not classify Array_live"
          | Ok _ ->
              assert_failure "unrelated scalar must raise default-schema error"
          | Error msg ->
              assert_bool "default-schema E2304" (includes msg "KARD-E2304")));
    assert_public_retired ~label:"unrelated-scalar" ~line:1 src
  ) else (

    let src = "x: 1 = 1\nrequire[\"x\"] x\n" in
    (match S.parse src with
     | Error e -> assert_failure (S.string_of_parse_error e)
     | Ok program ->
         assert_bool "recognises_program declines unrelated scalar"
           (not (Array_live.recognises_program program));
         (match
            try Ok (Surface.canonical_route program)
            with Invalid_argument msg -> Error msg
          with
          | Ok `Array_live ->
              assert_failure "unrelated scalar must not classify Array_live"
          | Ok _ ->
              assert_failure "unrelated scalar must raise default-schema error"
          | Error msg ->
              assert_bool "default-schema E2304" (includes msg "KARD-E2304")));
    assert_public_refusal ~label:"unrelated-scalar" ~code:"KARD-E2304" ~line:1
      src
  )


let test_authority_only_recognised_without_mint_projections _ =
  if !Surface.retirement_enabled then (

    match S.parse authority_only_src with
    | Error e -> assert_failure (S.string_of_parse_error e)
    | Ok program ->
        assert_bool "recognises_program owns authority-only"
          (Array_live.recognises_program program);
        assert_equal `Array_live (Surface.canonical_route program)
  ) else (

    match S.parse authority_only_src with
    | Error e -> assert_failure (S.string_of_parse_error e)
    | Ok program ->
        assert_bool "recognises_program owns authority-only"
          (Array_live.recognises_program program);
        assert_equal `Array_live (Surface.canonical_route program)
  )


let test_malformed_current_policy_routes_array_live _ =
  if !Surface.retirement_enabled then (

    let src =
      "bad: script_info`current_policy = 1\nrequire[\"x\"] bad\n"
    in
    match S.parse src with
    | Error e -> assert_failure (S.string_of_parse_error e)
    | Ok program ->
        assert_equal `Array_live (Surface.canonical_route program);
        assert_bool "mention owns malformed even when fuse fails"
          (not (Array_live.recognises_program program));
        assert_public_retired ~label:"malformed-current-policy" ~line:1 src
  ) else (

    let src =
      "bad: script_info`current_policy = 1\nrequire[\"x\"] bad\n"
    in
    match S.parse src with
    | Error e -> assert_failure (S.string_of_parse_error e)
    | Ok program ->
        assert_equal `Array_live (Surface.canonical_route program);
        assert_bool "mention owns malformed even when fuse fails"
          (not (Array_live.recognises_program program));
        assert_public_refusal ~label:"malformed-current-policy" ~code:"KARD-E2304"
          ~line:1 src
  )


let test_malformed_txid_located _ =
  if !Surface.retirement_enabled then (

    let bad = String.make 63 '1' in
    let src =
      minting_program ~txid:bad ~index_line:"0"
        ~body_tail:
          "ok: authority_once & mint_exactly_one\n\
           require[\"one-shot mint\"] ok\n"
    in
    assert_public_retired ~label:"txid-width" ~line:1 src
  ) else (

    let bad = String.make 63 '1' in
    let src =
      minting_program ~txid:bad ~index_line:"0"
        ~body_tail:
          "ok: authority_once & mint_exactly_one\n\
           require[\"one-shot mint\"] ok\n"
    in
    assert_public_refusal ~label:"txid-width" ~code:"KARD-E2502" ~line:1 src
  )


let spending_ctx =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "x" ]
    ~validity_lower:0 ~output_addrs:[ ("ben", 1) ]
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let test_semantic_vectors _ =
  if !Surface.retirement_enabled then (

    assert_public_retired ~label:"sem" ~line:1 canonical_src
  ) else (

    let arts = assert_public_arts ~label:"sem" canonical_src in
    let good = [ (current_policy, [ ("nft", 1) ]) ] in
    let auth = [ (authority_txid, 0) ] in
    let eval entries refs =
      Eval_reference.evaluate_validator_with_data arts
        (minting_ctx ~policy:current_policy ~entries ~input_refs:refs)
    in
    assert_bool "accept" (Eval_reference.is_unit_success (eval good auth));
    assert_bool "auth missing"
      (Eval_reference.is_failure (eval good [ ("other", 0) ]));
    assert_bool "auth zero times" (Eval_reference.is_failure (eval good []));
    assert_bool "auth twice"
      (Eval_reference.is_failure
         (eval good [ (authority_txid, 0); (authority_txid, 0) ]));
    assert_bool "wrong index"
      (Eval_reference.is_failure (eval good [ (authority_txid, 1) ]));
    assert_bool "missing current-policy mint"
      (Eval_reference.is_failure
         (eval [ (alternate_policy, [ ("nft", 1) ]) ] auth));
    assert_bool "qty 0"
      (Eval_reference.is_failure
         (eval [ (current_policy, [ ("nft", 0) ]) ] auth));
    assert_bool "qty 2"
      (Eval_reference.is_failure
         (eval [ (current_policy, [ ("nft", 2) ]) ] auth));
    assert_bool "qty neg"
      (Eval_reference.is_failure
         (eval [ (current_policy, [ ("nft", -1) ]) ] auth));
    assert_bool "two names"
      (Eval_reference.is_failure
         (eval [ (current_policy, [ ("nft", 1); ("x", 1) ]) ] auth));
    assert_bool "extra zero under current"
      (Eval_reference.is_failure
         (eval [ (current_policy, [ ("nft", 1); ("x", 0) ]) ] auth));
    assert_bool "wrong purpose"
      (Eval_reference.is_failure
         (Eval_reference.evaluate_validator_with_data arts spending_ctx))
  )


let suite =
  "array-live-fusion"
  >::: [
         "layout accepts arbitrary names" >:: test_layout_accepts_arbitrary_names;
         "layout missing require" >:: test_layout_missing_require;
         "layout nonterminal require" >:: test_layout_nonterminal_require;
         "layout multiple require" >:: test_layout_multiple_require;
         "lower_program name insensitive" >:: test_lower_program_name_insensitive;
         "Family_policy declines exact shape"
         >:: test_family_policy_declines_exact_shape;
         "public renamed and canonical" >:: test_public_renamed_and_canonical;
         "second authority literal" >:: test_second_authority_literal;
         "dynamic second policy" >:: test_dynamic_second_policy;
         ">8 unrelated policies noninterference"
         >:: test_gt8_unrelated_policies_noninterference;
         "mint-only runtime" >:: test_mint_only_runtime;
         "authority-only runtime" >:: test_authority_only_runtime;
         "unrelated scalar keeps default E2304"
         >:: test_unrelated_scalar_keeps_default_e2304;
         "authority-only recognised without mint projections"
         >:: test_authority_only_recognised_without_mint_projections;
         "malformed current_policy routes Array_live"
         >:: test_malformed_current_policy_routes_array_live;
         "malformed txid located" >:: test_malformed_txid_located;
         "semantic vectors" >:: test_semantic_vectors;
       ]

let () = run_test_tt_main suite
