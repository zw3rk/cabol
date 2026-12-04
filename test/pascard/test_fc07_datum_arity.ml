(* Public FC07 route: one compiled artifact must enforce the declared
   [GiftDatum] Constr tag and field count before it reads [beneficiary]. *)

open OUnit2
open Cabol_pascard
open Cabol_backend

module U = Cabol_uplc.Uplc_ast

let read_file path = In_channel.with_open_text path In_channel.input_all

let port_path =
  match Sys.getenv_opt "PASCARD_FC07_PORT" with
  | Some path when Sys.file_exists path -> path
  | _ ->
      Filename.concat (Sys.getcwd ())
        "examples/family/contracts/FC07-gift-simple/pascard/port.pascard"

let frozen_path =
  match Sys.getenv_opt "PASCARD_FROZEN_SEMANTIC" with
  | Some path when Sys.file_exists path -> path
  | _ ->
      Filename.concat (Sys.getcwd ()) "test/family/frozen_semantic_cases.json"

let frozen_case cases section id =
  let cases =
    match section with
    | `Semantic -> cases.Family_frozen_data.semantic_cases
    | `Abi -> cases.Family_frozen_data.abi_cases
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
  List.mapi
    (fun current value -> if current = index then replacement else value)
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

let test_fc07_declared_datum_shape _ =
  let source = read_file port_path in
  let compiled = Pascard.compile_source source in
  let artifacts =
    match compiled.Compile.artifacts with
    | Some artifacts -> artifacts
    | None ->
        assert_failure
          ("FC07 public source did not compile: "
          ^ String.concat "; "
              (List.map Diagnostic.to_string compiled.diagnostics))
  in
  let frozen = Family_frozen_data.load frozen_path in
  let fc07 = frozen_case frozen `Semantic "fc07-accept" in
  let beneficiary =
    match fc07 with
    | U.Constr
        ( _,
          [ _; _;
            U.Constr (_, [ _; U.Constr (_, [ U.Constr (_, [ key ]) ]) ]) ] ) ->
        key
    | _ -> assert_failure "expected frozen FC07 one-field datum"
  in
  (* These are the exact enrolled portfolio contexts. Their field zero and
     signer agree, so a field-zero-only FC07 decoder wrongly accepts them. *)
  let cases =
    [ ("Constr 0 / one GiftDatum field", true, fc07);
      ("missing datum", false, without_spending_datum fc07);
      ( "Constr 0 / no GiftDatum fields",
        false,
        map_spending_datum (fun _ -> U.Constr (Z.zero, [])) fc07 );
      ( "Constr 1 / one GiftDatum field",
        false,
        map_spending_datum
          (function
            | U.Constr (_, fields) -> U.Constr (Z.one, fields)
            | _ -> assert_failure "expected FC07 Constr datum")
          fc07 );
      ( "extra GiftDatum field",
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
  (* Locked route (FAM-1 forward surface): every signatory must decode
     as a 28-byte key hash (FAM-2/LD-P3); short "other-N" labels that the
     retired route tolerated are malformed rejects here (pluc-proven:
     T/l88-pascard/fc07-probe/). Length intent is unchanged: nine valid
     signers are not a length reject wherever the beneficiary sits. *)
  let filler index = String.make 28 (Char.chr (Char.code 'a' + index)) in
  let eight = beneficiary_string :: List.init 7 filler in
  let cases =
    cases
    @ [ ("MAX8 signatories", true, with_signatories eight fc07);
        (* Limit removal, 2026-10-14: nine signers are not a length reject. *)
        ( "MAX8 + 1 signatories / beneficiary first",
          true,
          with_signatories (eight @ [ filler 7 ]) fc07 );
        ( "MAX8 + 1 signatories / beneficiary last",
          true,
          with_signatories (List.init 8 filler @ [ beneficiary_string ]) fc07 ) ]
  in
  let mismatches = List.filter_map (verdict_mismatch artifacts) cases in
  assert_equal ~printer:(String.concat "\n") [] mismatches

let () =
  run_test_tt_main
    ("FC07 declared datum arity"
    >::: [ "same public artifact" >:: test_fc07_declared_datum_shape ])
