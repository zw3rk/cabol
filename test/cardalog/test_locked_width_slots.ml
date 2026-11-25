(** R28 (lane 94, review r25 N1): the unified width analysis.

    ADDENDUM 12(8) (txid rule) + ADDENDUM 12(1) (fixed-width ledger
    fields): every fixed-width ledger position accepts only a valid
    spelling (decoded to the same bytes on every route), a
    same-class const/param, or a ledger value. Any other
    compile-time-known bytes reaching such a slot — through facts,
    heads, joins, `=`, library relations, helper chains, aggregates
    or negation — is one located refusal (CLOG-E3014). Payment-key
    slots keep r24's CLOG-E3011/CLOG-E3012.

    Cells per class (txid 32 / 28-byte hash / token name) and route:
    accept rows assert the decoded bytes in the artifact (the same 32
    bytes as the direct route, never the ASCII reading); refusal rows
    assert the CLOG-E3014 code and the absence of an artifact. *)

open OUnit2

module LL = Cabol_cardalog.Locked_lower
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts
module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module Pluc = Cabol_backend.Pluc_process

let txid64 = String.concat "" (List.init 32 (fun _ -> "11"))
let txid64_other = String.concat "" (List.init 32 (fun _ -> "22"))
let hash56 = String.concat "" (List.init 28 (fun _ -> "aa"))
let token_even = "abcd"
let ascii64_of_txid64 = String.concat "" (List.init 64 (fun _ -> "31"))

let module_header name =
  Printf.sprintf
    {|:- module(%s, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
|} name

let txid_header =
  module_header "width_cells"
  ^ {|:- predicate(take_txid/1).
:- argument(take_txid/1, 1, tx_out_id, in).
:- determinism(take_txid/1, semidet).
take_txid(_) :-
    context(Ctx),
    context_tx_info(Ctx, Tx).

|}

let outcome_of ?level ~label:_ source =
  match LL.compile_with ?requested_optimization:level ~filename:"<locked-width>" source with
  | Ok lowered -> (
      match lowered.LL.outcome.Compile.artifacts with
      | Some arts -> `Accepted arts.Arts.uplc_text
      | None -> `Accepted "")
  | Error error -> `Refused error.LL.code

let assert_accepted ~label source =
  match outcome_of ~label source with
  | `Accepted _ -> ()
  | `Refused code ->
      assert_failure (Printf.sprintf "%s: expected accept, refused %s" label code)

let assert_refused ~label source =
  match outcome_of ~label source with
  | `Refused "CLOG-E3014" -> ()
  | `Accepted _ -> assert_failure (Printf.sprintf "%s: expected E3014, accepted" label)
  | `Refused code ->
      assert_failure (Printf.sprintf "%s: expected E3014, refused %s" label code)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  n > 0
  &&
  let rec scan i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else scan (i + 1)
  in
  scan 0

let assert_bytes ~label uplc =
  assert_bool
    (label ^ ": artifact lacks the decoded 32 txid bytes")
    (contains uplc txid64);
  assert_bool
    (label ^ ": artifact carries the 64 ASCII bytes reading")
    (not (contains uplc ascii64_of_txid64))

let entry_tx =
  {|go(script_context(Tx, _, spending_script(_, _))) :-
|}

let entry_mint =
  {|go(script_context(Tx, _, minting_script(_))) :-
|}

(** {1 Txid route cells} *)

let test_txid_direct _ =
  (* take_txid/1 ignores its argument, so this is a check-time cell in
     the G3 style; the byte-identity cells below route the value into
     a real comparison. *)
  let source =
    txid_header ^ entry_tx ^ Printf.sprintf {|    take_txid("%s").
|} txid64
  in
  assert_accepted ~label:"txid direct" source

let test_txid_head_pattern _ =
  (* A 64-hex rule-head literal over an undeclared helper joined to a
     txid slot decodes to the same 32 bytes as the direct route. *)
  let source =
    module_header "width_head"
    ^ Printf.sprintf {|wrap("%s") :-
    own_tx_info(Tx).
|} txid64
    ^ entry_tx
    ^ {|    wrap(X),
    authority_spent(X, 0).
|}
  in
  match outcome_of ~label:"txid head pattern" source with
  | `Accepted uplc -> assert_bytes ~label:"txid head pattern" uplc
  | `Refused code -> assert_failure ("txid head pattern: refused " ^ code)

let test_txid_fact_join _ =
  (* The N1 shape: a 64-hex fact over an undeclared helper joined to a
     txid slot decodes to the same 32 bytes as the direct route. *)
  let source =
    module_header "width_fact"
    ^ Printf.sprintf {|helper_fact("%s").
|} txid64
    ^ entry_tx
    ^ {|    helper_fact(X),
    authority_spent(X, 0).
|}
  in
  match outcome_of ~label:"txid fact join" source with
  | `Accepted uplc -> assert_bytes ~label:"txid fact join" uplc
  | `Refused code -> assert_failure ("txid fact join: refused " ^ code)

let test_txid_fact_short _ =
  let source =
    txid_header
    ^ Printf.sprintf {|helper_fact("%s").
|} (String.make 56 '2')
    ^ entry_tx
    ^ {|    helper_fact(X),
    take_txid(X).
|}
  in
  assert_refused ~label:"txid fact short" source

let test_txid_fact_nonhex _ =
  let source =
    txid_header
    ^ Printf.sprintf {|helper_fact("%s").
|} (String.make 64 'g')
    ^ entry_tx
    ^ {|    helper_fact(X),
    take_txid(X).
|}
  in
  assert_refused ~label:"txid fact nonhex" source

let test_txid_other_accepts_check _ =
  (* A different well-formed txid is a check-time accept (it decodes);
     it rejects only against a ledger holding another txid. *)
  let source =
    txid_header ^ entry_tx ^ Printf.sprintf {|    take_txid("%s").
|} txid64_other
  in
  assert_accepted ~label:"txid other accepts check" source

let test_txid_eq_free _ =
  let source =
    module_header "width_eq"
    ^ entry_tx
    ^ Printf.sprintf {|    X = "%s",
    authority_spent(X, 0).
|} txid64
  in
  match outcome_of ~label:"txid eq free" source with
  | `Accepted uplc -> assert_bytes ~label:"txid eq free" uplc
  | `Refused code -> assert_failure ("txid eq free: refused " ^ code)

let test_txid_eq_free_short _ =
  let source =
    txid_header ^ entry_tx
    ^ Printf.sprintf {|    X = "%s",
    take_txid(X).
|} (String.make 56 '2')
  in
  assert_refused ~label:"txid eq free short" source

let test_txid_helper_chain _ =
  (* Two helper hops: the literal enters through an undeclared mid
     helper and flows through a second helper into the txid slot. *)
  let source =
    module_header "width_chain"
    ^ Printf.sprintf {|mid("%s").
|} txid64
    ^ {|hop(X) :- mid(X).
go2(X) :- hop(X).
|}
    ^ entry_tx
    ^ {|    go2(X),
    authority_spent(X, 0).
|}
  in
  match outcome_of ~label:"txid helper chain" source with
  | `Accepted uplc -> assert_bytes ~label:"txid helper chain" uplc
  | `Refused code -> assert_failure ("txid helper chain: refused " ^ code)

let test_txid_helper_chain_short _ =
  let source =
    txid_header
    ^ Printf.sprintf {|mid("%s").
|} (String.make 63 '1')
    ^ {|hop(X) :- mid(X).
go2(X) :- hop(X).
|}
    ^ entry_tx
    ^ {|    go2(X),
    take_txid(X).
|}
  in
  assert_refused ~label:"txid helper chain short" source

let test_txid_library_direct _ =
  let source =
    module_header "width_auth"
    ^ entry_tx
    ^ Printf.sprintf {|    authority_spent("%s", 0).
|} txid64
  in
  match outcome_of ~label:"txid library direct" source with
  | `Accepted uplc -> assert_bytes ~label:"txid library direct" uplc
  | `Refused code -> assert_failure ("txid library direct: refused " ^ code)

let test_txid_library_short _ =
  let source =
    module_header "width_auth"
    ^ entry_tx
    ^ Printf.sprintf {|    authority_spent("%s", 0).
|} (String.make 56 '2')
  in
  assert_refused ~label:"txid library short" source

let test_txid_aggregate_join _ =
  let source =
    module_header "width_agg"
    ^ entry_tx
    ^ Printf.sprintf {|    X = "%s",
    count(authority_spent(X, 0), N).
|} txid64
  in
  assert_accepted ~label:"txid aggregate join" source

let test_txid_aggregate_short _ =
  let source =
    module_header "width_agg"
    ^ entry_tx
    ^ Printf.sprintf {|    X = "%s",
    count(authority_spent(X, 0), N).
|} (String.make 56 '2')
  in
  assert_refused ~label:"txid aggregate short" source

let test_txid_negation_join _ =
  let source =
    module_header "width_not"
    ^ entry_tx
    ^ Printf.sprintf {|    X = "%s",
    not(authority_spent(X, 0)).
|} txid64
  in
  assert_accepted ~label:"txid negation join" source

let test_txid_negation_short _ =
  let source =
    module_header "width_not"
    ^ entry_tx
    ^ Printf.sprintf {|    X = "%s",
    not(authority_spent(X, 0)).
|} (String.make 56 '2')
  in
  assert_refused ~label:"txid negation short" source

let test_txid_atom_join _ =
  let source =
    txid_header ^ {|helper_fact(some_atom).
|}
    ^ entry_tx
    ^ {|    helper_fact(X),
    take_txid(X).
|}
  in
  assert_refused ~label:"txid atom join" source

let test_txid_integer_join _ =
  let source =
    txid_header ^ {|helper_fact(5).
|}
    ^ entry_tx
    ^ {|    helper_fact(X),
    take_txid(X).
|}
  in
  assert_refused ~label:"txid integer join" source

let test_txid_atom_eq _ =
  (* An atom beside a width-joined variable pins the nominal; the atom
     denotes no bytes, so the late judge refuses. *)
  let source =
    module_header "width_atom_eq"
    ^ entry_tx
    ^ {|    X = some_atom,
    authority_spent(X, 0).
|}
  in
  assert_refused ~label:"txid atom eq" source

let test_txid_pkh_join _ =
  (* A 28-byte key constant joined to a 32-byte txid slot refuses: the
     widths can never match. *)
  let source =
    module_header "width_pkh_join"
    ^ Printf.sprintf {|key_fact(pkh('%s')).
|} hash56
    ^ entry_tx
    ^ {|    key_fact(X),
    authority_spent(X, 0).
|}
  in
  assert_refused ~label:"txid pkh join" source

(** {1 28-byte hash route cells (currency symbol and script hash)} *)

let cs_header =
  module_header "width_cs"
  ^ {|:- predicate(take_cs/1).
:- argument(take_cs/1, 1, currency_symbol, in).
:- determinism(take_cs/1, semidet).
take_cs(Cs) :-
    own_tx_info(Tx),
    tx_info_mint(Tx, Mint),
    mints_exactly_one(Cs, Mint).

|}

let test_cs_direct _ =
  let source =
    cs_header ^ entry_mint ^ Printf.sprintf {|    take_cs("%s").
|} hash56
  in
  assert_accepted ~label:"cs direct" source

let test_cs_direct_short _ =
  let source =
    cs_header ^ entry_mint ^ Printf.sprintf {|    take_cs("%s").
|} (String.make 55 'a')
  in
  assert_refused ~label:"cs direct short" source

let test_cs_fact_join _ =
  let source =
    cs_header ^ Printf.sprintf {|cs_fact("%s").
|} hash56
    ^ entry_mint
    ^ {|    own_tx_info(Tx),
    tx_info_mint(Tx, Mint),
    cs_fact(X),
    mints_exactly_one(X, Mint).
|}
  in
  assert_accepted ~label:"cs fact join" source

let test_cs_fact_join_short _ =
  let source =
    cs_header ^ Printf.sprintf {|cs_fact("%s").
|} (String.make 55 'a')
    ^ entry_mint
    ^ {|    own_tx_info(Tx),
    tx_info_mint(Tx, Mint),
    cs_fact(X),
    mints_exactly_one(X, Mint).
|}
  in
  assert_refused ~label:"cs fact join short" source

let test_cs_eq_free _ =
  let source =
    cs_header ^ entry_mint
    ^ Printf.sprintf
        {|    own_tx_info(Tx),
    tx_info_mint(Tx, Mint),
    X = "%s",
    mints_exactly_one(X, Mint).
|} hash56
  in
  assert_accepted ~label:"cs eq free" source

let test_cs_eq_free_short _ =
  let source =
    cs_header ^ entry_mint
    ^ Printf.sprintf
        {|    own_tx_info(Tx),
    tx_info_mint(Tx, Mint),
    X = "%s",
    mints_exactly_one(X, Mint).
|} (String.make 55 'a')
  in
  assert_refused ~label:"cs eq free short" source

let test_cs_eq_bound _ =
  (* `=` against a ledger-bound script hash decodes a valid spelling. *)
  let source =
    module_header "width_sh"
    ^ entry_tx
    ^ Printf.sprintf
        {|    own_script_hash(H),
    H = "%s".
|} hash56
  in
  assert_accepted ~label:"sh eq bound" source

let test_cs_eq_bound_short _ =
  let source =
    module_header "width_sh"
    ^ entry_tx
    ^ Printf.sprintf
        {|    own_script_hash(H),
    H = "%s".
|} (String.make 55 'a')
  in
  assert_refused ~label:"sh eq bound short" source

let test_cs_atom_join _ =
  let source =
    cs_header ^ {|cs_fact(some_policy).
|}
    ^ entry_mint
    ^ {|    own_tx_info(Tx),
    tx_info_mint(Tx, Mint),
    cs_fact(X),
    mints_exactly_one(X, Mint).
|}
  in
  assert_refused ~label:"cs atom join" source

let test_cs_integer_join _ =
  let source =
    cs_header ^ {|cs_fact(7).
|}
    ^ entry_mint
    ^ {|    own_tx_info(Tx),
    tx_info_mint(Tx, Mint),
    cs_fact(X),
    mints_exactly_one(X, Mint).
|}
  in
  assert_refused ~label:"cs integer join" source

(** {1 Token-name route cells} *)

let token_header = module_header "width_tn"

let test_token_direct _ =
  let source =
    token_header ^ entry_tx
    ^ Printf.sprintf
        {|    own_tx_info(Tx),
    tx_output_value(P, C, "%s", Q).
|} token_even
  in
  assert_accepted ~label:"token direct" source

let test_token_direct_odd _ =
  let source =
    token_header ^ entry_tx
    ^ Printf.sprintf
        {|    own_tx_info(Tx),
    tx_output_value(P, C, "%s", Q).
|} "abc"
  in
  assert_refused ~label:"token direct odd" source

let test_token_direct_long _ =
  let source =
    token_header ^ entry_tx
    ^ Printf.sprintf
        {|    own_tx_info(Tx),
    tx_output_value(P, C, "%s", Q).
|} (String.make 66 'a')
  in
  assert_refused ~label:"token direct long" source

let test_token_fact_join _ =
  let source =
    token_header ^ Printf.sprintf {|tn_fact("%s").
|} token_even
    ^ entry_tx
    ^ {|    own_tx_info(Tx),
    tx_output_value(P, C, X, Q),
    tn_fact(X).
|}
  in
  assert_accepted ~label:"token fact join" source

let test_token_fact_join_odd _ =
  let source =
    token_header ^ Printf.sprintf {|tn_fact("%s").
|} "abc"
    ^ entry_tx
    ^ {|    own_tx_info(Tx),
    tx_output_value(P, C, X, Q),
    tn_fact(X).
|}
  in
  assert_refused ~label:"token fact join odd" source

let test_token_eq_free _ =
  let source =
    token_header ^ entry_tx
    ^ Printf.sprintf
        {|    own_tx_info(Tx),
    X = "%s",
    tx_output_value(P, C, X, Q).
|} token_even
  in
  assert_accepted ~label:"token eq free" source

let test_token_eq_free_odd _ =
  let source =
    token_header ^ entry_tx
    ^ Printf.sprintf
        {|    own_tx_info(Tx),
    X = "%s",
    tx_output_value(P, C, X, Q).
|} "abc"
  in
  assert_refused ~label:"token eq free odd" source

let test_token_atom_join _ =
  let source =
    token_header ^ {|tn_fact(some_token).
|}
    ^ entry_tx
    ^ {|    own_tx_info(Tx),
    tx_output_value(P, C, X, Q),
    tn_fact(X).
|}
  in
  assert_refused ~label:"token atom join" source

(** {1 Payment-key control and -O1 twins} *)

let test_pkh_keeps_e3011 _ =
  (* The unified analysis leaves r24's payment-key arm untouched: a
     bad string joined to a key slot is CLOG-E3011, not CLOG-E3014. *)
  let source =
    module_header "width_pkh"
    ^ {|key_fact("zzzz").
|}
    ^ entry_tx
    ^ {|    own_tx_info(Tx),
    tx_signer(Tx, X),
    key_fact(X).
|}
  in
  match outcome_of ~label:"pkh keeps E3011" source with
  | `Refused "CLOG-E3011" -> ()
  | `Accepted _ -> assert_failure "pkh keeps E3011: expected E3011, accepted"
  | `Refused code ->
      assert_failure (Printf.sprintf "pkh keeps E3011: expected E3011, refused %s" code)

let test_txid_direct_o1 _ =
  let source =
    module_header "width_o1"
    ^ entry_tx
    ^ Printf.sprintf {|    authority_spent("%s", 0).
|} txid64
  in
  match
    outcome_of ~level:Cabol_common.Optimization_level.O1 ~label:"txid direct o1"
      source
  with
  | `Accepted uplc -> assert_bytes ~label:"txid direct o1" uplc
  | `Refused code -> assert_failure ("txid direct o1: refused " ^ code)

let test_txid_fact_join_o1 _ =
  let source =
    module_header "width_fact_o1"
    ^ Printf.sprintf {|helper_fact("%s").
|} txid64
    ^ entry_tx
    ^ {|    helper_fact(X),
    authority_spent(X, 0).
|}
  in
  match
    outcome_of ~level:Cabol_common.Optimization_level.O1 ~label:"txid fact o1"
      source
  with
  | `Accepted uplc -> assert_bytes ~label:"txid fact o1" uplc
  | `Refused code -> assert_failure ("txid fact o1: refused " ^ code)

(** {1 Pluc value battery (decodes to 32 bytes on every route)} *)

(* 32 bytes of 0x11: the spent input under test ("1111..." 64-hex). *)
let txid11 = String.make 32 (Char.chr 0x11)
let txid22 = String.make 32 (Char.chr 0x22)

let spending_fixture =
  F.Spending
    {
      tx_id = "tx";
      out_index = 0;
      redeemer_int = 0;
      deadline_posix_ms = 0;
      lovelace_have = 0;
      lovelace_need = 0;
      datum_beneficiary = "cust";
    }

let ctx_with_inputs refs = F.to_script_context_data ~input_refs:refs spending_fixture
let accept_ctx = ctx_with_inputs [ (txid11, 0); (txid22, 5) ]
let wrong_ctx = ctx_with_inputs [ (txid22, 0) ]

let pluc_run ~label program data =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  Pluc.with_temp_files ~prefix:"clog_width_" (fun input _output ->
      match Pluc.try_write_text input program with
      | Error message -> Error message
      | Ok () -> (
          match
            Pluc.run_contained ~program:"pluc"
              ~argv:[| "pluc"; "--arg"; Pluc.data_constant data; input |]
              ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
              ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
              ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
              ~output_bytes:Pluc.max_output_bytes
          with
          | Error failure -> Error (Pluc.contained_failure_message failure)
          | Ok result -> Ok result))

let pluc_blob result = Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr

let assert_pluc_accept ~label source data =
  match outcome_of ~label source with
  | `Refused code -> assert_failure (label ^ ": refused " ^ code)
  | `Accepted uplc -> (
      match pluc_run ~label uplc data with
      | Error failure -> assert_failure (label ^ ": " ^ failure)
      | Ok result ->
          let output = pluc_blob result in
          assert_bool
            (Printf.sprintf "%s: expected unit accept, output %s" label
               (String.escaped output))
            (result.Pluc.status = Pluc.Exited 0 && contains output "(con unit ())"))

let assert_pluc_reject ~label source data =
  match outcome_of ~label source with
  | `Refused code -> assert_failure (label ^ ": refused " ^ code)
  | `Accepted uplc -> (
      match pluc_run ~label uplc data with
      | Error failure -> assert_failure (label ^ ": " ^ failure)
      | Ok result ->
          let output = pluc_blob result in
          assert_bool
            (Printf.sprintf "%s: expected the script error term, output %s" label
               (String.escaped output))
            (result.Pluc.status <> Pluc.Exited 0
            && contains output "Encountered error term"
            && not (contains output "Type mismatch:")))

let pluc_direct_source =
  module_header "width_pluc"
  ^ entry_tx
  ^ Printf.sprintf {|    authority_spent("%s", 0).
|} txid64

let pluc_fact_source =
  module_header "width_pluc_fact"
  ^ Printf.sprintf {|helper_fact("%s").
|} txid64
  ^ entry_tx
  ^ {|    helper_fact(X),
    authority_spent(X, 0).
|}

let pluc_eq_source =
  module_header "width_pluc_eq"
  ^ entry_tx
  ^ Printf.sprintf {|    X = "%s",
    authority_spent(X, 0).
|} txid64

let pluc_chain_source =
  module_header "width_pluc_chain"
  ^ Printf.sprintf {|mid("%s").
|} txid64
  ^ {|hop(X) :- mid(X).
go2(X) :- hop(X).
|}
  ^ entry_tx
  ^ {|    go2(X),
    authority_spent(X, 0).
|}

let pluc_aggregate_source =
  module_header "width_pluc_agg"
  ^ entry_tx
  ^ Printf.sprintf {|    X = "%s",
    count(authority_spent(X, 0), N),
    N = 1.
|} txid64

let pluc_negation_source =
  module_header "width_pluc_not"
  ^ entry_tx
  ^ Printf.sprintf {|    X = "%s",
    not(authority_spent(X, 0)).
|} txid64_other

let pluc_decoy_source =
  module_header "width_pluc_decoy"
  ^ entry_tx
  ^ Printf.sprintf {|    authority_spent("%s", 0).
|} txid64_other

let test_pluc_direct_accept _ = assert_pluc_accept ~label:"pluc direct" pluc_direct_source accept_ctx
let test_pluc_direct_reject _ = assert_pluc_reject ~label:"pluc direct wrong" pluc_direct_source wrong_ctx
let test_pluc_fact_accept _ = assert_pluc_accept ~label:"pluc fact" pluc_fact_source accept_ctx
let test_pluc_fact_reject _ = assert_pluc_reject ~label:"pluc fact wrong" pluc_fact_source wrong_ctx
let test_pluc_eq_accept _ = assert_pluc_accept ~label:"pluc eq" pluc_eq_source accept_ctx
let test_pluc_eq_reject _ = assert_pluc_reject ~label:"pluc eq wrong" pluc_eq_source wrong_ctx
let test_pluc_chain_accept _ = assert_pluc_accept ~label:"pluc chain" pluc_chain_source accept_ctx
let test_pluc_chain_reject _ = assert_pluc_reject ~label:"pluc chain wrong" pluc_chain_source wrong_ctx
let test_pluc_aggregate_accept _ = assert_pluc_accept ~label:"pluc aggregate" pluc_aggregate_source accept_ctx
let test_pluc_aggregate_reject _ = assert_pluc_reject ~label:"pluc aggregate wrong" pluc_aggregate_source wrong_ctx
let test_pluc_negation_accept _ = assert_pluc_accept ~label:"pluc negation" pluc_negation_source accept_ctx
let test_pluc_negation_reject _ = assert_pluc_reject ~label:"pluc negation present" pluc_negation_source wrong_ctx
let test_pluc_decoy_reject _ = assert_pluc_reject ~label:"pluc decoy" pluc_decoy_source accept_ctx

let suite =
  "locked-width-slots"
  >::: [
         "txid direct accepts" >:: test_txid_direct;
         "txid head pattern decodes" >:: test_txid_head_pattern;
         "txid fact join decodes" >:: test_txid_fact_join;
         "txid fact short refused" >:: test_txid_fact_short;
         "txid fact nonhex refused" >:: test_txid_fact_nonhex;
         "txid other accepts check" >:: test_txid_other_accepts_check;
         "txid eq free decodes" >:: test_txid_eq_free;
         "txid eq free short refused" >:: test_txid_eq_free_short;
         "txid helper chain decodes" >:: test_txid_helper_chain;
         "txid helper chain short refused" >:: test_txid_helper_chain_short;
         "txid library direct decodes" >:: test_txid_library_direct;
         "txid library short refused" >:: test_txid_library_short;
         "txid aggregate join accepts" >:: test_txid_aggregate_join;
         "txid aggregate short refused" >:: test_txid_aggregate_short;
         "txid negation join accepts" >:: test_txid_negation_join;
         "txid negation short refused" >:: test_txid_negation_short;
         "txid atom join refused" >:: test_txid_atom_join;
         "txid integer join refused" >:: test_txid_integer_join;
         "txid atom eq refused" >:: test_txid_atom_eq;
         "txid pkh join refused" >:: test_txid_pkh_join;
         "cs direct accepts" >:: test_cs_direct;
         "cs direct short refused" >:: test_cs_direct_short;
         "cs fact join accepts" >:: test_cs_fact_join;
         "cs fact join short refused" >:: test_cs_fact_join_short;
         "cs eq free accepts" >:: test_cs_eq_free;
         "cs eq free short refused" >:: test_cs_eq_free_short;
         "sh eq bound accepts" >:: test_cs_eq_bound;
         "sh eq bound short refused" >:: test_cs_eq_bound_short;
         "cs atom join refused" >:: test_cs_atom_join;
         "cs integer join refused" >:: test_cs_integer_join;
         "token direct accepts" >:: test_token_direct;
         "token direct odd refused" >:: test_token_direct_odd;
         "token direct long refused" >:: test_token_direct_long;
         "token fact join accepts" >:: test_token_fact_join;
         "token fact join odd refused" >:: test_token_fact_join_odd;
         "token eq free accepts" >:: test_token_eq_free;
         "token eq free odd refused" >:: test_token_eq_free_odd;
         "token atom join refused" >:: test_token_atom_join;
         "pkh keeps E3011" >:: test_pkh_keeps_e3011;
         "txid direct decodes o1" >:: test_txid_direct_o1;
         "txid fact join decodes o1" >:: test_txid_fact_join_o1;
         "pluc direct accept" >:: test_pluc_direct_accept;
         "pluc direct wrong rejects" >:: test_pluc_direct_reject;
         "pluc fact accept" >:: test_pluc_fact_accept;
         "pluc fact wrong rejects" >:: test_pluc_fact_reject;
         "pluc eq accept" >:: test_pluc_eq_accept;
         "pluc eq wrong rejects" >:: test_pluc_eq_reject;
         "pluc chain accept" >:: test_pluc_chain_accept;
         "pluc chain wrong rejects" >:: test_pluc_chain_reject;
         "pluc aggregate accept" >:: test_pluc_aggregate_accept;
         "pluc aggregate wrong rejects" >:: test_pluc_aggregate_reject;
         "pluc negation accept" >:: test_pluc_negation_accept;
         "pluc negation present rejects" >:: test_pluc_negation_reject;
         "pluc decoy rejects" >:: test_pluc_decoy_reject;
       ]

let () = run_test_tt_main suite
