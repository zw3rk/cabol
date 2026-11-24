(** GEN-11 leftover-compose — extra enrolled conjuncts after DAG unfold.

    GEN-4/5 unfold a finite acyclic helper DAG into one query, then reuse
    enrolled ports. After unfold, admit enrolled extras beyond one
    sha256-style conjunct on a sha256-like program: paid and/or validity
    compose in source order; mint beside a spending hashlock fail-closes
    with a shape code (not an FC06 name) rather than dropping a leg.

    A negated enrolled atom as the whole policy fail-closes located and
    must not become always-accept. Named [try_fc05_*] / [try_fc06_*] /
    [Fc05_dispatch_family] remain fallbacks: a user-named generic port
    (GEN-1 payee/ok, GEN-10 take/drop) must not be stolen into a different
    residual. Extra unexplained predicates still have no artifacts.
    GEN-5 helper DAG / mint-only still compile. *)

open OUnit2
open Cabol_cardalog
open Cabol_backend

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module Pv3 = Cabol_common.Plutus_v3

let a1_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let secret = "secret"

let secret_digest_hex =
  "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

let current_policy_hex = "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let decode_hex hex =
  match Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex " ^ hex)

let a1 = decode_hex a1_hex
let secret_digest = decode_hex secret_digest_hex
let current_policy = decode_hex current_policy_hex

let hex_of_ascii label =
  let buf = Buffer.create (String.length label * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    label;
  Buffer.contents buf

let diagnostic_codes (out : Compile.compile_outcome) =
  String.concat " "
    (List.map (fun (d : Diagnostic.t) -> d.code) out.diagnostics)

let diagnostic_text (out : Compile.compile_outcome) =
  String.concat "; " (List.map Diagnostic.to_string out.diagnostics)

let compile_surface ~name source =
  try Surface.compile ~name source
  with Invalid_argument message ->
    {
      Compile.artifacts = None;
      diagnostics =
        [
          Diagnostic.error ~code:"CLOG-LC2-E-SHAPE" ~message
            ~origin:Diagnostic.Lowering ~language_id:"cardalog" ();
        ];
    }

let assert_not_shape ~label source =
  let out = compile_surface ~name:label source in
  assert_bool (label ^ ": must not refuse as CLOG-LC2-E-SHAPE")
    (not (includes (diagnostic_codes out) "CLOG-LC2-E-SHAPE"));
  out

let assert_arts ~label source =
  let out = assert_not_shape ~label source in
  match out.Compile.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (label ^ ": compile failed: " ^ diagnostic_codes out ^ " "
       ^ diagnostic_text out)

let write path contents =
  Out_channel.with_open_bin path (fun channel -> output_string channel contents)

let read path = In_channel.with_open_bin path In_channel.input_all

let gen11_cli () =
  match Sys.getenv_opt "CARDALOG_GEN11_CLI" with
  | Some path -> path
  | None ->
      let candidates =
        [
          "src/cardalog/cardalog_main.exe";
          "_build/default/src/cardalog/cardalog_main.exe";
          Filename.concat
            (Filename.concat
               (Filename.concat Filename.parent_dir_name Filename.parent_dir_name)
               "src")
            "cardalog/cardalog_main.exe";
        ]
      in
      match List.find_opt Sys.file_exists candidates with
      | Some path -> path
      | None -> assert_failure "cardalog_main.exe not found for leftover CLI"

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let run_cli args =
  let cli = gen11_cli () in
  let argv = Array.of_list (cli :: args) in
  let stdout_channel, stdin_channel, stderr_channel =
    Unix.open_process_args_full cli argv (Unix.environment ())
  in
  close_out stdin_channel;
  let read_all channel =
    let buffer = Buffer.create 1024 in
    (try
       while true do
         Buffer.add_channel buffer channel 4096
       done
     with End_of_file -> ());
    Buffer.contents buffer
  in
  let stdout = read_all stdout_channel in
  let stderr = read_all stderr_channel in
  let status =
    status_code
      (Unix.close_process_full (stdout_channel, stdin_channel, stderr_channel))
  in
  status, stdout, stderr

let with_temp_pair ~prefix source k =
  let input = Filename.temp_file prefix ".clog" in
  let output = Filename.temp_file prefix ".uplc" in
  write input source;
  (try Sys.remove output with Sys_error _ -> ());
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun path -> try Sys.remove path with Sys_error _ -> ())
        [ input; output; output ^ ".map" ])
    (fun () -> k input output)

let lower_all text = String.lowercase_ascii text

let mentions_fc06 text =
  let t = lower_all text in
  includes t "fc06_claim" || includes t "fc06_refund" || includes t "try_fc06"

let mentions_fc05 text =
  let t = lower_all text in
  includes t "fc05_claim" || includes t "try_fc05_claim_exact"
  || includes t "unknown vault action"

(* After unfold: go(X) :- payee(X), tx_signatory(X), lock(D).
   Today's GEN-6 sha256 port demands payee, lock, tx_signatory. *)
let helper_then_lock_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred signed(payment_key_hash::out) is semidet.\n\
     pred go(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"%s\").\n\
     signed(X) :- payee(X), tx_signatory(X).\n\
     go(X) :- signed(X), lock(D).\n"
    a1_hex secret_digest_hex

let helper_then_lock_validity_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred tx_validity_lower(integer::out) is semidet.\n\
     pred signed(payment_key_hash::out) is semidet.\n\
     pred go(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"%s\").\n\
     signed(X) :- payee(X), tx_signatory(X).\n\
     go(X) :- signed(X), lock(D), tx_validity_lower(T), T >= 1000.\n"
    a1_hex secret_digest_hex

let helper_then_lock_paid_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
     pred signed(payment_key_hash::out) is semidet.\n\
     pred go(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"%s\").\n\
     signed(X) :- payee(X), tx_signatory(X).\n\
     go(X) :- signed(X), lock(D), sum(tx_output(X, Amount), Amount, Paid), \
     Paid >= 5.\n"
    a1_hex secret_digest_hex

let helper_then_lock_mint_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred mints_exactly_one() is semidet.\n\
     pred signed(payment_key_hash::out) is semidet.\n\
     pred go(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"%s\").\n\
     signed(X) :- payee(X), tx_signatory(X).\n\
     go(X) :- signed(X), lock(D), mints_exactly_one.\n"
    a1_hex secret_digest_hex

let helper_then_lock_paid_then_validity_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
     pred tx_validity_lower(integer::out) is semidet.\n\
     pred signed(payment_key_hash::out) is semidet.\n\
     pred go(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"%s\").\n\
     signed(X) :- payee(X), tx_signatory(X).\n\
     go(X) :- signed(X), lock(D), sum(tx_output(X, Amount), Amount, Paid), \
     Paid >= 5, tx_validity_lower(T), T >= 1000.\n"
    a1_hex secret_digest_hex

let helper_then_lock_validity_then_paid_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
     pred tx_validity_lower(integer::out) is semidet.\n\
     pred signed(payment_key_hash::out) is semidet.\n\
     pred go(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"%s\").\n\
     signed(X) :- payee(X), tx_signatory(X).\n\
     go(X) :- signed(X), lock(D), tx_validity_lower(T), T >= 1000, \
     sum(tx_output(X, Amount), Amount, Paid), Paid >= 5.\n"
    a1_hex secret_digest_hex

let negated_signatory_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred go() is semidet.\n\
   go :- not tx_signatory(X).\n"

let payee_ok_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     ok(X) :- payee(X), tx_signatory(X).\n"
    a1_hex

let take_drop_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred tx_redeemer_constr(integer::out) is semidet.\n\
   pred take_tag(integer::in) is semidet.\n\
   pred drop_tag(integer::in) is semidet.\n\
   pred box_datum(payment_key_hash::out, integer::out) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred selected_take(integer::out) is semidet.\n\
   pred selected_drop(integer::out) is semidet.\n\
   pred take(integer::out) is semidet.\n\
   pred drop(payment_key_hash::out) is semidet.\n\
   \n\
   take_tag(2).\n\
   drop_tag(3).\n\
   \n\
   selected_take(Action) :- tx_redeemer_constr(Action), take_tag(Action).\n\
   selected_drop(Action) :- tx_redeemer_constr(Action), drop_tag(Action).\n\
   take(Lower) :- selected_take(Action), box_datum(Owner, Unlock), \
   tx_signatory(Owner), tx_validity_lower(Lower), Lower >= Unlock.\n\
   drop(Pkh) :- selected_drop(Action), box_datum(Pkh, Unlock), \
   tx_signatory(Pkh).\n"

let extra_ghost_fact_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred signed(payment_key_hash::out) is semidet.\n\
     pred ghost(integer::in) is semidet.\n\
     pred go(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"%s\").\n\
     ghost(1).\n\
     signed(X) :- payee(X), tx_signatory(X).\n\
     go(X) :- signed(X), lock(D).\n"
    a1_hex secret_digest_hex

let extra_ghost_goal_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred signed(payment_key_hash::out) is semidet.\n\
     pred ghost(payment_key_hash::in) is semidet.\n\
     pred go(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"%s\").\n\
     signed(X) :- payee(X), tx_signatory(X).\n\
     go(X) :- signed(X), lock(D), ghost(X).\n"
    a1_hex secret_digest_hex

let dag_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred signed(payment_key_hash::in) is semidet.\n\
     pred approved(payment_key_hash::out) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     signed(X) :- tx_signatory(X).\n\
     approved(X) :- payee(X), signed(X).\n\
     ok(X) :- approved(X).\n"
    a1_hex

let mint_go_source =
  "pred mints_exactly_one() is semidet.\n\
   pred go() is semidet.\n\
   go :- mints_exactly_one.\n"

let signer_ctx ~signatories =
  F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:0
    (F.c01_accept_fixture ())

let with_redeemer redeemer = function
  | U.Constr (tag, fields) ->
      U.Constr (tag, List.mapi (fun i f -> if i = 1 then redeemer else f) fields)
  | other -> other

let hashlock_ctx ?(validity_lower = 0) ?(outputs = []) ~signatories ~preimage () =
  with_redeemer
    (U.B (Bytes.of_string preimage))
    (F.to_script_context_data ~signatories ~output_addrs:outputs ~validity_lower
       (F.c01_accept_fixture ()))

let minting_ctx ~entries ~input_refs =
  F.to_script_context_data
    ~mint:(F.data_mint_value entries)
    ~input_refs
    (F.Minting
       {
         currency_symbol = current_policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let eval_ok arts ctx = Eval_reference.evaluate_validator_with_data arts ctx

let assert_decoded_bytestring ~label arts =
  let uplc = arts.Backend_artifacts.uplc_text in
  assert_bool (label ^ ": artifact embeds decoded 56-hex") (includes uplc a1_hex);
  assert_bool (label ^ ": artifact excludes UTF-8 of the hex digits")
    (not (includes uplc ("#" ^ hex_of_ascii a1_hex)))

let assert_refused ~label source =
  let surface = compile_surface ~name:label source in
  assert_equal ~msg:(label ^ " surface publishes no artifact") None
    surface.Compile.artifacts;
  with_temp_pair ~prefix:("cardalog-gen11-" ^ label ^ "-") source
    (fun input output ->
      match
        Cardalog_tooling.compile_public_structured ~input_file:input
          ~output_file:output
      with
      | Ok _ -> assert_failure (label ^ " public compile unexpectedly succeeded")
      | Error failure ->
          assert_bool (label ^ " public compile must not emit UPLC")
            (not (Sys.file_exists output));
          let msg = failure.Cardalog_tooling.message in
          assert_bool
            (label ^ " must not lower a named FC06 residual, got: " ^ msg)
            (not (mentions_fc06 msg));
          assert_bool
            (label ^ " must not lower a named FC05 residual, got: " ^ msg)
            (not (mentions_fc05 msg)));
  surface

let assert_shape_not_fc06 ~label source =
  let out = assert_refused ~label source in
  let codes = diagnostic_codes out in
  let text = diagnostic_text out in
  assert_bool
    (label ^ " must be a shape fail-close, got: " ^ codes ^ " " ^ text)
    (includes codes "CLOG-LC2-E-SHAPE"
    || includes (lower_all text) "shape"
    || includes (lower_all text) "no general typed"
    || includes (lower_all text) "no supported public");
  assert_bool (label ^ " must not name FC06") (not (mentions_fc06 (codes ^ text)));
  out

let spending_script_info datum =
  U.Constr
    ( Z.of_int Pv3.ScriptInfo.spending_tag,
      [
        U.Constr
          (Z.zero, [ U.B (Bytes.of_string (String.make 32 't')); U.I Z.zero ]);
        U.Constr (Z.of_int Pv3.Maybe.just_tag, [ datum ]);
      ] )

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext"

let with_outputs outputs = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let fields =
        List.mapi
          (fun index field ->
            if index = Pv3.TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext with 16-field TxInfo"

let dispatch_context ~redeemer ~signatories ~outputs ~lower ~datum () =
  let base =
    F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
      (F.Spending
         {
           tx_id = "tx";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = lower;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "unused";
         })
  in
  let outs =
    List.map
      (fun (pkh, lovelace) -> F.data_teaching_txout ~address:pkh ~lovelace ())
      outputs
  in
  base
  |> with_outputs outs
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info datum)

let constr_tag tag = U.Constr (Z.of_int tag, [])

let owner_unlock_datum ~owner ~unlock =
  U.Constr (Z.zero, [ U.B (Bytes.of_string owner); U.I (Z.of_int unlock) ])

let eval_dispatch_ok arts data =
  Eval_reference.is_unit_success
    (Eval_reference.evaluate_validator_with_data arts data)

let eval_dispatch_fail arts data =
  Eval_reference.is_failure
    (Eval_reference.evaluate_validator_with_data arts data)

let test_helper_then_lock_compiles_or_shape _ =
  assert_bool "helper+lock source has no FC06 catalog names"
    (not
       (includes helper_then_lock_source "buyer"
       || includes helper_then_lock_source "hashlock"
       || includes helper_then_lock_source "fc06_claim"));
  let out = compile_surface ~name:"helper-then-lock" helper_then_lock_source in
  match out.Compile.artifacts with
  | Some arts ->
      assert_decoded_bytestring ~label:"helper-then-lock" arts;
      assert_bool "matching ASCII secret preimage accepts after extra conjunct"
        (Eval_reference.is_unit_success
           (eval_ok arts (hashlock_ctx ~signatories:[ a1 ] ~preimage:secret ())));
      assert_bool "W10-D004 digest-as-preimage rejects"
        (Eval_reference.is_failure
           (eval_ok arts
              (hashlock_ctx ~signatories:[ a1 ] ~preimage:secret_digest ())));
      assert_bool "wrong preimage bytes reject"
        (Eval_reference.is_failure
           (eval_ok arts (hashlock_ctx ~signatories:[ a1 ] ~preimage:"guess" ())));
      assert_bool "missing signer rejects"
        (Eval_reference.is_failure
           (eval_ok arts
              (hashlock_ctx ~signatories:[ "payee" ] ~preimage:secret ())));
      let uplc = lower_all arts.Backend_artifacts.uplc_text in
      assert_bool "compiled extra conjunct must not bake an FC06 catalog name"
        (not (includes uplc "fc06"))
  | None ->
      let codes = diagnostic_codes out in
      let text = diagnostic_text out in
      assert_bool
        ("helper+lock must compile or shape-fail, not FC06; got " ^ codes
       ^ " " ^ text)
        (includes codes "CLOG-LC2-E-SHAPE");
      assert_bool "shape fail-close must not name FC06"
        (not (mentions_fc06 (codes ^ text)));
      assert_failure
        "prefer compile of signer+sha256 after helper unfold; got shape \
         fail-close"

let assert_sha256_composed ~label source k =
  assert_bool (label ^ " source has no FC06 catalog names")
    (not
       (includes source "buyer" || includes source "hashlock"
       || includes source "fc06_claim" || includes source "fc05_claim"
       || includes source "beneficiary"));
  let arts = assert_arts ~label source in
  let uplc = lower_all arts.Backend_artifacts.uplc_text in
  assert_bool (label ^ " must not bake an FC06 catalog name")
    (not (includes uplc "fc06"));
  assert_bool (label ^ " must not bake an FC05 catalog name")
    (not (includes uplc "fc05"));
  k arts

let test_helper_then_lock_validity_composes _ =
  assert_sha256_composed ~label:"helper-then-lock-validity"
    helper_then_lock_validity_source (fun arts ->
      assert_decoded_bytestring ~label:"helper-then-lock-validity" arts;
      assert_bool "matching preimage + signer + validity_lower >= 1000 accepts"
        (Eval_reference.is_unit_success
           (eval_ok arts
              (hashlock_ctx ~validity_lower:1000 ~signatories:[ a1 ]
                 ~preimage:secret ())));
      assert_bool "wrong preimage rejects even when validity is late"
        (Eval_reference.is_failure
           (eval_ok arts
              (hashlock_ctx ~validity_lower:1000 ~signatories:[ a1 ]
                 ~preimage:"guess" ())));
      assert_bool "too-early validity rejects even with matching preimage"
        (Eval_reference.is_failure
           (eval_ok arts
              (hashlock_ctx ~validity_lower:999 ~signatories:[ a1 ]
                 ~preimage:secret ())));
      assert_bool "digest-as-preimage still rejects (W10-D004)"
        (Eval_reference.is_failure
           (eval_ok arts
              (hashlock_ctx ~validity_lower:1000 ~signatories:[ a1 ]
                 ~preimage:secret_digest ()))))

(** Lane 94 r25 (ADDENDUM 12(3)(7)): the sha256+validity typed route
    is retired. Both legs are grounded on locked: redeemer-preimage
    [sha256_eq] over a Constr redeemer plus [tx_validity_start] with a
    floor. The conjunction is proven here through the pinned evaluator
    on htlc-shaped datum contexts. *)
let sha256_validity_locked_source =
  ":- module(sha256_validity_probe, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- use_module(htlc_datum_v1).\n\
   \n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   :- traversal_bound(tx_signer/2, signatories_of(1)).\n\
   \n\
   go(script_context(TxInfo, Redeemer, spending_script(_, just(htlc_datum(Seller, Buyer, Hashlock, _Deadline))))) :-\n\
   \    redeemer_constr_tag(Redeemer, 0),\n\
   \    redeemer_field_bytes(Redeemer, 0, Preimage),\n\
   \    sha256_eq(Preimage, Hashlock),\n\
   \    tx_signer(TxInfo, Buyer),\n\
   \    tx_validity_start(TxInfo, From),\n\
   \    From >= 1000.\n"

let locked_arts ~label source =
  match Locked_lower.compile ~filename:(label ^ ".clog") source with
  | Error error -> assert_failure (label ^ ": locked refused " ^ error.code)
  | Ok lowered -> (
      match lowered.Locked_lower.outcome.Compile.artifacts with
      | Some arts -> arts
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

let pad28 name = name ^ String.make (28 - String.length name) '_'

let sha256_validity_ctx ~validity_lower ~signatories ~preimage () =
  let datum =
    U.Constr
      ( Z.zero,
        [ U.B (Bytes.of_string (pad28 "seller")); U.B (Bytes.of_string a1);
          U.B (Bytes.of_string secret_digest); U.I (Z.of_int 2000) ] )
  in
  let script_info =
    U.Constr
      ( Z.of_int Cabol_common.Plutus_v3.ScriptInfo.spending_tag,
        [ U.Constr
            ( Z.zero,
              [ U.B (Bytes.of_string (String.make 32 't')); U.I Z.zero ] );
          U.Constr (Z.of_int Cabol_common.Plutus_v3.Maybe.just_tag, [ datum ]) ] )
  in
  let redeemer = U.Constr (Z.zero, [ U.B (Bytes.of_string preimage) ]) in
  match
    F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower
      (F.c01_accept_fixture ())
  with
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "sha256-validity fixture is not a ScriptContext Constr"

let test_cli_compile_file_sha256_validity _ =
  with_temp_pair ~prefix:"cardalog-leftover-cli-sha256-validity-"
    sha256_validity_locked_source (fun input output ->
      write input sha256_validity_locked_source;
      let status, stdout, stderr = run_cli [ "compile"; input; "-o"; output ] in
      assert_equal
        ~msg:
          ("cardalog compile FILE of locked sha256+validity must succeed: \
            stdout=" ^ stdout ^ " stderr=" ^ stderr)
        0 status;
      assert_bool "CLI compile FILE emitted UPLC" (Sys.file_exists output);
      let uplc = read output in
      assert_bool "CLI UPLC is nonempty" (String.length (String.trim uplc) > 0);
      assert_bool "CLI UPLC must not bake FC06"
        (not (includes (lower_all uplc) "fc06"));
      assert_bool "CLI must not require --flagship"
        (not (includes (stdout ^ stderr) "--flagship")));
  let arts = locked_arts ~label:"sha256-validity" sha256_validity_locked_source in
  assert_bool "matching preimage + signer + validity >= 1000 accepts"
    (Eval_reference.is_unit_success
       (eval_ok arts
          (sha256_validity_ctx ~validity_lower:1000 ~signatories:[ a1 ]
             ~preimage:secret ())));
  assert_bool "too-early validity rejects even with matching preimage"
    (Eval_reference.is_failure
       (eval_ok arts
          (sha256_validity_ctx ~validity_lower:999 ~signatories:[ a1 ]
             ~preimage:secret ())));
  assert_bool "wrong preimage rejects even when validity is late"
    (Eval_reference.is_failure
       (eval_ok arts
          (sha256_validity_ctx ~validity_lower:1000 ~signatories:[ a1 ]
             ~preimage:"guess" ())))

let test_helper_then_lock_paid_composes_or_shape _ =
  assert_bool "paid leftover source has no FC05/FC06 catalog names"
    (not
       (includes helper_then_lock_paid_source "fc05_claim"
       || includes helper_then_lock_paid_source "beneficiary"
       || includes helper_then_lock_paid_source "fc06_claim"));
  let out =
    compile_surface ~name:"helper-then-lock-paid" helper_then_lock_paid_source
  in
  match out.Compile.artifacts with
  | Some arts ->
      let uplc = lower_all arts.Backend_artifacts.uplc_text in
      assert_bool "composed paid extra must not bake FC06"
        (not (includes uplc "fc06"));
      assert_bool "composed paid extra must not bake FC05"
        (not (includes uplc "fc05"));
      assert_bool "matching preimage + signer + paid-to >= 5 accepts"
        (Eval_reference.is_unit_success
           (eval_ok arts
              (hashlock_ctx ~outputs:[ (a1, 5) ] ~signatories:[ a1 ]
                 ~preimage:secret ())));
      assert_bool "unpaid rejects even with matching preimage"
        (Eval_reference.is_failure
           (eval_ok arts
              (hashlock_ctx ~outputs:[] ~signatories:[ a1 ] ~preimage:secret ())));
      assert_bool "wrong preimage rejects even when paid"
        (Eval_reference.is_failure
           (eval_ok arts
              (hashlock_ctx ~outputs:[ (a1, 5) ] ~signatories:[ a1 ]
                 ~preimage:"guess" ())));
  | None ->
      ignore
        (assert_shape_not_fc06 ~label:"helper-then-lock-paid"
           helper_then_lock_paid_source)

let test_helper_then_lock_mint_shape_fail_closes _ =
  ignore
    (assert_shape_not_fc06 ~label:"helper-then-lock-mint"
       helper_then_lock_mint_source)

let assert_paid_and_validity_legs ~label source =
  assert_bool (label ^ " source has no catalog names")
    (not
       (includes source "fc05_claim" || includes source "beneficiary"
       || includes source "fc06_claim" || includes source "buyer"
       || includes source "hashlock"));
  let out = compile_surface ~name:label source in
  match out.Compile.artifacts with
  | Some arts ->
      let uplc = lower_all arts.Backend_artifacts.uplc_text in
      assert_bool (label ^ " must not bake FC06") (not (includes uplc "fc06"));
      assert_bool (label ^ " must not bake FC05") (not (includes uplc "fc05"));
      assert_bool (label ^ " matching preimage + signer + paid + late accepts")
        (Eval_reference.is_unit_success
           (eval_ok arts
              (hashlock_ctx ~validity_lower:1000 ~outputs:[ (a1, 5) ]
                 ~signatories:[ a1 ] ~preimage:secret ())));
      assert_bool (label ^ " unpaid rejects even when validity is late")
        (Eval_reference.is_failure
           (eval_ok arts
              (hashlock_ctx ~validity_lower:1000 ~outputs:[]
                 ~signatories:[ a1 ] ~preimage:secret ())));
      assert_bool (label ^ " too-early rejects even when paid")
        (Eval_reference.is_failure
           (eval_ok arts
              (hashlock_ctx ~validity_lower:999 ~outputs:[ (a1, 5) ]
                 ~signatories:[ a1 ] ~preimage:secret ())));
      assert_bool (label ^ " wrong preimage rejects even when paid and late")
        (Eval_reference.is_failure
           (eval_ok arts
              (hashlock_ctx ~validity_lower:1000 ~outputs:[ (a1, 5) ]
                 ~signatories:[ a1 ] ~preimage:"guess" ())));
  | None -> ignore (assert_shape_not_fc06 ~label source)

let test_helper_then_lock_paid_and_validity_source_order _ =
  assert_paid_and_validity_legs ~label:"helper-then-lock-paid-then-validity"
    helper_then_lock_paid_then_validity_source;
  assert_paid_and_validity_legs ~label:"helper-then-lock-validity-then-paid"
    helper_then_lock_validity_then_paid_source

let test_negated_signatory_fail_closes_located _ =
  let out = assert_refused ~label:"not-tx-signatory" negated_signatory_source in
  let codes = diagnostic_codes out in
  let text = diagnostic_text out in
  assert_bool
    ("not tx_signatory must fail-close located, got: " ^ codes ^ " " ^ text)
    (includes codes "CLOG-LC2-E-SHAPE"
    || (match out.diagnostics with
       | d :: _ -> Option.is_some d.Diagnostic.primary
       | [] -> false));
  assert_bool "negation must not become always-accept"
    (not
       (includes (lower_all text) "always_accept"
       && Option.is_some out.Compile.artifacts));
  assert_bool "negation must not name FC06" (not (mentions_fc06 (codes ^ text)));
  List.iter
    (fun (d : Diagnostic.t) ->
      match d.primary with
      | Some loc ->
          assert_bool "negation diagnostic must be located on a source line"
            (loc.Diagnostic.line_start >= 1)
      | None ->
          assert_bool
            "Invalid_argument shape fallback is still a fail-close"
            (String.equal d.code "CLOG-LC2-E-SHAPE"))
    out.diagnostics;
  (* If this were always-accept it would publish a residual that succeeds
     on an empty spending context. Pin the absence of that residual. *)
  assert_equal ~msg:"negation publishes no always-accept residual" None
    out.Compile.artifacts

let test_payee_ok_not_stolen_by_named_matcher _ =
  assert_bool "GEN-1 source has no catalog names"
    (not
       (includes payee_ok_source "fc05_claim"
       || includes payee_ok_source "beneficiary"
       || includes payee_ok_source "fc06_claim"));
  let arts = assert_arts ~label:"payee-ok" payee_ok_source in
  let uplc = lower_all arts.Backend_artifacts.uplc_text in
  assert_bool "payee/ok must not be stolen as fc05_claim" (not (includes uplc "fc05"));
  assert_bool "payee/ok must not be stolen as fc06_claim" (not (includes uplc "fc06"));
  assert_decoded_bytestring ~label:"payee-ok" arts;
  assert_bool "GEN-1 payee/ok still accepts the 28-byte signer"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ a1 ])));
  assert_bool "GEN-1 payee/ok still rejects a teaching atom"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ "payee" ])))

let test_take_drop_not_stolen_by_named_matcher _ =
  assert_bool "take/drop source must not require fc05_claim"
    (not
       (includes take_drop_source "fc05_claim"
       || includes take_drop_source "fc05_cancel"
       || includes take_drop_source "claim_tag"
       || includes take_drop_source "cancel_tag"));
  let arts = assert_arts ~label:"take-drop" take_drop_source in
  let uplc = lower_all arts.Backend_artifacts.uplc_text in
  assert_bool "take/drop must not bake fc05_claim" (not (includes uplc "fc05_claim"));
  assert_bool "take/drop must not bake fc06" (not (includes uplc "fc06"));
  let datum = owner_unlock_datum ~owner:"owner" ~unlock:1000 in
  let ctx ~tag ~signatories ~lower =
    dispatch_context ~redeemer:(constr_tag tag) ~signatories ~outputs:[] ~lower
      ~datum ()
  in
  assert_bool "take_tag(2) + owner signer + time >= unlock accepts"
    (eval_dispatch_ok arts (ctx ~tag:2 ~signatories:[ "owner" ] ~lower:1000));
  assert_bool "Constr 0 is not frozen Claim (named matcher must not steal)"
    (eval_dispatch_fail arts (ctx ~tag:0 ~signatories:[ "owner" ] ~lower:1000));
  assert_bool "drop_tag(3) + owner signer accepts"
    (eval_dispatch_ok arts (ctx ~tag:3 ~signatories:[ "owner" ] ~lower:0));
  assert_bool "Constr 1 is not frozen Cancel"
    (eval_dispatch_fail arts (ctx ~tag:1 ~signatories:[ "owner" ] ~lower:0))

let test_extra_ghost_still_no_artifacts _ =
  ignore (assert_refused ~label:"extra-ghost-fact" extra_ghost_fact_source);
  ignore (assert_refused ~label:"extra-ghost-goal" extra_ghost_goal_source)

let test_gen5_helper_dag_and_mint_still_compile _ =
  let dag = assert_arts ~label:"helper-dag" dag_source in
  assert_decoded_bytestring ~label:"helper-dag" dag;
  assert_bool "GEN-5 helper DAG still accepts the payee"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data dag
          (signer_ctx ~signatories:[ a1 ])));
  assert_bool "GEN-5 helper DAG still rejects a teaching atom"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data dag
          (signer_ctx ~signatories:[ "payee" ])));
  let arts = assert_arts ~label:"mint-go" mint_go_source in
  assert_equal ~msg:"mint residual mode" (Some Backend_artifacts.Residual)
    arts.Backend_artifacts.residual_mode;
  let one_token = [ (current_policy, [ ("nft", 1) ]) ] in
  assert_bool "GEN-5 mint-only one-token mint accepts"
    (Eval_reference.is_unit_success
       (eval_ok arts (minting_ctx ~entries:one_token ~input_refs:[])));
  assert_bool "GEN-5 mint-only empty mint rejects"
    (Eval_reference.is_failure
       (eval_ok arts (minting_ctx ~entries:[] ~input_refs:[])));
  assert_bool "GEN-5 mint-only spending purpose rejects"
    (Eval_reference.is_failure
       (eval_ok arts (signer_ctx ~signatories:[ a1 ])))

let () =
  run_test_tt_main
    ("GEN-11 bounded extra enrolled Horn conjunct"
    >::: [
           "helper unfold + extra lock compiles as signer+sha256 (or shape)"
           >:: test_helper_then_lock_compiles_or_shape;
           "helper+lock+validity composes both enrolled legs (not FC06)"
           >:: test_helper_then_lock_validity_composes;
           "cardalog compile FILE of sha256-like + validity"
           >:: test_cli_compile_file_sha256_validity;
           "helper+lock+paid composes or shape fail-closes (not drop paid)"
           >:: test_helper_then_lock_paid_composes_or_shape;
           "helper+lock+mint purpose mix shape fail-closes (not FC06)"
           >:: test_helper_then_lock_mint_shape_fail_closes;
           "helper+lock+paid+validity compose in source order or shape"
           >:: test_helper_then_lock_paid_and_validity_source_order;
           "not tx_signatory as whole policy fail-closes; not always-accept"
           >:: test_negated_signatory_fail_closes_located;
           "GEN-1 payee/ok is not stolen by a named matcher"
           >:: test_payee_ok_not_stolen_by_named_matcher;
           "GEN-10 take/drop is not stolen by a named matcher"
           >:: test_take_drop_not_stolen_by_named_matcher;
           "extra ghost still has no artifacts"
           >:: test_extra_ghost_still_no_artifacts;
           "GEN-5 helper DAG / mint-only still compiles"
           >:: test_gen5_helper_dag_and_mint_still_compile;
         ])
