(** CABOL CHECKING clauses and the three check classes on the cardano route. *)

open OUnit2

let parse filename source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Ok program -> program
  | Error err ->
      assert_failure
        (Printf.sprintf "%s:%d:%d %s" err.filename err.line err.column
           err.message)

let parse_error source =
  match Cabol_parser.Parse.parse_string ~filename:"check.cabol" source with
  | Ok _ -> assert_failure "expected a parse error"
  | Error err -> err

let header rest =
  "       IDENTIFICATION DIVISION.\n"
  ^ "       CONTRACT-ID. CHECK-DIRECTIVE.\n"
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ rest
  ^ "       DATA DIVISION.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-PARA.\n"
  ^ "           ACCEPT.\n"
  ^ "       END CONTRACT CHECK-DIRECTIVE.\n"

let directives source =
  let program = parse "check.cabol" source in
  program.Cabol_common.Ast.environment.node.check_directives

let test_off_clauses _ =
  let found = directives (header
    "       CHECKING LEDGER-CONTEXT IS OFF.\n\
     CHECKING FAULT-GUARDS IS ON.\n\
     CHECKING PURPOSE IS OFF.\n") in
  let names =
    List.map (fun d -> Cabol_common.Check_policy.name d.Cabol_common.Check_policy.klass)
      found
  in
  assert_equal ~printer:(String.concat ",")
    [ "ledger-context"; "purpose" ] names;
  match found with
  | ledger :: _ ->
      assert_equal ~printer:string_of_int 7 ledger.line;
      assert_bool "column is at CHECKING" (ledger.column >= 0)
  | [] -> assert_failure "no directive"

let show_code = function None -> "none" | Some code -> code

let test_unknown_class _ =
  let err = parse_error (header "       CHECKING NOPE IS OFF.\n") in
  assert_equal ~printer:show_code (Some "PARSE-043") err.diagnostic_code;
  assert_bool "lists the classes" 
    (let msg = err.message in
     let has s = 
       let len = String.length s in
       let rec go i =
         if i + len > String.length msg then false
         else if String.sub msg i len = s then true
         else go (i + 1)
       in
       go 0
     in
     has "LEDGER-CONTEXT" && has "FAULT-GUARDS" && has "PURPOSE")

let test_bad_state _ =
  let err = parse_error (header "       CHECKING PURPOSE IS MAYBE.\n") in
  assert_equal ~printer:show_code (Some "PARSE-043") err.diagnostic_code

let read_file path =
  let ic = open_in path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let rec error_messages = function
  | Cabol_cps.Cps_ast.TError message -> [ message ]
  | Cabol_cps.Cps_ast.TLocated (_, term) -> error_messages term
  | Cabol_cps.Cps_ast.TValue _ | Cabol_cps.Cps_ast.TVar _ -> []
  | Cabol_cps.Cps_ast.TLet (_, rhs, body) ->
      error_messages rhs @ error_messages body
  | Cabol_cps.Cps_ast.TLetCont (_, _, cont, body) ->
      error_messages cont @ error_messages body
  | Cabol_cps.Cps_ast.TApp (fn, args) ->
      error_messages fn @ List.concat (List.map error_messages args)
  | Cabol_cps.Cps_ast.TContApp (_, args) ->
      List.concat (List.map error_messages args)
  | Cabol_cps.Cps_ast.TPrimApp (_, args, _) ->
      List.concat (List.map error_messages args)
  | Cabol_cps.Cps_ast.TIf (cond, yes, no) ->
      error_messages cond @ error_messages yes @ error_messages no
  | Cabol_cps.Cps_ast.TSelect (term, _) -> error_messages term
  | Cabol_cps.Cps_ast.TConstr (_, fields) ->
      List.concat_map error_messages fields
  | Cabol_cps.Cps_ast.TCase (s, branches) ->
      error_messages s @ List.concat_map error_messages branches
  | Cabol_cps.Cps_ast.THalt term -> error_messages term

let messages cli source =
  let program = parse "family_vesting_claim.cabol" source in
  let cps =
    Cir_fixture.lower ~check_cli:cli program
  in
  error_messages cps.Cabol_cps.Cps_ast.body

let cli_unchecked names =
  let rec add cli = function
    | [] -> cli
    | name :: rest ->
        match Cabol_common.Check_policy.add_unchecked cli name with
        | Ok cli -> add cli rest
        | Error message -> assert_failure message
  in
  add Cabol_common.Check_policy.empty_cli names

let contains needle messages =
  List.exists (fun message -> message = needle) messages

let count needle messages =
  List.fold_left
    (fun n message -> if message = needle then n + 1 else n)
    0 messages

let fixture_messages flags =
  messages (cli_unchecked flags)
    (read_file "test/family/locked_fc01/family_vesting_claim.cabol")

(* On the Cardano IR route the preamble rejects with generic `cir:`
   messages instead of the legacy per-field S-02A strings: the
   ScriptContext tag, the ScriptInfo purpose tag, the declared
   LINKAGE layout shapes (among them the datum DEADLINE kind), the
   ScriptInfo payload kinds, and the integer kind guards. *)
let context_tag = "cir: bad ScriptContext"
let purpose_tag = "cir: wrong purpose"
let linkage_shape = "cir: invalid LINKAGE field"
let payload_kind = "cir: invalid ScriptInfo payload"
let int_kind = "cir: expected integer Data"

let test_default_keeps_checks _ =
  let found = fixture_messages [] in
  assert_bool "context tag" (contains context_tag found);
  assert_bool "purpose tag" (contains purpose_tag found);
  assert_bool "declared layout shapes" (count linkage_shape found > 0);
  assert_bool "integer kind guards" (count int_kind found > 0)

let test_ledger_drops_context_shape _ =
  (* Ledger-context off drops the ScriptContext tag comparison and
     the eager declared-layout walk (nested ill-typed content is
     unchecked on this route); the purpose tag comparison stays. *)
  let checked = fixture_messages [] in
  let found = fixture_messages [ "ledger-context" ] in
  assert_bool "context tag dropped" (not (contains context_tag found));
  assert_bool "purpose tag stays" (contains purpose_tag found);
  assert_bool "declared layout walk dropped"
    (count linkage_shape found < count linkage_shape checked)

let test_purpose_drops_scriptinfo_tag _ =
  (* The ScriptInfo kind probes keep their reject text. Turning
     purpose off removes only the tag comparison. *)
  let checked = fixture_messages [] in
  let found = fixture_messages [ "purpose" ] in
  assert_bool "purpose tag comparison dropped"
    (count purpose_tag found < count purpose_tag checked);
  assert_bool "constructor kind stays" (contains payload_kind found);
  assert_bool "context tag stays" (contains context_tag found)

let test_fault_guards_drop_deadline_kind _ =
  (* Fault-guards off replaces the chooseData integer guards with
     partial-builtin faults, so the named integer-kind rejections
     (the DEADLINE kind among them) drop; tags stay. *)
  let checked = fixture_messages [] in
  let found = fixture_messages [ "fault-guards" ] in
  assert_bool "integer kind guards dropped"
    (count int_kind found < count int_kind checked);
  assert_bool "context tag stays" (contains context_tag found);
  assert_bool "purpose tag stays" (contains purpose_tag found)

let test_checked_beats_source _ =
  let program =
    parse "check.cabol"
      (header "       CHECKING LEDGER-CONTEXT IS OFF.\n\
               CHECKING PURPOSE IS OFF.\n")
  in
  let cli =
    match
      Cabol_common.Check_policy.add_checked
        Cabol_common.Check_policy.empty_cli "all"
    with
    | Ok cli -> cli
    | Error message -> assert_failure message
  in
  let policy =
    Cabol_common.Check_policy.merge ~cli
      ~source:program.Cabol_common.Ast.environment.node.check_directives
  in
  assert_bool "audit build is on" (not (Cabol_common.Check_policy.any_off policy))

let suite =
  "cabol_check_directive" >::: [
    "off clauses" >:: test_off_clauses;
    "unknown class" >:: test_unknown_class;
    "bad state" >:: test_bad_state;
    "default keeps checks" >:: test_default_keeps_checks;
    "ledger drops context" >:: test_ledger_drops_context_shape;
    "purpose drops tag" >:: test_purpose_drops_scriptinfo_tag;
    "fault guards drop deadline" >:: test_fault_guards_drop_deadline_kind;
    "checked beats source" >:: test_checked_beats_source;
  ]

let () = run_test_tt_main suite
