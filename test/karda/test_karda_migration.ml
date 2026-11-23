(** R5 — Karda tabular-dialect retirement.

    Karda is an APL/K/q-inspired array language. These tests pin the public
    migration boundary: every retired tabular form is rejected with the exact
    located [KARD-E1008], and every genuine array form stays green. The
    detector must be token-aware, so comments, string contents, and
    identifiers that merely contain a retired word are not triggers. *)

open OUnit2
open Cabol_karda

module M = Karda.Migration

let contains ~sub s =
  let n = String.length s and m = String.length sub in
  let rec scan i = i + m <= n && (String.sub s i m = sub || scan (i + 1)) in
  m = 0 || scan 0

(* ------------------------------------------------------------------ *)
(* Retired forms are detected, at the first significant tabular token. *)
(* ------------------------------------------------------------------ *)

let assert_hit ~msg ~token ~line ~column src =
  match M.detect src with
  | None -> assert_failure (msg ^ ": expected a KARD-E1008 hit, got none")
  | Some hit ->
      assert_equal ~msg:(msg ^ ": token") ~printer:(fun s -> s) token hit.M.token;
      assert_equal ~msg:(msg ^ ": line") ~printer:string_of_int line hit.M.line;
      assert_equal ~msg:(msg ^ ": column") ~printer:string_of_int column
        hit.M.column

let assert_clean ~msg src =
  match M.detect src with
  | None -> ()
  | Some hit ->
      assert_failure
        (Printf.sprintf "%s: expected no migration hit, got %S at %d:%d" msg
           hit.M.token hit.M.line hit.M.column)

let test_retired_leading_keywords _ =
  assert_hit ~msg:"TABLE" ~token:"TABLE" ~line:1 ~column:1 "TABLE t\n";
  assert_hit ~msg:"ROW" ~token:"ROW" ~line:1 ~column:1 "ROW a 10\n";
  assert_hit ~msg:"SCHEMA" ~token:"SCHEMA" ~line:1 ~column:1
    "SCHEMA T = { id : INT }\n";
  assert_hit ~msg:"THRESHOLD" ~token:"THRESHOLD" ~line:1 ~column:1
    "THRESHOLD 25\n";
  assert_hit ~msg:"CONSTRAINT" ~token:"CONSTRAINT" ~line:1 ~column:1
    "CONSTRAINT enough IS SUM >= 25\n"

let test_sum_column_is_tabular _ =
  (* "ok: total = SUM(val)" — S is the 13th character. *)
  assert_hit ~msg:"SUM(col)" ~token:"SUM" ~line:1 ~column:13
    "ok: total = SUM(val)\n";
  assert_hit ~msg:"SUM ( col )" ~token:"SUM" ~line:1 ~column:13
    "ok: total = SUM ( val )\n"

(** The WO example: the report must name the {e first} offending token, so a
    mixed vector+table source rejects at the table line, not at the top. *)
let test_first_offending_token_in_mixed_source _ =
  assert_hit ~msg:"mixed vector+table" ~token:"TABLE" ~line:3 ~column:1
    "ASSERT \"ben\" IN SIGNERS\nVALID-LOWER >= 1000\nTABLE t\nROW a 1\n"

(** Blank lines and comments are skipped before the first significant token,
    and the reported position is the real one in the file. *)
let test_position_skips_blanks_and_comments _ =
  assert_hit ~msg:"leading blanks/comments" ~token:"TABLE" ~line:4 ~column:3
    "% a comment mentioning TABLE\n\n# another\n  TABLE t\n"

let test_case_insensitive_keywords _ =
  assert_hit ~msg:"lowercase" ~token:"TABLE" ~line:1 ~column:1 "table t\n";
  assert_hit ~msg:"mixed case" ~token:"ROW" ~line:1 ~column:1 "Row a 10\n"

(* ------------------------------------------------------------------ *)
(* Non-triggers: comments, strings, identifiers, real array syntax.    *)
(* ------------------------------------------------------------------ *)

let test_comments_are_not_triggers _ =
  assert_clean ~msg:"percent comment"
    "% TABLE ROW SCHEMA THRESHOLD CONSTRAINT SUM(col)\nASSERT \"ben\" IN SIGNERS\n";
  assert_clean ~msg:"hash comment"
    "# TABLE t\n# ROW a 1\nASSERT \"ben\" IN SIGNERS\n";
  assert_clean ~msg:"slash comment"
    "// TABLE t\nASSERT \"ben\" IN SIGNERS\n"

let test_string_contents_are_not_triggers _ =
  assert_clean ~msg:"string mentions TABLE" "ASSERT \"TABLE\" IN SIGNERS\n";
  assert_clean ~msg:"string mentions ROW" "PAID-TO \"ROW a 1\" >= 40\n";
  assert_clean ~msg:"escaped quote inside string"
    "PAID-TO \"he said \\\"TABLE\\\" once\" >= 40\n"

let test_identifiers_containing_retired_words _ =
  assert_clean ~msg:"table_total identifier" "table_total: +/ amounts\n";
  assert_clean ~msg:"rowcount identifier" "rowcount: # amounts\n";
  assert_clean ~msg:"mid-statement word" "total: +/ sums\n"

let test_vector_assert_stays_valid _ =
  assert_clean ~msg:"ASSERT ben" "ASSERT \"ben\" IN SIGNERS\n";
  assert_clean ~msg:"ASSERT cust" "ASSERT \"cust\" IN SIGNERS\n";
  assert_clean ~msg:"ASSERT any value" "ASSERT \"whoever\" IN SIGNERS\n";
  (* The vector form is a whole statement; a table-form ASSERT is not. *)
  assert_hit ~msg:"ASSERT threshold alias" ~token:"ASSERT" ~line:1 ~column:1
    "ASSERT enough SUM(val) >= 25\n";
  assert_hit ~msg:"ASSERT with trailing token" ~token:"ASSERT" ~line:1 ~column:1
    "ASSERT \"ben\" IN SIGNERS EXTRA\n"

let test_live_vector_sources_stay_clean _ =
  assert_clean ~msg:"FC01 vesting"
    "% FC01 vesting residual SC vector\nASSERT \"ben\" IN SIGNERS\nVALID-LOWER >= 1000\n";
  assert_clean ~msg:"FC03 signer count"
    "% FC03 multisig threshold residual SC\nSIGNER-COUNT 2 OF \"a1\" \"a2\" \"a3\"\n";
  assert_clean ~msg:"FC05 multi-leg"
    "ASSERT \"ben\" IN SIGNERS\nVALID-LOWER >= 1000\nPAID-TO \"ben\" >= 40\n"

(* ------------------------------------------------------------------ *)
(* Diagnostic shape.                                                    *)
(* ------------------------------------------------------------------ *)

let test_code_and_message_body _ =
  let hit =
    match M.detect "TABLE t\n" with
    | Some hit -> hit
    | None -> assert_failure "expected a hit"
  in
  assert_equal ~printer:(fun s -> s) "KARD-E1008" M.code;
  let body = M.message hit in
  assert_bool "message states the dialect is not Karda"
    (contains ~sub:"not Karda" body);
  assert_bool "message names CardaSQL as separate future work"
    (contains ~sub:"CardaSQL" body);
  let error = M.error hit in
  assert_equal ~msg:"library code" ~printer:(fun s -> s) "KARD-E1008"
    error.Typed.code;
  assert_bool "library and CLI share the message body"
    (error.Typed.message = body)

(** The CLI rendering must carry the actual path, line, and column. *)
let test_located_cli_rendering _ =
  let hit =
    match M.detect "ASSERT \"ben\" IN SIGNERS\nTABLE t\n" with
    | Some hit -> hit
    | None -> assert_failure "expected a hit"
  in
  let text = M.located ~path:"examples/karda/legacy.karda" hit in
  assert_bool "names the source path"
    (contains ~sub:"examples/karda/legacy.karda" text);
  assert_bool "carries line and column" (contains ~sub:":2:1:" text);
  assert_bool "carries the code" (contains ~sub:"KARD-E1008" text);
  assert_bool "carries the shared body" (contains ~sub:(M.message hit) text)

(* ------------------------------------------------------------------ *)
(* R5-T1: the public CLI rejects every retired form, on every command. *)
(* ------------------------------------------------------------------ *)

let project_root =
  (* test/karda/<exe> → repository root *)
  let rec up n path = if n = 0 then path else up (n - 1) (Filename.dirname path) in
  up 5 (Sys.executable_name)

let karda_exe = Filename.concat project_root "_build/default/src/karda/karda_main.exe"

let read_text path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let len = in_channel_length ic in
      really_input_string ic len)

type cli_result = { status : int; stdout : string; stderr : string }

let run_cli_argv ~(args : string list) ~(source : string)
    ~out_path:_ : string * cli_result =
  let path = Filename.temp_file "karda_r5" ".karda" in
  let out_log = path ^ ".out" and err_log = path ^ ".err" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let argv =
    List.map
      (fun arg -> if arg = "<FILE>" then path else arg)
      args
  in
  let status =
    Sys.command
      (String.concat " "
         (List.map Filename.quote (karda_exe :: argv)
          @ [ ">"; Filename.quote out_log; "2>"; Filename.quote err_log ]))
  in
  let result =
    { status; stdout = read_text out_log; stderr = read_text err_log }
  in
  List.iter (fun p -> try Sys.remove p with _ -> ()) [ path; out_log; err_log ];
  (path, result)

let run_cli ~(command : string) ~(source : string) : string * cli_result =
  run_cli_argv ~args:[ command; "<FILE>" ] ~source ~out_path:None

(** Every retired form, on compile / eval / cost / check: non-zero exit, pure
    stdout, and the located diagnostic naming the actual path, line, and column. *)
let eval a ctx =
  Cabol_backend.Eval_reference.evaluate_validator_with_data a ctx

(** The shipped FC04 source must actually decide on chain: accept the one-shot
    transaction and reject each way it can fail. Compiling is not evidence.

    Authority TxId is the exact 64×'1' hex literal (decoded to 32 bytes);
    index is 0. Mint half selects under ScriptInfo current policy. *)

let test_cli_rejects_every_retired_form _ =
  skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
  let sources =
    [ ("TABLE", "TABLE t\nROW a 10\nTHRESHOLD 25\n");
      ("ROW", "ROW a 10\n");
      ("SCHEMA", "SCHEMA T = { id : INT, val : INT }\n");
      ("THRESHOLD", "THRESHOLD 25\n");
      ("CONSTRAINT", "CONSTRAINT enough IS SUM(val) >= 25\n");
      ("table-form ASSERT", "ASSERT enough SUM(val) >= 25\n");
      ("SUM(col)", "SCHEMA T = { val : INT }\nTABLE t\nASSERT SUM(val) >= 1\n") ]
  in
  List.iter
    (fun command ->
      List.iter
        (fun (label, source) ->
          let path, result = run_cli ~command ~source in
          let tag = Printf.sprintf "%s %s" command label in
          assert_bool (tag ^ ": expected non-zero exit") (result.status <> 0);
          assert_bool
            (tag ^ ": expected KARD-E1008, stderr=" ^ result.stderr)
            (contains ~sub:"KARD-E1008" result.stderr);
          assert_bool (tag ^ ": diagnostic names the source path")
            (contains ~sub:path result.stderr);
          assert_bool (tag ^ ": diagnostic carries line:column")
            (contains ~sub:":1:1:" result.stderr);
          assert_bool (tag ^ ": stdout must stay pure")
            (String.trim result.stdout = ""))
        sources)
    [ "compile"; "eval"; "cost"; "check" ]

(** OX-G01/G02: the same located KARD-E1008 on every remaining public route that
    consumes source — [compile --flagship], [plan], and [audit-normalize]. *)
let test_cli_rejects_tabular_on_flagship_plan_audit_normalize _ =
  skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
  let source = "TABLE t\nROW a 10\nTHRESHOLD 25\n" in
  let check ~tag ~args ~out_path =
    let path, result = run_cli_argv ~args ~source ~out_path in
    assert_bool (tag ^ ": expected non-zero exit") (result.status <> 0);
    assert_bool
      (tag ^ ": expected KARD-E1008, stderr=" ^ result.stderr)
      (contains ~sub:"KARD-E1008" result.stderr);
    assert_bool (tag ^ ": diagnostic names the source path")
      (contains ~sub:path result.stderr);
    assert_bool (tag ^ ": diagnostic carries line:column")
      (contains ~sub:":1:1:" result.stderr);
    assert_bool (tag ^ ": stdout must stay pure")
      (String.trim result.stdout = "");
    match out_path with
    | None -> ()
    | Some uplc ->
        assert_bool (tag ^ ": no UPLC artifact") (not (Sys.file_exists uplc))
  in
  let out = Filename.temp_file "karda_ox_flagship" ".uplc" in
  Sys.remove out;
  check ~tag:"compile --flagship"
    ~args:
      [ "compile"; "<FILE>"; "--flagship"; "fc05"; "--beneficiary"; "b";
        "--custodian"; "c"; "--minimum"; "1"; "--deadline"; "2"; "-o"; out ]
    ~out_path:(Some out);
  check ~tag:"plan"
    ~args:
      [ "plan"; "<FILE>"; "--flagship"; "fc01"; "--guard-id"; "cli-ox-g01";
        "--maximum"; "8"; "--beneficiary"; "b"; "--minimum"; "1"; "--deadline";
        "2" ]
    ~out_path:None;
  check ~tag:"audit-normalize"
    ~args:
      [ "audit-normalize"; "<FILE>"; "--flagship"; "fc01";
        "--guard-id"; "cli-ox-g01"; "--maximum"; "8"; "--beneficiary"; "b";
        "--minimum"; "1"; "--deadline"; "2" ]
    ~out_path:None

(** − [karda check] on a retired tabular source must print the located
    KARD-E1008 (the default path used to exit 1 with empty stderr). *)
let test_cli_check_prints_kard_e1008 _ =
  skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
  let path, result = run_cli ~command:"check" ~source:"TABLE t\n" in
  assert_bool "check TABLE: expected non-zero exit" (result.status <> 0);
  assert_bool
    ("check TABLE: expected KARD-E1008, stderr=" ^ result.stderr)
    (contains ~sub:"KARD-E1008" result.stderr);
  assert_bool
    ("check TABLE: expected path:1:1:, stderr=" ^ result.stderr)
    (contains ~sub:(path ^ ":1:1:") result.stderr);
  assert_bool "check TABLE: stdout must stay pure"
    (String.trim result.stdout = "")

(** A tabular source must leave no UPLC behind, even with an explicit -o. *)
let test_cli_writes_no_artifact_on_rejection _ =
  skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
  let path = Filename.temp_file "karda_r5_out" ".karda" in
  let uplc = path ^ ".uplc" in
  let oc = open_out path in
  output_string oc "TABLE t\nROW a 10\nTHRESHOLD 25\n";
  close_out oc;
  Fun.protect
    ~finally:(fun () ->
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ path; uplc ])
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s compile %s -o %s >/dev/null 2>&1"
             (Filename.quote karda_exe) (Filename.quote path)
             (Filename.quote uplc))
      in
      assert_bool "retired source: non-zero exit" (status <> 0);
      assert_bool "retired source: no UPLC written" (not (Sys.file_exists uplc)))

(** R5-T2 / FAM-1: the malformed array mate is retired before leg diagnostics
    run, and is never misreported as migration input. *)
let test_cli_malformed_array_is_not_migration _ =
  if !Surface.retirement_enabled then (

    skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
    let fixture =
      Filename.concat project_root "test/karda/array_showcase_malformed.karda"
    in
    skip_if (not (Sys.file_exists fixture)) "malformed mate fixture absent";
    let source = read_text fixture in
    assert_clean ~msg:"malformed mate has no tabular token" source;
    let _, result = run_cli ~command:"compile" ~source in
    assert_bool "malformed mate: non-zero exit" (result.status <> 0);
    assert_bool ("malformed mate: KARD-SURFACE-RETIRED, got " ^ result.stderr)
      (contains ~sub:"KARD-SURFACE-RETIRED" result.stderr);
    assert_bool ("malformed mate: residual-vector route, got " ^ result.stderr)
      (contains ~sub:"residual-vector route" result.stderr);
    assert_bool "malformed mate: not migration input"
      (not (contains ~sub:"KARD-E1008" result.stderr))
  ) else (

    skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
    let fixture =
      Filename.concat project_root "test/karda/array_showcase_malformed.karda"
    in
    skip_if (not (Sys.file_exists fixture)) "malformed mate fixture absent";
    let source = read_text fixture in
    assert_clean ~msg:"malformed mate has no tabular token" source;
    let _, result = run_cli ~command:"compile" ~source in
    assert_bool "malformed mate: non-zero exit" (result.status <> 0);
    assert_bool ("malformed mate: array diagnostic, got " ^ result.stderr)
      (contains ~sub:"karda vector" (String.lowercase_ascii result.stderr));
    assert_bool "malformed mate: not migration input"
      (not (contains ~sub:"KARD-E1008" result.stderr))
  )


(** R5-T3: no shipped example may use a retired token. This scans the real
    discovery directory so a tabular file cannot reappear unnoticed. *)
let test_no_shipped_example_uses_retired_syntax _ =
  let dir = Filename.concat project_root "examples/karda" in
  skip_if (not (Sys.file_exists dir)) "examples/karda absent";
  Sys.readdir dir |> Array.to_list
  |> List.filter (fun name -> Filename.check_suffix name ".karda")
  |> List.iter (fun name ->
         let source = read_text (Filename.concat dir name) in
         match M.detect source with
         | None -> ()
         | Some hit ->
             assert_failure
               (Printf.sprintf
                  "shipped example %s uses retired %S at %d:%d" name hit.M.token
                  hit.M.line hit.M.column))

(** The family Karda contract sources are the live coverage set; none may use
    the retired dialect either. *)
let test_no_family_karda_source_uses_retired_syntax _ =
  let root = Filename.concat project_root "examples/family/contracts" in
  skip_if (not (Sys.file_exists root)) "family contracts absent";
  Sys.readdir root |> Array.to_list
  |> List.iter (fun contract ->
         let dir = Filename.concat (Filename.concat root contract) "karda" in
         if Sys.file_exists dir then
           Sys.readdir dir |> Array.to_list
           |> List.filter (fun name -> Filename.check_suffix name ".karda")
           |> List.iter (fun name ->
                  let source = read_text (Filename.concat dir name) in
                  match M.detect source with
                  | None -> ()
                  | Some hit ->
                      assert_failure
                        (Printf.sprintf "family source %s/karda/%s uses retired %S"
                           contract name hit.M.token)))

(** R5-T3: the retired host table IR must not be built or installed, so no
    consumer can reach [Karda.Table] or any table parser/compiler. A source
    file may remain on disk as dormant migration material; a compiled artifact
    may not. *)
let test_no_installed_table_artifact _ =
  let lib = Filename.concat project_root "_build/install/default/lib/cabol/karda" in
  skip_if (not (Sys.file_exists lib)) "installed karda library absent";
  let offenders =
    Sys.readdir lib |> Array.to_list
    |> List.filter (fun name ->
           let lower = String.lowercase_ascii name in
           let compiled =
             List.exists
               (fun ext -> Filename.check_suffix lower ext)
               [ ".cmi"; ".cmx"; ".cmo"; ".cma"; ".cmxa"; ".cmt"; ".cmti" ]
           in
           compiled && contains ~sub:"table" lower)
  in
  match offenders with
  | [] -> ()
  | names ->
      assert_failure
        ("retired table module is still installed: " ^ String.concat ", " names)

(** The public facade must not name a [Table] module at all. *)
let test_facade_does_not_expose_table _ =
  let mli = Filename.concat project_root "src/karda/karda.mli" in
  skip_if (not (Sys.file_exists mli)) "karda.mli absent";
  let text = read_text mli in
  assert_bool "karda.mli must not expose module Table"
    (not (contains ~sub:"module Table" text))

(* ------------------------------------------------------------------ *)
(* FC00: the empty and-reduction `&/ ()`.                              *)
(* ------------------------------------------------------------------ *)

let compile_result src =
  if !Surface.retirement_enabled then (

    try Ok (Karda.Surface.compile_auto src) with Invalid_argument m -> Error m
  ) else (

    try Ok (Karda.Surface.compile_auto src) with Invalid_argument m -> Error m
  )


(** FAM-1: every non-locked route is retired. A retired source raises
    Invalid_argument whose message carries the KARD-SURFACE-RETIRED refusal
    naming the retired shape and the locked forward surface. *)
let assert_retired ?shape ~label src =
  if !Surface.retirement_enabled then (

    match compile_result src with
    | Ok _ -> assert_failure (label ^ ": retired source must not compile")
    | Error msg ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ msg)
          (contains ~sub:"KARD-SURFACE-RETIRED" msg);
        (match shape with
        | None -> ()
        | Some phrase ->
            assert_bool
              (label ^ ": retirement names the retired shape (" ^ phrase
             ^ "), got: " ^ msg)
              (contains ~sub:phrase msg))
  ) else (

    (* Retirement OFF: the older route runs as on main — it compiles, or
       refuses with its own legacy diagnostic, but never retires. Callers
       with main counterparts pin the exact legacy behaviour in their own
       OFF branches; this generic pin covers the lane-new callers. *)
    (match compile_result src with
    | Ok _ -> ()
    | Error msg ->
        assert_bool
          (label
         ^ ": older route must refuse with its legacy diagnostic (not retirement) with retirement OFF, got: "
         ^ msg)
          (not (contains ~sub:"KARD-SURFACE-RETIRED" msg))))

(** OX-G01: legal canonical bindings named [row:] and [constraint:] are ordinary
    Karda names, not the retired ROW/CONSTRAINT statement keywords. The public
    compile route must accept them. *)
let test_public_route_accepts_row_binding _ =
  if !Surface.retirement_enabled then (

    let src =
      "authorized: [\"ben\"]\n\
       row: authorized in tx`signatories\n\
       flags: int' row\n\
       count: +/ flags\n\
       enough: count >= 1\n\
       require[\"ok\"] enough\n"
    in
    assert_clean ~msg:"row: binding is not tabular" src;
    assert_retired ~shape:"canonical array route" ~label:"row: public route" src
  ) else (

    let src =
      "authorized: [\"ben\"]\n\
       row: authorized in tx`signatories\n\
       flags: int' row\n\
       count: +/ flags\n\
       enough: count >= 1\n\
       require[\"ok\"] enough\n"
    in
    assert_clean ~msg:"row: binding is not tabular" src;
    match compile_result src with
    | Error msg -> assert_failure ("row: public route: " ^ msg)
    | Ok out -> (
        assert_bool "row: no Error diagnostics"
          (not (Cabol_backend.Diagnostic.has_error out.diagnostics));
        match out.artifacts with
        | None -> assert_failure "row: expected artifacts"
        | Some a ->
            assert_bool "row: non-empty UPLC"
              (String.length a.Cabol_backend.Backend_artifacts.uplc_text > 0))
  )


let test_public_route_accepts_constraint_binding _ =
  if !Surface.retirement_enabled then (

    let src =
      "authorized: [\"ben\"]\n\
       signed: authorized in tx`signatories\n\
       flags: int' signed\n\
       count: +/ flags\n\
       constraint: count >= 1\n\
       require[\"ok\"] constraint\n"
    in
    assert_clean ~msg:"constraint: binding is not tabular" src;
    assert_retired ~shape:"canonical array route" ~label:"constraint: public route"
      src
  ) else (

    let src =
      "authorized: [\"ben\"]\n\
       signed: authorized in tx`signatories\n\
       flags: int' signed\n\
       count: +/ flags\n\
       constraint: count >= 1\n\
       require[\"ok\"] constraint\n"
    in
    assert_clean ~msg:"constraint: binding is not tabular" src;
    match compile_result src with
    | Error msg -> assert_failure ("constraint: public route: " ^ msg)
    | Ok out -> (
        assert_bool "constraint: no Error diagnostics"
          (not (Cabol_backend.Diagnostic.has_error out.diagnostics));
        match out.artifacts with
        | None -> assert_failure "constraint: expected artifacts"
        | Some a ->
            assert_bool "constraint: non-empty UPLC"
              (String.length a.Cabol_backend.Backend_artifacts.uplc_text > 0))
  )


(** OX-G02: a digit-leading credential is still the vector ASSERT form. The
    migration lexer starts identifiers on letters, so [0011ff] is not one Word;
    the public route must still accept it. *)
let test_public_route_accepts_digit_leading_assert_credential _ =
  if !Surface.retirement_enabled then (

    let src = "ASSERT 0011ff IN SIGNERS\n" in
    assert_clean ~msg:"digit-leading ASSERT is vector form" src;
    assert_retired ~shape:"residual-vector route"
      ~label:"digit-leading ASSERT: public route" src
  ) else (

    let src = "ASSERT 0011ff IN SIGNERS\n" in
    assert_clean ~msg:"digit-leading ASSERT is vector form" src;
    match compile_result src with
    | Error msg -> assert_failure ("digit-leading ASSERT: " ^ msg)
    | Ok out -> (
        assert_bool "digit-leading ASSERT: no Error diagnostics"
          (not (Cabol_backend.Diagnostic.has_error out.diagnostics));
        match out.artifacts with
        | None -> assert_failure "digit-leading ASSERT: expected artifacts"
        | Some a ->
            let sc =
              Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "0011ff" ]
                (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
            in
            let ev =
              Cabol_backend.Eval_reference.evaluate_validator_with_data a sc
            in
            assert_bool
              ("digit-leading ASSERT: expected unit success, got "
              ^ Cabol_backend.Eval_reference.string_of_outcome ev)
              (Cabol_backend.Eval_reference.is_unit_success ev))
  )


(** FAM-1: [&/ ()] is retired with the residual-vector route: the empty
    reduction no longer reaches UPLC through the public route. *)
let test_empty_and_reduce_accepts _ =
  if !Surface.retirement_enabled then (

    List.iter
      (fun (label, src) ->
        assert_retired ~shape:"residual-vector route" ~label src)
      [ ("spaced", "&/ ()\n");
        ("tight", "&/()\n");
        ("inner space", "&/ ( )\n");
        ("after comments", "% FC00\n\n&/ ()\n") ]
  ) else (

    List.iter
      (fun (label, src) ->
        match compile_result src with
        | Error msg -> assert_failure (label ^ ": " ^ msg)
        | Ok out -> (
            assert_bool (label ^ ": no Error diagnostics")
              (not (Cabol_backend.Diagnostic.has_error out.diagnostics));
            match out.artifacts with
            | None -> assert_failure (label ^ ": expected artifacts")
            | Some a ->
                assert_bool (label ^ ": non-empty UPLC")
                  (String.length a.Cabol_backend.Backend_artifacts.uplc_text > 0)))
      [ ("spaced", "&/ ()\n");
        ("tight", "&/()\n");
        ("inner space", "&/ ( )\n");
        ("after comments", "% FC00\n\n&/ ()\n") ]
  )


(** FAM-1: retired with the residual-vector route; nothing evaluates. *)
let test_empty_and_reduce_evaluates_to_unit _ =
  if !Surface.retirement_enabled then (

    assert_retired ~shape:"residual-vector route" ~label:"empty and-reduce"
      "&/ ()\n"
  ) else (

    match compile_result "&/ ()\n" with
    | Error msg -> assert_failure msg
    | Ok out -> (
        match out.artifacts with
        | None -> assert_failure "expected artifacts"
        | Some a ->
            let sc =
              Cabol_kernel.Sc_fixture.to_script_context_data
                (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
            in
            let ev = Cabol_backend.Eval_reference.evaluate_validator_with_data a sc in
            assert_bool
              ("expected unit success, got "
              ^ Cabol_backend.Eval_reference.string_of_outcome ev)
              (Cabol_backend.Eval_reference.is_unit_success ev))
  )


(** FAM-1: retired with the residual-vector route in either source order. *)
let test_empty_and_reduce_cannot_mix _ =
  if !Surface.retirement_enabled then (

    List.iter
      (fun (label, src) ->
        assert_retired ~shape:"residual-vector route" ~label src)
      [ ("guard then empty", "ASSERT \"ben\" IN SIGNERS\n&/ ()\n");
        ("empty then guard", "&/ ()\nASSERT \"ben\" IN SIGNERS\n");
        ("empty then validity", "&/ ()\nVALID-LOWER >= 1000\n");
        ("signer-count then empty", "SIGNER-COUNT 2 OF \"a1\" \"a2\"\n&/ ()\n");
        ("duplicate empty", "&/ ()\n&/ ()\n") ]
  ) else (

    List.iter
      (fun (label, src) ->
        match compile_result src with
        | Ok _ -> assert_failure (label ^ ": expected a mixing rejection")
        | Error msg ->
            assert_bool (label ^ ": " ^ msg) (contains ~sub:"&/ ()" msg))
      [ ("guard then empty", "ASSERT \"ben\" IN SIGNERS\n&/ ()\n");
        ("empty then guard", "&/ ()\nASSERT \"ben\" IN SIGNERS\n");
        ("empty then validity", "&/ ()\nVALID-LOWER >= 1000\n");
        ("signer-count then empty", "SIGNER-COUNT 2 OF \"a1\" \"a2\"\n&/ ()\n");
        ("duplicate empty", "&/ ()\n&/ ()\n") ]
  )


(** An empty or comment-only file must still fail closed: accepting has to be
    written down, never inferred from the absence of a program. *)
let test_empty_source_still_fails_closed _ =
  if !Surface.retirement_enabled then (

    List.iter
      (fun (label, src) ->
        assert_retired ~shape:"not the locked module form" ~label src)
      [ ("empty", ""); ("comment only", "% nothing here\n"); ("blank", "\n\n") ]
  ) else (

    List.iter
      (fun (label, src) ->
        match compile_result src with
        | Ok _ -> assert_failure (label ^ ": empty source must fail closed")
        | Error msg ->
            assert_bool (label ^ ": " ^ msg)
              (contains ~sub:"karda vector" (String.lowercase_ascii msg)))
      [ ("empty", ""); ("comment only", "% nothing here\n"); ("blank", "\n\n") ]
  )


(** The empty reduction is array syntax, not a retired tabular form. *)
let test_empty_and_reduce_is_not_tabular _ =
  assert_clean ~msg:"&/ () is array syntax" "&/ ()\n"

(* ------------------------------------------------------------------ *)
(* FC04: the Minting-purpose vector legs.                              *)
(* ------------------------------------------------------------------ *)

(** FAM-1 item 5: the shipped FC04 port is a locked rewrite (item 4), so
    it compiles — the retired canonical-array shape survives only as the
    embedded sample below (pre-item-4 port shape). Live FC04 coverage is
    in locked_route + the item-4 twins. *)
let retired_fc04_canonical_sample = {|threshold: 2
authorized: ["aa"]
|}

let mint_ctx ~policy ~entries ~input_refs =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries)
    ~input_refs
    (Cabol_kernel.Sc_fixture.Minting
       { currency_symbol = policy; redeemer_int = 0; lovelace_have = 0;
         lovelace_need = 0 })

let compile_src src =
  try Ok (Karda.Surface.compile_auto src) with Invalid_argument m -> Error m

let artifacts_of label src =
  match compile_src src with
  | Error msg -> assert_failure (label ^ ": " ^ msg)
  | Ok out -> (
      match out.Cabol_backend.Compile.artifacts with
      | None -> assert_failure (label ^ ": no artifacts")
      | Some a -> a)

let test_fc04_source_semantics _ =
  (* FAM-1 rule 4 (lane 90 r20): the forward FC04 source-semantics
     assertions below run in both states against the real locked port;
     the retirement diagnostic on the canonical-array sample is an
     additional check when the switch is ON. *)
  (let path =
     Filename.concat project_root
       "examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda"
   in
   skip_if (not (Sys.file_exists path)) "FC04 karda source absent";
   let a = artifacts_of "FC04" (read_text path) in
    let authority_txid =
      match
        Cabol_backend.Residual_line_dsl.decode_hex (String.make 64 '1')
      with
      | Some bytes -> Bytes.to_string bytes
      | None -> assert_failure "authority TxId hex"
    in
    let good = [ ("pol", [ ("nft", 1) ]) ] in
    let authority = [ ("other-tx", 0); (authority_txid, 0) ] in
    let ctx ~entries ~input_refs = mint_ctx ~policy:"pol" ~entries ~input_refs in
    assert_bool "FC04 accepts the one-shot mint"
      (Cabol_backend.Eval_reference.is_unit_success
         (eval a (ctx ~entries:good ~input_refs:authority)));
    List.iter
      (fun (label, entries, input_refs) ->
        let outcome = eval a (ctx ~entries ~input_refs) in
        assert_bool
          (label ^ ": expected rejection, got "
          ^ Cabol_backend.Eval_reference.string_of_outcome outcome)
          (Cabol_backend.Eval_reference.is_failure outcome))
      [ ("authority absent", good, [ ("other-tx", 0) ]);
        ("authority wrong index", good, [ (authority_txid, 1) ]);
        ("authority spent twice", good,
         [ (authority_txid, 0); (authority_txid, 0) ]);
        ("two token names", [ ("pol", [ ("nft", 1); ("x", 1) ]) ], authority);
        ("quantity two", [ ("pol", [ ("nft", 2) ]) ], authority);
        ("wrong policy", [ ("nope", [ ("nft", 1) ]) ], authority) ];
    (* Unrelated policies must not disturb the decision. *)
    assert_bool "FC04 tolerates unrelated policies"
      (Cabol_backend.Eval_reference.is_unit_success
         (eval a
            (ctx ~entries:[ ("a", [ ("x", 9) ]); ("pol", [ ("nft", 1) ]) ]
               ~input_refs:authority)))
  );
  if !Surface.retirement_enabled then
    assert_retired ~shape:"canonical array route" ~label:"FC04"
      retired_fc04_canonical_sample


(** FAM-1: Minting legs are retired with the residual-vector route: mixing
    them with Spending legs, or stating them at all, is refused. *)
let test_fc04_legs_cannot_mix_with_spending _ =
  if !Surface.retirement_enabled then (

    List.iter
      (fun (label, src) ->
        assert_retired ~shape:"residual-vector route" ~label src)
      [ ("signer then mint", "ASSERT \"ben\" IN SIGNERS\nMINT-ONE\n");
        ("mint then signer", "MINT-ONE\nASSERT \"ben\" IN SIGNERS\n");
        ("authority then paid", "AUTHORITY \"t\" 0\nPAID-TO \"ben\" >= 40\n");
        ("mint then empty reduce", "MINT-ONE\n&/ ()\n") ]
  ) else (

    List.iter
      (fun (label, src) ->
        match compile_src src with
        | Ok _ -> assert_failure (label ^ ": expected a mixing rejection")
        | Error msg ->
            assert_bool (label ^ ": " ^ msg)
              (contains ~sub:"minting legs cannot be combined" msg))
      [ ("signer then mint", "ASSERT \"ben\" IN SIGNERS\nMINT-ONE\n");
        ("mint then signer", "MINT-ONE\nASSERT \"ben\" IN SIGNERS\n");
        ("authority then paid", "AUTHORITY \"t\" 0\nPAID-TO \"ben\" >= 40\n");
        ("mint then empty reduce", "MINT-ONE\n&/ ()\n") ]
  )


(** FAM-1: malformed minting legs are retired before leg diagnostics run. *)
let test_fc04_leg_diagnostics _ =
  if !Surface.retirement_enabled then (

    List.iter
      (fun (label, src) ->
        assert_retired ~shape:"residual-vector route" ~label src)
      [ ("authority missing index", "AUTHORITY \"t\"\n");
        ("authority empty id", "AUTHORITY \"\" 0\n");
        ("authority negative index", "AUTHORITY \"t\" -1\n");
        ("duplicate mint", "MINT-ONE\nMINT-ONE\n");
        ("duplicate authority", "AUTHORITY \"t\" 0\nAUTHORITY \"t\" 1\n") ]
  ) else (

    List.iter
      (fun (label, src, needle) ->
        match compile_src src with
        | Ok _ -> assert_failure (label ^ ": expected a rejection")
        | Error msg -> assert_bool (label ^ ": " ^ msg) (contains ~sub:needle msg))
      [ ("authority missing index", "AUTHORITY \"t\"\n", "AUTHORITY");
        ("authority empty id", "AUTHORITY \"\" 0\n", "AUTHORITY");
        ("authority negative index", "AUTHORITY \"t\" -1\n", "AUTHORITY");
        ("duplicate mint", "MINT-ONE\nMINT-ONE\n", "multiple mint");
        ("duplicate authority", "AUTHORITY \"t\" 0\nAUTHORITY \"t\" 1\n",
         "multiple authority") ]
  )



let suite =
  "karda_migration"
  >::: [
         "empty and-reduce accepts" >:: test_empty_and_reduce_accepts;
         "empty and-reduce evaluates to unit"
         >:: test_empty_and_reduce_evaluates_to_unit;
         "empty and-reduce cannot mix with guards"
         >:: test_empty_and_reduce_cannot_mix;
         "empty source still fails closed"
         >:: test_empty_source_still_fails_closed;
         "empty and-reduce is not tabular"
         >:: test_empty_and_reduce_is_not_tabular;
         "FC04 source semantics" >:: test_fc04_source_semantics;
         "FC04 legs cannot mix with spending"
         >:: test_fc04_legs_cannot_mix_with_spending;
         "FC04 leg diagnostics" >:: test_fc04_leg_diagnostics;
         "no installed table artifact" >:: test_no_installed_table_artifact;
         "facade does not expose Table" >:: test_facade_does_not_expose_table;
         "CLI rejects every retired form" >:: test_cli_rejects_every_retired_form;
         "CLI check prints KARD-E1008" >:: test_cli_check_prints_kard_e1008;
         "CLI rejects tabular on flagship/plan/audit-normalize"
         >:: test_cli_rejects_tabular_on_flagship_plan_audit_normalize;
         "CLI writes no artifact on rejection"
         >:: test_cli_writes_no_artifact_on_rejection;
         "CLI malformed array is not migration input"
         >:: test_cli_malformed_array_is_not_migration;
         "no shipped example uses retired syntax"
         >:: test_no_shipped_example_uses_retired_syntax;
         "no family Karda source uses retired syntax"
         >:: test_no_family_karda_source_uses_retired_syntax;
         "retired leading keywords" >:: test_retired_leading_keywords;
         "SUM(column) is tabular" >:: test_sum_column_is_tabular;
         "first offending token in mixed source"
         >:: test_first_offending_token_in_mixed_source;
         "position skips blanks and comments"
         >:: test_position_skips_blanks_and_comments;
         "keywords are case-insensitive" >:: test_case_insensitive_keywords;
         "comments are not triggers" >:: test_comments_are_not_triggers;
         "string contents are not triggers"
         >:: test_string_contents_are_not_triggers;
         "identifiers containing retired words"
         >:: test_identifiers_containing_retired_words;
         "public route accepts row: binding"
         >:: test_public_route_accepts_row_binding;
         "public route accepts constraint: binding"
         >:: test_public_route_accepts_constraint_binding;
         "public route accepts digit-leading ASSERT credential"
         >:: test_public_route_accepts_digit_leading_assert_credential;
         "ASSERT IN SIGNERS stays valid" >:: test_vector_assert_stays_valid;
         "live vector sources stay clean" >:: test_live_vector_sources_stay_clean;
         "code and message body" >:: test_code_and_message_body;
         "located CLI rendering" >:: test_located_cli_rendering;
       ]

let () = run_test_tt_main suite
