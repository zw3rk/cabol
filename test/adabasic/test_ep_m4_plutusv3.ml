(* EP-ADABASIC M4: PlutusV3 as a source module.

   The shipped PlutusV3.abas owns the primitive names; the compiler keeps
   one primitive table built from it, with the bespoke OCaml checkers
   behind the table. Proved through the public check surface:

   - every declared intrinsic (37) dispatches to its bespoke checker:
     the () call gives that intrinsic's arity error (or checks, for the
     five nullary legs: payload-free for the MINTING leg, on the WITH
     PAYLOAD twin for the four REWARDING/VOTING legs the decided
     check == compile law refuses payload-free);
   - every declared intrinsic gates on its declared requirement (R1,
     R2 and wrong-purpose refusals);
   - every declared context field (6) resolves and gates on its
     declared requirement;
   - unknown names are still refused (unknown function / field);
   - the locked fixture keeps its verdicts. *)

open OUnit2

module Check = Cabol_adabasic.Basic_check
module Syntax = Cabol_adabasic.Syntax
module Ctx = Ep_purpose_context

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let r1_source lines =
  String.concat "\n"
    ([ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V" ]
    @ lines @ [ "END VALIDATOR"; "END CONTRACT"; "" ])

let r1_context_source lines =
  String.concat "\n"
    ([ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V";
       "CONTEXT Ctx AS SCRIPTCONTEXT" ]
    @ lines @ [ "END VALIDATOR"; "END CONTRACT"; "" ])

let purpose_source purpose_line lines =
  String.concat "\n"
    ([ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V"; purpose_line ]
    @ lines @ [ "END VALIDATOR"; "END CONTRACT"; "" ])

let r2_source = purpose_source "  ANY CONTEXT Ctx"

let named_source token =
  purpose_source ("  " ^ token ^ " CONTEXT Ctx")

let check_error label source =
  match Check.check_source ~filename:"m4.abas" source with
  | Ok _ -> assert_failure (label ^ " unexpectedly checked")
  | Error error -> error

let check_ok label source =
  match Check.check_source ~filename:"m4.abas" source with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        (label ^ " check failed: " ^ Syntax.error_to_string error)

let expect_code label ~code source =
  let error = check_error label source in
  assert_equal ~msg:(label ^ " code") ~printer:(fun s -> s) code
    error.Syntax.code

(* ------------------------------------------------------------------ *)
(* The 37 declared intrinsics                                           *)

type class_ =
  | Noctx
  | Txn
  | Red
  | Named of string

(* Name, requirement class, arity. The arities and classes are the
   bespoke checkers' contract, re-stated here from the shipped module. *)
let intrinsics =
  [ ("SIGNER_PRESENT", Noctx, 2); ("HAS_SIGNER", Txn, 1);
    ("VALIDITY_STARTS_AT_OR_AFTER", Noctx, 2);
    ("OUTPUT_PAID_TO", Txn, 2); ("TRANSACTION_SIGNED_BY", Txn, 1);
    ("TRANSACTION_REDEEMER_MESSAGE", Red, 1);
    ("TRANSACTION_AUTHORITY_SPENT", Txn, 2);
    ("TRANSACTION_MINTS_EXACTLY_ONE", Txn, 0);
    ("TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER", Txn, 1);
    ("TRANSACTION_VALIDITY_STARTS_AFTER", Txn, 1);
    ("VALUE_PAID_TO_AT_LEAST", Txn, 2); ("SHA2_256_EQ", Noctx, 2);
    ("OUTPUTS_PAY_ASSET_AT_LEAST", Txn, 4);
    ("INPUTS_PAY_ASSET_AT_LEAST", Txn, 3);
    ("MINTS_ASSET_AT_LEAST", Txn, 3);
    (* Residual-closure 2026-10-05 stage R4 lane R4MV: the exact-quantity
       spending-side mint read (equality twin of MINTS_ASSET_AT_LEAST). *)
    ("MINTS_ASSET_EXACTLY", Txn, 3);
    ("OUTPUT_PAID_ANY_ASSET", Txn, 3);
    ("CONTINUATION_DATUM_INT_AT_LEAST", Txn, 5);
    ("CONTINUATION_DATUM_BYTES_EQUAL", Txn, 5);
    ("OWN_SCRIPT_CREDENTIAL_EQ", Named "SPENDING", 1);
    ("OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT", Named "SPENDING", 3);
    ("OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT", Named "SPENDING", 2);
    ("REWARD_CREDENTIAL_EQ", Named "REWARDING", 1);
    ("REWARD_PAYS_TO_KEY", Named "REWARDING", 1);
    ("REWARD_WITHDRAWN_PRESENT", Named "REWARDING", 0);
    ("REWARD_WITHDRAWN_AT_LEAST", Named "REWARDING", 1);
    ("MINTS_OWN_ASSET_AT_LEAST", Named "MINTING", 2);
    ("MINTS_OWN_ASSET_PRESENT", Named "MINTING", 1);
    ("MINTS_OWN_ASSETS_EXACTLY", Named "MINTING", 1);
    ("CERT_AT_INDEX", Named "CERTIFYING", 1);
    ("CERT_CREDENTIAL_IS", Named "CERTIFYING", 1);
    ("VOTER_IS_COMMITTEE", Named "VOTING", 0);
    ("VOTER_IS_DREP", Named "VOTING", 0);
    ("VOTER_IS_STAKE_POOL", Named "VOTING", 0);
    ("VOTER_CREDENTIAL_IS", Named "VOTING", 1);
    ("PROPOSAL_DEPOSIT_AT_LEAST", Named "PROPOSING", 1);
    ("PROPOSAL_ACTION_IS", Named "PROPOSING", 1) ]

let own_source = function
  | Noctx -> r1_source
  | Txn | Red -> r2_source
  | Named token -> named_source token

let other_token token =
  if String.equal token "SPENDING" then "MINTING" else "SPENDING"

(* Lane 99 r5 N1: a payload-free body of only the purpose's own family
   legs is refused by check with the exact route triple compile reports
   (decided check == compile law). The WITH PAYLOAD twins below carry the
   same leg under the same purpose; the old payload-free bodies keep
   exact refusal pins in the dispatch test. *)
let named_payload_record token =
  match token with
  | "REWARDING" ->
      ( "RewardPayload",
        [ "PayTo AS Credential"; "StakeKey AS PaymentKeyHash"; "Min AS Integer" ]
      )
  | "CERTIFYING" -> ("CertPayload", [ "At AS Integer"; "Who AS Credential" ])
  | "VOTING" -> ("VotePayload", [ "Who AS Credential" ])
  | _ -> ("ProposalPayload", [ "Bound AS Integer"; "Who AS Credential" ])

let named_payload_source token legs =
  let record, fields = named_payload_record token in
  String.concat "\n"
    ([ "CONTRACT T"; "TARGET PlutusV3"; "TYPE " ^ record ^ " AS RECORD" ]
    @ List.map (fun field -> "  " ^ field) fields
    @ [ "END TYPE"; "VALIDATOR V"; "  " ^ token ^ " CONTEXT Ctx";
        "  WITH PAYLOAD AS " ^ record ]
    @ legs @ [ "  END WITH"; "END VALIDATOR"; "END CONTRACT"; "" ])

let named_refuse_message token =
  let legs, route_code =
    match token with
    | "REWARDING" -> ("REWARD_*", "ABAS-XR-CORE")
    | "CERTIFYING" -> ("CERT_*", "ABAS-XA-CORE")
    | "VOTING" -> ("VOTER_*", "ABAS-XA-CORE")
    | _ -> ("PROPOSAL_*", "ABAS-XA-CORE")
  in
  Printf.sprintf
    "[%s] a %s CONTEXT validator decodes its policy payload with \
     WITH PAYLOAD AS <record> and states %s REQUIRE legs before ACCEPT"
    route_code token legs

let expect_named_refusal label token source =
  let message = named_refuse_message token in
  let error = check_error label source in
  assert_equal ~msg:(label ^ " code") ~printer:(fun s -> s) "ABAS-LOWER"
    error.Syntax.code;
  assert_equal ~msg:(label ^ " line") ~printer:string_of_int 3
    error.Syntax.span.Syntax.start.Syntax.line;
  assert_equal ~msg:(label ^ " column") ~printer:string_of_int 1
    error.Syntax.span.Syntax.start.Syntax.column;
  assert_equal ~msg:(label ^ " message") ~printer:(fun s -> s) message
    error.Syntax.message;
  (* Compile runs check first, so the same triple surfaces there. *)
  let out = Ctx.Canonical.compile_source ~filename:"m4.abas" source in
  assert_equal ~msg:(label ^ " artifacts") None out.Ctx.Compile.artifacts;
  assert_equal ~msg:(label ^ " compile triple") ~printer:(fun s -> s)
    (Printf.sprintf "m4.abas:3:1: error: [ABAS-LOWER] %s" message)
    (Ctx.diagnostics_text out.Ctx.Compile.diagnostics)

let test_intrinsic_dispatch _ =
  assert_equal ~msg:"37 declared intrinsics" ~printer:string_of_int 37
    (List.length intrinsics);
  List.iter
    (fun (name, class_, arity) ->
      let label = "dispatch " ^ name in
      let source =
        (* LD-A2 (lane 89): the nullary mint read has no lowering under
           ANY CONTEXT (check refuses it there), so it dispatches under
           the mint-only MINTING purpose that owns it (GEN-5). *)
        if String.equal name "TRANSACTION_MINTS_EXACTLY_ONE" then
          String.concat "\n"
            ([ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V MINTING" ]
            @ [ "  REQUIRE " ^ name ^ "()"; "  ACCEPT" ]
            @ [ "END VALIDATOR"; "END CONTRACT"; "" ])
        else own_source class_ [ "  REQUIRE " ^ name ^ "()"; "  ACCEPT" ]
      in
      if arity = 0 then
        match class_ with
        | Named token ->
            (* The leg dispatches under its purpose: it checks on the
               WITH PAYLOAD twin, and the old payload-free body keeps
               the exact route refusal triple. *)
            check_ok (label ^ " payload")
              (named_payload_source token
                 [ "  REQUIRE " ^ name ^ "()"; "  ACCEPT" ]);
            expect_named_refusal label token source
        | _ -> check_ok label source
      else
        let error = check_error label source in
        assert_bool (label ^ " names the intrinsic: " ^ error.Syntax.message)
          (contains ~needle:name error.Syntax.message);
        assert_bool
          (label ^ " pins arity " ^ string_of_int arity ^ ": "
          ^ error.Syntax.message)
          (contains
             ~needle:(Printf.sprintf "exactly %d argument" arity)
             error.Syntax.message))
    intrinsics

let test_intrinsic_gates _ =
  List.iter
    (fun (name, class_, _) ->
      let call = [ "  REQUIRE " ^ name ^ "()"; "  ACCEPT" ] in
      (match class_ with
      | Noctx -> ()
      | _ ->
          expect_code ("R1 refuses " ^ name) ~code:"ABAS-E2310"
            (r1_context_source call));
      (match class_ with
      | Named _ ->
          expect_code ("R2 refuses " ^ name) ~code:"ABAS-E2311"
            (r2_source call)
      | _ -> ());
      (match class_ with
      | Named token ->
          expect_code ("wrong purpose refuses " ^ name) ~code:"ABAS-E2312"
            (named_source (other_token token) call)
      | _ -> ()))
    intrinsics

(* ------------------------------------------------------------------ *)
(* The 6 declared context fields                                        *)

let fields = [ "Script"; "Redeemer"; "ValidityEnd"; "Signers"; "ValidityStart" ]

let test_field_r1_refusals _ =
  List.iter
    (fun field ->
      expect_code ("R1 refuses Ctx." ^ field) ~code:"ABAS-E2310"
        (r1_context_source [ "  REQUIRE Ctx." ^ field; "  ACCEPT" ]))
    fields;
  expect_code "R1 refuses the Datum DIM" ~code:"ABAS-E2310"
    (r1_context_source
       [ "  DIM D AS VestingDatum = Ctx.Datum"; "  ACCEPT" ])

let gate_passed label error =
  let code = error.Syntax.code in
  assert_bool
    (label ^ " gate passed, got " ^ code ^ ": " ^ error.Syntax.message)
    (not
       (String.equal code "ABAS-E2310" || String.equal code "ABAS-E2311"
      || String.equal code "ABAS-E2312" || String.equal code "ABAS-E2218"))

let test_field_gate_pass _ =
  (* Transaction fields read under R2: the gate passes (the bare
     REQUIRE mis-types after it, which is not a gate refusal). *)
  List.iter
    (fun field ->
      let error =
        check_error ("R2 reads Ctx." ^ field)
          (r2_source [ "  REQUIRE Ctx." ^ field; "  ACCEPT" ])
      in
      gate_passed ("R2 reads Ctx." ^ field) error)
    [ "Signers"; "ValidityStart" ];
  (* ValidityEnd under R2 reaches the LD-A2 fence rule. *)
  expect_code "R2 bare ValidityEnd" ~code:"ABAS-E2401"
    (r2_source
       [ "  COMPUTE E AS PosixTime = Ctx.ValidityEnd"; "  ACCEPT" ]);
  (* Redeemer under R2: the gate passes. *)
  let redeemer_error =
    check_error "R2 reads Ctx.Redeemer"
      (r2_source [ "  REQUIRE Ctx.Redeemer"; "  ACCEPT" ])
  in
  gate_passed "R2 reads Ctx.Redeemer" redeemer_error;
  (* Script narrows under SPENDING and is refused narrowing under R2;
     both prove the field resolves. *)
  check_ok "SPENDING narrows Ctx.SCRIPT"
    (named_source "SPENDING"
       [ "  WITH Ctx.SCRIPT AS SPENDING"; "    ACCEPT"; "  END WITH" ]);
  expect_code "R2 refuses narrowing" ~code:"ABAS-E2311"
    (r2_source
       [ "  WITH Ctx.SCRIPT AS SPENDING"; "    ACCEPT"; "  END WITH" ]);
  (* Datum under a wrong purpose is refused before any type lookup. *)
  expect_code "MINTING refuses the Datum DIM" ~code:"ABAS-E2312"
    (named_source "MINTING"
       [ "  DIM D AS VestingDatum = Ctx.Datum"; "  ACCEPT" ])

(* ------------------------------------------------------------------ *)
(* Unknown names stay refused                                           *)

let test_unknown_names _ =
  let call_error =
    check_error "misspelled intrinsic"
      (r1_source [ "  REQUIRE SIGNER_PRESEN()"; "  ACCEPT" ])
  in
  assert_bool
    ("misspelled intrinsic is an unknown function: "
    ^ call_error.Syntax.message)
    (contains ~needle:"unknown function" call_error.Syntax.message);
  let field_error =
    check_error "misspelled field"
      (r1_context_source [ "  REQUIRE Ctx.Signer"; "  ACCEPT" ])
  in
  assert_bool
    ("misspelled field is unknown: " ^ field_error.Syntax.message)
    (contains ~needle:"unknown ScriptContext field"
       field_error.Syntax.message)

(* ------------------------------------------------------------------ *)
(* The locked fixture keeps its verdicts                                *)

let project_root =
  let rec search directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then
      directory
    else
      let parent = Filename.dirname directory in
      if String.equal parent directory then
        failwith "ep m4 test: could not find project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

(* ------------------------------------------------------------------ *)
(* The declared parameter lists are checked claims (fix-up B-4)         *)

(* Every [DECLARE INTRINSIC NAME(params)] line of the shipped module:
   the name and the declared parameter count. *)
let declared_intrinsics path =
  let prefix = "DECLARE INTRINSIC " in
  In_channel.with_open_text path In_channel.input_all
  |> String.split_on_char '\n'
  |> List.filter_map (fun line ->
         if not (String.starts_with ~prefix line) then None
         else
           let rest =
             String.sub line (String.length prefix)
               (String.length line - String.length prefix)
           in
           let open_paren = String.index rest '(' in
           let close_paren = String.index_from rest open_paren ')' in
           let name = String.sub rest 0 open_paren in
           let params =
             String.trim
               (String.sub rest (open_paren + 1)
                  (close_paren - open_paren - 1))
           in
           let count =
             if String.equal params "" then 0
             else List.length (String.split_on_char ',' params)
           in
           Some (name, count))

(* The checkers say "exactly N argument(s)" or, for a nullary leg,
   "expects no arguments". *)
let arity_phrase count =
  if count = 0 then "no argument" else Printf.sprintf "exactly %d argument" count

let is_arity_error name message =
  contains ~needle:name message
  && ((contains ~needle:"exactly " message
       && contains ~needle:" argument" message)
      || contains ~needle:"no argument" message)

let test_declared_parameter_counts _ =
  let path =
    Filename.concat project_root "src/adabasic/lib/PlutusV3.abas"
  in
  let declared = declared_intrinsics path in
  assert_equal ~msg:"declared intrinsics read from PlutusV3.abas"
    ~printer:string_of_int (List.length intrinsics) (List.length declared);
  let call name count =
    let arguments = String.concat ", " (List.init count (fun _ -> "1")) in
    [ "  REQUIRE " ^ name ^ "(" ^ arguments ^ ")"; "  ACCEPT" ]
  in
  List.iter
    (fun (name, count) ->
      let class_ =
        match List.find_opt (fun (n, _, _) -> String.equal n name) intrinsics
        with
        | Some (_, class_, _) -> class_
        | None -> assert_failure (name ^ " declared but not in the test table")
      in
      (* Exactly the declared count: never an arity answer. *)
      (match
         Check.check_source ~filename:"m4.abas"
           (own_source class_ (call name count))
       with
      | Ok _ -> ()
      | Error error ->
          assert_bool
            (name ^ " with its declared " ^ string_of_int count
           ^ " argument(s) got an arity error: " ^ error.Syntax.message)
            (not (is_arity_error name error.Syntax.message)));
      (* One more: the arity answer, naming the declared count. *)
      let error =
        check_error (name ^ " with one extra argument")
          (own_source class_ (call name (count + 1)))
      in
      assert_bool
        (Printf.sprintf "%s with %d arguments pins exactly %d: %s" name
           (count + 1) count error.Syntax.message)
        (is_arity_error name error.Syntax.message
        && contains ~needle:(arity_phrase count) error.Syntax.message))
    declared

let test_fixture_verdicts _ =
  let path =
    Filename.concat project_root
      "test/family/locked_fc01/family_vesting_claim.abas"
  in
  assert_bool "locked fixture exists" (Sys.file_exists path);
  let source = In_channel.with_open_text path In_channel.input_all in
  (* The M2 matrix proves the accept verdicts; here the fixture must
     still check, compile, and reject off-purpose contexts. *)
  check_ok "locked fixture checks" source;
  let arts =
    Ctx.compile_ok "locked fixture" ~filename:"family_vesting_claim.abas"
      source
  in
  Ctx.reject arts "fixture rejects malformed script info"
    (Ctx.malformed_context ());
  Ctx.reject arts "fixture rejects a certifying context"
    (Ctx.context_of_purpose Cabol_kernel.Script_context.Certifying)

(* ------------------------------------------------------------------ *)

let suite =
  "EP-ADABASIC M4 (PlutusV3 as a source module)"
  >::: [ "intrinsic dispatch" >:: test_intrinsic_dispatch;
         "intrinsic gates" >:: test_intrinsic_gates;
         "field R1 refusals" >:: test_field_r1_refusals;
         "field gate pass" >:: test_field_gate_pass;
         "unknown names" >:: test_unknown_names;
         "declared parameter counts" >:: test_declared_parameter_counts;
         "fixture verdicts" >:: test_fixture_verdicts ]

let () = run_test_tt_main suite
