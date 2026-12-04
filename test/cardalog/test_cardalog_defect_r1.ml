(* WO-K defect-remediation regressions (packet 2026-09-27, lane cardalog).

   DEF-K-01: the helper-DAG inliner must alpha-freshen helper body-local
   variables per splice, so two calls of one helper never share locals and a
   caller variable cannot capture a spliced local.
   DEF-K-02: line-surface string arguments honor the typed lexer's escape set
   (backslash-quote, backslash-backslash, backslash-n/r/t), so the compiled
   contract enforces the unescaped bytes.
   DEF-K-03: negative tx_lower_bound / tx_paid_to / THRESHOLD literals are
   refused at parse time on the canonical line route and the residual
   scanner route (a negative bound is trivially true on-chain).
   DEF-K-04: the public compile route matches FC02/FC04 legs by kind, not by
   source order (the canonical route is order-insensitive).
   DEF-K-05: parse_pluc_cost guards int_of_string on pluc output. *)

open OUnit2
open Cabol_cardalog
open Cabol_backend

let a1_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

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

let assert_arts ~label source =
  let out = compile_surface ~name:label source in
  assert_bool (label ^ ": must not refuse (got " ^ diagnostic_codes out ^ " "
             ^ diagnostic_text out ^ ")")
    (out.Compile.artifacts <> None);
  match out.Compile.artifacts with
  | Some arts -> arts
  | None -> assert_failure (label ^ ": no artifacts")

(* ------------------------------------------------------------------ *)
(* DEF-K-01 — helper-DAG inliner alpha-renaming                        *)
(* ------------------------------------------------------------------ *)

let two_call_helper_source =
  "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred out(payment_key_hash::in) is semidet.\n\
   pred go(payment_key_hash::out) is semidet.\n\
   out(A) :- tx_output(A, N).\n\
   go(X) :- out(X), out(X).\n"

let unfolded_rule (program : Checked.program) : Checked.rule option =
  let rec find = function
    | [] -> None
    | (stmt : Checked.statement) :: rest -> (
        match stmt.Checked.form with
        | Checked.Rule rule -> Some rule
        | _ -> find rest)
  in
  find program

let atom_arg_var ~predicate ~index (goal : Checked.goal) =
  if String.equal goal.atom.predicate predicate then
    match List.nth_opt goal.atom.arguments index with
    | Some term -> (
        match term.Checked.source with
        | Syntax.Variable name -> Some name
        | _ -> None)
    | None -> None
  else None

let test_k01_unfold_freshens_helper_locals_per_splice _ =
  let checked =
    match Syntax.parse ~filename:"k01-fresh" two_call_helper_source with
    | Error error ->
        assert_failure ("K-01 source must parse: " ^ error.Syntax.message)
    | Ok syntax -> (
        match Checked.check_declarative_program syntax with
        | Error error ->
            assert_failure ("K-01 source must check: " ^ error.Checked.message)
        | Ok checked -> checked)
  in
  match Family_ports.unfold_helper_dag checked with
  | None -> assert_failure "K-01: the two-call helper must unfold"
  | Some unfolded -> (
      match unfolded_rule unfolded with
      | None -> assert_failure "K-01: unfolded program lost its query rule"
      | Some rule -> (
          let amounts =
            List.filter_map
              (fun goal -> atom_arg_var ~predicate:"tx_output" ~index:1 goal)
              rule.body
          in
          let payees =
            List.filter_map
              (fun goal -> atom_arg_var ~predicate:"tx_output" ~index:0 goal)
              rule.body
          in
          assert_equal ~msg:"K-01: both splices present" 2 (List.length amounts);
          assert_bool
            "K-01: the two spliced locals must not share one name"
            (match amounts with [ n1; n2 ] -> not (String.equal n1 n2) | _ -> false);
          List.iter
            (fun amount ->
              assert_bool
                ("K-01: spliced local `" ^ amount
               ^ "` must be alpha-freshened (unlexable), not the helper's \
                   source name")
                (String.contains amount '#'))
            amounts;
          assert_bool "K-01: head argument still substitutes the caller var"
            (List.for_all (fun payee -> String.equal payee "X") payees)))

let test_k01_two_call_helper_is_explicitly_refused _ =
  (* Packet acceptance: the two-call shape may compile or be explicitly
     refused — never silently miscompiled. Today no port lowers two bare
     tx_output legs, so the contract is: no artifacts, located refusal. *)
  let out = compile_surface ~name:"k01-refuse" two_call_helper_source in
  assert_bool "K-01: two-call helper must not publish artifacts"
    (out.Compile.artifacts = None)

let single_splice_helper_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred signed(payment_key_hash::in) is semidet.\n\
     pred ok(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     signed(X) :- tx_signatory(X).\n\
     ok(X) :- payee(X), signed(X).\n"
    a1_hex

let signer_ctx ~signatories =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~output_addrs:[]
    ~validity_lower:0
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let test_k01_single_splice_still_compiles_and_evals _ =
  (* Value-level guard: alpha-renaming must not disturb the compiling
     head-variable splice (GEN-4 shape) — the signer still gates the policy. *)
  let arts = assert_arts ~label:"k01-single-splice" single_splice_helper_source in
  assert_bool "K-01: enrolled signer accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[ a1 ])));
  assert_bool "K-01: missing signer rejects"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (signer_ctx ~signatories:[])))

(* ------------------------------------------------------------------ *)
(* DEF-K-02 — line-surface string escapes                              *)
(* ------------------------------------------------------------------ *)

module U = Cabol_uplc.Uplc_ast
module F_r1 = Cabol_kernel.Sc_fixture

let locked_arts_r1 ~label source =
  match Locked_lower.compile ~filename:(label ^ ".clog") source with
  | Error error -> assert_failure (label ^ ": locked refused " ^ error.code)
  | Ok lowered -> (
      match lowered.Locked_lower.outcome.Compile.artifacts with
      | Some arts -> arts
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

let with_redeemer redeemer = function
  | U.Constr (tag, fields) ->
      U.Constr (tag, List.mapi (fun i f -> if i = 1 then redeemer else f) fields)
  | other -> other

let fc02_ctx ~signatories ~message =
  with_redeemer (U.B (Bytes.of_string message)) (signer_ctx ~signatories)

let fc02_line_source message =
  Printf.sprintf "tx_redeemer_message(%s).\n tx_signed_by(\"%s\").\n" message
    a1_hex

let eval_fc02 ~label ~source ~message expected =
  let arts = assert_arts ~label source in
  let outcome =
    Eval_reference.evaluate_validator_with_data arts
      (fc02_ctx ~signatories:[ a1 ] ~message)
  in
  if expected then
    assert_bool (label ^ ": redeemer " ^ String.escaped message ^ " accepts")
      (Eval_reference.is_unit_success outcome)
  else
    assert_bool (label ^ ": redeemer " ^ String.escaped message ^ " rejects")
      (Eval_reference.is_failure outcome)

let test_k02_escaped_inner_quote_enforces_unescaped_bytes _ =
  (* The source carries an escaped inner quote; the contract must enforce the
     2-byte message [a"] — before DEF-K-02 the 3-byte sequence [a \ "] was
     baked in, so the compiled contract enforced the wrong bytes. *)
  let source = fc02_line_source "\"a\\\"\"" in
  eval_fc02 ~label:"k02-escaped-quote" ~source ~message:"a\"" true;
  eval_fc02 ~label:"k02-escaped-quote-wrong-bytes" ~source ~message:"a\\\"" false;
  eval_fc02 ~label:"k02-escaped-quote-prefix" ~source ~message:"a" false

let test_k02_comma_inside_quotes_stays_one_argument _ =
  let source = fc02_line_source "\"Hello, World!\"" in
  eval_fc02 ~label:"k02-comma" ~source ~message:"Hello, World!" true;
  eval_fc02 ~label:"k02-comma-prefix" ~source ~message:"Hello" false

let test_k02_newline_escape_unescapes _ =
  (* The source contains a literal backslash-n; the enforced message must be
     the 3-byte string with a real newline, matching the typed lexer. *)
  let source = fc02_line_source "\"a\\nb\"" in
  eval_fc02 ~label:"k02-newline" ~source ~message:"a\nb" true;
  eval_fc02 ~label:"k02-newline-wrong-bytes" ~source ~message:"a\\nb" false;
  eval_fc02 ~label:"k02-newline-suffix" ~source ~message:"b" false

(* ------------------------------------------------------------------ *)
(* DEF-K-03 — negative tx_lower_bound / tx_paid_to / THRESHOLD         *)
(* ------------------------------------------------------------------ *)

let assert_parse_refuses ~label source needle =
  match Surface.parse source with
  | Ok _ ->
      assert_failure (label ^ ": negative literal was accepted at parse time")
  | Error error ->
      let message = Surface.parse_error_message error in
      assert_bool
        (label ^ ": refusal must mention " ^ needle ^ " (got: " ^ message ^ ")")
        (includes (String.lowercase_ascii message)
           (String.lowercase_ascii needle))

let assert_parse_accepts ~label source =
  match Surface.parse source with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        (label ^ ": positive control must parse: "
       ^ Surface.parse_error_message error)

let test_k03_canonical_route_refuses_negatives _ =
  assert_parse_refuses ~label:"K-03 lower bound" "tx_lower_bound(-5)."
    "non-negative";
  assert_parse_refuses ~label:"K-03 paid to" "tx_paid_to(ben, -1)."
    "non-negative";
  assert_parse_refuses ~label:"K-03 threshold" "THRESHOLD -5." "non-negative";
  assert_parse_accepts ~label:"K-03 lower bound control" "tx_lower_bound(1000).";
  assert_parse_accepts ~label:"K-03 paid to control" "tx_paid_to(ben, 40).";
  assert_parse_accepts ~label:"K-03 threshold control" "THRESHOLD 5."

let test_k03_scanner_route_refuses_negative_bound _ =
  (* The residual scanner parses tx_lower_bound with its own operand reader;
     the negative literal must be refused there too, never lowered into a
     trivially-true validity check. *)
  let out =
    compile_surface ~name:"k03-scanner" "tx_lower_bound(-5).\n:- residual_sc.\n"
  in
  assert_bool "K-03: scanner route must not publish artifacts"
    (out.Compile.artifacts = None);
  assert_bool
    ("K-03: scanner refusal must mention non-negative (got: "
    ^ diagnostic_text out ^ ")")
    (includes (String.lowercase_ascii (diagnostic_text out)) "non-negative")

(* ------------------------------------------------------------------ *)
(* DEF-K-04 — public compile route is leg-order-insensitive            *)
(* ------------------------------------------------------------------ *)

(** Lane 94 r25 history: the K-04 order-insensitivity pins ran on the
    retired public route (FC02 legs via [tx_signed_by]/[tx_redeemer_message],
    FC04 legs via [mints_exactly_one]/[authority_spent] fragments). The
    retired sources refuse with located CLOG-SURFACE-RETIRED; both leg
    pairs move to locked modules (B4 removes the false WO-K:8 gap:
    [redeemer_as_bytes/2] is the locked bare-bytes redeemer spelling). *)
let fc02_owner_hex =
  "0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898"

let fc02_owner = decode_hex fc02_owner_hex

let fc02_message = "Hello, World!"

let fc02_locked_source ~first ~second =
  Printf.sprintf
    ":- module(fc02_probe, [hello_owner/1]).\n\
     :- use_module(cardano_plutus_v3).\n\
     \n\
     :- plutus(v3).\n\
     :- export_validator(hello_owner/1).\n\
     \n\
     hello_owner(script_context(TxInfo, Redeemer, spending_script(_, _))) :-\n\
     \    %s,\n\
     \    %s.\n"
    first second

let fc02_message_leg =
  "redeemer_as_bytes(Redeemer, Msg), Msg = \"Hello, World!\""

let fc02_signer_leg =
  Printf.sprintf "tx_signer(TxInfo, pkh('%s'))" fc02_owner_hex

let hex_of_ascii text =
  let buf = Buffer.create (String.length text * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    text;
  Buffer.contents buf

(** B4 (review r25): WO-K:8 was false — [redeemer_as_bytes/2] is the
    locked bare-bytes redeemer spelling, and the shipped FC02 port gates
    on it. Both leg orders move to locked modules with the same
    order-insensitive verdicts: owner plus message accepts; a wrong
    message, a missing signer, a Constr redeemer and a Minting purpose
    reject. *)
let fc02_spend_ctx ~signatories redeemer =
  let base =
    F_r1.to_script_context_data ~signatories
      (F_r1.Spending
         {
           tx_id = "tx";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = 0;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "cust";
         })
  in
  match base with
  | U.Constr (tag, [ txinfo; _; info ]) ->
      U.Constr (tag, [ txinfo; redeemer; info ])
  | _ -> failwith "script context shape"

let fc02_mint_ctx ~signatories redeemer =
  let base =
    F_r1.to_script_context_data ~signatories
      (F_r1.Minting
         {
           currency_symbol = String.make 28 'd';
           redeemer_int = 0;
           lovelace_have = 0;
           lovelace_need = 0;
         })
  in
  match base with
  | U.Constr (tag, [ txinfo; _; info ]) ->
      U.Constr (tag, [ txinfo; redeemer; info ])
  | _ -> failwith "script context shape"

let test_k04_locked_route_accepts_reordered_fc02_legs _ =
  let sources =
    [
      ("message-first", fc02_locked_source ~first:fc02_message_leg ~second:fc02_signer_leg);
      ("signer-first", fc02_locked_source ~first:fc02_signer_leg ~second:fc02_message_leg);
    ]
  in
  let good_red = U.B (Bytes.of_string fc02_message) in
  let good = fc02_spend_ctx ~signatories:[ fc02_owner ] good_red in
  let wrong_message =
    fc02_spend_ctx ~signatories:[ fc02_owner ]
      (U.B (Bytes.of_string "Goodbye!"))
  in
  let unsigned = fc02_spend_ctx ~signatories:[] good_red in
  let constr_redeemer =
    fc02_spend_ctx ~signatories:[ fc02_owner ]
      (U.Constr (Z.of_int 0, []))
  in
  let minting = fc02_mint_ctx ~signatories:[ fc02_owner ] good_red in
  List.iter
    (fun (label, source) ->
      let arts =
        locked_arts_r1 ~label:("K-04 fc02 " ^ label) source
      in
      assert_bool (label ^ ": owner plus message accepts")
        (Eval_reference.is_unit_success
           (Eval_reference.evaluate_validator_with_data arts good));
      assert_bool (label ^ ": wrong message rejects")
        (Eval_reference.is_failure
           (Eval_reference.evaluate_validator_with_data arts wrong_message));
      assert_bool (label ^ ": missing signer rejects")
        (Eval_reference.is_failure
           (Eval_reference.evaluate_validator_with_data arts unsigned));
      assert_bool (label ^ ": Constr redeemer rejects")
        (Eval_reference.is_failure
           (Eval_reference.evaluate_validator_with_data arts constr_redeemer));
      assert_bool (label ^ ": Minting purpose rejects")
        (Eval_reference.is_failure
           (Eval_reference.evaluate_validator_with_data arts minting)))
    sources

(** Lane 94 r25: the FC04 mint + authority legs both have grounded
    locked spellings ([mints_exactly_one]/[authority_spent] under a
    minting head), so both leg orders move to locked modules with the
    same order-insensitive verdicts. *)

let r1_policy = decode_hex "717796d2566de37baac32a515e85fe32c04219fe990675b1438c76"

let r1_cafe_tag = String.concat "" (List.init 8 (fun _ -> "cafe"))

let r1_cafe_hex = hex_of_ascii r1_cafe_tag

let fc04_locked_source ~first ~second =
  Printf.sprintf
    ":- module(fc04_probe, [go/1]).\n\
     :- use_module(cardano_plutus_v3).\n\
     \n\
     :- plutus(v3).\n\
     :- export_validator(go/1).\n\
     \n\
     go(script_context(Tx, _, minting_script(Policy))) :-\n\
     \    tx_info_mint(Tx, Mint),\n\
     \    %s,\n\
     \    %s.\n"
    first second

let fc04_mint_leg = "mints_exactly_one(Policy, Mint)"

let fc04_authority_leg =
  Printf.sprintf "authority_spent(\"%s\", 0)" r1_cafe_hex

let r1_mint_ctx ~entries ~input_refs =
  F_r1.to_script_context_data
    ~mint:(F_r1.data_mint_value entries)
    ~input_refs
    (F_r1.Minting
       { currency_symbol = r1_policy; redeemer_int = 0; lovelace_have = 0;
         lovelace_need = 0 })

let test_k04_public_route_accepts_reversed_fc04_legs _ =
  let sources =
    [ ("mint-first", fc04_locked_source ~first:fc04_mint_leg
         ~second:fc04_authority_leg);
      ("authority-first", fc04_locked_source ~first:fc04_authority_leg
         ~second:fc04_mint_leg) ]
  in
  let good_entries = [ (r1_policy, [ ("bb", 1) ]) ] in
  let authority = [ (r1_cafe_tag, 0) ] in
  List.iter
    (fun (label, source) ->
      let arts = locked_arts_r1 ~label:("K-04 fc04 " ^ label) source in
      assert_bool (label ^ ": one-token mint of own policy with authority accepts")
        (Eval_reference.is_unit_success
           (Eval_reference.evaluate_validator_with_data arts
              (r1_mint_ctx ~entries:good_entries ~input_refs:authority)));
      assert_bool (label ^ ": empty mint rejects")
        (Eval_reference.is_failure
           (Eval_reference.evaluate_validator_with_data arts
              (r1_mint_ctx ~entries:[] ~input_refs:authority)));
      assert_bool (label ^ ": wrong policy rejects")
        (Eval_reference.is_failure
           (Eval_reference.evaluate_validator_with_data arts
              (r1_mint_ctx
                 ~entries:[ (decode_hex a1_hex, [ ("bb", 1) ]) ]
                 ~input_refs:authority)));
      assert_bool (label ^ ": missing authority rejects")
        (Eval_reference.is_failure
           (Eval_reference.evaluate_validator_with_data arts
              (r1_mint_ctx ~entries:good_entries ~input_refs:[]))))
    sources

(* ------------------------------------------------------------------ *)
(* DEF-K-05 — nits                                                     *)
(* ------------------------------------------------------------------ *)

let test_k05_parse_pluc_cost_guards_huge_digits _ =
  (* Before the guard, a corrupted pluc cost run raised Failure from
     int_of_string; an out-of-range run now reads as missing cost data. *)
  let cost =
    Cabol_cardalog.Relcore.parse_pluc_cost "cpu: 999999999999999999999999 mem: 42"
  in
  assert_equal ~msg:"K-05: huge cpu run reads as missing" None cost.cpu;
  assert_equal ~msg:"K-05: in-range mem parses" (Some 42) cost.mem;
  let cost = Cabol_cardalog.Relcore.parse_pluc_cost "cpu: 1234 mem: 5678" in
  assert_equal ~msg:"K-05: normal cpu parses" (Some 1234) cost.cpu;
  assert_equal ~msg:"K-05: normal mem parses" (Some 5678) cost.mem

let test_k05_scanner_malformed_input_still_refuses_as_parse_error _ =
  (* The catch-alls were narrowed to the expected parse exceptions; ordinary
     malformed record-view input must keep its located parse refusal. *)
  let out =
    compile_surface ~name:"k05-malformed-datum"
      ":- plutus(v3).\n\
       :- purpose(spending).\n\
       datum_type(broken_datum, beneficiary(B)::notatype).\n\
       redeemer(_).\n\
       tx_signed_by(B).\n\
       :- residual_sc.\n"
  in
  assert_bool "K-05: malformed record view has no artifacts"
    (out.Compile.artifacts = None)

let () =
  run_test_tt_main
    ("cardalog defect remediation r1 (WO-K)" >::: [
         "K-01 unfold freshens helper locals per splice"
         >:: test_k01_unfold_freshens_helper_locals_per_splice;
         "K-01 two-call helper is explicitly refused"
         >:: test_k01_two_call_helper_is_explicitly_refused;
         "K-01 single splice still compiles and evaluates"
         >:: test_k01_single_splice_still_compiles_and_evals;
         "K-02 escaped inner quote enforces unescaped bytes"
         >:: test_k02_escaped_inner_quote_enforces_unescaped_bytes;
         "K-02 comma inside quotes stays one argument"
         >:: test_k02_comma_inside_quotes_stays_one_argument;
         "K-02 newline escape unescapes" >:: test_k02_newline_escape_unescapes;
         "K-03 canonical route refuses negatives"
         >:: test_k03_canonical_route_refuses_negatives;
         "K-03 scanner route refuses negative bound"
         >:: test_k03_scanner_route_refuses_negative_bound;
         "K-04 locked route accepts reordered FC02 legs"
         >:: test_k04_locked_route_accepts_reordered_fc02_legs;
         "K-04 public route accepts reversed FC04 legs"
         >:: test_k04_public_route_accepts_reversed_fc04_legs;
         "K-05 parse_pluc_cost guards huge digits"
         >:: test_k05_parse_pluc_cost_guards_huge_digits;
         "K-05 malformed record view still refuses as parse error"
         >:: test_k05_scanner_malformed_input_still_refuses_as_parse_error;
       ])
