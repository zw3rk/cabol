(** G3 (lane 91): the tx_out_id 64-hex literal on the locked route.

    `tx_out_id` joins the hex scalars: a quoted 64-hex literal validates
    (CLOG-E3014 otherwise — r28 unifies every non-payment-key width
    refusal under one code) and decodes to 32 bytes via the generic
    payload. These cells are check-time by necessity — no lowering path
    consumes a bare tx_out_id yet (that is G4); G4's end-to-end vectors
    prove the decoded bytes on chain. The valid-literal cell compiles
    the whole module (check plus lowering of the surrounding goals). *)

open OUnit2

module LL = Cabol_cardalog.Locked_lower

let header =
  {|:- module(txid_cells, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).

:- predicate(take_txid/1).
:- argument(take_txid/1, 1, tx_out_id, in).
:- determinism(take_txid/1, semidet).
take_txid(_) :-
    context(Ctx),
    context_tx_info(Ctx, Tx).

|}

let source_of literal =
  header
  ^ Printf.sprintf
      {|go(script_context(Tx, _, spending_script(_, _))) :-
    take_txid("%s").
|}
      literal

let outcome_of ~label:_ literal =
  match LL.compile_with ~filename:"<locked-txid>" (source_of literal) with
  | Ok _ -> `Accepted
  | Error error -> `Refused error.LL.code

let assert_accepted ~label literal =
  match outcome_of ~label literal with
  | `Accepted -> ()
  | `Refused code ->
      assert_failure
        (Printf.sprintf "%s: expected accept, refused %s" label code)

let assert_refused_e3014 ~label literal =
  match outcome_of ~label literal with
  | `Refused "CLOG-E3014" -> ()
  | `Accepted ->
      assert_failure (Printf.sprintf "%s: expected E3014, accepted" label)
  | `Refused code ->
      assert_failure (Printf.sprintf "%s: expected E3014, refused %s" label code)

let sixty_four n = String.concat "" (List.init 32 (fun _ -> n))
let fifty_six n = String.concat "" (List.init 28 (fun _ -> n))

let test_valid_lower_hex _ =
  assert_accepted ~label:"64-hex lower" (sixty_four "11")

let test_valid_upper_hex _ =
  assert_accepted ~label:"64-hex upper" (sixty_four "AB")

let test_valid_mixed_hex _ =
  assert_accepted ~label:"64-hex mixed" (sixty_four "aB")

let test_56_hex_refused _ =
  assert_refused_e3014 ~label:"56-hex" (fifty_six "22")

let test_63_hex_refused _ =
  assert_refused_e3014 ~label:"63-hex" (String.make 63 '3')

let test_65_hex_refused _ =
  assert_refused_e3014 ~label:"65-hex" (String.make 65 '4')

let test_nonhex_refused _ =
  assert_refused_e3014 ~label:"non-hex" (sixty_four "zz")

let test_odd_refused _ =
  assert_refused_e3014 ~label:"odd length" (String.make 63 '5')

let test_empty_refused _ =
  assert_refused_e3014 ~label:"empty" ""

let suite =
  "locked-txid"
  >::: [
         "64-hex lower accepted" >:: test_valid_lower_hex;
         "64-hex upper accepted" >:: test_valid_upper_hex;
         "64-hex mixed accepted" >:: test_valid_mixed_hex;
         "56-hex refused E3014" >:: test_56_hex_refused;
         "63-hex refused E3014" >:: test_63_hex_refused;
         "65-hex refused E3014" >:: test_65_hex_refused;
         "non-hex refused E3014" >:: test_nonhex_refused;
         "odd length refused E3014" >:: test_odd_refused;
         "empty refused E3014" >:: test_empty_refused;
       ]

let () = run_test_tt_main suite
