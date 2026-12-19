open OUnit2
open Uplc_c_test_support

let workloads = ["vesting",9; "escrow",13; "minting",10; "auction",30]
let shootout_case (name, expected_count) _ =
  let filename = "../../examples/uplc_c/" ^ name ^ ".upc" in
  let source = read filename in
  let rows = Yojson.Safe.Util.(vectors () |> member "workloads" |> member name |> to_list) in
  assert_equal ~msg:(name ^ " canonical vector count") expected_count (List.length rows);
  List.iter (fun (track, cabol_checks) ->
    let arts = compile ?cabol_checks ~filename source in
    assert_bool "source map is emitted" (arts.B.Backend_artifacts.source_map_v3 <> None);
    List.iter (fun row ->
      let open Yojson.Safe.Util in
      let label = name ^ "/" ^ track ^ "/" ^ (row |> member "name" |> to_string) in
      let accept = row |> member "accept" |> to_bool in
      let ctx = row |> member "context" |> data_of_json in
      check_both ~label ~accept arts ctx
    ) rows
  ) ["checked",None; "unchecked",Some unchecked]

let purposes = ["spending";"minting";"certifying";"rewarding";"voting";"proposing"]
let purpose_case purpose _ =
  let params = if purpose = "spending"
    then "const ScriptContext *ctx, data_t datum, plutus_int_t redeemer"
    else "const ScriptContext *ctx, plutus_int_t redeemer" in
  let subject = List.assoc purpose [
    "spending", "plutus_constr_tag(plutus_own_output_ref(ctx)) == 0";
    "minting", "ctx->own_policy_id.len == 28";
    "rewarding", "plutus_constr_tag(plutus_reward_credential(ctx)) == 0";
    "certifying", "plutus_cert_index(ctx) == 0 && plutus_constr_tag(plutus_certificate(ctx)) == 0";
    "voting", "plutus_constr_tag(plutus_voter(ctx)) == 0";
    "proposing", "plutus_proposal_index(ctx) == 0 && plutus_constr_tag(plutus_proposal(ctx)) == 0"] in
  let source = Printf.sprintf
    "[[plutus::validator(%s)]]\nbool entry(%s) { return redeemer == 7 && (%s); }\n" purpose params subject in
  let arts = compile source in
  List.iter (fun other ->
    check_both ~label:(purpose ^ "/context-" ^ other) ~accept:(purpose = other)
      arts (purpose_context other)) purposes;
  check_both ~label:(purpose ^ "/body-reject") ~accept:false arts
    (with_redeemer (purpose_context purpose) (U.I (Z.of_int 8)))

let () = run_test_tt_main ("uplC production evaluators" >::: (
  List.map (fun (name,n) -> ("shootout-" ^ name) >:: shootout_case (name,n)) workloads
  @ List.map (fun name -> ("purpose-" ^ name) >:: purpose_case name) purposes))
