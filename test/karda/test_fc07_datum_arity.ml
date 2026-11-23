(** FC07 public route (FAM-1 retired): the narrowing source below no longer
    compiles — [Surface.compile_located] reports the located
    KARD-SURFACE-RETIRED refusal naming the retired narrowing surface. *)

open OUnit2
open Cabol_karda
open Cabol_backend

module U = Cabol_uplc.Uplc_ast

(** The exact typed Karda route for the frozen FC07 policy. The record
    declaration is the on-chain schema: ordinary Karda records use Constr 0
    and declaration order fixes their field positions. *)
let source =
  "plutus: v3\n\
   ctx: ScriptContext\n\
   GiftDatum: [beneficiary: PaymentKeyHash]\n\
   \n\
   s: Spending $ ctx`script\n\
   d: GiftDatum $ s`datum\n\
   \n\
   signed: d`beneficiary in ctx`tx`signatories\n\
   require[\"gift failed\"] signed\n"

let contains_sub ~sub text =
  let n = String.length sub in
  let rec loop i =
    i + n <= String.length text
    && (String.sub text i n = sub || loop (i + 1))
  in
  n = 0 || loop 0

(* FAM-1: the narrowing source is retired — compile_located reports the
   located KARD-SURFACE-RETIRED refusal with no artifacts. *)
let assert_retired_narrowing () =
  let outcome = Karda.Surface.compile_located ~path:"fc07-gift.karda" source in
  assert_equal ~msg:"retired route must not emit artifacts" None
    outcome.Compile.artifacts;
  match outcome.Compile.diagnostics with
  | [ d ] ->
      assert_equal ~msg:"diagnostic code" "KARD-SURFACE-RETIRED" d.Diagnostic.code;
      assert_bool
        ("expected retired narrowing surface, got: "
        ^ Diagnostic.to_string d)
        (contains_sub ~sub:"retired narrowing surface"
           (Diagnostic.to_string d))
  | ds ->
      assert_failure
        ("expected exactly one retired diagnostic, got: "
        ^ String.concat "; " (List.map Diagnostic.to_string ds))

let frozen_path =
  match Sys.getenv_opt "KARDA_FROZEN_SEMANTIC" with
  | Some path when Sys.file_exists path -> path
  | _ ->
      Filename.concat (Sys.getcwd ()) "test/family/frozen_semantic_cases.json"

(** The exact typed Karda route for the frozen FC07 policy. The record
    declaration is the on-chain schema: ordinary Karda records use Constr 0
    and declaration order fixes their field positions. *)

let compile_once () =
  let outcome = Karda.Surface.compile_located ~path:"fc07-gift.karda" source in
  match outcome.Compile.artifacts with
  | Some artifacts -> artifacts
  | None ->
      assert_failure
        ("FC07 public route did not compile: "
        ^ String.concat "; "
            (List.map Diagnostic.to_string outcome.diagnostics))

let frozen_case frozen section id =
  let cases =
    match section with
    | `Semantic -> frozen.Family_frozen_data.semantic_cases
    | `Abi -> frozen.Family_frozen_data.abi_cases
  in
  match
    List.find_opt
      (fun (case : Family_frozen_data.frozen_case) -> String.equal case.id id)
      cases
  with
  | Some case -> case.input
  | None -> assert_failure ("missing frozen portfolio case " ^ id)

let map_spending_datum f = function
  | U.Constr
      ( outer_tag,
        [ txinfo; redeemer;
          U.Constr
            ( script_tag,
              [ out_ref; U.Constr (maybe_tag, [ datum ]) ] ) ] ) ->
      U.Constr
        ( outer_tag,
          [ txinfo; redeemer;
            U.Constr
              (script_tag, [ out_ref; U.Constr (maybe_tag, [ f datum ]) ]) ] )
  | _ -> assert_failure "expected frozen Spending ScriptContext with Just datum"

let without_spending_datum = function
  | U.Constr
      ( outer_tag,
        [ txinfo; redeemer;
          U.Constr (script_tag, [ out_ref; U.Constr (_, [ _datum ]) ]) ] ) ->
      U.Constr
        ( outer_tag,
          [ txinfo; redeemer;
            U.Constr
              ( script_tag,
                [ out_ref;
                  U.Constr
                    ( Z.of_int Cabol_common.Plutus_v3.Maybe.nothing_tag,
                      [] ) ] ) ] )
  | _ -> assert_failure "expected frozen Spending ScriptContext with Just datum"

let replace_at index replacement values =
  List.mapi (fun current value -> if current = index then replacement else value)
    values

let with_signatories signatories = function
  | U.Constr
      ( outer_tag,
        [ U.Constr (txinfo_tag, txinfo_fields); redeemer; script_info ] ) ->
      let signatories_data =
        U.DataList
          (List.map (fun signer -> U.B (Bytes.of_string signer)) signatories)
      in
      U.Constr
        ( outer_tag,
          [ U.Constr
              ( txinfo_tag,
                replace_at Cabol_common.Plutus_v3.TxInfo.signatories
                  signatories_data txinfo_fields );
            redeemer;
            script_info ] )
  | _ -> assert_failure "expected frozen ScriptContext and TxInfo constructors"

let verdict_mismatch artifacts (label, accept, input) =
  let outcome = Eval_reference.evaluate_validator_with_data artifacts input in
  let observed =
    if accept then Eval_reference.is_unit_success outcome
    else Eval_reference.is_failure outcome
  in
  if observed then None
  else
    Some
      (Printf.sprintf "%s: wanted %s, got %s" label
         (if accept then "accept" else "reject")
         (Eval_reference.string_of_outcome outcome))

let test_same_artifact_exact_shape_purpose_and_max8 _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the narrowing GiftDatum source retires before any datum
       shape/purpose/MAX8 evaluation runs. *)
    assert_retired_narrowing ()
  ) else (

    let artifacts = compile_once () in
    let frozen = Family_frozen_data.load frozen_path in
    let fc07 = frozen_case frozen `Semantic "fc07-accept" in
    let beneficiary =
      match fc07 with
      | U.Constr
          (_, [ _; _; U.Constr (_, [ _; U.Constr (_, [ U.Constr (_, [ key ]) ]) ]) ]) ->
          key
      | _ -> assert_failure "expected frozen FC07 one-field datum"
    in
    let cases =
      [ ("Constr 0 / exactly one beneficiary field", true, fc07);
        ("missing datum", false, without_spending_datum fc07);
        ( "wrong datum constructor tag",
          false,
          map_spending_datum
            (function
              | U.Constr (_, fields) -> U.Constr (Z.one, fields)
              | _ -> assert_failure "expected frozen FC07 Constr datum")
            fc07 );
        ( "zero datum fields",
          false,
          map_spending_datum (fun _ -> U.Constr (Z.zero, [])) fc07 );
        ( "extra datum field",
          false,
          map_spending_datum
            (fun _ -> U.Constr (Z.zero, [ beneficiary; U.I Z.zero ]))
            fc07 );
        ( "exact FC01 two-field VestingDatum",
          false,
          frozen_case frozen `Semantic "fc01-claim-accept" );
        ( "exact FC05 four-field VaultDatum",
          false,
          frozen_case frozen `Semantic "fc05-claim-accept" );
        ( "non-Spending purpose",
          false,
          frozen_case frozen `Abi "abi-gift-simple-wrong-known-purpose" ) ]
    in
    let beneficiary_string =
      match beneficiary with
      | U.B bytes -> Bytes.to_string bytes
      | _ -> assert_failure "expected beneficiary bytes"
    in
    let eight =
      beneficiary_string
      :: List.init 7 (fun index -> Printf.sprintf "other-%d" index)
    in
    let cases =
      cases
      @ [ ("MAX8 signatories", true, with_signatories eight fc07);
          (* Limit removal, 2026-10-14: nine signers are not a length reject. *)
          ( "MAX8 + 1 signatories / beneficiary first",
            true,
            with_signatories (eight @ [ "overflow" ]) fc07 );
          ( "MAX8 + 1 signatories / beneficiary last",
            true,
            with_signatories
              (List.init 8 (fun index -> Printf.sprintf "other-%d" index)
              @ [ beneficiary_string ])
              fc07 ) ]
    in
    let mismatches = List.filter_map (verdict_mismatch artifacts) cases in
    assert_equal ~printer:(String.concat "\n") [] mismatches
  )


let () =
  run_test_tt_main
    ("FC07 exact datum shape"
    >::: [ "same public artifact" >:: test_same_artifact_exact_shape_purpose_and_max8 ])
