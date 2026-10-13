(* Gap-closure 2026-10-03 lane QR-A: route landing — the base parse route
   accepts the locked FC01 surface (WO-QR-adabasic). The locked fixture is
   byte-frozen and its route flip IS this lane, so the tests are route and
   parse-tree value assertions, not structural smoke:

   - the frozen fixture itself parses exit 0 through the real CLI route
     (test/family/locked_fc01/family_vesting_claim.abas, invoked by path,
     never rewritten);
   - each locked form is exercised by a minimal program and pinned in the
     parse tree: undotted TARGET PlutusV3 (dotted keeps parsing), USES
     modules (one per line), the SPENDING CONTEXT purpose line (purpose +
     context in the AST), DIM .. AS .. = .. (Dim_init with the initializer
     expression), and the fixture's REQUIRE membership / validity-start
     comparison legs;
   - located diagnostics for malformed variants of every new form: MINTING
     CONTEXT (ABAS-E2280 — only SPENDING CONTEXT is sanctioned, ABA-20), a
     two-token VALIDATOR header with no purpose line (ABAS-E2101), malformed
     USES lines (ABAS-E2101), a dangling DIM initializer (ABAS-E2101);
   - checked-route honesty gates: DIM with an initializer has no checked
     lowering for unlowered shapes (ABAS-E2279 — since residual-closure
     lane AD the sanctioned datum-module form lowers through the mined
     module set, so this file pins the gate for the shapes the lane does
     NOT lower; the declared type still resolves first so an unresolved
     USES-module type reports the real problem ABAS-E2201); the undotted
     target checks to the same PlutusV3 target;
   - pre-lock regression: every FC00..FC07 canonical example still parses
     exit 0 through the real route, and the route classifier still puts the
     locked surface on the Canonical route. *)

open OUnit2

module A = Cabol_adabasic
module Canonical = A.Adabasic_canonical_cli
module Parser = A.Syntax_parser
module Ast = A.Syntax_ast
module Check = A.Basic_check
module Core = A.Basic_core
module Format = A.Syntax_format
module Syntax = A.Syntax

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

(* ------------------------------------------------------------------ *)
(* Paths — the project root by walking up from the test executable.    *)

let project_root =
  let rec search directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then
      directory
    else
      let parent = Filename.dirname directory in
      if String.equal parent directory then
        failwith "qr route landing test: could not find project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let adabasic_exe =
  Filename.concat project_root "_build/default/src/adabasic/adabasic_main.exe"

let skip_if_no_exe () =
  skip_if (not (Sys.file_exists adabasic_exe)) "adabasic_main.exe not built"

(* The byte-frozen locked fixture — read and hashed elsewhere, NEVER
   rewritten; the route is invoked on the repo path. *)
let fixture_path =
  Filename.concat project_root
    "test/family/locked_fc01/family_vesting_claim.abas"

let read_file path = In_channel.with_open_text path In_channel.input_all

(* Run the real CLI route; returns (exit_code, merged stdout+stderr). *)
let run_route argument path =
  let out_path = Filename.temp_file "qr_route_landing" ".out" in
  let command =
    Printf.sprintf "%s %s %s > %s 2>&1"
      (Filename.quote adabasic_exe) argument (Filename.quote path)
      (Filename.quote out_path)
  in
  let status = Sys.command command in
  let output = read_file out_path in
  Sys.remove out_path;
  (status, output)

(* ------------------------------------------------------------------ *)
(* Parse helpers                                                       *)

let parse_ok ~filename source =
  match Parser.parse ~filename source with
  | Ok program -> program
  | Error error ->
      assert_failure
        (Printf.sprintf "parse unexpectedly failed: %s"
           (Parser.error_to_string error))

let parse_error ~filename source =
  match Parser.parse ~filename source with
  | Ok _ -> assert_failure "parse unexpectedly succeeded"
  | Error error -> error

let expect_located_parse_error ~label ~filename ~line ~column ~code source =
  let error = parse_error ~filename source in
  assert_equal ~msg:(label ^ ": code") ~printer:(fun s -> s) code error.code;
  assert_equal ~msg:(label ^ ": filename") ~printer:(fun s -> s) filename
    error.span.start.filename;
  assert_equal ~msg:(label ^ ": line") ~printer:string_of_int line
    error.span.start.line;
  assert_equal ~msg:(label ^ ": column") ~printer:string_of_int column
    error.span.start.column

let identifier_spelling (name : Ast.identifier) = name.spelling

(* ------------------------------------------------------------------ *)
(* The locked fixture                                                  *)

let test_locked_fixture_route_parses _ =
  skip_if_no_exe ();
  assert_bool "the frozen locked fixture exists" (Sys.file_exists fixture_path);
  let status, output = run_route "parse" fixture_path in
  assert_equal ~msg:"locked fixture parse exit" ~printer:string_of_int 0 status;
  assert_bool
    ( "locked fixture summary names the contract: " ^ output)
    (contains ~needle:"contract: FamilyVestingClaim" output);
  assert_bool
    ("locked fixture summary names the undotted target: " ^ output)
    (contains ~needle:"target: PlutusV3" output);
  assert_bool
    ("locked fixture summary names the validator and purpose: " ^ output)
    (contains ~needle:"validator 1: Claim (purpose: SPENDING" output);
  (* EP-ADABASIC M2 changes this pin on purpose (WO-EP-ADABASIC): the
     checker learned Ctx.Signers and Ctx.ValidityStart, so the locked
     fixture now checks exit 0 and the old ABAS-E2218 refusal is gone.
     The DIM still resolves (no E2201, no E2279 gate); the M2 suite
     (test_ep_m2_general) pins the fixture's compile and verdicts.
     (Prior: lane AD closed the DIM gate; the checked route then
     honestly rejected the fixture — its signer leg reads Ctx.Signers, which is not a sanctioned
     ScriptContext read (the sanctioned spelling is TRANSACTION_SIGNED_BY
     over the datum field) — and the diagnostic has MOVED PAST the DIM: it
     is the located Ctx.Signers refusal at line 10, never the old
     unresolved-type refusal at line 7. *)
  let check_status, check_output = run_route "check" fixture_path in
  assert_equal ~msg:"locked fixture check exit" ~printer:string_of_int 0
    check_status;
  assert_bool
    ("locked fixture check no longer refuses Ctx.Signers: " ^ check_output)
    (not
       (contains
          ~needle:"[ABAS-E2218] unknown ScriptContext field \"Signers\""
          check_output));
  assert_bool
    ("locked fixture check no longer refuses at the DIM: " ^ check_output)
    (not (contains ~needle:"[ABAS-E2201] unknown type \"VestingDatum\""
            check_output));
  assert_bool
    ("locked fixture check no longer gates the DIM: " ^ check_output)
    (not (contains ~needle:"[ABAS-E2279]" check_output))

(* The fixture's parse tree: every locked form lands in the AST. *)
let test_locked_fixture_parse_tree _ =
  let source = read_file fixture_path in
  let program = parse_ok ~filename:"family_vesting_claim.abas" source in
  assert_equal "FamilyVestingClaim" program.envelope.name.spelling;
  (match program.target with
   | Some target -> assert_equal "PlutusV3" target.spelling
   | None -> assert_failure "locked fixture lost its target");
  assert_equal 1 (List.length program.uses);
  assert_equal "VestingDatumV1"
    (identifier_spelling (List.hd program.uses));
  assert_equal 1 (List.length program.validators);
  let validator = List.hd program.validators in
  assert_equal "Claim" validator.name.spelling;
  assert_equal (Some Ast.Spending) validator.Ast.purpose;
  (match validator.context with
   | Some context -> assert_equal "Ctx" context.spelling
   | None -> assert_failure "locked fixture lost its SPENDING CONTEXT name");
  assert_equal 4 (List.length validator.items);
  let item node = List.nth validator.items node in
  (match item 0 with
   | Ast.Declaration { node = Ast.Dim_init (name, type_name, value); _ } ->
       assert_equal "ClaimDatum" name.spelling;
       assert_equal "VestingDatum" type_name.spelling;
       (match value.node with
        | Ast.Field_projection (receiver, field) -> (
            match receiver.node with
            | Ast.Identifier ctx -> assert_equal "Ctx" ctx.spelling
            | _ -> assert_failure "DIM initializer receiver is not Ctx");
            assert_equal "Datum" field.spelling
        | _ -> assert_failure "DIM initializer is not Ctx.Datum")
   | _ -> assert_failure "first fixture item is not the initialized DIM");
  let require node =
    match item node with
    | Ast.Statement { node = Ast.Require condition; _ } -> condition
    | _ -> assert_failure (Printf.sprintf "fixture item %d is not a REQUIRE" node)
  in
  (* REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers — typed membership. *)
  (match (require 1).node with
   | Ast.Membership (element, collection) -> (
       (match element.node with
        | Ast.Field_projection (receiver, field) -> (
            match receiver.node with
            | Ast.Identifier name -> assert_equal "ClaimDatum" name.spelling
            | _ -> assert_failure "membership element receiver is not the local");
            assert_equal "Beneficiary" field.spelling
        | _ -> assert_failure "membership element is not ClaimDatum.Beneficiary");
       (match collection.node with
        | Ast.Field_projection (receiver, field) -> (
            match receiver.node with
            | Ast.Identifier name -> assert_equal "Ctx" name.spelling
            | _ -> assert_failure "membership collection receiver is not Ctx");
            assert_equal "Signers" field.spelling
        | _ -> assert_failure "membership collection is not Ctx.Signers"))
   | _ -> assert_failure "second fixture item is not a membership REQUIRE");
  (* REQUIRE Ctx.ValidityStart >= ClaimDatum.Deadline — validity fence. *)
  (match (require 2).node with
   | Ast.Binary (Ast.Greater_equal, left, right) -> (
       (match left.node with
        | Ast.Field_projection (receiver, field) -> (
            match receiver.node with
            | Ast.Identifier name -> assert_equal "Ctx" name.spelling
            | _ -> assert_failure "fence left receiver is not Ctx");
            assert_equal "ValidityStart" field.spelling
        | _ -> assert_failure "fence left is not Ctx.ValidityStart");
       (match right.node with
        | Ast.Field_projection (receiver, field) -> (
            match receiver.node with
            | Ast.Identifier name -> assert_equal "ClaimDatum" name.spelling
            | _ -> assert_failure "fence right receiver is not the local");
            assert_equal "Deadline" field.spelling
        | _ -> assert_failure "fence right is not ClaimDatum.Deadline"))
   | _ -> assert_failure "third fixture item is not a >= fence REQUIRE");
  (match item 3 with
   | Ast.Statement { node = Ast.Accept; _ } -> ()
   | _ -> assert_failure "fourth fixture item is not ACCEPT")

(* The route classifier must put the locked surface on the Canonical route
   (RT-A1), never Narrowing or Legacy. *)
let test_locked_fixture_route_classification _ =
  let source = read_file fixture_path in
  assert_equal Canonical.Canonical
    (Canonical.route_source ~filename:"family_vesting_claim.abas" source)

(* ------------------------------------------------------------------ *)
(* Per-form minimal programs                                           *)

let test_undotted_and_dotted_target _ =
  let undotted =
    parse_ok ~filename:"target.abas"
      "CONTRACT T\nTARGET PlutusV3\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  (match undotted.target with
   | Some target -> assert_equal "PlutusV3" target.spelling
   | None -> assert_failure "undotted TARGET lost");
  let dotted =
    parse_ok ~filename:"target.abas"
      "CONTRACT T\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  (match dotted.target with
   | Some target -> assert_equal "Cardano.PlutusV3" target.spelling
   | None -> assert_failure "dotted TARGET lost");
  (* Both spellings are the same target to the checker. *)
  let checked_undotted =
    Check.check
      (parse_ok ~filename:"target.abas"
         "CONTRACT T\nTARGET PlutusV3\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n")
  in
  (match checked_undotted with
   | Ok contract -> assert_equal Core.PlutusV3 contract.target
   | Error error ->
       assert_failure
         ("undotted TARGET rejected at check: " ^ Syntax.error_to_string error));
  (* A non-identifier target still rejects, located. *)
  expect_located_parse_error ~label:"integer target" ~filename:"target.abas"
    ~line:2 ~column:8 ~code:"ABAS-E2101"
    "CONTRACT T\nTARGET 123\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let test_uses_lines _ =
  let program =
    parse_ok ~filename:"uses.abas"
      "CONTRACT T\nTARGET PlutusV3\nUSES DatumV1\nUSES CtxV1\nVALIDATOR V\n  SPENDING CONTEXT Ctx\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  assert_equal [ "DatumV1"; "CtxV1" ]
    (List.map identifier_spelling program.uses);
  (* Malformed USES variants still reject, located. *)
  expect_located_parse_error ~label:"USES alone" ~filename:"uses.abas" ~line:3
    ~column:1 ~code:"ABAS-E2101"
    "CONTRACT T\nTARGET PlutusV3\nUSES\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  expect_located_parse_error ~label:"USES two names" ~filename:"uses.abas"
    ~line:3 ~column:1 ~code:"ABAS-E2101"
    "CONTRACT T\nTARGET PlutusV3\nUSES DatumV1 CtxV1\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  expect_located_parse_error ~label:"USES integer name" ~filename:"uses.abas"
    ~line:3 ~column:6 ~code:"ABAS-E2101"
    "CONTRACT T\nTARGET PlutusV3\nUSES 123\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  (* A stray USES line after the validators started keeps its pre-lock
     rejection shape (expected VALIDATOR or END CONTRACT). *)
  expect_located_parse_error ~label:"stray USES after validator"
    ~filename:"uses.abas" ~line:5 ~column:1 ~code:"ABAS-E2101"
    "CONTRACT T\nTARGET PlutusV3\nVALIDATOR V SPENDING\nACCEPT\nUSES DatumV1\nEND VALIDATOR\nEND CONTRACT\n"

let test_purpose_context_line _ =
  let program =
    parse_ok ~filename:"purpose.abas"
      "CONTRACT T\nTARGET PlutusV3\nVALIDATOR Claim\n  SPENDING CONTEXT Ctx\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  assert_equal 1 (List.length program.validators);
  let validator = List.hd program.validators in
  assert_equal "Claim" validator.name.spelling;
  assert_equal (Some Ast.Spending) validator.Ast.purpose;
  (match validator.context with
   | Some context -> assert_equal "Ctx" context.spelling
   | None -> assert_failure "purpose line lost the context name");
  (* Residual-closure 2026-10-05 stage R4 wave 1 lane A (ABA-35, citing
     SUB-PARAM-1): the purpose-line PARAMETER refusal is superseded — a
     LEADING PARAMETER section after `<PURPOSE> CONTEXT <name>` is the
     sanctioned script-parameter spelling (declared binders; values come
     only from the deployment sidecar at compile time). The section parses
     in declaration order. *)
  let with_parameter =
    "CONTRACT T\nTARGET PlutusV3\nVALIDATOR V\n  SPENDING CONTEXT Ctx\n  PARAMETER Owner AS PaymentKeyHash\n  PARAMETER Floor AS INT\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  let parameterized = parse_ok ~filename:"purpose.abas" with_parameter in
  let validator = List.hd parameterized.validators in
  assert_equal ~msg:"aba-35 section: parameter count" 2
    (List.length validator.parameters);
  assert_equal ~msg:"aba-35 section: declaration order"
    [ "Owner"; "Floor" ]
    (List.map (fun (p : Ast.parameter) -> p.name.spelling) validator.parameters);
  (match validator.context with
   | Some context -> assert_equal ~msg:"aba-35 section: context kept" "Ctx"
       context.spelling
   | None -> assert_failure "aba-35 section lost the context");
  (* The PRE-LOCK `CONTEXT <name> AS SCRIPTCONTEXT` prefix form keeps its
     mutual exclusion with PARAMETER (one surface per artifact, ABA-19),
     located at the prefix context. *)
  let with_prefix_parameter =
    "CONTRACT T\nTARGET PlutusV3\nVALIDATOR V SPENDING\n  CONTEXT Ctx AS SCRIPTCONTEXT\n  PARAMETER X AS INT\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  let error = parse_error ~filename:"purpose.abas" with_prefix_parameter in
  assert_equal ~msg:"prefix+parameter: code" "ABAS-E2101" error.code;
  assert_bool
    ( "prefix+parameter: message" ^ error.message)
    (contains ~needle:"CONTEXT and PARAMETER are mutually exclusive" error.message);
  (* A PARAMETER line after the body started is still refused: the section
     is leading-only. *)
  let with_body_parameter =
    "CONTRACT T\nTARGET PlutusV3\nVALIDATOR V\n  SPENDING CONTEXT Ctx\n  ACCEPT\n  PARAMETER X AS INT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  let body_error = parse_error ~filename:"purpose.abas" with_body_parameter in
  assert_equal ~msg:"body parameter: code" "ABAS-E2101" body_error.code;
  assert_bool
    ("body parameter: message" ^ body_error.message)
    (contains ~needle:"CONTEXT and PARAMETER are mutually exclusive"
       body_error.message);
  (* A second CONTEXT line after the purpose line is a duplicate. *)
  let with_second_context =
    "CONTRACT T\nTARGET PlutusV3\nVALIDATOR V\n  SPENDING CONTEXT Ctx\n  CONTEXT Other AS SCRIPTCONTEXT\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  let duplicate = parse_error ~filename:"purpose.abas" with_second_context in
  assert_equal ~msg:"duplicate context: code" "ABAS-E2101" duplicate.code;
  assert_equal ~msg:"duplicate context: line" 5 duplicate.span.start.line;
  (* EP-ADABASIC M1: a two-token header with no purpose line is the
     purpose-free (R1) validator — this pin flipped on purpose. *)
  let r1 =
    parse_ok ~filename:"purpose.abas"
      "CONTRACT T\nTARGET PlutusV3\nVALIDATOR V\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  assert_equal None (List.hd r1.validators).Ast.purpose

(* ABA-20 (amended through the residual-closure R3 waves: lane MA minting,
   lane XA governance): all six script-purpose lines are sanctioned —
   SPENDING/MINTING/CERTIFYING/REWARDING/VOTING/PROPOSING CONTEXT <name> —
   each pinning its purpose and context name. (The CERTIFYING/VOTING E2280
   pins this test carried were superseded by WO-R3-XA — the governance
   boundaries' value-level suite is test_xa_governance.) The still-located
   refusal on this line is the dangling shape (a purpose word with no
   CONTEXT <name>), ABAS-E2101 naming the sanctioned spellings. *)
let test_purpose_line_spending_only _ =
  List.iter
    (fun (purpose, expected) ->
      let src =
        "CONTRACT T\nTARGET PlutusV3\nVALIDATOR V\n  " ^ purpose
        ^ " CONTEXT Ctx\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
      in
      match Parser.parse ~filename:"mint.abas" src with
      | Error error ->
          assert_failure
            (Printf.sprintf "%s CONTEXT must parse: %s" purpose
               (Syntax.error_to_string error))
      | Ok program -> (
          match program.validators with
          | [ validator ] ->
              assert_equal ~msg:(purpose ^ " CONTEXT: purpose") (Some expected)
                validator.Ast.purpose;
              assert_equal ~msg:(purpose ^ " CONTEXT: context") "Ctx"
                (match validator.Ast.context with
                 | Some ctx -> ctx.Ast.spelling
                 | None -> "<none>")
          | _ -> assert_failure (purpose ^ " CONTEXT: validator lost")))
    [ ("SPENDING", Ast.Spending);
      ("MINTING", Ast.Minting);
      ("CERTIFYING", Ast.Certifying);
      ("REWARDING", Ast.Rewarding);
      ("VOTING", Ast.Voting);
      ("PROPOSING", Ast.Proposing) ];
  expect_located_parse_error ~label:"dangling CERTIFYING purpose line"
    ~filename:"mint.abas" ~line:4 ~column:3 ~code:"ABAS-E2101"
    "CONTRACT T\nTARGET PlutusV3\nVALIDATOR V\n  CERTIFYING CONTEXT\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let test_dim_init_minimal _ =
  let program =
    parse_ok ~filename:"dim.abas"
      "CONTRACT T\nTARGET PlutusV3\nVALIDATOR V SPENDING\n  DIM Fee AS INT = 3\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  let validator = List.hd program.validators in
  (match List.hd validator.items with
   | Ast.Declaration { node = Ast.Dim_init (name, type_name, value); _ } ->
       assert_equal "Fee" name.spelling;
       assert_equal "INT" type_name.spelling;
       (match value.node with
        | Ast.Integer value -> assert_equal (Z.of_int 3) value
        | _ -> assert_failure "DIM initializer is not the integer literal")
   | _ -> assert_failure "minimal DIM init did not parse as Dim_init");
  (* The pre-lock DIM shape keeps its own constructor. *)
  let plain =
    parse_ok ~filename:"dim.abas"
      "CONTRACT T\nTARGET PlutusV3\nVALIDATOR V SPENDING\n  DIM Fee AS INT\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  let plain_validator = List.hd plain.validators in
  (match List.hd plain_validator.items with
   | Ast.Declaration { node = Ast.Dim (_, _); _ } -> ()
   | _ -> assert_failure "pre-lock DIM shape changed");
  (* A dangling initializer rejects, located. *)
  expect_located_parse_error ~label:"dangling DIM initializer"
    ~filename:"dim.abas" ~line:4 ~column:19 ~code:"ABAS-E2101"
    "CONTRACT T\nTARGET PlutusV3\nVALIDATOR V SPENDING\n  DIM Fee AS INT =\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

(* ------------------------------------------------------------------ *)
(* Checked-route honesty gates                                         *)

let test_dim_init_checked_route_gate _ =
  (* The declared type resolves, the initializer itself is gated. *)
  let resolvable =
    parse_ok ~filename:"dim.abas"
      "CONTRACT T\nTARGET PlutusV3\nVALIDATOR V SPENDING\n  DIM Fee AS INT = 3\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  (match Check.check resolvable with
   | Error error ->
       assert_equal ~msg:"resolvable type: code" "ABAS-E2279" error.code;
       assert_equal ~msg:"resolvable type: line" 4 error.span.start.line;
       assert_equal ~msg:"resolvable type: column" 3 error.span.start.column
   | Ok _ ->
       assert_failure "DIM with an initializer unexpectedly checked");
  (* Residual-closure 2026-10-05 lane AD: the datum-module form — the type
     declared by a USES module, the context-datum initializer — now CHECKS
     (its lowering is the WITH-DATUM shape; see lane AD's value-level
     tests). A type no USES module declares still reports the unknown-type
     refusal, located at the DIM's type position. *)
  let datum_typed =
    parse_ok ~filename:"dim.abas"
      "CONTRACT T\nTARGET PlutusV3\nUSES VestingDatumV1\nVALIDATOR V\n  SPENDING CONTEXT Ctx\n  DIM ClaimDatum AS VestingDatum = Ctx.Datum\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  (match Check.check datum_typed with
   | Ok _contract -> ()
   | Error error ->
       assert_failure
         ("the datum-module DIM unexpectedly refused: "
          ^ Syntax.error_to_string error));
  let undeclared =
    parse_ok ~filename:"dim.abas"
      "CONTRACT T\nTARGET PlutusV3\nUSES MarketplaceDatumV1\nVALIDATOR V\n  SPENDING CONTEXT Ctx\n  DIM ClaimDatum AS VestingDatum = Ctx.Datum\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  (match Check.check undeclared with
   | Error error ->
       assert_equal ~msg:"undeclared datum type: code" "ABAS-E2287" error.code;
       assert_equal ~msg:"undeclared datum type: line" 6
         error.span.start.line;
       assert_bool
         ("undeclared datum type names the type: " ^ error.message)
         (contains ~needle:"\"VestingDatum\"" error.message)
   | Ok _ -> assert_failure "an undeclared datum type unexpectedly checked");
  (* A USES module the mined set does not carry: the located module-set
     refusal at the USES line. *)
  let unmined =
    parse_ok ~filename:"dim.abas"
      "CONTRACT T\nTARGET PlutusV3\nUSES NoSuchModuleV1\nVALIDATOR V\n  SPENDING CONTEXT Ctx\n  DIM ClaimDatum AS VestingDatum = Ctx.Datum\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  (match Check.check unmined with
   | Error error ->
       assert_equal ~msg:"unmined module: code" "ABAS-E2285" error.code;
       assert_equal ~msg:"unmined module: line" 3 error.span.start.line
   | Ok _ -> assert_failure "an unmined module unexpectedly checked")

let test_dim_init_format_round_trip _ =
  let program =
    parse_ok ~filename:"dim.abas"
      "CONTRACT T\nTARGET PlutusV3\nUSES DatumV1\nVALIDATOR V\n  SPENDING CONTEXT Ctx\n  DIM ClaimDatum AS DatumV1 = Ctx.Datum\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  let formatted = Format.format program in
  assert_bool
    ("format renders the USES line: " ^ formatted)
    (contains ~needle:"USES DatumV1" formatted);
  assert_bool
    ("format renders the initialized DIM: " ^ formatted)
    (contains ~needle:"DIM ClaimDatum AS DatumV1 = Ctx.Datum" formatted);
  (* The formatted text re-parses to the same shape (the canonical validator
     header form; the purpose and context are preserved). *)
  let reparsed = parse_ok ~filename:"dim.abas" formatted in
  assert_equal [ "DatumV1" ]
    (List.map identifier_spelling reparsed.uses);
  let validator = List.hd reparsed.validators in
  assert_equal (Some Ast.Spending) validator.Ast.purpose;
  (match validator.context with
   | Some context -> assert_equal "Ctx" context.spelling
   | None -> assert_failure "round trip lost the context");
  (match List.hd validator.items with
   | Ast.Declaration { node = Ast.Dim_init (name, _, _); _ } ->
       assert_equal "ClaimDatum" name.spelling
   | _ -> assert_failure "round trip lost the Dim_init")

(* ------------------------------------------------------------------ *)
(* Pre-lock regression: FC00..FC07 still parse through the real route  *)

let fc_examples =
  List.map
    (Filename.concat project_root)
    [ "examples/family/contracts/FC00-always-accept/adabasic/port.abas";
      "examples/family/contracts/FC01-vesting/adabasic/claim.abas";
      "examples/family/contracts/FC01-vesting/adabasic/port.abas";
      "examples/family/contracts/FC01-vesting/adabasic/refund.abas";
      "examples/family/contracts/FC02-hello-owner/adabasic/port.abas";
      "examples/family/contracts/FC03-multisig-threshold/adabasic/port.abas";
      "examples/family/contracts/FC04-nft-mint-one-shot/adabasic/port.abas";
      "examples/family/contracts/FC05-vault-claim-cancel/adabasic/cancel.abas";
      "examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas";
      "examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas";
      "examples/family/contracts/FC06-htlc-hashlock/adabasic/port.abas";
      "examples/family/contracts/FC06-htlc-hashlock/adabasic/refund.abas";
      "examples/family/contracts/FC07-gift-simple/adabasic/port.abas" ]

let test_fc00_to_fc07_still_parse _ =
  skip_if_no_exe ();
  List.iter
    (fun path ->
      let status, output = run_route "parse" path in
      assert_equal ~msg:(Printf.sprintf "FC regression %s" path)
        ~printer:string_of_int 0 status;
      assert_bool
        (Printf.sprintf "FC regression %s produced no summary: %s" path output)
        (contains ~needle:"contract:" output))
    fc_examples

(* ------------------------------------------------------------------ *)

let suite =
  "QR-A route landing (locked FC01 surface)"
  >::: [
         "locked fixture parses through the route" >::
         test_locked_fixture_route_parses;
         "locked fixture parse tree" >:: test_locked_fixture_parse_tree;
         "locked fixture route classification" >::
         test_locked_fixture_route_classification;
         "undotted and dotted TARGET" >:: test_undotted_and_dotted_target;
         "USES lines" >:: test_uses_lines;
         "SPENDING CONTEXT purpose line" >:: test_purpose_context_line;
         "purpose line is SPENDING only" >:: test_purpose_line_spending_only;
         "DIM with initializer" >:: test_dim_init_minimal;
         "DIM with initializer checked-route gate" >::
         test_dim_init_checked_route_gate;
         "DIM with initializer format round trip" >::
         test_dim_init_format_round_trip;
         "FC00..FC07 still parse" >:: test_fc00_to_fc07_still_parse;
       ]

let () = run_test_tt_main suite
