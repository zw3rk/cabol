(** Fixture-backed eval/cost honesty for the Karda CLI.

    Residual validators read [ScriptContext Data]; dummy [Unit] is not a
    truthful execution input.  This module selects a teaching fixture for the
    compiled route or refuses with an explicit honesty stamp. *)

open Cabol_uplc.Uplc_ast
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fix = Cabol_kernel.Sc_fixture

type route =
  | Teaching_vector
  | Teaching_fc03
  | Teaching_fc01 of Fc01_live.specialization
  | Teaching_fc05 of Fc05_live.specialization
  | Unsupported of string

let pluc_apply_of_data (data : data) : string =
  Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data data

let teaching_vector_context () : data =
  Fix.to_script_context_data ~value_encoding:Fix.Map_ada
    ~signatories:[ "cust"; "ben" ] ~validity_lower:2000
    ~output_addrs:[ ("other", 10); ("ben", 50) ]
    (Fix.c01_accept_fixture ())

let teaching_fc03_context () : data =
  Fix.to_script_context_data ~signatories:[ "alice"; "bob" ]
    (Fix.c01_accept_fixture ())

let teaching_fc01_context (spec : Fc01_live.specialization) : data =
  let beneficiary =
    Cabol_kernel.Types.Pub_key_hash.to_string spec.Fc01_live.beneficiary
  in
  let minimum = Z.to_int spec.Fc01_live.minimum in
  let deadline = Z.to_int spec.Fc01_live.deadline in
  let empty = DataList [] in
  let datum =
    Constr
      (Z.zero,
       [ B (Bytes.of_string beneficiary); I (Z.of_int minimum);
         I (Z.of_int deadline) ])
  in
  let outputs =
    DataList [ Fix.data_teaching_txout ~address:beneficiary ~lovelace:minimum () ]
  in
  let txinfo =
    Constr
      (Z.zero,
       [ empty; empty; outputs; I Z.zero; empty; empty; empty;
         Fix.data_teaching_valid_range ~lower:deadline (); DataList [];
         empty; empty; empty; empty; empty; empty; empty ])
  in
  let script_info =
    Constr
      (Z.one,
       [ Constr (Z.zero, [ B (Bytes.of_string "karda-cli-fc01"); I Z.zero ]);
         Constr (Z.zero, [ datum ]) ])
  in
  Constr (Z.zero, [ txinfo; I Z.zero; script_info ])

let teaching_fc05_context (spec : Fc05_live.specialization) : data =
  let beneficiary =
    Cabol_kernel.Types.Pub_key_hash.to_string spec.Fc05_live.beneficiary
  in
  let custodian =
    Cabol_kernel.Types.Pub_key_hash.to_string spec.Fc05_live.custodian
  in
  let minimum = Z.to_int spec.Fc05_live.minimum in
  let deadline = Z.to_int spec.Fc05_live.deadline in
  let empty = DataList [] in
  let datum =
    Constr
      (Z.zero,
       [ B (Bytes.of_string beneficiary); I (Z.of_int minimum);
         B (Bytes.of_string custodian) ])
  in
  let outputs =
    DataList [ Fix.data_teaching_txout ~address:beneficiary ~lovelace:minimum () ]
  in
  let txinfo =
    Constr
      (Z.zero,
       [ empty; empty; outputs; empty; empty; empty; empty;
         Fix.data_teaching_valid_range ~lower:deadline ();
         DataList [ B (Bytes.of_string beneficiary) ]; empty; empty; empty;
         empty; empty; empty; empty ])
  in
  let script_info =
    Constr
      (Z.one,
       [ Constr (Z.zero, [ B (Bytes.of_string "karda-cli-fc05"); I Z.zero ]);
         Constr (Z.zero, [ datum ]) ])
  in
  Constr (Z.zero, [ txinfo; I (Z.of_int 1); script_info ])

let classify_route ?fc01_specialization ?fc05_specialization (src : string) :
    route =
  (* Grammar-first with [Surface.compile_auto]: m8 narrowing and the script-
     argument header precede canonical Syntax.parse and the vector scanner. *)
  match Narrowing.split src with
  | Ok (Some _) -> Teaching_vector
  | Ok None | Error _ -> (
      match Script_argument.split src with
      | Ok (Some _) -> Teaching_vector
      | Ok None | Error _ -> (
          match Syntax.parse src with
          | Ok program -> (
              match Semantic_specialization.classify program with
              | Some Semantic_specialization.Fc03 -> Teaching_fc03
              | Some Semantic_specialization.Fc01 -> (
                  match fc01_specialization with
                  | Some spec -> Teaching_fc01 spec
                  | None ->
                      Unsupported
                        "canonical FC01 eval/cost requires --beneficiary, \
                         --minimum, and --deadline on compile")
              | Some Semantic_specialization.Fc05 -> (
                  match fc05_specialization with
                  | Some spec -> Teaching_fc05 spec
                  | None ->
                      Unsupported
                        "canonical FC05 eval/cost requires --flagship fc05 with \
                         the full specialization group")
              | None -> Teaching_vector)
          | Error _ -> (
              match Surface.parse_vector_sc_legs src with
              | Ok legs
                when legs.vacuous && legs.signers = [] && legs.paid = None
                     && legs.valid = None && legs.signer_count = None
                     && legs.redeemer_message = None
                     && legs.redeemer_sha256 = None && legs.mint_one = None
                     && legs.authority = None ->
                  Teaching_vector
              | Ok _ | Error _ -> Teaching_vector)))

let fixture_data = function
  | Teaching_vector -> teaching_vector_context ()
  | Teaching_fc03 -> teaching_fc03_context ()
  | Teaching_fc01 spec -> teaching_fc01_context spec
  | Teaching_fc05 spec -> teaching_fc05_context spec
  | Unsupported _ -> invalid_arg "karda_cli_honesty.fixture_data: unsupported route"

let honesty_stamp = function
  | Teaching_vector -> "[FIXTURE-RESIDUAL]"
  | Teaching_fc03 | Teaching_fc01 _ | Teaching_fc05 _ -> "[FIXTURE-RESIDUAL]"
  | Unsupported _ -> "[RESIDUAL-SC:NO-BUSINESS-DECISION]"

let evaluate_artifact route (artifact : Arts.t) : Eval.t =
  Eval.evaluate_validator_with_data artifact (fixture_data route)

let pluc_apply route =
  match route with
  | Unsupported _ -> None
  | route -> Some (pluc_apply_of_data (fixture_data route))
