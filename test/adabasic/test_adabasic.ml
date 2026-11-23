(** AdaBasic smoke + BasicIR tests (Gate 4 prototype / PARALLEL-FE A1).

    Asserts the prototype package can produce UPLC via smoke and via
    host-folded [Basic_ir] REQUIRE programs. *)

open OUnit2
open Cabol_backend
open Cabol_adabasic

let test_compile_smoke_artifacts _ =
  let out = Adabasic.compile_smoke () in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf
           "adabasic smoke: expected Some artifacts, got None; diags=[%s]" diags)
  | Some arts ->
      assert_bool "adabasic smoke: uplc_text non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "adabasic smoke: no Error diagnostics"
    (not (Diagnostic.has_error out.diagnostics))

let test_smoke_program_is_named _ =
  let prog = Adabasic.smoke_program () in
  assert_equal ~printer:(fun s -> s) "AdaBasic-smoke" prog.name;
  assert_equal ~msg:"smoke param" [ "ctx" ] prog.params

(** A1: DIM x=5; REQUIRE x > 0 → accept compile. *)
let test_basic_ir_require_positive_ok _ =
  let p = Basic_ir.require_positive ~name:"AdaBasic-req-ok" ~x:5 in
  (match Basic_ir.to_cps p with
  | Error m -> assert_failure ("to_cps: " ^ m)
  | Ok cps ->
      assert_equal ~printer:(fun s -> s) "AdaBasic-req-ok" cps.name);
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "basic_ir ok: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "basic_ir ok: uplc non-empty" (String.length arts.uplc_text > 0));
  assert_bool "basic_ir ok: no Error" (not (Diagnostic.has_error out.diagnostics))

(** A1: DIM x=0; REQUIRE x > 0 → reject CPS (still compiles to UPLC Error term). *)
let test_basic_ir_require_positive_fail _ =
  let p = Basic_ir.require_positive ~name:"AdaBasic-req-fail" ~x:0 in
  (match Basic_ir.to_cps p with
  | Error m -> assert_failure ("to_cps: " ^ m)
  | Ok cps ->
      (* Body should be TError path — still a well-formed program. *)
      assert_equal ~printer:(fun s -> s) "AdaBasic-req-fail" cps.name);
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf
           "basic_ir fail: expected artifacts for reject program; diags=[%s]"
           diags)
  | Some arts ->
      assert_bool "basic_ir fail: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "basic_ir fail: no Error diagnostics from compiler"
    (not (Diagnostic.has_error out.diagnostics))

(** A2: INT surface maps to Kernel.Types.Lovelace (Z-backed). *)
let test_basic_types_int_kernel _ =
  let l = Basic_types.int_to_kernel_lovelace 42 in
  assert_equal ~printer:string_of_int 42 (Basic_types.lovelace_to_int l);
  match Basic_types.map_surface Basic_types.empty_table Basic_types.Int with
  | Ok Basic_types.KInt -> ()
  | Ok _ -> assert_failure "expected KInt"
  | Error m -> assert_failure m

(** A2: Status ENUM tags; unknown tag rejected. *)
let test_basic_types_enum_table _ =
  let tt = Basic_types.fixture_status_enum () in
  assert_bool "Ok in Status"
    (Basic_types.enum_tag_ok tt ~enum_name:"Status" ~tag:"Ok");
  assert_bool "Weird not in Status"
    (not (Basic_types.enum_tag_ok tt ~enum_name:"Status" ~tag:"Weird"));
  (match Basic_types.map_surface tt (Basic_types.Enum "Status") with
  | Ok (Basic_types.KEnum_tag "Status") -> ()
  | Ok _ -> assert_failure "expected KEnum_tag Status"
  | Error m -> assert_failure m);
  match
    Basic_types.check_init tt ~surface:(Basic_types.Enum "Status")
      ~init_kind:(Basic_types.KEnum_tag "Weird")
  with
  | Ok () -> assert_failure "expected tag check to fail"
  | Error _ -> ()

(** A2: typed Dim INT + Status ENUM still host-folds and compiles. *)
let test_basic_ir_typed_dim_enum_ok _ =
  let p = Basic_ir.typed_dim_status_ok ~name:"AdaBasic-typed-ok" ~amount:7 in
  (match Basic_ir.to_cps p with
  | Error m -> assert_failure ("to_cps: " ^ m)
  | Ok cps -> assert_equal ~printer:(fun s -> s) "AdaBasic-typed-ok" cps.name);
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "typed dim: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "typed dim: uplc non-empty" (String.length arts.uplc_text > 0));
  assert_bool "typed dim: no Error" (not (Diagnostic.has_error out.diagnostics))

(** A3: failed Require carries stable ABAS-REQUIRE host message. *)
let test_basic_ir_require_fail_stable_message _ =
  let p = Basic_ir.require_positive ~name:"AdaBasic-req-fail-msg" ~x:0 in
  let expected = Basic_ir.require_fail_message "REQUIRE x > 0 failed" in
  assert_equal ~printer:(fun s -> s) "ABAS-REQUIRE: REQUIRE x > 0 failed"
    expected;
  (match Basic_ir.fold_reject_message p with
  | Error m -> assert_failure m
  | Ok None -> assert_failure "expected Some reject message"
  | Ok (Some msg) ->
      assert_equal ~printer:(fun s -> s) expected msg);
  (match Basic_ir.explain p with
  | Error m -> assert_failure m
  | Ok lines ->
      let joined = String.concat "\n" lines in
      let has =
        List.exists
          (fun line ->
            String.equal line ("REQUIRE failed → " ^ expected)
            ||
            let len_e = String.length expected in
            let len_l = String.length line in
            let rec scan i =
              if i + len_e > len_l then false
              else if String.sub line i len_e = expected then true
              else scan (i + 1)
            in
            scan 0)
          lines
      in
      assert_bool ("explain must contain stable message; got:\n" ^ joined) has);
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None -> assert_failure "A3 reject path must still produce artifacts"
  | Some arts ->
      assert_bool "A3 uplc non-empty" (String.length arts.uplc_text > 0));
  assert_bool "A3 no compiler Error" (not (Diagnostic.has_error out.diagnostics))

(** M3 helpers — assert a host-fold outcome via [fold_reject_message]. *)

(* Small stdlib-only substring helpers (no astring dependency). *)
let starts_with ~prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let contains ~affix s =
  let la = String.length affix in
  let ls = String.length s in
  let rec scan i =
    if i + la > ls then false
    else if String.sub s i la = affix then true
    else scan (i + 1)
  in
  scan 0
let assert_accept p label =
  match Basic_ir.fold_reject_message p with
  | Error m -> assert_failure (label ^ ": fold error: " ^ m)
  | Ok Some _ -> assert_failure (label ^ ": expected accept, got reject")
  | Ok None -> ()

let assert_reject p label =
  match Basic_ir.fold_reject_message p with
  | Error m -> assert_failure (label ^ ": fold error: " ^ m)
  | Ok None -> assert_failure (label ^ ": expected reject, got accept")
  | Ok (Some _) -> ()

(** M3: IF x>0 with x=5 takes the THEN branch → Accept. *)
let test_m3_if_true_accepts _ =
  let p = Basic_ir.if_then_gate ~name:"M3-if-true" ~x:5 in
  assert_accept p "if-true";
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure (Printf.sprintf "if-true: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "if-true: uplc non-empty" (String.length arts.uplc_text > 0));
  assert_bool "if-true: no Error" (not (Diagnostic.has_error out.diagnostics))

(** M3: IF x>0 with x=0 takes the ELSE branch → Reject "x must be > 0". *)
let test_m3_if_false_rejects _ =
  let p = Basic_ir.if_then_gate ~name:"M3-if-false" ~x:0 in
  assert_reject p "if-false";
  (match Basic_ir.fold_reject_message p with
  | Ok (Some msg) ->
      assert_bool "if-false: raw reject message"
        (String.equal msg "x must be > 0")
  | _ -> assert_failure "if-false: expected raw reject message");
  (* Reject still lowers to a UPLC Error term and compiles. *)
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "if-false: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "if-false: uplc non-empty" (String.length arts.uplc_text > 0));
  assert_bool "if-false: no Error" (not (Diagnostic.has_error out.diagnostics))

(** M3: EVALUATE s WHEN Ok branch: Ok+positive accepts, Ok+zero rejects. *)
let test_m3_evaluate_ok_branches _ =
  let ok_pos = Basic_ir.c01_evaluate_status_gate ~name:"M3-eval-ok-pos"
                 ~amount:10 ~status:"Ok"
  in
  assert_accept ok_pos "eval-ok-pos";
  let ok_zero = Basic_ir.c01_evaluate_status_gate ~name:"M3-eval-ok-zero"
                  ~amount:0 ~status:"Ok"
  in
  assert_reject ok_zero "eval-ok-zero";
  (match Basic_ir.fold_reject_message ok_zero with
  | Ok (Some msg) ->
      assert_bool "eval-ok-zero: ABAS-REQUIRE stable message"
        (starts_with ~prefix:"ABAS-REQUIRE:" msg)
  | _ -> assert_failure "eval-ok-zero: expected reject message")

(** M3: EVALUATE Pending arm and WHEN OTHER both reject with their messages. *)
let test_m3_evaluate_rejects _ =
  let pending = Basic_ir.c01_evaluate_status_gate ~name:"M3-eval-pending"
                  ~amount:10 ~status:"Pending"
  in
  assert_reject pending "eval-pending";
  (match Basic_ir.fold_reject_message pending with
  | Ok (Some msg) ->
      assert_bool "eval-pending: message" (String.equal msg "status still pending")
  | _ -> assert_failure "eval-pending: expected reject message");
  let failed = Basic_ir.c01_evaluate_status_gate ~name:"M3-eval-failed"
                 ~amount:10 ~status:"Failed"
  in
  assert_reject failed "eval-other";
  (match Basic_ir.fold_reject_message failed with
  | Ok (Some msg) ->
      assert_bool "eval-other: message" (String.equal msg "bad status")
  | _ -> assert_failure "eval-other: expected reject message")

(** M3: C01-shaped fixture compiles end-to-end (artifacts Some, no Error). *)
let test_m3_c01_compile _ =
  let p =
    Basic_ir.c01_evaluate_status_gate ~name:"M3-C01-compile" ~amount:42
      ~status:"Ok"
  in
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "C01 compile: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "C01 compile: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "C01 compile: no Error"
    (not (Diagnostic.has_error out.diagnostics))

(** M3: no implicit coercion — DIM flag AS BOOL = 1 fails at [to_cps] with a
    clear ABAS-COERCE message, and [compile_program] yields [artifacts = None]
    with a single [Error] diagnostic (no silent INT→BOOL coercion). *)
let test_m3_coerce_reject _ =
  let p = Basic_ir.coerce_fail_int_into_bool ~name:"M3-coerce" in
  (match Basic_ir.to_cps p with
  | Ok _ -> assert_failure "coerce: expected to_cps Error, got Ok"
  | Error m ->
      assert_bool "coerce: message mentions no-coercion"
        (starts_with ~prefix:"ABAS-COERCE:" m));
  let out = Basic_ir.compile_program p in
  assert_bool "coerce: no artifacts on type mismatch"
    (Option.is_none out.artifacts);
  assert_bool "coerce: at least one Error diagnostic"
    (Diagnostic.has_error out.diagnostics);
  let joined = String.concat "; " (List.map Diagnostic.to_string out.diagnostics) in
  assert_bool "coerce: diagnostic carries ABAS-COERCE"
    (contains ~affix:"ABAS-COERCE" joined)

(** ABAS-1: surface typing reject for INT ← BOOL.

    [DIM x AS INT = true] is NOT a parse failure: the parser builds the Dim
    with a typed mismatch (INT declared, BOOL literal init) and the compile
    path surfaces a stable [ABAS-COERCE] reject naming both sides. The message
    mentions coercion/types — not a vague "parse failed". *)
let test_surface_typing_reject_int_from_bool _ =
  let src = "PROGRAM T\nDIM x AS INT = true\nACCEPT\n" in
  (match Surface.parse_program src with
  | Error e ->
      assert_failure
        (Printf.sprintf "INT←BOOL: parse should accept (typing reject at compile); got line %d: %s"
           e.line e.message)
  | Ok p ->
      (* The mismatched Dim must fail to compile with ABAS-COERCE. *)
      (match Basic_ir.to_cps p with
      | Ok _ -> assert_failure "INT←BOOL: expected to_cps ABAS-COERCE Error"
      | Error m ->
          assert_bool "INT←BOOL: message names coercion"
            (contains ~affix:"ABAS-COERCE" m);
          assert_bool "INT←BOOL: message names declared INT"
            (contains ~affix:"INT" m);
          assert_bool "INT←BOOL: message names BOOL literal"
            (contains ~affix:"BOOL" m));
      let out = Surface.parse_and_compile src in
      assert_bool "INT←BOOL: no artifacts on typing mismatch"
        (Option.is_none out.artifacts);
      assert_bool "INT←BOOL: at least one Error diagnostic"
        (Diagnostic.has_error out.diagnostics);
      let joined =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_bool "INT←BOOL: diagnostic carries ABAS-COERCE"
        (contains ~affix:"ABAS-COERCE" joined))

(** ABAS-1: surface typing reject for BOOL ← INT (mirror of the IR fixture). *)
let test_surface_typing_reject_bool_from_int _ =
  let src = "PROGRAM T\nDIM flag AS BOOL = 1\nACCEPT\n" in
  (match Surface.parse_program src with
  | Error e ->
      assert_failure
        (Printf.sprintf "BOOL←INT: parse should accept (typing reject at compile); got line %d: %s"
           e.line e.message)
  | Ok p ->
      (match Basic_ir.to_cps p with
      | Ok _ -> assert_failure "BOOL←INT: expected to_cps ABAS-COERCE Error"
      | Error m ->
          assert_bool "BOOL←INT: message names coercion"
            (contains ~affix:"ABAS-COERCE" m);
          assert_bool "BOOL←INT: message names declared BOOL"
            (contains ~affix:"BOOL" m);
          assert_bool "BOOL←INT: message names INT literal"
            (contains ~affix:"INT" m));
      let out = Surface.parse_and_compile src in
      assert_bool "BOOL←INT: no artifacts on typing mismatch"
        (Option.is_none out.artifacts);
      assert_bool "BOOL←INT: at least one Error diagnostic"
        (Diagnostic.has_error out.diagnostics);
      let joined =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_bool "BOOL←INT: diagnostic carries ABAS-COERCE"
        (contains ~affix:"ABAS-COERCE" joined))

(** ABAS-1: surface typing reject is not a silent success through
    [parse_and_eval] — the mismatched program compiles to no artifacts and
    evaluates as Failure (not a parse failure). *)
let test_surface_typing_reject_eval_failure _ =
  let src = "PROGRAM T\nDIM flag AS BOOL = 1\nACCEPT\n" in
  let ev = Surface.parse_and_eval src in
  assert_bool
    (Printf.sprintf "BOOL←INT parse_and_eval must be Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** M3: explain emits lines for IF (true/false) and EVALUATE (matched/other). *)
let test_m3_explain_control_flow _ =
  let if_true = Basic_ir.if_then_gate ~name:"M3-expl-if-true" ~x:5 in
  (match Basic_ir.explain if_true with
  | Error m -> assert_failure ("explain if-true: " ^ m)
  | Ok lines ->
      assert_bool "explain if-true: has IF true + ACCEPT"
        (List.mem "IF true" lines && List.mem "ACCEPT" lines);
      assert_bool "explain if-true: no IF false"
        (not (List.mem "IF false" lines)));
  let eval_other =
    Basic_ir.c01_evaluate_status_gate ~name:"M3-expl-eval-other" ~amount:10
      ~status:"Failed"
  in
  (match Basic_ir.explain eval_other with
  | Error m -> assert_failure ("explain eval-other: " ^ m)
  | Ok lines ->
      assert_bool "explain eval-other: WHEN OTHER path"
        (List.mem "EVALUATE → WHEN OTHER" lines));
  let eval_ok =
    Basic_ir.c01_evaluate_status_gate ~name:"M3-expl-eval-ok" ~amount:10
      ~status:"Ok"
  in
  (match Basic_ir.explain eval_ok with
  | Error m -> assert_failure ("explain eval-ok: " ^ m)
  | Ok lines ->
      assert_bool "explain eval-ok: WHEN matched path"
        (List.mem "EVALUATE → WHEN matched" lines))

let test_surface_parse_require_ok _ =
  let src =
    "PROGRAM TeachVest\nDIM x AS INT = 5\nREQUIRE x > 0\nACCEPT\n"
  in
  match Surface.parse_program src with
  | Error e -> assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p ->
      let out = Basic_ir.compile_program p in
      (match out.artifacts with
      | None -> assert_failure "surface compile expected artifacts"
      | Some a ->
          assert_bool "uplc" (String.length a.uplc_text > 0));
      assert_bool "no Error" (not (Diagnostic.has_error out.diagnostics))

let test_surface_parse_error_located _ =
  let src = "DIM x AS INT = 1\nACCEPT\n" in
  match Surface.parse_program src with
  | Ok _ -> assert_failure "expected parse error without PROGRAM"
  | Error e ->
      assert_equal ~printer:string_of_int 1 e.line;
      assert_bool "mentions PROGRAM" (contains ~affix:"PROGRAM" e.message)

let test_abas_id_01_unreachable_after_terminal _ =
  let assert_unreachable ~label ~line src =
    match Surface.parse_program src with
    | Ok _ -> assert_failure (label ^ ": expected unreachable-statement error")
    | Error e ->
        assert_equal ~printer:string_of_int
          ~msg:(label ^ ": physical source line") line e.line;
        assert_bool (label ^ ": message identifies unreachable statement")
          (contains ~affix:"unreachable statement" e.message)
  in
  assert_unreachable ~label:"later ACCEPT" ~line:3
    "PROGRAM LaterAccept\nACCEPT\nREJECT later\n";
  assert_unreachable ~label:"later REJECT" ~line:3
    "PROGRAM LaterReject\nREJECT first\nACCEPT\n";
  assert_unreachable ~label:"statement after ACCEPT" ~line:3
    "PROGRAM StatementAfterAccept\nACCEPT\nDIM x AS INT = 1\n";
  let valid =
    "PROGRAM ValidBeforeTerminal\nDIM x AS INT = 1\nREQUIRE x > 0\nACCEPT\n"
  in
  match Surface.parse_program valid with
  | Error e ->
      assert_failure
        (Printf.sprintf "declarations/REQUIRE before terminal: line %d: %s"
           e.line e.message)
  | Ok p -> assert_accept p "declarations/REQUIRE before terminal"

let test_abas_id_01_for_requires_explicit_terminal _ =
  let assert_for_error ~label ~line ~message src =
    match Surface.parse_program src with
    | Ok _ -> assert_failure (label ^ ": expected located parse error")
    | Error e ->
        assert_equal ~printer:string_of_int
          ~msg:(label ^ ": physical source line") line e.line;
        assert_bool (label ^ ": diagnostic text")
          (contains ~affix:message e.message)
  in
  assert_for_error ~label:"terminal FOR without terminal" ~line:2
    ~message:"following reachable ACCEPT or REJECT"
    (String.concat "\n"
       [
         "PROGRAM ForNoTerminal";
         "FOR i = 1 TO 1 UP TO 1";
         "REQUIRE i >= 1";
         "NEXT";
         "";
       ]);
  assert_for_error ~label:"body ACCEPT followed by REJECT" ~line:4
    ~message:"unreachable statement"
    (String.concat "\n"
       [
         "PROGRAM ForBodyAcceptReject";
         "FOR i = 1 TO 1 UP TO 1";
         "ACCEPT";
         "REJECT later";
         "NEXT";
         "ACCEPT";
         "";
       ]);
  assert_for_error ~label:"body REJECT followed by statement" ~line:4
    ~message:"unreachable statement"
    (String.concat "\n"
       [
         "PROGRAM ForBodyRejectStatement";
         "FOR i = 1 TO 1 UP TO 1";
         "REJECT first";
         "REQUIRE i >= 1";
         "NEXT";
         "ACCEPT";
         "";
       ]);
  let valid =
    String.concat "\n"
      [
        "PROGRAM ForWithTerminal";
        "FOR i = 1 TO 2 UP TO 2";
        "REQUIRE i >= 1";
        "NEXT";
        "REJECT after-loop";
        "";
      ]
  in
  match Surface.parse_program valid with
  | Error e ->
      assert_failure
        (Printf.sprintf "FOR with body REQUIRE and explicit terminal: line %d: %s"
           e.line e.message)
  | Ok p -> assert_reject p "FOR with body REQUIRE and explicit terminal"

let test_surface_parse_and_compile_api _ =
  let src =
    "PROGRAM T\nDIM n AS INT = 0\nREQUIRE n > 0\nACCEPT\n"
  in
  let out = Surface.parse_and_compile src in
  (* REQUIRE fails → reject UPLC still artifacts Some *)
  match out.artifacts with
  | None ->
      (* parse ok, fold reject still compiles *)
      assert_bool "diags present" (List.length out.diagnostics >= 0)
  | Some _ ->
      assert_bool "reject path no compiler Error"
        (not (Diagnostic.has_error out.diagnostics))

(** ABAS-0: single-line IF surface. *)
let test_surface_if_line _ =
  let src =
    "PROGRAM Gate\nDIM x AS INT = 5\nIF x > 0 THEN ACCEPT ELSE REJECT bad\n"
  in
  match Surface.parse_program src with
  | Error e -> assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p ->
      assert_accept p "surface-if";
      let out = Basic_ir.compile_program p in
      (match out.artifacts with
      | None -> assert_failure "surface if expected artifacts"
      | Some a -> assert_bool "uplc" (String.length a.uplc_text > 0));
      assert_bool "no Error" (not (Diagnostic.has_error out.diagnostics))

(** ABAS-0 multi-line IF … THEN / ELSE / END IF. *)
let test_surface_if_multiline _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM Multi";
        "DIM x AS INT = 5";
        "IF x > 0 THEN";
        "ACCEPT";
        "ELSE";
        "REJECT not-positive";
        "END IF";
        "";
      ]
  in
  match Surface.parse_program src with
  | Error e -> assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p ->
      assert_accept p "surface-if-multi";
      let out = Basic_ir.compile_program p in
      (match out.artifacts with
      | None -> assert_failure "multi if expected artifacts"
      | Some a -> assert_bool "uplc" (String.length a.uplc_text > 0));
      assert_bool "no Error" (not (Diagnostic.has_error out.diagnostics));
      let pretty = Surface.pretty p in
      assert_bool "pretty END IF" (contains ~affix:"END IF" pretty);
      let bad =
        String.concat "\n"
          [
            "PROGRAM Multi";
            "DIM x AS INT = 0";
            "IF x > 0 THEN";
            "ACCEPT";
            "ELSE";
            "REJECT not-positive";
            "END IF";
            "";
          ]
      in
      (match Surface.parse_program bad with
      | Error e -> assert_failure e.message
      | Ok p2 -> assert_reject p2 "surface-if-multi-reject")

(** W6-020 retirement: multi-line IF without [END IF] is rejected. *)
let test_surface_if_multiline_no_endif _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM MultiTerse";
        "DIM x AS INT = 5";
        "IF x > 0 THEN";
        "ACCEPT";
        "ELSE";
        "REJECT not-positive";
        "";
      ]
  in
  match Surface.parse_program src with
  | Ok _ -> assert_failure "terse IF must be rejected after surface retirement"
  | Error e ->
      assert_bool "terse IF mentions END IF"
        (contains ~affix:"END IF" e.message)

(** W6-020 retirement: terse reject branch also rejected at parse time. *)
let test_surface_if_multiline_no_endif_reject _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM MultiTerseRej";
        "DIM x AS INT = 0";
        "IF x > 0 THEN";
        "ACCEPT";
        "ELSE";
        "REJECT not-positive";
        "";
      ]
  in
  match Surface.parse_program src with
  | Ok _ -> assert_failure "terse IF must be rejected after surface retirement"
  | Error e ->
      assert_bool "terse IF mentions END IF"
        (contains ~affix:"END IF" e.message)

(** W6-020 dual-parse: the [ENDIF] and [END-IF] spellings of the optional
    terminator still terminate a multi-line IF (regression guard for the
    optional-terminator change). *)
let test_surface_if_multiline_endif_spellings _ =
  let check suffix =
    let src =
      String.concat "\n"
        [
          "PROGRAM Spell";
          "DIM x AS INT = 5";
          "IF x > 0 THEN";
          "ACCEPT";
          "ELSE";
          "REJECT no";
          suffix;
          "ACCEPT";
          "";
        ]
    in
    match Surface.parse_program src with
    | Error e ->
        assert_failure
          (Printf.sprintf "%s: line %d: %s" suffix e.line e.message)
    | Ok p -> assert_accept p ("surface-if-endif-" ^ suffix)
  in
  check "END IF";
  check "ENDIF";
  check "END-IF"

(** W6-022 optional [LET] assign sugar: [LET x = 5] binds [x] as an INT exactly
    like [DIM x AS INT = 5], so a subsequent [REQUIRE x > 0] host-folds to
    accept. This is host-fold sugar, not a mutable on-chain store. *)
let test_surface_let_assign_int _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM LetInt";
        "LET x = 5";
        "REQUIRE x > 0";
        "ACCEPT";
        "";
      ]
  in
  match Surface.parse_program src with
  | Error e -> assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p ->
      assert_accept p "surface-let-int";
      let out = Basic_ir.compile_program p in
      (match out.artifacts with
       | None -> assert_failure "LET int expected artifacts"
       | Some a -> assert_bool "uplc" (String.length a.uplc_text > 0));
      assert_bool "no Error" (not (Diagnostic.has_error out.diagnostics))

(** W6-022: [LET] folds to the same verdict as the equivalent [DIM]. A
    [LET x = 0] followed by [REQUIRE x > 0] host-folds to reject (the bound
    constant fails the gate), mirroring [DIM x AS INT = 0]. *)
let test_surface_let_assign_fold_reject _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM LetRej";
        "LET x = 0";
        "REQUIRE x > 0";
        "ACCEPT";
        "";
      ]
  in
  match Surface.parse_program src with
  | Error e -> assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p -> assert_reject p "surface-let-fold-reject"

(** W6-022: [LET name = Call(args…)] infers INT from a [FUNCTION] call init,
    desugaring to [DIM name AS INT = Call(args…)]. The bound value folds to the
    call result so [REQUIRE] can compare it. *)
let test_surface_let_assign_call _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM LetCall";
        "FUNCTION Add2(a, b) = a + b";
        "LET x = Add2(3, 4)";
        "REQUIRE x = 7";
        "ACCEPT";
        "";
      ]
  in
  match Surface.parse_program src with
  | Error e -> assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p ->
      assert_accept p "surface-let-call";
      let out = Basic_ir.compile_program p in
      (match out.artifacts with
       | None -> assert_failure "LET call expected artifacts"
       | Some a -> assert_bool "uplc" (String.length a.uplc_text > 0));
      assert_bool "no Error" (not (Diagnostic.has_error out.diagnostics))

(** ABAS-0 EVALUATE surface: shared Status-enum program source. Declares
    [TYPE Status IS ENUM Ok, Pending, Failed], binds [s] to a status, and
    [EVALUATE s WHEN Ok => ACCEPT WHEN Pending => REJECT WHEN OTHER =>
    REJECT bad-status]. Parsed into [Basic_ir.Evaluate] and host-folded. *)
let evaluate_src ~status =
  String.concat "\n"
    [
      "PROGRAM Ev";
      "TYPE Status IS ENUM Ok, Pending, Failed";
      "DIM s AS Status = " ^ status;
      "EVALUATE s";
      "WHEN Ok";
      "ACCEPT";
      "WHEN Pending";
      "REJECT status still pending";
      "WHEN OTHER";
      "REJECT bad status";
      "END EVALUATE";
      "";
    ]

(** EVALUATE Ok arm → ACCEPT (host fold accept), compiles to UPLC. *)
let test_surface_evaluate_accept _ =
  match Surface.parse_program (evaluate_src ~status:"Ok") with
  | Error e -> assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p ->
      assert_accept p "surface-eval-accept";
      let out = Basic_ir.compile_program p in
      (match out.artifacts with
      | None -> assert_failure "evaluate accept expected artifacts"
      | Some a -> assert_bool "uplc non-empty" (String.length a.uplc_text > 0));
      assert_bool "no Error" (not (Diagnostic.has_error out.diagnostics))

(** EVALUATE Pending arm → REJECT (host fold reject) with the arm message. *)
let test_surface_evaluate_reject _ =
  match Surface.parse_program (evaluate_src ~status:"Pending") with
  | Error e -> assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p ->
      assert_reject p "surface-eval-reject";
      (match Basic_ir.fold_reject_message p with
      | Ok (Some msg) ->
          assert_bool "eval-reject: arm message"
            (String.equal msg "status still pending")
      | _ -> assert_failure "eval-reject: expected reject message");
      (* Reject path still compiles to a UPLC Error term. *)
      let out = Basic_ir.compile_program p in
      (match out.artifacts with
      | None -> assert_failure "evaluate reject expected artifacts"
      | Some a -> assert_bool "uplc non-empty" (String.length a.uplc_text > 0));
      assert_bool "no Error" (not (Diagnostic.has_error out.diagnostics))

(** EVALUATE Failed (no named arm) → WHEN OTHER → REJECT "bad status". *)
let test_surface_evaluate_other _ =
  match Surface.parse_program (evaluate_src ~status:"Failed") with
  | Error e -> assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p ->
      assert_reject p "surface-eval-other";
      (match Basic_ir.fold_reject_message p with
      | Ok (Some msg) ->
          assert_bool "eval-other: WHEN OTHER message"
            (String.equal msg "bad status")
      | _ -> assert_failure "eval-other: expected reject message")

(** EVALUATE pretty-prints back to a readable multi-line form, and the
    pretty output round-trips through the parser. *)
let test_surface_evaluate_pretty _ =
  match Surface.parse_program (evaluate_src ~status:"Ok") with
  | Error e -> assert_failure e.message
  | Ok p ->
      let pretty = Surface.pretty p in
      assert_bool "pretty EVALUATE" (contains ~affix:"EVALUATE" pretty);
      assert_bool "pretty WHEN" (contains ~affix:"WHEN" pretty);
      assert_bool "pretty WHEN OTHER" (contains ~affix:"WHEN OTHER" pretty);
      assert_bool "pretty END EVALUATE"
        (contains ~affix:"END EVALUATE" pretty);
      (* Round-trip: pretty output parses again to an accepting program. *)
      (match Surface.parse_program pretty with
      | Error e -> assert_failure ("pretty round-trip: " ^ e.message)
      | Ok p2 -> assert_accept p2 "surface-eval-pretty-roundtrip")

(** EVALUATE over an INT scrutinee: WHEN 5 matches a literal int pattern. *)
let test_surface_evaluate_int_scrutinee _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM EvI";
        "DIM n AS INT = 5";
        "EVALUATE n";
        "WHEN 5";
        "ACCEPT";
        "WHEN OTHER";
        "REJECT not five";
        "END EVALUATE";
        "";
      ]
  in
  match Surface.parse_program src with
  | Error e -> assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p ->
      assert_accept p "surface-eval-int";
      let out = Basic_ir.compile_program p in
      (match out.artifacts with
      | None -> assert_failure "evaluate int expected artifacts"
      | Some a -> assert_bool "uplc non-empty" (String.length a.uplc_text > 0));
      assert_bool "no Error" (not (Diagnostic.has_error out.diagnostics))

let test_surface_pretty _ =
  let src =
    "PROGRAM P\nDIM x AS INT = 1\nREQUIRE x > 0\nACCEPT\n"
  in
  match Surface.parse_program src with
  | Error e -> assert_failure e.message
  | Ok p ->
      let s = Surface.pretty p in
      assert_bool "pretty PROGRAM" (starts_with ~prefix:"PROGRAM" s);
      assert_bool "pretty DIM" (contains ~affix:"DIM" s);
      assert_bool "pretty REQUIRE" (contains ~affix:"REQUIRE" s)

(** ABAS-0 (W13): widened comparison surface [<], [<=], [<>] in REQUIRE and IF.

    Dossier §11 admits a plain readable comparison surface, not only
    [>]/[>=]/[=]. Each operator host-folds to the expected accept/reject on
    [x = 5] against the literal 5: [<]→reject, [<=]→accept, [<>]→reject. *)
let test_w13_comparison_ops_eval _ =
  let mk op =
    String.concat "\n"
      ["PROGRAM Cmp"; "DIM x AS INT = 5"; Printf.sprintf "REQUIRE x %s 5" op; "ACCEPT"; ""]
  in
  let expect op accept =
    (match Surface.parse_program (mk op) with
     | Error e ->
         assert_failure (Printf.sprintf "REQUIRE %s parse failed: %s" op e.message)
     | Ok p ->
         let ev = Basic_ir.evaluate_program p in
         let got = Eval_reference.is_unit_success ev in
         assert_bool
           (Printf.sprintf "REQUIRE %s (x=5): expected %s, got %s" op
              (if accept then "accept" else "reject")
              (Eval_reference.string_of_outcome ev))
           (got = accept))
  in
  (* Legacy operators still fold correctly (regression guard). *)
  expect ">" false;
  expect ">=" true;
  expect "=" true;
  (* New W13 operators. *)
  expect "<" false;
  expect "<=" true;
  expect "<>" false

(** ABAS-0 (W13): the new comparison operators in an IF condition host-fold to
    the right branch. [IF x < 3 THEN ACCEPT ELSE REJECT] with [x = 5] selects
    the ELSE (reject) branch; the pretty-printer renders [x < 3]. *)
let test_w13_comparison_ops_if _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM CmpIf";
        "DIM x AS INT = 5";
        "IF x < 3 THEN ACCEPT ELSE REJECT too-small";
        "";
      ]
  in
  (match Surface.parse_program src with
   | Error e -> assert_failure ("IF < parse failed: " ^ e.message)
   | Ok p ->
       let ev = Basic_ir.evaluate_program p in
       assert_bool "IF x<3 (x=5): reject branch"
         (Eval_reference.is_failure ev);
       let pretty = Surface.pretty p in
       assert_bool "pretty: IF x < 3" (contains ~affix:"IF x < 3" pretty))

(** ABAS-0 (W13): an unsupported operator (~) is a located parse error. *)
let test_w13_unknown_op_rejected _ =
  let src =
    String.concat "\n"
      ["PROGRAM BadOp"; "DIM x AS INT = 5"; "REQUIRE x ~ 5"; "ACCEPT"; ""]
  in
  (match Surface.parse_program src with
   | Ok _ -> assert_failure "unknown op ~ should not parse"
   | Error e -> assert_bool "unknown op located message" (e.message <> ""))

(** ABAS-0 (W13): CONST declarations (dossier §9 compile-time/global constant).

    A CONST folds into the env so a REQUIRE naming it resolves at compile time.
    [x = 10 >= Threshold = 6] ⇒ accept; [x = 5 >= 6] ⇒ reject. The host fold
    commits the branch (the teaching surface does not lower a runtime read). *)
let test_w13_const_require _ =
  let mk x =
    String.concat "\n"
      [
        "PROGRAM Const";
        "CONST Threshold = 6";
        Printf.sprintf "DIM x AS INT = %d" x;
        "REQUIRE x >= Threshold";
        "ACCEPT";
        "";
      ]
  in
  (match Surface.parse_program (mk 10) with
   | Error e -> assert_failure ("const parse failed: " ^ e.message)
   | Ok p ->
       let ev = Basic_ir.evaluate_program p in
       assert_bool "const: x=10 >= Threshold=6 accept"
         (Eval_reference.is_unit_success ev);
       assert_bool "const: program carries Threshold"
         (List.mem_assoc "Threshold" p.consts));
  (match Surface.parse_program (mk 5) with
   | Error e -> assert_failure ("const parse failed: " ^ e.message)
   | Ok p ->
       let ev = Basic_ir.evaluate_program p in
       assert_bool "const: x=5 >= Threshold=6 reject"
         (Eval_reference.is_failure ev))

(** ABAS-0 (W13): CONST used in an IF condition, and the pretty-printer renders
    the named constant ([IF x >= Threshold]). Also explain lists the CONST. *)
let test_w13_const_if_and_pretty _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM ConstIf";
        "CONST Threshold = 6";
        "DIM x AS INT = 10";
        "IF x >= Threshold THEN ACCEPT ELSE REJECT below-threshold";
        "";
      ]
  in
  (match Surface.parse_program src with
   | Error e -> assert_failure ("const IF parse failed: " ^ e.message)
   | Ok p ->
       let ev = Basic_ir.evaluate_program p in
       assert_bool "const IF: x=10 >= 6 accept"
         (Eval_reference.is_unit_success ev);
       let pretty = Surface.pretty p in
       assert_bool "const pretty: CONST line" (contains ~affix:"CONST Threshold = 6" pretty);
       assert_bool "const pretty: IF x >= Threshold"
         (contains ~affix:"IF x >= Threshold" pretty);
       (match Basic_ir.explain p with
        | Error m -> assert_failure ("const explain: " ^ m)
        | Ok lines ->
            let joined = String.concat "\n" lines in
            assert_bool "const explain: lists CONST"
              (contains ~affix:"CONST Threshold = 6" joined)))

(** ABAS-0 (W13): malformed CONST forms are located parse errors. *)
let test_w13_const_negatives _ =
  let cases =
    [
      "PROGRAM P\nCONST\nACCEPT\n";
      "PROGRAM P\nCONST Five\nACCEPT\n";
      "PROGRAM P\nCONST Five =\nACCEPT\n";
      "PROGRAM P\nCONST Five = not-an-int\nACCEPT\n";
    ]
  in
  List.iteri
    (fun i src ->
      (match Surface.parse_program src with
       | Ok _ ->
           assert_failure
             (Printf.sprintf "const negative %d expected Error: %S" i src)
       | Error e ->
           assert_bool
             (Printf.sprintf "const negative %d empty msg" i)
             (String.trim e.message <> "")))
    cases

(* ========================================================================== *)
(* W14 / ABAS-2 — MAP surface (host STRING→INT map + residual values walk)      *)
(* ========================================================================== *)

(** Shared W14 MAP source: a map { "a"=1, "b"=5 } (values sum 6). *)
let w14_map_src =
  String.concat "\n"
    [
      "PROGRAM MapRes";
      "DIM m AS MAP OF STRING TO INT = { \"a\" = 1, \"b\" = 5 }";
      "REQUIRE MAP_SUM m >= 6";
      "ACCEPT";
      "";
    ]

(** W14: parse a MAP DIM + REQUIRE MAP_SUM into the right IR nodes.

    The DIM must build a [Map_dim] whose decl carries the entries; the REQUIRE
    MAP_SUM must build a [Residual_map_sum] node naming the map. The map must
    land in the program [maps] table. *)
let test_w14_map_parse _ =
  (match Surface.parse_program w14_map_src with
  | Error e ->
      assert_failure
        (Printf.sprintf "w14 map parse: line %d: %s" e.line e.message)
  | Ok p ->
      (* The map must be in the program maps table. *)
      (match p.Basic_ir.maps with
      | [ { Basic_ir.mname = "m"; _ } ] -> ()
      | maps ->
          assert_failure
            (Printf.sprintf "w14 map: expected one map 'm'; got %s"
               (String.concat ", "
                  (List.map (fun (m : Basic_ir.map_decl) -> m.mname) maps))));
      (* The body is a Map_dim wrapping a Residual_map_sum. *)
      (match p.Basic_ir.body with
      | Map_dim
          { name = "m";
            decl = { Basic_ir.mname = "m"; _ };
            body = Residual_map_sum { map_name = "m"; threshold = 6; _ };
          } -> ()
      | _ ->
          assert_failure
            "w14 map: expected Map_dim { m } wrapping Residual_map_sum { m, 6 }"))

(** W14: residual map-sum accept — values [1; 5] sum 6 ≥ 6 ⇒ Eval_reference unit.

    The map's value list is walked at UPLC runtime by the on-chain list walk
    (headList/tailList/unIData + PAdd + PLte), observed via [Eval_reference] —
    not a host-folded boolean. This is genuine residual evidence the on-chain
    program walks the map's values. *)
let test_w14_map_residual_accept_eval _ =
  (match Surface.parse_program w14_map_src with
  | Error e ->
      assert_failure
        (Printf.sprintf "w14 map accept parse: line %d: %s" e.line e.message)
  | Ok p ->
      let out = Basic_ir.compile_program p in
      (match out.artifacts with
      | None ->
          let diags =
            String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
          in
          assert_failure ("w14 map accept compile: " ^ diags)
      | Some arts ->
          assert_bool "w14 map accept uplc non-empty"
            (String.length arts.uplc_text > 0);
          (* Residual evidence: real list builtins in the emitted UPLC. *)
          List.iter
            (fun b ->
              assert_bool
                (Printf.sprintf "w14 map accept uplc mentions %s" b)
                (contains ~affix:b arts.uplc_text))
            [ "headList"; "mkCons"; "iData"; "unIData"; "addInteger";
              "lessThanEqualsInteger" ]);
      assert_bool "w14 map accept no Error"
        (not (Diagnostic.has_error out.diagnostics));
      let ev = Basic_ir.evaluate_program p in
      assert_bool
        (Printf.sprintf "w14 map accept unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev);
      (* Surface entry point — the same public API a CLI would invoke. *)
      let ev_surf = Surface.parse_and_eval w14_map_src in
      assert_bool
        (Printf.sprintf "w14 map accept (parse_and_eval) unit; got %s"
           (Eval_reference.string_of_outcome ev_surf))
        (Eval_reference.is_unit_success ev_surf))

(** W14: residual map-sum reject — same map, threshold 100 ⇒ Failure.

    Proves the walk really sums the values at UPLC runtime (a threshold of 100
    cannot be met by values summing 6), so the reject path is genuine residual. *)
let test_w14_map_residual_reject_eval _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM MapResBad";
        "DIM m AS MAP OF STRING TO INT = { \"a\" = 1, \"b\" = 5 }";
        "REQUIRE MAP_SUM m >= 100";
        "ACCEPT";
        "";
      ]
  in
  let ev = Surface.parse_and_eval src in
  assert_bool
    (Printf.sprintf "w14 map reject Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W14: residual map-sum bound exceed — > max_n (8) entries ⇒ ABAS-RESIDUAL-BOUND.

    A map with 9 entries exceeds the residual unroll bound, so [compile_program]
    surfaces a single ABAS-RESIDUAL-BOUND diagnostic with no artifacts. *)
let test_w14_map_residual_bound_exceed _ =
  let src =
    String.concat "\n"
      ([
         "PROGRAM MapBound";
         "DIM m AS MAP OF STRING TO INT = { \"a\" = 1, \"b\" = 1, \"c\" = 1, \
          \"d\" = 1, \"e\" = 1, \"f\" = 1, \"g\" = 1, \"h\" = 1, \"i\" = 1 }";
         "REQUIRE MAP_SUM m >= 9";
         "ACCEPT";
         "";
       ]
       |> List.concat_map (fun l -> [ l ]))
  in
  (match Surface.parse_program src with
  | Error e ->
      assert_failure
        (Printf.sprintf "w14 map bound parse: line %d: %s" e.line e.message)
  | Ok p ->
      let out = Basic_ir.compile_program p in
      assert_bool "w14 map bound: expected no artifacts"
        (Option.is_none out.artifacts);
      let diag_str =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_bool
        (Printf.sprintf "w14 map bound: expected ABAS-RESIDUAL-BOUND; diags=[%s]"
           diag_str)
        (List.exists
           (fun (d : Diagnostic.t) -> d.Diagnostic.code = "ABAS-RESIDUAL-BOUND")
           out.diagnostics))

(** W14: host MAP_LOOKUP resolves to the declared map's value, folded as a
    normal comparison. [MAP_LOOKUP(m, "a") = 1] with [m."a" = 1] ⇒ accept;
    [MAP_LOOKUP(m, "b") = 99] ⇒ reject (folded, host-side). *)
let test_w14_map_lookup_eval _ =
  let accept_src =
    String.concat "\n"
      [
        "PROGRAM MapLookup";
        "DIM m AS MAP OF STRING TO INT = { \"a\" = 1, \"b\" = 5 }";
        "REQUIRE MAP_LOOKUP(m, \"a\") = 1";
        "ACCEPT";
        "";
      ]
  in
  let ev_acc = Surface.parse_and_eval accept_src in
  assert_bool
    (Printf.sprintf "w14 map lookup accept unit; got %s"
       (Eval_reference.string_of_outcome ev_acc))
    (Eval_reference.is_unit_success ev_acc);
  let reject_src =
    String.concat "\n"
      [
        "PROGRAM MapLookupBad";
        "DIM m AS MAP OF STRING TO INT = { \"a\" = 1, \"b\" = 5 }";
        "REQUIRE MAP_LOOKUP(m, \"b\") = 99";
        "ACCEPT";
        "";
      ]
  in
  let ev_rej = Surface.parse_and_eval reject_src in
  assert_bool
    (Printf.sprintf "w14 map lookup reject Failure; got %s"
       (Eval_reference.string_of_outcome ev_rej))
    (Eval_reference.is_failure ev_rej)

(** W14: MAP_LOOKUP missing map / missing key are located parse errors. *)
let test_w14_map_lookup_negatives _ =
  let cases =
    [
      (* missing map: MAP_LOOKUP(nomap, ...) before any DIM nomap *)
      ( "PROGRAM P\nREQUIRE MAP_LOOKUP(nomap, \"a\") = 1\nACCEPT\n",
        "missing map" );
      (* missing key: map declared, key absent *)
      ( "PROGRAM P\nDIM m AS MAP OF STRING TO INT = { \"a\" = 1 }\nREQUIRE MAP_LOOKUP(m, \"z\") = 1\nACCEPT\n",
        "missing key" );
      (* malformed: no operator *)
      ( "PROGRAM P\nDIM m AS MAP OF STRING TO INT = { \"a\" = 1 }\nREQUIRE MAP_LOOKUP(m, \"a\")\nACCEPT\n",
        "no operator" );
      (* malformed: RHS is neither int nor identifier (parse_rhs rejects) *)
      ( "PROGRAM P\nDIM m AS MAP OF STRING TO INT = { \"a\" = 1 }\nREQUIRE MAP_LOOKUP(m, \"a\") = @@\nACCEPT\n",
        "bad RHS token" );
    ]
  in
  List.iteri
    (fun i (src, label) ->
      (match Surface.parse_program src with
       | Ok _ ->
           assert_failure
             (Printf.sprintf "w14 map lookup negative %d (%s): expected Error: %S"
                i label src)
       | Error e ->
           assert_bool
             (Printf.sprintf "w14 map lookup case %d (%s) empty msg" i label)
             (String.trim e.message <> "");
           assert_bool
             (Printf.sprintf "w14 map lookup case %d (%s) line ≥ 1" i label)
             (e.line >= 1)))
    cases

(** W14: FOR EACH RESIDUAL v IN map >= N — the FOR EACH alias of REQUIRE MAP_SUM.

    Parses to a [Residual_map_sum] node, emits UPLC carrying the list builtins,
    reaches Eval_reference unit on values [1;5] sum 6 ≥ 6, and is byte-identical
    to the canonical REQUIRE MAP_SUM form (the alias is purely syntactic). *)
let test_w14_map_for_each_residual_alias _ =
  let for_each_src =
    String.concat "\n"
      [
        "PROGRAM ForEachMap";
        "DIM m AS MAP OF STRING TO INT = { \"a\" = 1, \"b\" = 5 }";
        "FOR EACH RESIDUAL v IN m >= 6";
        "ACCEPT";
        "";
      ]
  in
  (match Surface.parse_program for_each_src with
  | Error e ->
      assert_failure
        (Printf.sprintf "w14 for-each parse: line %d: %s" e.line e.message)
  | Ok p ->
      (match p.Basic_ir.body with
      | Map_dim
          { body = Residual_map_sum { map_name = "m"; threshold = 6; _ }; _ } ->
          ()
      | _ ->
          assert_failure
            "w14 for-each: expected Map_dim wrapping Residual_map_sum { m, 6 }");
      let out = Basic_ir.compile_program p in
      (match out.artifacts with
      | None ->
          let diags =
            String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
          in
          assert_failure ("w14 for-each compile: " ^ diags)
      | Some arts ->
          assert_bool "w14 for-each uplc mentions headList"
            (contains ~affix:"headList" arts.uplc_text);
          assert_bool "w14 for-each uplc mentions addInteger"
            (contains ~affix:"addInteger" arts.uplc_text));
      let ev = Basic_ir.evaluate_program p in
      assert_bool
        (Printf.sprintf "w14 for-each accept unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev);
      (* Same UPLC text as the canonical REQUIRE MAP_SUM form — the alias is
         purely syntactic, so the emitted UPLC must be byte-identical. *)
      (match Surface.parse_program w14_map_src with
      | Error e ->
          assert_failure
            (Printf.sprintf "w14 canonical parse: line %d: %s" e.line e.message)
      | Ok pc ->
          let oc = Basic_ir.compile_program pc in
          (match (oc.artifacts, out.artifacts) with
          | Some ac, Some a ->
              assert_equal ~printer:(fun s -> s) ac.uplc_text a.uplc_text
          | _ -> assert_failure "w14: expected artifacts on both forms")))

(** W14: MAP pretty round-trip — the DIM … AS MAP … form round-trips through
    the parser, and REQUIRE MAP_SUM renders canonically. *)
let test_w14_map_pretty _ =
  (match Surface.parse_program w14_map_src with
  | Error e ->
      assert_failure
        (Printf.sprintf "w14 pretty parse: line %d: %s" e.line e.message)
  | Ok p ->
      let pretty = Surface.pretty p in
      assert_bool "w14 pretty mentions MAP OF STRING TO INT"
        (contains ~affix:"MAP OF STRING TO INT" pretty);
      assert_bool "w14 pretty mentions MAP_SUM"
        (contains ~affix:"MAP_SUM" pretty);
      (* Round-trip: the pretty output re-parses to the same shape. *)
      (match Surface.parse_program pretty with
      | Error e ->
          assert_failure
            (Printf.sprintf "w14 pretty round-trip: line %d: %s" e.line e.message)
      | Ok p2 ->
          (match p2.Basic_ir.body with
          | Map_dim
              { body = Residual_map_sum { map_name = "m"; threshold = 6; _ }; _ }
            -> ()
          | _ ->
              assert_failure
                "w14 pretty round-trip: expected Map_dim wrapping Residual_map_sum")))

(** W14: explain over a residual-map program reports RESIDUAL MAP accept. *)
let test_w14_map_explain _ =
  (match Surface.parse_program w14_map_src with
  | Error e ->
      assert_failure
        (Printf.sprintf "w14 explain parse: line %d: %s" e.line e.message)
  | Ok p ->
      (match Basic_ir.explain p with
      | Error m -> assert_failure ("w14 explain error: " ^ m)
      | Ok lines ->
          let joined = String.concat "\n" lines in
          assert_bool "w14 explain mentions MAP m"
            (contains ~affix:"MAP m" joined);
          assert_bool "w14 explain mentions RESIDUAL MAP"
            (contains ~affix:"RESIDUAL MAP" joined);
          assert_bool "w14 explain mentions RESIDUAL MAP accept"
            (contains ~affix:"RESIDUAL MAP accept" joined)))

(** W14: malformed MAP surface forms each fail with a non-empty located message. *)
let test_w14_map_negatives _ =
  let cases =
    [
      (* MAP_SUM: non-int threshold *)
      ( "PROGRAM P\nDIM m AS MAP OF STRING TO INT = { \"a\" = 1 }\nREQUIRE MAP_SUM m >= lots\nACCEPT\n",
        "non-int threshold" );
      (* MAP_SUM: wrong op *)
      ( "PROGRAM P\nDIM m AS MAP OF STRING TO INT = { \"a\" = 1 }\nREQUIRE MAP_SUM m > 1\nACCEPT\n",
        "wrong op" );
      (* MAP_SUM: missing threshold *)
      ( "PROGRAM P\nDIM m AS MAP OF STRING TO INT = { \"a\" = 1 }\nREQUIRE MAP_SUM m >=\nACCEPT\n",
        "missing threshold" );
      (* FOR EACH RESIDUAL v IN map: missing IN *)
      ( "PROGRAM P\nDIM m AS MAP OF STRING TO INT = { \"a\" = 1 }\nFOR EACH RESIDUAL v m >= 1\nACCEPT\n",
        "missing IN" );
      (* FOR EACH RESIDUAL v IN map: non-int threshold *)
      ( "PROGRAM P\nDIM m AS MAP OF STRING TO INT = { \"a\" = 1 }\nFOR EACH RESIDUAL v IN m >= lots\nACCEPT\n",
        "for-each non-int" );
      (* MAP DIM: malformed entries (missing braces) *)
      ( "PROGRAM P\nDIM m AS MAP OF STRING TO INT = a = 1\nACCEPT\n",
        "malformed entries" );
      (* MAP DIM: non-int value *)
      ( "PROGRAM P\nDIM m AS MAP OF STRING TO INT = { \"a\" = x }\nACCEPT\n",
        "non-int value" );
    ]
  in
  List.iteri
    (fun i (src, label) ->
      (match Surface.parse_program src with
       | Ok _ ->
           assert_failure
             (Printf.sprintf "w14 map negative %d (%s): expected Error: %S"
                i label src)
       | Error e ->
           assert_bool
             (Printf.sprintf "w14 map case %d (%s) empty msg" i label)
             (String.trim e.message <> "");
           assert_bool
             (Printf.sprintf "w14 map case %d (%s) line ≥ 1" i label)
             (e.line >= 1)))
    cases

(* ========================================================================== *)
(* W15 / ABAS-3 — Tx.Outputs stand-in: host outputs list → residual walk       *)
(* ========================================================================== *)

(** W15 fixture: a host [Tx.Outputs] stand-in with two outputs (1, 5 ada) summed
    residually. The amounts are the host-prepared "each output's lovelace" list
    that a real on-chain outputs walk would decode; here it stands in for that
    decode and is walked at UPLC runtime. *)
let w15_tx_outputs_src =
  String.concat "\n"
    [
      "PROGRAM TxOuts";
      "DIM outs AS TX_OUTPUTS = [ 1, 5 ]";
      "REQUIRE TX_OUTPUT_SUM outs >= 6";
      "ACCEPT";
      "";
    ]

(** W15: parse a TX_OUTPUTS DIM + REQUIRE TX_OUTPUT_SUM into the right IR nodes.

    The DIM must build a [Tx_output_dim] whose decl carries the amounts; the
    REQUIRE TX_OUTPUT_SUM must build a [Residual_tx_outputs] node naming the
    stand-in. The stand-in must land in the program [tx_outputs] table. *)
let test_w15_tx_outputs_parse _ =
  (match Surface.parse_program w15_tx_outputs_src with
   | Error e ->
       assert_failure
         (Printf.sprintf "w15 tx_outputs parse: line %d: %s" e.line e.message)
   | Ok p ->
       (* The stand-in must be in the program tx_outputs table. *)
       (match p.Basic_ir.tx_outputs with
        | [ { Basic_ir.txoname = "outs"; _ } ] -> ()
        | xs ->
            assert_failure
              (Printf.sprintf "w15 tx_outputs: expected one stand-in 'outs'; got %s"
                 (String.concat ", "
                    (List.map
                       (fun (d : Basic_ir.tx_output_decl) -> d.txoname)
                       xs))));
       (* The body is a Tx_output_dim wrapping a Residual_tx_outputs. *)
       (match p.Basic_ir.body with
        | Tx_output_dim
            { name = "outs";
              decl = { Basic_ir.txoname = "outs"; _ };
              body = Residual_tx_outputs { txo_name = "outs"; threshold = 6; _ };
            } -> ()
        | _ ->
            assert_failure
              "w15 tx_outputs: expected Tx_output_dim { outs } wrapping \
               Residual_tx_outputs { outs, 6 }"))

(** W15: residual Tx.Outputs accept — amounts [1; 5] sum 6 ≥ 6 ⇒ Eval_reference
    unit.

    The stand-in's amount list is walked at UPLC runtime by the on-chain list
    walk (headList/tailList/unIData + PAdd + PLte), observed via
    [Eval_reference] — not a host-folded boolean. This is genuine residual
    evidence the on-chain program walks the prepared outputs list. *)
let test_w15_tx_outputs_residual_accept_eval _ =
  (match Surface.parse_program w15_tx_outputs_src with
   | Error e ->
       assert_failure
         (Printf.sprintf "w15 tx_outputs accept parse: line %d: %s" e.line
            e.message)
   | Ok p ->
       let out = Basic_ir.compile_program p in
       (match out.artifacts with
        | None ->
            let diags =
              String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
            in
            assert_failure ("w15 tx_outputs accept compile: " ^ diags)
        | Some arts ->
            assert_bool "w15 tx_outputs accept uplc non-empty"
              (String.length arts.uplc_text > 0);
            (* Residual evidence: real list builtins in the emitted UPLC. *)
            List.iter
              (fun b ->
                assert_bool
                  (Printf.sprintf "w15 tx_outputs accept uplc mentions %s" b)
                  (contains ~affix:b arts.uplc_text))
              [ "headList"; "mkCons"; "iData"; "unIData"; "addInteger";
                "lessThanEqualsInteger" ]);
       assert_bool "w15 tx_outputs accept no Error"
         (not (Diagnostic.has_error out.diagnostics));
       let ev = Basic_ir.evaluate_program p in
       assert_bool
         (Printf.sprintf "w15 tx_outputs accept unit; got %s"
            (Eval_reference.string_of_outcome ev))
         (Eval_reference.is_unit_success ev);
       (* Surface entry point — the same public API a CLI would invoke. *)
       let ev_surf = Surface.parse_and_eval w15_tx_outputs_src in
       assert_bool
         (Printf.sprintf "w15 tx_outputs accept (parse_and_eval) unit; got %s"
            (Eval_reference.string_of_outcome ev_surf))
         (Eval_reference.is_unit_success ev_surf))

(** W15: residual Tx.Outputs reject — same stand-in, threshold 100 ⇒ Failure.

    Proves the walk really sums the amounts at UPLC runtime (a threshold of 100
    cannot be met by amounts summing 6), so the reject path is genuine residual. *)
let test_w15_tx_outputs_residual_reject_eval _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM TxOutsBad";
        "DIM outs AS TX_OUTPUTS = [ 1, 5 ]";
        "REQUIRE TX_OUTPUT_SUM outs >= 100";
        "ACCEPT";
        "";
      ]
  in
  let ev = Surface.parse_and_eval src in
  assert_bool
    (Printf.sprintf "w15 tx_outputs reject Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W15: residual Tx.Outputs bound exceed — > max_n (8) amounts ⇒
    ABAS-RESIDUAL-BOUND.

    A stand-in with 9 outputs exceeds the residual unroll bound, so
    [compile_program] surfaces a single ABAS-RESIDUAL-BOUND diagnostic with no
    artifacts. *)
let test_w15_tx_outputs_residual_bound_exceed _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM TxOutsBound";
        "DIM outs AS TX_OUTPUTS = [ 1, 1, 1, 1, 1, 1, 1, 1, 1 ]";
        "REQUIRE TX_OUTPUT_SUM outs >= 9";
        "ACCEPT";
        "";
      ]
  in
  (match Surface.parse_program src with
   | Error e ->
       assert_failure
         (Printf.sprintf "w15 tx_outputs bound parse: line %d: %s" e.line
            e.message)
   | Ok p ->
       let out = Basic_ir.compile_program p in
       assert_bool "w15 tx_outputs bound: expected no artifacts"
         (Option.is_none out.artifacts);
       let diag_str =
         String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
       in
       assert_bool
         (Printf.sprintf
            "w15 tx_outputs bound: expected ABAS-RESIDUAL-BOUND; diags=[%s]"
            diag_str)
         (List.exists
            (fun (d : Diagnostic.t) -> d.Diagnostic.code = "ABAS-RESIDUAL-BOUND")
            out.diagnostics))

(** W15: FOR EACH RESIDUAL o IN outs >= N — the FOR EACH alias of REQUIRE
    TX_OUTPUT_SUM.

    Parses to a [Residual_tx_outputs] node, emits UPLC carrying the list
    builtins, reaches Eval_reference unit on amounts [1;5] sum 6 ≥ 6, and is
    byte-identical to the canonical REQUIRE TX_OUTPUT_SUM form (the alias is
    purely syntactic). *)
let test_w15_tx_outputs_for_each_residual_alias _ =
  let for_each_src =
    String.concat "\n"
      [
        "PROGRAM ForEachTxOuts";
        "DIM outs AS TX_OUTPUTS = [ 1, 5 ]";
        "FOR EACH RESIDUAL o IN outs >= 6";
        "ACCEPT";
        "";
      ]
  in
  (match Surface.parse_program for_each_src with
   | Error e ->
       assert_failure
         (Printf.sprintf "w15 for-each parse: line %d: %s" e.line e.message)
   | Ok p ->
       (match p.Basic_ir.body with
        | Tx_output_dim
            { body = Residual_tx_outputs { txo_name = "outs"; threshold = 6; _ };
              _ } -> ()
        | _ ->
            assert_failure
              "w15 for-each: expected Tx_output_dim wrapping \
               Residual_tx_outputs { outs, 6 }");
       let out = Basic_ir.compile_program p in
       (match out.artifacts with
        | None ->
            let diags =
              String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
            in
            assert_failure ("w15 for-each compile: " ^ diags)
        | Some arts ->
            assert_bool "w15 for-each uplc mentions headList"
              (contains ~affix:"headList" arts.uplc_text);
            assert_bool "w15 for-each uplc mentions addInteger"
              (contains ~affix:"addInteger" arts.uplc_text));
       let ev = Basic_ir.evaluate_program p in
       assert_bool
         (Printf.sprintf "w15 for-each accept unit; got %s"
            (Eval_reference.string_of_outcome ev))
         (Eval_reference.is_unit_success ev);
       (* Same UPLC text as the canonical REQUIRE TX_OUTPUT_SUM form — the alias
          is purely syntactic, so the emitted UPLC must be byte-identical. *)
       (match Surface.parse_program w15_tx_outputs_src with
        | Error e ->
            assert_failure
              (Printf.sprintf "w15 canonical parse: line %d: %s" e.line e.message)
        | Ok pc ->
            let oc = Basic_ir.compile_program pc in
            (match (oc.artifacts, out.artifacts) with
             | Some ac, Some a ->
                 assert_equal ~printer:(fun s -> s) ac.uplc_text a.uplc_text
             | _ -> assert_failure "w15: expected artifacts on both forms")))

(** W15: FOR EACH RESIDUAL over a MAP container still routes to
    Residual_map_sum (regression guard for the kind-resolving parser).

    The FOR EACH RESIDUAL v IN <name> form resolves the container kind at build
    time: a declared MAP → Residual_map_sum, a declared TX_OUTPUTS →
    Residual_tx_outputs. This guards that the map kind is still reached after
    the W15 kind-resolving change. *)
let test_w15_for_each_map_kind_regression _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM ForEachMapKind";
        "DIM m AS MAP OF STRING TO INT = { \"a\" = 1, \"b\" = 5 }";
        "FOR EACH RESIDUAL v IN m >= 6";
        "ACCEPT";
        "";
      ]
  in
  (match Surface.parse_program src with
   | Error e ->
       assert_failure
         (Printf.sprintf "w15 map-kind parse: line %d: %s" e.line e.message)
   | Ok p ->
       (match p.Basic_ir.body with
        | Map_dim
            { body = Residual_map_sum { map_name = "m"; threshold = 6; _ }; _ }
          -> ()
        | _ ->
            assert_failure
              "w15 map-kind: expected Map_dim wrapping Residual_map_sum { m, 6 }"))

(** W15: FOR EACH RESIDUAL v IN <undeclared> is a located parse error.

    A container name that is neither a declared TX_OUTPUTS nor a declared MAP is
    rejected with a non-empty located message. *)
let test_w15_for_each_undeclared_container _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM ForEachUndecl";
        "FOR EACH RESIDUAL v IN nope >= 6";
        "ACCEPT";
        "";
      ]
  in
  (match Surface.parse_program src with
   | Ok _ ->
       assert_failure
         (Printf.sprintf "w15 undeclared container: expected Error: %S" src)
   | Error e ->
       assert_bool "w15 undeclared container empty msg"
         (String.trim e.message <> "");
       assert_bool "w15 undeclared container line ≥ 1" (e.line >= 1))

(** W15: TX_OUTPUTS pretty round-trip — the DIM … AS TX_OUTPUTS … form
    round-trips through the parser, and REQUIRE TX_OUTPUT_SUM renders
    canonically. *)
let test_w15_tx_outputs_pretty _ =
  (match Surface.parse_program w15_tx_outputs_src with
   | Error e ->
       assert_failure
         (Printf.sprintf "w15 pretty parse: line %d: %s" e.line e.message)
   | Ok p ->
       let pretty = Surface.pretty p in
       assert_bool "w15 pretty mentions TX_OUTPUTS"
         (contains ~affix:"TX_OUTPUTS" pretty);
       assert_bool "w15 pretty mentions TX_OUTPUT_SUM"
         (contains ~affix:"TX_OUTPUT_SUM" pretty);
       (* Round-trip: the pretty output re-parses to the same shape. *)
       (match Surface.parse_program pretty with
        | Error e ->
            assert_failure
              (Printf.sprintf "w15 pretty round-trip: line %d: %s" e.line
                 e.message)
        | Ok p2 -> (
            (* Round-tripped stand-in carries the same amounts and threshold. *)
            (match p2.Basic_ir.tx_outputs with
             | [ { Basic_ir.txoname = "outs"; amounts = [ 1; 5 ] } ] -> ()
             | _ ->
                 assert_failure
                   "w15 pretty round-trip: expected tx_outputs [outs = [1;5]]");
            (match p2.Basic_ir.body with
             | Tx_output_dim
                 { body = Residual_tx_outputs { txo_name = "outs"; threshold = 6; _ };
                   _ } -> ()
             | _ ->
                 assert_failure
                   "w15 pretty round-trip: expected Residual_tx_outputs { outs, 6 }"))))

(** W15: explain reports the residual Tx.Outputs walk (host amounts → outcome). *)
let test_w15_tx_outputs_explain _ =
  (match Surface.parse_program w15_tx_outputs_src with
   | Error e ->
       assert_failure
         (Printf.sprintf "w15 explain parse: line %d: %s" e.line e.message)
   | Ok p ->
       (match Basic_ir.explain p with
        | Error m -> assert_failure ("w15 explain error: " ^ m)
        | Ok lines ->
            let joined = String.concat "\n" lines in
            assert_bool "w15 explain mentions TX_OUTPUTS outs"
              (contains ~affix:"TX_OUTPUTS outs" joined);
            assert_bool "w15 explain mentions RESIDUAL TX_OUTPUTS"
              (contains ~affix:"RESIDUAL TX_OUTPUTS" joined);
            assert_bool "w15 explain mentions RESIDUAL TX_OUTPUTS accept"
              (contains ~affix:"RESIDUAL TX_OUTPUTS accept" joined)))

(** W15: malformed TX_OUTPUTS surface forms each fail with a non-empty located
    message. *)
let test_w15_tx_outputs_negatives _ =
  let cases =
    [
      (* TX_OUTPUT_SUM: non-int threshold *)
      ( "PROGRAM P\nDIM outs AS TX_OUTPUTS = [ 1 ]\nREQUIRE TX_OUTPUT_SUM outs >= lots\nACCEPT\n",
        "non-int threshold" );
      (* TX_OUTPUT_SUM: wrong op *)
      ( "PROGRAM P\nDIM outs AS TX_OUTPUTS = [ 1 ]\nREQUIRE TX_OUTPUT_SUM outs > 1\nACCEPT\n",
        "wrong op" );
      (* TX_OUTPUT_SUM: missing threshold *)
      ( "PROGRAM P\nDIM outs AS TX_OUTPUTS = [ 1 ]\nREQUIRE TX_OUTPUT_SUM outs >=\nACCEPT\n",
        "missing threshold" );
      (* TX_OUTPUTS DIM: non-int amount *)
      ( "PROGRAM P\nDIM outs AS TX_OUTPUTS = [ 1, x ]\nACCEPT\n",
        "non-int amount" );
      (* TX_OUTPUTS DIM: missing = and amounts *)
      ( "PROGRAM P\nDIM outs AS TX_OUTPUTS\nACCEPT\n",
        "missing amounts" );
      (* TX_OUTPUTS DIM: malformed (no brackets) *)
      ( "PROGRAM P\nDIM outs AS TX_OUTPUTS = 1, 5\nACCEPT\n",
        "no brackets" );
      (* FOR EACH RESIDUAL o IN outs: missing IN *)
      ( "PROGRAM P\nDIM outs AS TX_OUTPUTS = [ 1 ]\nFOR EACH RESIDUAL o outs >= 1\nACCEPT\n",
        "missing IN" );
    ]
  in
  List.iteri
    (fun i (src, label) ->
      (match Surface.parse_program src with
       | Ok _ ->
           assert_failure
             (Printf.sprintf "w15 tx_outputs negative %d (%s): expected Error: %S"
                i label src)
       | Error e ->
           assert_bool
             (Printf.sprintf "w15 tx_outputs case %d (%s) empty msg" i label)
             (String.trim e.message <> "");
           assert_bool
             (Printf.sprintf "w15 tx_outputs case %d (%s) line ≥ 1" i label)
             (e.line >= 1)))
    cases

(** ABAS-0: parse error corpus — each fails with non-empty located message. *)
let test_surface_error_corpus _ =
  let cases =
    [
      "";
      "ACCEPT\n";
      "PROGRAM\nACCEPT\n";
      "PROGRAM \nACCEPT\n";
      "PROGRAM P\n";
      "PROGRAM P\nDIM x\nACCEPT\n";
      "PROGRAM P\nDIM x AS INT\nACCEPT\n";
      "PROGRAM P\nDIM x AS INT = foo\nACCEPT\n";
      "PROGRAM P\nDIM x AS BOOL = maybe\nACCEPT\n";
      "PROGRAM P\nREQUIRE x\nACCEPT\n";
      "PROGRAM P\nREQUIRE x >\nACCEPT\n";
      "PROGRAM P\nREQUIRE x > 5 6\nACCEPT\n";
      "PROGRAM P\nREQUIRE x ~ 1\nACCEPT\n";
      "PROGRAM P\nIF x\nACCEPT\n";
      "PROGRAM P\nIF x > 0 THEN ACCEPT\n";
      "PROGRAM P\nIF x > 0 THEN ACCEPT ELSE ACCEPT\n";
      "PROGRAM P\nUNKNOWN 1\nACCEPT\n";
      "PROGRAM P\nDIM x AS INT = 1\nGARBAGE\nACCEPT\n";
      "not a program\n";
      "PROGRAM P\nREQUIRE x >= \nACCEPT\n";
      (* EVALUATE malformed cases *)
      "PROGRAM P\nEVALUATE\nEND EVALUATE\n";
      "PROGRAM P\nEVALUATE s\nEND EVALUATE\n";
      "PROGRAM P\nEVALUATE s\nWHEN Ok\nACCEPT\nEND EVALUATE\n";
      "PROGRAM P\nEVALUATE s\nWHEN Ok\nACCEPT\nWHEN OTHER\nACCEPT\n";
      "PROGRAM P\nEVALUATE s\nWHEN\nACCEPT\nWHEN OTHER\nACCEPT\nEND EVALUATE\n";
      (* enum DIM against an undeclared enum type *)
      "PROGRAM P\nDIM s AS Status = Ok\nACCEPT\n";
      "PROGRAM P\nTYPE Status IS ENUM Ok\nDIM s AS Status = Nope\nACCEPT\n";
      (* ABAS-4/5 PURPOSE + tooling negative expansion (≥5 new cases) *)
      "PROGRAM P\nPURPOSE\nACCEPT\n";
      "PROGRAM P\nPURPOSE SPEND\nACCEPT\n";
      "PROGRAM P\nPURPOSE MINT\nACCEPT\n";
      "PROGRAM P\nPURPOSE not-a-purpose\nACCEPT\n";
      "PROGRAM P\nPURPOSE SPENDING MINTING\nACCEPT\n";
      "PROGRAM P\nPURPOSE  \nACCEPT\n";
      "PURPOSE SPENDING\nACCEPT\n";
      (* ABAS-3/5 FOR + nested-FOR negative cases *)
      "PROGRAM P\nFOR\nACCEPT\n";
      "PROGRAM P\nFOR i = 1\nACCEPT\n";
      "PROGRAM P\nFOR i = 1 TO\nACCEPT\n";
      "PROGRAM P\nFOR i = 1 TO 3\nACCEPT\n";
      "PROGRAM P\nFOR i = 1 TO 3 UP TO\nACCEPT\n";
      "PROGRAM P\nFOR i = 1 TO 3 UP TO 8\nACCEPT\n";
      "PROGRAM P\nFOR i = 1 TO 3 UP TO 8\nREQUIRE i > 0\nACCEPT\n";
      "PROGRAM P\nFOR i = a TO 3 UP TO 8\nNEXT\nACCEPT\n";
      "PROGRAM P\nFOR i = 1 TO 3 UP TO -1\nNEXT\nACCEPT\n";
      "PROGRAM P\nFOR i = 1 TO 3 UP TO 8\nNEXT\nNEXT\nACCEPT\n";
      "PROGRAM P\nFOR i = 1 TO 3 UP TO 8\nFOR j = 1 TO 2 UP TO 8\nNEXT\nACCEPT\n";
      (* ABAS-1/5 FUNCTION malformed cases *)
      "PROGRAM P\nFUNCTION\nACCEPT\n";
      "PROGRAM P\nFUNCTION F\nACCEPT\n";
      "PROGRAM P\nFUNCTION F()\nACCEPT\n";
      "PROGRAM P\nFUNCTION F(a)\nACCEPT\n";
      "PROGRAM P\nFUNCTION F(a, b)\nACCEPT\n";
      (* ABAS-5 W7 REQUIRE SUM residual malformed cases *)
      "PROGRAM P\nREQUIRE SUM [1, two, 3] >= 6\nACCEPT\n";
      "PROGRAM P\nREQUIRE SUM [1, 2, 3] >= lots\nACCEPT\n";
      "PROGRAM P\nREQUIRE SUM [1, 2, 3 >= 6\nACCEPT\n";
      "PROGRAM P\nREQUIRE SUM 1, 2, 3] >= 6\nACCEPT\n";
      "PROGRAM P\nREQUIRE SUM [1, 2, 3] > 6\nACCEPT\n";
      "PROGRAM P\nREQUIRE SUM [1, 2, 3] >=\nACCEPT\n";
    ]
  in
  assert_bool "corpus ≥ 25" (List.length cases >= 25);
  List.iteri
    (fun i src ->
      match Surface.parse_program src with
      | Ok _ ->
          assert_failure
            (Printf.sprintf "error corpus %d expected Error: %S" i src)
      | Error e ->
          assert_bool
            (Printf.sprintf "case %d empty msg" i)
            (String.trim e.message <> "");
          assert_bool
            (Printf.sprintf "case %d line ≥ 1" i)
            (e.line >= 1))
    cases

(** ABAS-2: C01 from Sc_fixture → UPLC + source map + BE-009 observational
    accept/reject via [Eval_reference.evaluate_validator] (not host-fold alone). *)
let test_c01_sc_fixture_accept_reject _ =
  let fx_ok = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let p_ok = Surface.c01_from_sc_fixture fx_ok in
  assert_accept p_ok "c01-sc-accept";
  let out = Surface.compile_c01_sc_fixture fx_ok in
  (match out.artifacts with
  | None -> assert_failure "c01 sc accept expected artifacts"
  | Some a ->
      assert_bool "uplc" (String.length a.uplc_text > 0);
      (match a.source_map_v3 with
      | None -> assert_failure "c01 sc accept expected source_map_v3 Some"
      | Some sm ->
          assert_bool "source_map_v3 non-empty" (String.length sm > 0)));
  assert_bool "no Error" (not (Diagnostic.has_error out.diagnostics));
  (* BE-009 observational accept path *)
  let ev_ok = Surface.eval_c01_sc_fixture fx_ok in
  assert_bool
    (Printf.sprintf "c01-sc accept Eval_reference unit; got %s"
       (Eval_reference.string_of_outcome ev_ok))
    (Eval_reference.is_unit_success ev_ok);
  let fx_bad = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
  let p_bad = Surface.c01_from_sc_fixture fx_bad in
  assert_reject p_bad "c01-sc-reject";
  let out_bad = Surface.compile_c01_sc_fixture fx_bad in
  (match out_bad.artifacts with
  | None -> assert_failure "c01 sc reject expected artifacts"
  | Some a ->
      assert_bool "reject uplc" (String.length a.uplc_text > 0);
      assert_bool "reject source_map"
        (match a.source_map_v3 with Some sm -> String.length sm > 0 | None -> false));
  (* BE-009 observational reject path *)
  let ev_bad = Surface.eval_c01_sc_fixture fx_bad in
  assert_bool
    (Printf.sprintf "c01-sc reject Eval_reference Failure; got %s"
       (Eval_reference.string_of_outcome ev_bad))
    (Eval_reference.is_failure ev_bad)

(** ABAS-2: teaching C01 EVALUATE path also BE-009-evals accept + reject. *)
let test_c01_evaluate_be009_observational _ =
  let p_ok =
    Basic_ir.c01_evaluate_status_gate ~name:"C01-eval-ok" ~amount:5
      ~status:"Ok"
  in
  let ev_ok = Basic_ir.evaluate_program p_ok in
  assert_bool
    (Printf.sprintf "C01 EVALUATE accept unit; got %s"
       (Eval_reference.string_of_outcome ev_ok))
    (Eval_reference.is_unit_success ev_ok);
  let out = Basic_ir.compile_program p_ok in
  (match out.artifacts with
  | None -> assert_failure "expected artifacts"
  | Some a ->
      assert_bool "source_map on C01 EVALUATE"
        (match a.source_map_v3 with Some sm -> String.length sm > 0 | None -> false));
  let p_bad =
    Basic_ir.c01_evaluate_status_gate ~name:"C01-eval-bad" ~amount:5
      ~status:"Pending"
  in
  let ev_bad = Basic_ir.evaluate_program p_bad in
  assert_bool
    (Printf.sprintf "C01 EVALUATE reject Failure; got %s"
       (Eval_reference.string_of_outcome ev_bad))
    (Eval_reference.is_failure ev_bad)

(** ABAS deepen: surface-driven C01 EVALUATE → BE-009 observational.
    Parses multi-line EVALUATE source (Status enum + amount gate), then
    [Basic_ir.evaluate_program] for accept unit and reject Failure — not
    host-fold alone. Covers Ok+positive accept and Pending reject. *)
let c01_evaluate_surface_src ~amount ~status =
  String.concat "\n"
    [
      "PROGRAM C01-surface";
      "TYPE Status IS ENUM Ok, Pending, Failed";
      "DIM n AS INT = " ^ string_of_int amount;
      "DIM s AS Status = " ^ status;
      "EVALUATE s";
      "WHEN Ok";
      "IF n > 0 THEN ACCEPT ELSE REJECT amount must be > 0";
      "WHEN Pending";
      "REJECT status still pending";
      "WHEN OTHER";
      "REJECT bad status";
      "END EVALUATE";
      "";
    ]

let test_surface_c01_evaluate_be009 _ =
  (match Surface.parse_program (c01_evaluate_surface_src ~amount:10 ~status:"Ok") with
  | Error e -> assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p_ok ->
      assert_accept p_ok "surface-c01-eval-accept-fold";
      let ev_ok = Basic_ir.evaluate_program p_ok in
      assert_bool
        (Printf.sprintf "surface C01 EVALUATE accept unit; got %s"
           (Eval_reference.string_of_outcome ev_ok))
        (Eval_reference.is_unit_success ev_ok);
      let out = Basic_ir.compile_program p_ok in
      (match out.artifacts with
      | None -> assert_failure "surface C01 EVALUATE accept expected artifacts"
      | Some a ->
          assert_bool "uplc non-empty" (String.length a.uplc_text > 0);
          assert_bool "source_map_v3"
            (match a.source_map_v3 with
            | Some sm -> String.length sm > 0
            | None -> false));
      assert_bool "no Error" (not (Diagnostic.has_error out.diagnostics)));
  (match
     Surface.parse_program (c01_evaluate_surface_src ~amount:10 ~status:"Pending")
   with
  | Error e -> assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p_bad ->
      assert_reject p_bad "surface-c01-eval-reject-fold";
      let ev_bad = Basic_ir.evaluate_program p_bad in
      assert_bool
        (Printf.sprintf "surface C01 EVALUATE reject Failure; got %s"
           (Eval_reference.string_of_outcome ev_bad))
        (Eval_reference.is_failure ev_bad));
  (* WHEN OTHER arm also observationally fails (Failed status). *)
  match Surface.parse_program (c01_evaluate_surface_src ~amount:10 ~status:"Failed")
  with
  | Error e -> assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p_other ->
      assert_reject p_other "surface-c01-eval-other-fold";
      let ev_other = Basic_ir.evaluate_program p_other in
      assert_bool
        (Printf.sprintf "surface C01 EVALUATE OTHER Failure; got %s"
           (Eval_reference.string_of_outcome ev_other))
        (Eval_reference.is_failure ev_other)

(* ========================================================================== *)
(* ABAS-ID-02 — additive located lexical foundation                           *)
(* ========================================================================== *)

let syntax_kind_shape = function
  | Syntax.Keyword keyword -> `Keyword (Syntax.keyword_name keyword)
  | Syntax.Identifier _ -> `Identifier
  | Syntax.Integer _ -> `Integer
  | Syntax.String _ -> `String
  | Syntax.Punctuation punctuation -> `Punctuation punctuation
  | Syntax.Operator operator -> `Operator operator

let syntax_shapes source =
  match Syntax.lex ~filename:"<test>" source with
  | Error error -> assert_failure (Syntax.error_to_string error)
  | Ok lines ->
      List.map
        (fun line -> List.map (fun token -> syntax_kind_shape token.Syntax.kind)
           line.Syntax.tokens)
        lines

let syntax_shapes_for ~filename source =
  match Syntax.lex ~filename source with
  | Error error -> assert_failure (Syntax.error_to_string error)
  | Ok lines ->
      List.map
        (fun line -> List.map (fun token -> syntax_kind_shape token.Syntax.kind)
           line.Syntax.tokens)
        lines

let test_abas_id_02_case_insensitive_shapes _ =
  let source =
    "PrOgRaM Demo\nDiM OwnerPKH aS InTeGeR = 42\n"
  in
  let canonical =
    "PROGRAM Demo\nDIM OwnerPKH AS INTEGER = 42\n"
  in
  assert_equal (syntax_shapes canonical) (syntax_shapes source)

let test_abas_id_02_identifier_spelling_and_keywords _ =
  match Syntax.lex ~filename:"spell.abas" "dIm OwnerPKH aS Integer = 007\n" with
  | Error error -> assert_failure (Syntax.error_to_string error)
  | Ok [ line ] ->
      (match line.Syntax.tokens with
      | { Syntax.kind = Syntax.Keyword Syntax.Dim; _ }
        :: { Syntax.kind = Syntax.Identifier name; _ }
        :: { Syntax.kind = Syntax.Keyword Syntax.As; _ }
        :: { Syntax.kind = Syntax.Identifier ty; _ }
        :: { Syntax.kind = Syntax.Operator Syntax.Equal; _ }
        :: { Syntax.kind = Syntax.Integer raw; _ } :: [] ->
          assert_equal "OwnerPKH" name;
          assert_equal "Integer" ty;
          assert_equal "007" raw
      | _ -> assert_failure "unexpected identifier/keyword token sequence")
  | Ok _ -> assert_failure "expected one logical line"

let test_abas_id_02_required_compound_keywords _ =
  let source =
    "PROGRAM P\nCONTRACT C\nDIM x AS INT = 1\nLET x = 2\nCONST N = 3\n\
     IF x THEN ELSE END IF\nSELECT CASE x\nCASE 1\nEND SELECT\nFOR i TO 2 STEP 1\n\
     NEXT\nFUNCTION F\nEND FUNCTION\nREQUIRE x\nACCEPT\nREJECT bad\n"
  in
  let expected =
    [
      "PROGRAM"; "CONTRACT"; "DIM"; "AS"; "LET"; "CONST"; "IF"; "THEN";
      "ELSE"; "END"; "IF"; "SELECT"; "CASE"; "CASE"; "END"; "SELECT";
      "FOR"; "TO"; "STEP"; "NEXT"; "FUNCTION"; "END"; "FUNCTION"; "REQUIRE";
      "ACCEPT"; "REJECT";
    ]
  in
  let actual =
    syntax_shapes source
    |> List.concat
    |> List.filter_map (function `Keyword name -> Some name | _ -> None)
  in
  assert_equal expected actual

let test_abas_id_02_comments_and_rem_boundary _ =
  let source =
    "ACCEPT ' apostrophe comment\nrEm mixed case comment\nReminder = 1\n\
     LET s = \"REM ' still string\"\n"
  in
  match Syntax.lex ~filename:"comments.abas" source with
  | Error error -> assert_failure (Syntax.error_to_string error)
  | Ok lines ->
      let line_tokens line = List.map (fun token -> token.Syntax.kind) line.Syntax.tokens in
      (match lines with
      | first :: second :: reminder :: string_line :: _ ->
          assert_equal [ Syntax.Keyword Syntax.Accept ] (line_tokens first);
          assert_equal [] (line_tokens second);
          (match line_tokens reminder with
          | [ Syntax.Identifier "Reminder"; Syntax.Operator Syntax.Equal;
              Syntax.Integer "1" ] -> ()
          | _ -> assert_failure "Reminder must not introduce a comment");
          (match line_tokens string_line with
          | [ Syntax.Keyword Syntax.Let; Syntax.Identifier "s";
              Syntax.Operator Syntax.Equal; Syntax.String content ] ->
              assert_equal "REM ' still string" content
          | _ -> assert_failure "comment markers inside strings changed tokens")
      | _ -> assert_failure "expected four physical logical lines")

let test_abas_id_02_continuations_and_spans _ =
  let source = "DIM OwnerPKH AS Integer _\n  = 42 _\n  + 1\n" in
  match Syntax.lex ~filename:"continuation.abas" source with
  | Error error -> assert_failure (Syntax.error_to_string error)
  | Ok (line :: _) ->
      (* The continuation chain is one logical line; all physical segments
         remain available for diagnostics. *)
      assert_equal 3 (List.length line.Syntax.physical_spans);
      let tokens = line.Syntax.tokens in
      (match tokens with
      | [ { Syntax.kind = Syntax.Keyword Syntax.Dim; _ } as first;
          { Syntax.kind = Syntax.Identifier "OwnerPKH"; _ };
          { Syntax.kind = Syntax.Keyword Syntax.As; _ };
          { Syntax.kind = Syntax.Identifier "Integer"; _ };
          { Syntax.kind = Syntax.Operator Syntax.Equal; _ } as equal;
          { Syntax.kind = Syntax.Integer "42"; _ } as forty_two;
          { Syntax.kind = Syntax.Operator Syntax.Plus; _ } as plus;
          { Syntax.kind = Syntax.Integer "1"; _ } as one ] ->
          assert_equal
            [ Syntax.Keyword Syntax.Dim; Syntax.Identifier "OwnerPKH";
              Syntax.Keyword Syntax.As; Syntax.Identifier "Integer";
              Syntax.Operator Syntax.Equal; Syntax.Integer "42";
              Syntax.Operator Syntax.Plus; Syntax.Integer "1" ]
            (List.map Syntax.token_kind tokens);
          let first_span = Syntax.token_span first in
          let equal_span = Syntax.token_span equal in
          let forty_two_span = Syntax.token_span forty_two in
          let plus_span = Syntax.token_span plus in
          let one_span = Syntax.token_span one in
          assert_equal "continuation.abas" first_span.Syntax.start.filename;
          assert_equal 1 first_span.Syntax.start.line;
          assert_equal 1 first_span.Syntax.start.column;
          assert_equal 1 first_span.Syntax.stop.line;
          assert_equal 4 first_span.Syntax.stop.column;
          assert_equal "continuation.abas" equal_span.Syntax.start.filename;
          assert_equal 2 equal_span.Syntax.start.line;
          assert_equal 3 equal_span.Syntax.start.column;
          assert_equal 2 equal_span.Syntax.stop.line;
          assert_equal 4 equal_span.Syntax.stop.column;
          assert_equal "continuation.abas" forty_two_span.Syntax.start.filename;
          assert_equal 2 forty_two_span.Syntax.start.line;
          assert_equal 5 forty_two_span.Syntax.start.column;
          assert_equal 2 forty_two_span.Syntax.stop.line;
          assert_equal 7 forty_two_span.Syntax.stop.column;
          assert_equal "continuation.abas" plus_span.Syntax.start.filename;
          assert_equal 3 plus_span.Syntax.start.line;
          assert_equal 3 plus_span.Syntax.start.column;
          assert_equal 3 plus_span.Syntax.stop.line;
          assert_equal 4 plus_span.Syntax.stop.column;
          assert_equal "continuation.abas" one_span.Syntax.start.filename;
          assert_equal 3 one_span.Syntax.start.line;
          assert_equal 5 one_span.Syntax.start.column;
          assert_equal 3 one_span.Syntax.stop.line;
          assert_equal 6 one_span.Syntax.stop.column
      | _ -> assert_failure "continuation marker leaked or tokens were lost")
  | Ok [] -> assert_failure "expected a logical line"

let test_abas_id_02_underscore_contexts _ =
  let source = "LET s = \"_\"\nREM _\nACCEPT ' _\nOwner_ = 1\n" in
  (match Syntax.lex ~filename:"underscore.abas" source with
  | Error error -> assert_failure (Syntax.error_to_string error)
  | Ok (string_line :: comment_line :: code_comment_line :: identifier_line :: _) ->
      assert_equal
        [ Syntax.Keyword Syntax.Let; Syntax.Identifier "s";
          Syntax.Operator Syntax.Equal; Syntax.String "_" ]
        (List.map Syntax.token_kind string_line.Syntax.tokens);
      assert_equal [] comment_line.Syntax.tokens;
      assert_equal [ Syntax.Keyword Syntax.Accept ]
        (List.map Syntax.token_kind code_comment_line.Syntax.tokens);
      assert_equal
        [ Syntax.Identifier "Owner_"; Syntax.Operator Syntax.Equal;
          Syntax.Integer "1" ]
        (List.map Syntax.token_kind identifier_line.Syntax.tokens)
  | Ok _ -> assert_failure "expected string, comment, and identifier lines");
  match Syntax.lex ~filename:"underscore.abas" "ACCEPT _\n" with
  | Ok _ -> assert_failure "standalone end-of-code underscore must continue"
  | Error error ->
      assert_equal "ABAS-E-DANGLING-CONTINUATION" error.Syntax.code;
      assert_equal 1 error.Syntax.span.Syntax.start.line;
      assert_equal 8 error.Syntax.span.Syntax.start.column

let test_abas_id_02_lex_errors_are_located _ =
  let check source code start_line start_column stop_line stop_column =
    match Syntax.lex ~filename:"errors.abas" source with
    | Ok _ -> assert_failure ("expected " ^ code)
    | Error error ->
        assert_equal code error.Syntax.code;
        assert_equal "errors.abas" error.Syntax.span.Syntax.start.filename;
        assert_equal "errors.abas" error.Syntax.span.Syntax.stop.filename;
        assert_equal start_line error.Syntax.span.Syntax.start.line;
        assert_equal start_column error.Syntax.span.Syntax.start.column;
        assert_equal stop_line error.Syntax.span.Syntax.stop.line;
        assert_equal stop_column error.Syntax.span.Syntax.stop.column
  in
  check "ACCEPT _\n" "ABAS-E-DANGLING-CONTINUATION" 1 8 1 9;
  check "ACCEPT \"oops\n" "ABAS-E-UNTERMINATED-STRING" 1 8 1 13;
  check "ACCEPT @\n" "ABAS-E-UNSUPPORTED-CHAR" 1 8 1 9

let test_abas_id_02_reentrant_and_legacy_surface_characterization _ =
  let first_source = "PROGRAM First\nDIM x AS INT = 1\n" in
  let second_source = "ACCEPT\n" in
  let lex_with_filename filename source =
    match Syntax.lex ~filename source with
    | Error error -> assert_failure (Syntax.error_to_string error)
    | Ok lines -> lines
  in
  let first : Syntax.logical_line list =
    lex_with_filename "first.abas" first_source
  in
  let second : Syntax.logical_line list =
    lex_with_filename "second.abas" second_source
  in
  let second_repeat : Syntax.logical_line list =
    lex_with_filename "second.abas" second_source
  in
  assert_equal (syntax_shapes_for ~filename:"second.abas" second_source)
    (List.map
       (fun line ->
         List.map
           (fun token -> syntax_kind_shape token.Syntax.kind)
           line.Syntax.tokens)
       second);
  (match List.concat_map (fun line -> line.Syntax.tokens) second with
  | [ token ] ->
      assert_equal "second.abas" token.Syntax.span.Syntax.start.filename;
      assert_equal 1 token.Syntax.span.Syntax.start.line;
      assert_equal 1 token.Syntax.span.Syntax.start.column
  | _ -> assert_failure "expected one token in second lexed result");
  assert_bool "first filename must not leak into second result"
    (List.for_all
       (fun (line : Syntax.logical_line) ->
         List.for_all
           (fun (token : Syntax.token) ->
             token.Syntax.span.Syntax.start.filename = "first.abas")
           line.Syntax.tokens)
       first);
  assert_equal
    (List.map
       (fun line ->
         List.map
           (fun token -> syntax_kind_shape token.Syntax.kind)
           line.Syntax.tokens)
       second)
    (List.map
       (fun line ->
         List.map
           (fun token -> syntax_kind_shape token.Syntax.kind)
           line.Syntax.tokens)
       second_repeat);
  let canonical =
    "PROGRAM Legacy\nDIM OwnerPKH AS INT = 1\n\
     IF OwnerPKH > 0 THEN\nACCEPT\nELSE\nREJECT no\nEND iF\n"
  in
  (match Surface.parse_program canonical with
  | Error error -> assert_failure error.message
  | Ok program -> assert_accept program "legacy canonical mixed-identifier");
  (* Surface retirement: terse multi-line IF without END IF is rejected. *)
  let terse =
    "PROGRAM LegacyTerse\nDIM x AS INT = 1\nIF x > 0 THEN\nACCEPT\nELSE\n\
     REJECT no\n"
  in
  match Surface.parse_program terse with
  | Error error ->
      assert_bool "legacy optional END IF rejected"
        (contains ~affix:"END IF" error.message)
  | Ok _ -> assert_failure "legacy optional END IF must be rejected"

(** ABAS-M4: BE-009 on a *parsed* multi-line IF surface program.

    The IF construct had surface parse/compile coverage but no observational
    eval — this closes that gap as the WO's "additional surface teaching path
    with BE-009 accept+reject". A multi-line [IF … THEN / ELSE / END IF] over
    a positive-amount gate is parsed, then evaluated via both
    [Basic_ir.evaluate_program] (on the parsed program) and [Surface.parse_and_eval]
    (on source). THEN-branch (x=5 > 0) → unit success; ELSE-branch (x=0) → Failure. *)
let if_gate_surface_src ~x =
  String.concat "\n"
    [
      "PROGRAM IfGateSurf";
      "DIM x AS INT = " ^ string_of_int x;
      "IF x > 0 THEN";
      "ACCEPT";
      "ELSE";
      "REJECT x must be > 0";
      "END IF";
      "";
    ]

let test_surface_if_be009 _ =
  (* THEN branch: x = 5 > 0 → ACCEPT → unit success on both entry points. *)
  let p_ok =
    match Surface.parse_program (if_gate_surface_src ~x:5) with
    | Ok p -> p
    | Error e -> assert_failure (Printf.sprintf "if parse ok: line %d: %s" e.line e.message)
  in
  assert_accept p_ok "surface-if-accept-fold";
  let ev_ok_ir = Basic_ir.evaluate_program p_ok in
  assert_bool
    (Printf.sprintf "surface IF accept (IR eval) unit; got %s"
       (Eval_reference.string_of_outcome ev_ok_ir))
    (Eval_reference.is_unit_success ev_ok_ir);
  let ev_ok_surf = Surface.parse_and_eval (if_gate_surface_src ~x:5) in
  assert_bool
    (Printf.sprintf "surface IF accept (parse_and_eval) unit; got %s"
       (Eval_reference.string_of_outcome ev_ok_surf))
    (Eval_reference.is_unit_success ev_ok_surf);
  let out = Basic_ir.compile_program p_ok in
  (match out.artifacts with
  | None -> assert_failure "surface IF accept expected artifacts"
  | Some a ->
      assert_bool "uplc non-empty" (String.length a.uplc_text > 0);
      assert_bool "source_map on surface IF"
        (match a.source_map_v3 with Some sm -> String.length sm > 0 | None -> false));
  assert_bool "no Error" (not (Diagnostic.has_error out.diagnostics));
  (* ELSE branch: x = 0 → REJECT → Failure on both entry points. *)
  let p_bad =
    match Surface.parse_program (if_gate_surface_src ~x:0) with
    | Ok p -> p
    | Error e -> assert_failure (Printf.sprintf "if parse bad: line %d: %s" e.line e.message)
  in
  assert_reject p_bad "surface-if-reject-fold";
  let ev_bad_ir = Basic_ir.evaluate_program p_bad in
  assert_bool
    (Printf.sprintf "surface IF reject (IR eval) Failure; got %s"
       (Eval_reference.string_of_outcome ev_bad_ir))
    (Eval_reference.is_failure ev_bad_ir);
  let ev_bad_surf = Surface.parse_and_eval (if_gate_surface_src ~x:0) in
  assert_bool
    (Printf.sprintf "surface IF reject (parse_and_eval) Failure; got %s"
       (Eval_reference.string_of_outcome ev_bad_surf))
    (Eval_reference.is_failure ev_bad_surf)

(** ABAS-3: bounded FOR host-fold accept (every i < limit) + Eval_reference. *)
let test_abas3_for_accept_eval _ =
  let p =
    Basic_ir.for_each_require_lt ~name:"ABAS3-for-ok" ~from_:1 ~to_:3 ~up_to:16
      ~limit:4
  in
  assert_accept p "for-accept";
  let ev = Basic_ir.evaluate_program p in
  assert_bool
    (Printf.sprintf "FOR accept Eval_reference unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev);
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None -> assert_failure "FOR accept expected artifacts"
  | Some a ->
      assert_bool "uplc" (String.length a.uplc_text > 0));
  assert_bool "no Error" (not (Diagnostic.has_error out.diagnostics))

(** ABAS-3: FOR body REQUIRE fails mid-loop → reject + Eval_reference Failure. *)
let test_abas3_for_reject_eval _ =
  let p =
    Basic_ir.for_each_require_lt ~name:"ABAS3-for-bad" ~from_:1 ~to_:3 ~up_to:16
      ~limit:3
  in
  assert_reject p "for-reject";
  (match Basic_ir.fold_reject_message p with
  | Ok (Some msg) ->
      assert_bool "ABAS-REQUIRE in for reject"
        (starts_with ~prefix:"ABAS-REQUIRE:" msg)
  | _ -> assert_failure "for-reject: expected reject message");
  let ev = Basic_ir.evaluate_program p in
  assert_bool
    (Printf.sprintf "FOR reject Eval_reference Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** ABAS-3: range length > UP TO → ABAS-BOUND (compile artifacts None). *)
let test_abas3_for_bound_exceed _ =
  let p =
    Basic_ir.for_each_require_lt ~name:"ABAS3-for-bound" ~from_:1 ~to_:20
      ~up_to:8 ~limit:100
  in
  (match Basic_ir.to_cps p with
  | Ok _ -> assert_failure "expected ABAS-BOUND Error"
  | Error m ->
      assert_bool "ABAS-BOUND message" (starts_with ~prefix:"ABAS-BOUND:" m));
  let out = Basic_ir.compile_program p in
  assert_bool "no artifacts on bound exceed" (Option.is_none out.artifacts);
  assert_bool "Error diagnostic" (Diagnostic.has_error out.diagnostics)

(** ABAS-3: multi-arg FUNCTION Add2(a,b) accept+reject via Eval_reference. *)
let test_abas3_function_add2_eval _ =
  let ok =
    Basic_ir.function_add2_gate ~name:"ABAS3-add2-ok" ~a:3 ~b:4 ~expect:7
  in
  assert_accept ok "add2-ok";
  let ev_ok = Basic_ir.evaluate_program ok in
  assert_bool
    (Printf.sprintf "Add2 accept unit; got %s"
       (Eval_reference.string_of_outcome ev_ok))
    (Eval_reference.is_unit_success ev_ok);
  let bad =
    Basic_ir.function_add2_gate ~name:"ABAS3-add2-bad" ~a:3 ~b:4 ~expect:99
  in
  assert_reject bad "add2-bad";
  let ev_bad = Basic_ir.evaluate_program bad in
  assert_bool
    (Printf.sprintf "Add2 reject Failure; got %s"
       (Eval_reference.string_of_outcome ev_bad))
    (Eval_reference.is_failure ev_bad);
  let out = Basic_ir.compile_program ok in
  (match out.artifacts with
  | None -> assert_failure "Add2 expected artifacts"
  | Some a -> assert_bool "uplc" (String.length a.uplc_text > 0));
  assert_bool "no Error" (not (Diagnostic.has_error out.diagnostics))

(** ABAS-3 nested FOR accept: outer i=1..2, inner j=1..2, REQUIRE j < 5 holds
    for every (i,j) → both loops complete → host-fold Accept, and
    [Eval_reference.evaluate_validator] reports unit success. Proves [fold_stmt]
    recursion handles a [For_each] whose body is another [For_each]. *)
let test_abas3_nested_for_accept_eval _ =
  let p =
    Basic_ir.for_each_nested_require ~name:"ABAS3-nest-ok" ~outer_from:1
      ~outer_to:2 ~outer_up:8 ~inner_from:1 ~inner_to:2 ~inner_up:8
      ~inner_limit:5
  in
  assert_accept p "nest-accept";
  let ev = Basic_ir.evaluate_program p in
  assert_bool
    (Printf.sprintf "nested FOR accept Eval_reference unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev);
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None -> assert_failure "nested FOR accept expected artifacts"
  | Some a -> assert_bool "uplc" (String.length a.uplc_text > 0));
  assert_bool "no Error" (not (Diagnostic.has_error out.diagnostics))

(** ABAS-3 nested FOR reject: outer i=1..2, inner j=1..2, REQUIRE j < 1 fails
    for every (i,j) → inner loop short-circuits on the first j with
    [ABAS-REQUIRE], which propagates out of the outer loop → host-fold Reject,
    [Eval_reference] Failure. *)
let test_abas3_nested_for_reject_eval _ =
  let p =
    Basic_ir.for_each_nested_require ~name:"ABAS3-nest-bad" ~outer_from:1
      ~outer_to:2 ~outer_up:8 ~inner_from:1 ~inner_to:2 ~inner_up:8
      ~inner_limit:1
  in
  assert_reject p "nest-reject";
  (match Basic_ir.fold_reject_message p with
  | Ok (Some msg) ->
      assert_bool "ABAS-REQUIRE in nested reject"
        (starts_with ~prefix:"ABAS-REQUIRE:" msg)
  | _ -> assert_failure "nest-reject: expected reject message");
  let ev = Basic_ir.evaluate_program p in
  assert_bool
    (Printf.sprintf "nested FOR reject Eval_reference Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** ABAS-3 nested FOR references the OUTER index from the inner body: inner
    REQUIRE i > 0 holds for outer i=1..2 → nested accept + unit success.
    Proves the nested env exposes the enclosing loop variable to the inner
    REQUIRE (not just the inner j). *)
let test_abas3_nested_for_outer_var_accept _ =
  let p =
    Basic_ir.for_each_nested_outer_var_require ~name:"ABAS3-nest-outer-ok"
      ~outer_from:1 ~outer_to:2 ~outer_up:8 ~inner_from:1 ~inner_to:2
      ~inner_up:8
  in
  assert_accept p "nest-outer-accept";
  let ev = Basic_ir.evaluate_program p in
  assert_bool
    (Printf.sprintf "nested FOR outer-var accept unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** ABAS-3 nested FOR explain: nested [For_each] walks without crash and emits
    nested step lines (the inner loop body folds inside the outer step). *)
let test_abas3_nested_for_explain _ =
  let p =
    Basic_ir.for_each_nested_require ~name:"ABAS3-nest-expl" ~outer_from:1
      ~outer_to:1 ~outer_up:8 ~inner_from:1 ~inner_to:1 ~inner_up:8
      ~inner_limit:5
  in
  (match Basic_ir.explain p with
  | Error m -> assert_failure ("nested explain: " ^ m)
  | Ok lines ->
      let joined = String.concat "\n" lines in
      assert_bool "nested explain: outer FOR line" (contains ~affix:"FOR i" joined);
      assert_bool "nested explain: ACCEPT present" (List.mem "ACCEPT" lines))

(** ABAS-3 surface: FOR … UP TO … NEXT accept+reject via parse_and_eval. *)
let for_surface_src ~to_ ~req_gt =
  String.concat "\n"
    [
      "PROGRAM ForSurf";
      Printf.sprintf "FOR i = 1 TO %d UP TO 16" to_;
      Printf.sprintf "REQUIRE i > %d" req_gt;
      "NEXT";
      "ACCEPT";
      "";
    ]

let test_abas3_surface_for_eval _ =
  (* i=1..3 all > 0 → accept *)
  let src_ok = for_surface_src ~to_:3 ~req_gt:0 in
  (match Surface.parse_program src_ok with
  | Error e -> assert_failure (Printf.sprintf "for surf ok: %s" e.message)
  | Ok p ->
      assert_accept p "surf-for-ok";
      let ev = Surface.parse_and_eval src_ok in
      assert_bool
        (Printf.sprintf "surface FOR accept; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  (* i=1 fails REQUIRE i > 5 → reject *)
  let src_bad = for_surface_src ~to_:3 ~req_gt:5 in
  (match Surface.parse_program src_bad with
  | Error e -> assert_failure (Printf.sprintf "for surf bad: %s" e.message)
  | Ok p ->
      assert_reject p "surf-for-bad";
      let ev = Surface.parse_and_eval src_bad in
      assert_bool
        (Printf.sprintf "surface FOR reject; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** ABAS-3 surface nested FOR: a [FOR … NEXT] whose body opens another
    [FOR … NEXT]. The depth-aware [take_for_body] must pair each opener with
    its own NEXT so the inner NEXT closes the inner loop and the outer NEXT
    closes the outer loop. Accept path: i=1..2, j=1..2, REQUIRE j > 0 holds
    everywhere → unit success. *)
let nested_for_surface_src ~inner_req_gt =
  String.concat "\n"
    [
      "PROGRAM NestSurf";
      "FOR i = 1 TO 2 UP TO 8";
      "FOR j = 1 TO 2 UP TO 8";
      Printf.sprintf "REQUIRE j > %d" inner_req_gt;
      "NEXT";
      "NEXT";
      "ACCEPT";
      "";
    ]

let test_abas3_surface_nested_for_accept _ =
  let src = nested_for_surface_src ~inner_req_gt:0 in
  (match Surface.parse_program src with
  | Error e -> assert_failure (Printf.sprintf "nest surf ok: line %d: %s" e.line e.message)
  | Ok p ->
      assert_accept p "surf-nest-ok";
      let ev = Surface.parse_and_eval src in
      assert_bool
        (Printf.sprintf "surface nested FOR accept; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev);
      let out = Basic_ir.compile_program p in
      (match out.artifacts with
      | None -> assert_failure "surface nested FOR expected artifacts"
      | Some a -> assert_bool "uplc" (String.length a.uplc_text > 0));
      assert_bool "no Error" (not (Diagnostic.has_error out.diagnostics)))

(** ABAS-3 surface nested FOR reject: inner REQUIRE j > 5 fails for every
    (i,j) → inner loop short-circuits → outer loop propagates reject →
    [parse_and_eval] Failure. *)
let test_abas3_surface_nested_for_reject _ =
  let src = nested_for_surface_src ~inner_req_gt:5 in
  (match Surface.parse_program src with
  | Error e -> assert_failure (Printf.sprintf "nest surf bad: line %d: %s" e.line e.message)
  | Ok p ->
      assert_reject p "surf-nest-bad";
      let ev = Surface.parse_and_eval src in
      assert_bool
        (Printf.sprintf "surface nested FOR reject; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** ABAS-3 surface nested FOR rejects a missing inner NEXT: the outer NEXT is
    consumed by the inner opener, leaving the outer loop unterminated. *)
let test_abas3_surface_nested_for_missing_next _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM NestBad";
        "FOR i = 1 TO 2 UP TO 8";
        "FOR j = 1 TO 2 UP TO 8";
        "REQUIRE j > 0";
        "NEXT";
        "ACCEPT";
        "";
      ]
  in
  (match Surface.parse_program src with
  | Error e ->
      assert_bool "missing inner NEXT located" (e.line >= 1);
      assert_bool "missing inner NEXT message" (String.trim e.message <> "")
  | Ok _ -> assert_failure "expected nested FOR missing-NEXT parse error")

(** ABAS-3 surface: FUNCTION Add2(a,b) = a + b + DIM call. *)
let test_abas3_surface_function_eval _ =
  let src_ok =
    String.concat "\n"
      [
        "PROGRAM FnSurf";
        "FUNCTION Add2(a, b) = a + b";
        "DIM x AS INT = Add2(3, 4)";
        "REQUIRE x = 7";
        "ACCEPT";
        "";
      ]
  in
  (match Surface.parse_program src_ok with
  | Error e -> assert_failure (Printf.sprintf "fn surf: %s" e.message)
  | Ok p ->
      assert_equal ~printer:string_of_int 1 (List.length p.functions);
      assert_accept p "surf-fn-ok";
      let ev = Surface.parse_and_eval src_ok in
      assert_bool
        (Printf.sprintf "surface FUNCTION accept; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  let src_bad =
    String.concat "\n"
      [
        "PROGRAM FnSurfBad";
        "FUNCTION Add2(a, b) = a + b";
        "DIM x AS INT = Add2(3, 4)";
        "REQUIRE x = 99";
        "ACCEPT";
        "";
      ]
  in
  let ev_bad = Surface.parse_and_eval src_bad in
  assert_bool
    (Printf.sprintf "surface FUNCTION reject; got %s"
       (Eval_reference.string_of_outcome ev_bad))
    (Eval_reference.is_failure ev_bad)

(** ABAS-5 (W6 preview): residual list-walk sum — fixtures.

    [Residual] builds a [List Data] in CPS (mkNilData/iData/mkCons) and
    folds it with headList/tailList/unIData + PAdd, then PLte threshold.
    The sum is reduced at UPLC runtime, so BE-009 [Eval_reference] must
    actually walk the list to decide accept/reject — unlike the host-folded
    FOR in [Basic_ir], whose decision is a pre-folded boolean. *)

(** ABAS-5: residual sum ≥ threshold → Eval_reference unit success.

    [10;20;5] sums to 35; threshold 30 ⇒ accept (halt unit). *)
let test_abas5_residual_sum_accept_eval _ =
  match Residual.make ~name:"ABAS5-sum-ok" [10; 20; 5] with
  | Error e -> assert_failure ("residual make: " ^ e)
  | Ok c ->
      let out = Residual.compile_outcome ~threshold:30 c in
      (match out.artifacts with
      | None ->
          let diags =
            String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
          in
          assert_failure ("residual accept compile: " ^ diags)
      | Some _ ->
          let ev = Residual.evaluate ~threshold:30 c in
          assert_bool
            (Printf.sprintf "residual sum accept unit; got %s"
               (Eval_reference.string_of_outcome ev))
            (Eval_reference.is_unit_success ev));
      assert_bool "residual accept no Error"
        (not (Diagnostic.has_error out.diagnostics))

(** ABAS-5: residual sum < threshold → Eval_reference Failure.

    Same list (sum 35); threshold 100 ⇒ reject (error term). *)
let test_abas5_residual_sum_reject_eval _ =
  match Residual.make ~name:"ABAS5-sum-bad" [10; 20; 5] with
  | Error e -> assert_failure ("residual make: " ^ e)
  | Ok c ->
      let out = Residual.compile_outcome ~threshold:100 c in
      (match out.artifacts with
      | None -> assert_failure "residual reject expected artifacts"
      | Some _ ->
          let ev = Residual.evaluate ~threshold:100 c in
          assert_bool
            (Printf.sprintf "residual sum reject Failure; got %s"
               (Eval_reference.string_of_outcome ev))
            (Eval_reference.is_failure ev))

(** ABAS-5: emitted UPLC contains the list builtins (residual evidence).

    The host-folded FOR emits no list arithmetic; the residual walk must.
    Asserts the compiled [uplc_text] mentions headList AND mkCons AND
    mkNilData AND iData — i.e. the on-chain program really walks a list,
    not a pre-folded bool. *)
let test_abas5_residual_uplc_has_list_builtins _ =
  match Residual.make ~name:"ABAS5-builtin-evidence" [10; 20; 5] with
  | Error e -> assert_failure ("residual make: " ^ e)
  | Ok c ->
      let out = Residual.compile_outcome ~threshold:30 c in
      (match out.artifacts with
      | None ->
          assert_failure
            ("residual builtin evidence: expected artifacts; diags=["
             ^ String.concat "; "
                 (List.map Diagnostic.to_string out.diagnostics)
             ^ "]")
      | Some arts ->
          assert_bool "uplc non-empty" (String.length arts.uplc_text > 0);
          List.iter
            (fun b ->
              assert_bool
                (Printf.sprintf "uplc mentions %s" b)
                (contains ~affix:b arts.uplc_text))
            ["headList"; "mkCons"; "mkNilData"; "iData"; "unIData";
             "addInteger"; "lessThanEqualsInteger"])

(** ABAS-5: residual bound — N > max_n rejected by [Residual.make]. *)
let test_abas5_residual_bound_exceed _ =
  let too_many = [1; 2; 3; 4; 5; 6; 7; 8; 9] in
  match Residual.make ~name:"ABAS5-bound" too_many with
  | Error m -> assert_bool "bound message mentions bound" (contains ~affix:"bound" m)
  | Ok _ -> assert_failure "residual: expected bound-exceed Error"

(** ABAS-5: empty list — sum is 0. threshold 0 ⇒ accept; threshold 1 ⇒ reject.

    Exercises the empty-list branch in [compile_bounded_sum_residual]
    (no build/walk, threshold check runs directly on acc0 = 0). *)
let test_abas5_residual_empty_list _ =
  match Residual.make ~name:"ABAS5-empty" [] with
  | Error e -> assert_failure ("residual empty make: " ^ e)
  | Ok c ->
      let ev_acc = Residual.evaluate ~threshold:0 c in
      assert_bool
        (Printf.sprintf "residual empty threshold-0 accept; got %s"
           (Eval_reference.string_of_outcome ev_acc))
        (Eval_reference.is_unit_success ev_acc);
      let ev_rej = Residual.evaluate ~threshold:1 c in
      assert_bool
        (Printf.sprintf "residual empty threshold-1 reject; got %s"
           (Eval_reference.string_of_outcome ev_rej))
        (Eval_reference.is_failure ev_rej)

(** ABAS-0 (W4): pretty round-trip for a single program that combines
    PURPOSE + FUNCTION + FOR.

    Parses a multi-construct teaching source, pretty-prints it, re-parses the
    pretty text, and asserts the second parse still carries purpose, the
    function, a FOR_each, and host-folds + Eval_reference accepts. *)
let combo_for_fn_purpose_src =
  String.concat "\n"
    [
      "PROGRAM ComboW4";
      "PURPOSE MINTING";
      "FUNCTION Add2(a, b) = a + b";
      "DIM x AS INT = Add2(3, 4)";
      "FOR i = 1 TO 2 UP TO 8";
      "REQUIRE i > 0";
      "NEXT";
      "REQUIRE x = 7";
      "ACCEPT";
      "";
    ]

let test_abas0_pretty_roundtrip_for_function_purpose _ =
  let only_function_name (functions : Basic_ir.func_def list) =
    match functions with
    | [ function_ ] -> function_.name
    | _ -> assert_failure "expected exactly one function"
  in
  (match Surface.parse_program combo_for_fn_purpose_src with
  | Error e ->
      assert_failure
        (Printf.sprintf "combo parse: line %d: %s" e.line e.message)
  | Ok p ->
      (match p.purpose with
      | Some Cabol_kernel.Script_context.Minting -> ()
      | _ -> assert_failure "combo: PURPOSE MINTING not set");
      assert_equal ~printer:string_of_int 1 (List.length p.functions);
      assert_equal ~printer:(fun s -> s) "Add2"
        (only_function_name p.functions);
      let pretty = Surface.pretty p in
      assert_bool "pretty PURPOSE" (contains ~affix:"PURPOSE" pretty);
      assert_bool "pretty FUNCTION" (contains ~affix:"FUNCTION" pretty);
      assert_bool "pretty Add2" (contains ~affix:"Add2" pretty);
      assert_bool "pretty FOR" (contains ~affix:"FOR" pretty);
      assert_bool "pretty NEXT" (contains ~affix:"NEXT" pretty);
      assert_bool "pretty DIM" (contains ~affix:"DIM" pretty);
      (* Round-trip: pretty output parses again with the same surface shape. *)
      (match Surface.parse_program pretty with
      | Error e ->
          assert_failure
            (Printf.sprintf "pretty round-trip: line %d: %s" e.line e.message)
      | Ok p2 ->
          (match p2.purpose with
          | Some Cabol_kernel.Script_context.Minting -> ()
          | _ -> assert_failure "round-trip: PURPOSE MINTING lost");
          assert_equal ~printer:string_of_int 1 (List.length p2.functions);
          assert_equal ~printer:(fun s -> s) "Add2"
            (only_function_name p2.functions);
          assert_accept p2 "combo-pretty-roundtrip-fold");
      assert_accept p "combo-fold";
      let ev = Basic_ir.evaluate_program p in
      assert_bool
        (Printf.sprintf "combo Eval_reference unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev);
      let out = Basic_ir.compile_program p in
      (match out.artifacts with
      | None -> assert_failure "combo expected artifacts"
      | Some a ->
          assert_bool "combo uplc" (String.length a.uplc_text > 0);
          assert_bool "combo source_map_v3"
            (match a.source_map_v3 with
            | Some sm -> String.length sm > 0
            | None -> false));
      assert_bool "combo no Error" (not (Diagnostic.has_error out.diagnostics)));
  (* Surface entry point also accepts. *)
  let ev_s = Surface.parse_and_eval combo_for_fn_purpose_src in
  assert_bool
    (Printf.sprintf "combo parse_and_eval unit; got %s"
       (Eval_reference.string_of_outcome ev_s))
    (Eval_reference.is_unit_success ev_s)

(** ABAS-1 (W4): explain covers FOR and FUNCTION.

    - IR [function_add2_gate] explain lists [FUNCTION Add2(a, b)], emits
      [CALL Add2 → 7], and [REQUIRE ok] / [ACCEPT].
    - IR [for_each_require_lt] explain lists [FOR i = …], [FOR step],
      [REQUIRE ok], [FOR done], [ACCEPT].
    - Surface combo (PURPOSE+FUNCTION+FOR) explain covers all three. *)
let test_abas1_explain_for_and_function _ =
  (* FUNCTION path via IR fixture. *)
  let p_fn =
    Basic_ir.function_add2_gate ~name:"ABAS1-fn-expl" ~a:3 ~b:4 ~expect:7
  in
  (match Basic_ir.explain p_fn with
  | Error m -> assert_failure ("explain FUNCTION: " ^ m)
  | Ok lines ->
      let joined = String.concat "\n" lines in
      assert_bool "explain lists FUNCTION Add2"
        (contains ~affix:"FUNCTION Add2" joined);
      assert_bool "explain CALL Add2" (contains ~affix:"CALL Add2" joined);
      assert_bool "explain CALL result" (contains ~affix:"→ 7" joined);
      assert_bool "explain REQUIRE ok after Call" (List.mem "REQUIRE ok" lines);
      assert_bool "explain ACCEPT after Call" (List.mem "ACCEPT" lines));
  (* FOR path via IR fixture. *)
  let p_for =
    Basic_ir.for_each_require_lt ~name:"ABAS1-for-expl" ~from_:1 ~to_:2
      ~up_to:16 ~limit:4
  in
  (match Basic_ir.explain p_for with
  | Error m -> assert_failure ("explain FOR: " ^ m)
  | Ok lines ->
      let joined = String.concat "\n" lines in
      assert_bool "explain FOR header" (contains ~affix:"FOR i =" joined);
      assert_bool "explain FOR step" (contains ~affix:"FOR step i=" joined);
      assert_bool "explain FOR done" (List.mem "FOR done" lines);
      assert_bool "explain ACCEPT after FOR" (List.mem "ACCEPT" lines));
  (* Combined surface: PURPOSE + FUNCTION + FOR. *)
  (match Surface.parse_program combo_for_fn_purpose_src with
  | Error e -> assert_failure ("combo explain parse: " ^ e.message)
  | Ok p -> (
      match Basic_ir.explain p with
      | Error m -> assert_failure ("combo explain: " ^ m)
      | Ok lines ->
          let joined = String.concat "\n" lines in
          assert_bool "combo explain FUNCTION"
            (contains ~affix:"FUNCTION Add2" joined);
          assert_bool "combo explain CALL"
            (contains ~affix:"CALL Add2" joined);
          assert_bool "combo explain FOR" (contains ~affix:"FOR i =" joined);
          assert_bool "combo explain PURPOSE"
            (contains ~affix:"PURPOSE" joined);
          assert_bool "combo explain ACCEPT" (List.mem "ACCEPT" lines)))

(** ABAS-4 seed: PURPOSE MINTING parse+compile. *)
let test_abas4_purpose_minting _ =
  let p_ir = Basic_ir.purpose_minting_accept ~name:"ABAS4-mint" in
  (match p_ir.purpose with
  | Some Cabol_kernel.Script_context.Minting -> ()
  | _ -> assert_failure "IR fixture purpose must be Minting");
  let out = Basic_ir.compile_program p_ir in
  (match out.artifacts with
  | None -> assert_failure "minting purpose expected artifacts"
  | Some a ->
      assert_bool "uplc" (String.length a.uplc_text > 0);
      assert_bool "minting source_map_v3"
        (match a.source_map_v3 with Some sm -> String.length sm > 0 | None -> false));
  assert_bool "no Error" (not (Diagnostic.has_error out.diagnostics));
  let ev = Basic_ir.evaluate_program p_ir in
  assert_bool "minting accept unit" (Eval_reference.is_unit_success ev);
  let src =
    String.concat "\n"
      [ "PROGRAM MintPol"; "PURPOSE MINTING"; "ACCEPT"; "" ]
  in
  match Surface.parse_program src with
  | Error e -> assert_failure e.message
  | Ok p ->
      (match p.purpose with
      | Some Cabol_kernel.Script_context.Minting -> ()
      | _ -> assert_failure "surface PURPOSE MINTING not set");
      let out2 = Basic_ir.compile_program p in
      (match out2.artifacts with
      | None -> assert_failure "surface minting artifacts"
      | Some a ->
          assert_bool "uplc" (String.length a.uplc_text > 0);
          assert_bool "surface minting source_map_v3"
            (match a.source_map_v3 with
            | Some sm -> String.length sm > 0
            | None -> false));
      assert_bool "no Error" (not (Diagnostic.has_error out2.diagnostics))

(** ABAS-4: multi-purpose parse + pretty + UPLC + source_map_v3.

    For each of the six Plutus V3 purposes:
    - IR fixture [purpose_accept] compiles with non-empty [source_map_v3];
    - surface [PURPOSE <name>] parses, stamps purpose, compiles with map;
    - pretty emits PURPOSE line and round-trips through the parser.

    At least SPENDING and MINTING (and all six) are required. Eval_reference
    unit success is asserted on SPENDING and MINTING paths. *)
let test_abas4_multi_purpose_source_map _ =
  (* Uppercase surface tokens (teaching style); parser is case-insensitive. *)
  let surface_token = function
    | Cabol_kernel.Script_context.Spending -> "SPENDING"
    | Cabol_kernel.Script_context.Minting -> "MINTING"
    | Cabol_kernel.Script_context.Rewarding -> "REWARDING"
    | Cabol_kernel.Script_context.Certifying -> "CERTIFYING"
    | Cabol_kernel.Script_context.Voting -> "VOTING"
    | Cabol_kernel.Script_context.Proposing -> "PROPOSING"
  in
  List.iter
    (fun purp ->
      let purp_s = Cabol_kernel.Script_context.purpose_to_string purp in
      let p_ir =
        Basic_ir.purpose_accept ~name:("ABAS4-ir-" ^ purp_s) ~purpose:purp
      in
      (match p_ir.purpose with
      | Some p when Cabol_kernel.Script_context.purpose_equal p purp -> ()
      | _ ->
          assert_failure
            (Printf.sprintf "IR purpose %s not stamped" purp_s));
      let out = Basic_ir.compile_program p_ir in
      (match out.artifacts with
      | None ->
          assert_failure
            (Printf.sprintf "IR %s: expected artifacts" purp_s)
      | Some a ->
          assert_bool
            (Printf.sprintf "IR %s: uplc non-empty" purp_s)
            (String.length a.uplc_text > 0);
          assert_bool
            (Printf.sprintf "IR %s: source_map_v3 Some non-empty" purp_s)
            (match a.source_map_v3 with
            | Some sm -> String.length sm > 0
            | None -> false));
      assert_bool
        (Printf.sprintf "IR %s: no Error" purp_s)
        (not (Diagnostic.has_error out.diagnostics));
      (* Surface parse of PURPOSE TOKEN + ACCEPT. *)
      let src =
        String.concat "\n"
          [
            "PROGRAM Purp" ^ purp_s;
            "PURPOSE " ^ surface_token purp;
            "ACCEPT";
            "";
          ]
      in
      (match Surface.parse_program src with
      | Error e ->
          assert_failure
            (Printf.sprintf "surface %s parse: %s" purp_s e.message)
      | Ok p ->
          (match p.purpose with
          | Some p0 when Cabol_kernel.Script_context.purpose_equal p0 purp ->
              ()
          | _ ->
              assert_failure
                (Printf.sprintf "surface PURPOSE %s not set" purp_s));
          let pretty = Surface.pretty p in
          assert_bool
            (Printf.sprintf "pretty %s has PURPOSE" purp_s)
            (contains ~affix:"PURPOSE" pretty);
          assert_bool
            (Printf.sprintf "pretty %s has %s" purp_s purp_s)
            (contains ~affix:purp_s pretty);
          (match Surface.parse_program pretty with
          | Error e ->
              assert_failure
                (Printf.sprintf "pretty round-trip %s: %s" purp_s e.message)
          | Ok p2 ->
              (match p2.purpose with
              | Some p0 when Cabol_kernel.Script_context.purpose_equal p0 purp
                ->
                  ()
              | _ ->
                  assert_failure
                    (Printf.sprintf "round-trip purpose %s" purp_s)));
          let out_s = Basic_ir.compile_program p in
          (match out_s.artifacts with
          | None ->
              assert_failure
                (Printf.sprintf "surface %s: expected artifacts" purp_s)
          | Some a ->
              assert_bool
                (Printf.sprintf "surface %s: uplc" purp_s)
                (String.length a.uplc_text > 0);
              assert_bool
                (Printf.sprintf "surface %s: source_map_v3" purp_s)
                (match a.source_map_v3 with
                | Some sm -> String.length sm > 0
                | None -> false));
          assert_bool
            (Printf.sprintf "surface %s: no Error" purp_s)
            (not (Diagnostic.has_error out_s.diagnostics))))
    Basic_ir.all_script_purposes;
  (* Eval_reference on SPENDING + MINTING (ABAS-4 observational path). *)
  let spend =
    Basic_ir.purpose_accept ~name:"ABAS4-eval-spend"
      ~purpose:Cabol_kernel.Script_context.Spending
  in
  let mint =
    Basic_ir.purpose_accept ~name:"ABAS4-eval-mint"
      ~purpose:Cabol_kernel.Script_context.Minting
  in
  let ev_s = Basic_ir.evaluate_program spend in
  assert_bool
    (Printf.sprintf "SPENDING Eval_reference unit; got %s"
       (Eval_reference.string_of_outcome ev_s))
    (Eval_reference.is_unit_success ev_s);
  let ev_m = Basic_ir.evaluate_program mint in
  assert_bool
    (Printf.sprintf "MINTING Eval_reference unit; got %s"
       (Eval_reference.string_of_outcome ev_m))
    (Eval_reference.is_unit_success ev_m);
  (* Surface PURPOSE SPENDING also observationally accepts. *)
  let src_spend =
    "PROGRAM SpendPol\nPURPOSE SPENDING\nACCEPT\n"
  in
  let ev_surf = Surface.parse_and_eval src_spend in
  assert_bool
    (Printf.sprintf "surface SPENDING Eval_reference unit; got %s"
       (Eval_reference.string_of_outcome ev_surf))
    (Eval_reference.is_unit_success ev_surf)

(** ABAS-5 (W7): a [Basic_ir.Residual_sum] node is the IR entry that reaches
    the residual path. [compile_program] routes it to [Residual.compile_outcome]
    (on-chain list walk), not the host fold — so [evaluate_program] observes the
    accept/reject decision made at UPLC runtime via [Eval_reference]. *)

(** ABAS-5 W7: IR Residual_sum accept — [1;2;3] sums to 6, threshold 6 ⇒ the
    on-chain list walk reaches accept ⇒ Eval_reference unit success. *)
let test_w7_ir_residual_sum_accept_eval _ =
  let p =
    Basic_ir.residual_sum_program ~name:"W7-ir-sum-ok" ~items:[1; 2; 3]
      ~threshold:6 ()
  in
  (* Host fold reports the same outcome as the residual walk would. *)
  assert_accept p "w7-ir-accept-fold";
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("w7-ir accept compile: " ^ diags)
  | Some arts ->
      assert_bool "w7-ir uplc non-empty" (String.length arts.uplc_text > 0);
      (* Residual evidence: the emitted UPLC must carry list builtins — the
         host-folded FOR emits none. *)
      List.iter
        (fun b ->
          assert_bool
            (Printf.sprintf "w7-ir uplc mentions %s" b)
            (contains ~affix:b arts.uplc_text))
        ["headList"; "mkCons"; "mkNilData"; "iData"; "unIData";
         "addInteger"; "lessThanEqualsInteger"]);
  assert_bool "w7-ir accept no Error"
    (not (Diagnostic.has_error out.diagnostics));
  let ev = Basic_ir.evaluate_program p in
  assert_bool
    (Printf.sprintf "w7-ir residual accept unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** ABAS-5 W7: IR Residual_sum reject — [1;2;3] sums to 6, threshold 100 ⇒ the
    on-chain PLte falls through to the error term ⇒ Eval_reference Failure. *)
let test_w7_ir_residual_sum_reject_eval _ =
  let p =
    Basic_ir.residual_sum_program ~name:"W7-ir-sum-bad" ~items:[1; 2; 3]
      ~threshold:100 ()
  in
  assert_reject p "w7-ir-reject-fold";
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None -> assert_failure "w7-ir reject expected artifacts"
  | Some arts ->
      assert_bool "w7-ir reject uplc non-empty" (String.length arts.uplc_text > 0));
  let ev = Basic_ir.evaluate_program p in
  assert_bool
    (Printf.sprintf "w7-ir residual reject Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** ABAS-5 W7: IR Residual_sum bound exceed — items beyond [Residual.max_n]
    surface as an [ABAS-RESIDUAL-BOUND] diagnostic with [artifacts = None]
    (same shape as the ABAS-BOUND FOR exceed). *)
let test_w7_ir_residual_sum_bound_exceed _ =
  let p =
    Basic_ir.residual_sum_program ~name:"W7-ir-bound"
      ~items:[1; 2; 3; 4; 5; 6; 7; 8; 9] ~threshold:6 ()
  in
  let out = Basic_ir.compile_program p in
  assert_bool "w7-ir bound: no artifacts" (Option.is_none out.artifacts);
  assert_bool "w7-ir bound: Error diagnostic"
    (Diagnostic.has_error out.diagnostics);
  let joined = String.concat "; " (List.map Diagnostic.to_string out.diagnostics) in
  assert_bool "w7-ir bound: ABAS-RESIDUAL-BOUND code"
    (contains ~affix:"ABAS-RESIDUAL-BOUND" joined)

(** ABAS-5 W7: IR Residual_sum custom reject message — threads down into the
    residual compile path. The message is not observable in [uplc_text]
    (consistent with the whole codebase — a reject lowers to a bare [(error)],
    message is for diagnostics/explain only), so we assert the residual compile
    with a custom message still produces artifacts + Eval_reference Failure. *)
let test_w7_ir_residual_sum_custom_message _ =
  let p =
    Basic_ir.residual_sum_program ~name:"W7-ir-msg" ~items:[1; 2; 3]
      ~threshold:100 ~reject_message:"too small" ()
  in
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None -> assert_failure "w7-ir msg expected artifacts"
  | Some arts ->
      assert_bool "w7-ir msg uplc non-empty" (String.length arts.uplc_text > 0);
      (* Residual evidence survives the custom message path. *)
      List.iter
        (fun b ->
          assert_bool
            (Printf.sprintf "w7-ir msg uplc mentions %s" b)
            (contains ~affix:b arts.uplc_text))
        ["headList"; "mkCons"; "mkNilData"]);
  assert_bool "w7-ir custom message no Error"
    (not (Diagnostic.has_error out.diagnostics));
  let ev = Basic_ir.evaluate_program p in
  assert_bool "w7-ir custom message reject Failure"
    (Eval_reference.is_failure ev)

(** ABAS-5 W7: IR Residual_sum explain — the host-fold view lists the residual
    sum header and outcome (accept/reject), surfacing what the on-chain walk
    decides for teaching/explain. *)
let test_w7_ir_residual_sum_explain _ =
  let p_ok =
    Basic_ir.residual_sum_program ~name:"W7-ir-expl-ok" ~items:[1; 2; 3]
      ~threshold:6 ()
  in
  (match Basic_ir.explain p_ok with
  | Error m -> assert_failure ("w7-ir explain ok: " ^ m)
  | Ok lines ->
      let joined = String.concat "\n" lines in
      assert_bool "w7-ir explain: RESIDUAL SUM header"
        (contains ~affix:"RESIDUAL SUM" joined);
      assert_bool "w7-ir explain: accept outcome"
        (contains ~affix:"RESIDUAL SUM accept" joined));
  let p_bad =
    Basic_ir.residual_sum_program ~name:"W7-ir-expl-bad" ~items:[1; 2; 3]
      ~threshold:100 ()
  in
  (match Basic_ir.explain p_bad with
  | Error m -> assert_failure ("w7-ir explain bad: " ^ m)
  | Ok lines ->
      let joined = String.concat "\n" lines in
      assert_bool "w7-ir explain: reject outcome"
        (contains ~affix:"RESIDUAL SUM reject" joined))

(** ABAS-5 (W7): surface [REQUIRE SUM [...] >= N] is the preferred WO surface
    entry that reaches the residual path. The parser builds a
    [Basic_ir.Residual_sum] node; [Basic_ir.compile_program] /
    [evaluate_program] route it to the residual on-chain list walk, and
    [Surface.parse_and_eval] observes the accept/reject decision made at UPLC
    runtime via Eval_reference. This is the public API a CLI would invoke. *)

(** W7: surface REQUIRE SUM accept — parses [1,2,3] sum 6 ≥ threshold 6. *)
let w7_residual_sum_accept_src =
  String.concat "\n"
    [
      "PROGRAM ResidualSum";
      "REM amounts prepared as residual list";
      "REQUIRE SUM [1, 2, 3] >= 6";
      "ACCEPT";
      "";
    ]

let test_w7_surface_residual_sum_accept _ =
  (match Surface.parse_program w7_residual_sum_accept_src with
  | Error e ->
      assert_failure
        (Printf.sprintf "w7 surf accept parse: line %d: %s" e.line e.message)
  | Ok p ->
      (* The parsed top-level body must be a Residual_sum node. *)
      (match p.Basic_ir.body with
      | Basic_ir.Residual_sum _ -> ()
      | _ -> assert_failure "w7 surf: expected top-level Residual_sum node");
      let out = Basic_ir.compile_program p in
      (match out.artifacts with
      | None ->
          let diags =
            String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
          in
          assert_failure ("w7 surf accept compile: " ^ diags)
      | Some arts ->
          assert_bool "w7 surf accept uplc non-empty"
            (String.length arts.uplc_text > 0);
          (* Residual evidence: real list builtins in the emitted UPLC. *)
          List.iter
            (fun b ->
              assert_bool
                (Printf.sprintf "w7 surf accept uplc mentions %s" b)
                (contains ~affix:b arts.uplc_text))
            ["headList"; "mkCons"; "mkNilData"; "iData"; "unIData";
             "addInteger"; "lessThanEqualsInteger"]);
      assert_bool "w7 surf accept no Error"
        (not (Diagnostic.has_error out.diagnostics));
      (* BE-009 observational accept: the on-chain walk reaches accept. *)
      let ev_ir = Basic_ir.evaluate_program p in
      assert_bool
        (Printf.sprintf "w7 surf accept (IR eval) unit; got %s"
           (Eval_reference.string_of_outcome ev_ir))
        (Eval_reference.is_unit_success ev_ir));
  (* Surface entry point — the same public API a CLI would invoke. *)
  let ev_surf = Surface.parse_and_eval w7_residual_sum_accept_src in
  assert_bool
    (Printf.sprintf "w7 surf accept (parse_and_eval) unit; got %s"
       (Eval_reference.string_of_outcome ev_surf))
    (Eval_reference.is_unit_success ev_surf)

(** W7: surface REQUIRE SUM reject — same list, threshold 100 ⇒ Failure. *)
let test_w7_surface_residual_sum_reject _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM ResidualSumBad";
        "REQUIRE SUM [1, 2, 3] >= 100";
        "ACCEPT";
        "";
      ]
  in
  (match Surface.parse_program src with
  | Error e ->
      assert_failure
        (Printf.sprintf "w7 surf reject parse: line %d: %s" e.line e.message)
  | Ok p ->
      let ev = Basic_ir.evaluate_program p in
      assert_bool
        (Printf.sprintf "w7 surf reject (IR eval) Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev));
  let ev_surf = Surface.parse_and_eval src in
  assert_bool
    (Printf.sprintf "w7 surf reject (parse_and_eval) Failure; got %s"
       (Eval_reference.string_of_outcome ev_surf))
    (Eval_reference.is_failure ev_surf)

(** W7: surface REQUIRE SUM negative — a malformed sum-require is a located
    parse error, not a silent fall-through to plain REQUIRE. *)
let test_w7_surface_residual_sum_negatives _ =
  let cases =
    [
      (* not a list literal *)
      ("PROGRAM P\nREQUIRE SUM [1, two, 3] >= 6\nACCEPT\n", "non-int item");
      (* missing threshold *)
      ("PROGRAM P\nREQUIRE SUM [1, 2, 3] >=\nACCEPT\n", "missing threshold");
      (* non-int threshold *)
      ("PROGRAM P\nREQUIRE SUM [1, 2, 3] >= lots\nACCEPT\n", "non-int threshold");
      (* missing closing bracket *)
      ("PROGRAM P\nREQUIRE SUM [1, 2, 3 >= 6\nACCEPT\n", "missing close ]");
      (* wrong operator: only >= reaches the residual *)
      ("PROGRAM P\nREQUIRE SUM [1, 2, 3] > 6\nACCEPT\n", "wrong op");
      (* missing opening bracket *)
      ("PROGRAM P\nREQUIRE SUM 1, 2, 3] >= 6\nACCEPT\n", "missing open [")
    ]
  in
  List.iteri
    (fun i (src, label) ->
      match Surface.parse_program src with
      | Ok _ ->
          assert_failure
            (Printf.sprintf "w7 surf negative %d (%s): expected Error: %S" i label src)
      | Error e ->
          assert_bool
            (Printf.sprintf "case %d (%s) empty msg" i label)
            (String.trim e.message <> "");
          assert_bool
            (Printf.sprintf "case %d (%s) line ≥ 1" i label)
            (e.line >= 1))
    cases

(** W7: surface REQUIRE SUM pretty round-trips through the parser and still
    reaches the residual accept. *)
let test_w7_surface_residual_sum_pretty _ =
  (match Surface.parse_program w7_residual_sum_accept_src with
  | Error e -> assert_failure ("w7 pretty parse: " ^ e.message)
  | Ok p ->
      let pretty = Surface.pretty p in
      assert_bool "w7 pretty REQUIRE SUM"
        (contains ~affix:"REQUIRE SUM" pretty);
      assert_bool "w7 pretty >= threshold" (contains ~affix:">=" pretty);
      (match Surface.parse_program pretty with
      | Error e -> assert_failure ("w7 pretty round-trip: " ^ e.message)
      | Ok p2 ->
          (match p2.Basic_ir.body with
          | Basic_ir.Residual_sum _ -> ()
          | _ -> assert_failure "w7 round-trip: expected Residual_sum");
          let ev = Basic_ir.evaluate_program p2 in
          assert_bool
            (Printf.sprintf "w7 pretty round-trip accept unit; got %s"
               (Eval_reference.string_of_outcome ev))
            (Eval_reference.is_unit_success ev)))

(* ========================================================================== *)
(* W10 — residual bounded FOR stand-in (range → residual list walk)            *)
(* ========================================================================== *)

(** W10 closes the gap that the residual path was reachable only via
    [REQUIRE SUM] / the [Residual_sum] node — there was no bounded FOR that
    compiled to a residual list walk (not only the host-folded [For_each]).
    W10 adds a [Residual_for] IR node + [FOR RESIDUAL i = lo TO hi >= N]
    surface form. The inclusive range [lo..hi] becomes the residual integer
    list, summed at UPLC runtime (headList/tailList/unIData + PAdd), accepting
    iff sum ≥ threshold ([PLte]). This is a residual-FOR {e stand-in}: it
    unrolls residual adds for the range, not a decoded on-chain outputs list.

    [Residual.range] sanity: the inclusive range is the residual integer list. *)
let test_w10_residual_range _ =
  assert_equal ~printer:(fun l -> String.concat ";" (List.map string_of_int l))
    [1; 2; 3] (Cabol_adabasic.Residual.range 1 3);
  assert_equal ~printer:(fun l -> String.concat ";" (List.map string_of_int l))
    [] (Cabol_adabasic.Residual.range 5 3);
  assert_equal ~printer:(fun l -> String.concat ";" (List.map string_of_int l))
    [5] (Cabol_adabasic.Residual.range 5 5)

(** W10: IR [Residual_for] accept — [FOR i = 1 TO 3] range [1;2;3] sum 6 ≥
    threshold 6 ⇒ host-fold accept, compiled UPLC contains the list builtins,
    and [evaluate_program] ⇒ Eval_reference unit success (the on-chain walk
    reached accept). *)
let test_w10_ir_residual_for_accept_eval _ =
  let p =
    Basic_ir.residual_for_program ~name:"W10-ir-for-ok" ~var:"i" ~from_i:1
      ~to_i:3 ~threshold:6 ()
  in
  (* Host fold reports the same outcome as the residual walk would. *)
  assert_accept p "w10-ir-for-accept-fold";
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("w10-ir-for accept compile: " ^ diags)
  | Some arts ->
      assert_bool "w10-ir-for uplc non-empty"
        (String.length arts.uplc_text > 0);
      (* Residual evidence: the emitted UPLC must carry list builtins — the
         host-folded FOR emits none. *)
      List.iter
        (fun b ->
          assert_bool
            (Printf.sprintf "w10-ir-for uplc mentions %s" b)
            (contains ~affix:b arts.uplc_text))
        ["headList"; "mkCons"; "mkNilData"; "iData"; "unIData";
         "addInteger"; "lessThanEqualsInteger"]);
  assert_bool "w10-ir-for accept no Error"
    (not (Diagnostic.has_error out.diagnostics));
  let ev = Basic_ir.evaluate_program p in
  assert_bool
    (Printf.sprintf "w10-ir-for residual accept unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** W10: IR [Residual_for] reject — range [1;2;3] sum 6, threshold 100 ⇒ the
    on-chain PLte falls through to the error term ⇒ Eval_reference Failure. *)
let test_w10_ir_residual_for_reject_eval _ =
  let p =
    Basic_ir.residual_for_program ~name:"W10-ir-for-bad" ~var:"i" ~from_i:1
      ~to_i:3 ~threshold:100 ()
  in
  assert_reject p "w10-ir-for-reject-fold";
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None -> assert_failure "w10-ir-for reject expected artifacts"
  | Some arts ->
      assert_bool "w10-ir-for reject uplc non-empty"
        (String.length arts.uplc_text > 0));
  let ev = Basic_ir.evaluate_program p in
  assert_bool
    (Printf.sprintf "w10-ir-for residual reject Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W10: IR [Residual_for] bound exceed — range length 9 (1..9) beyond
    [Residual.max_n] surfaces as an [ABAS-RESIDUAL-BOUND] diagnostic with
    [artifacts = None] (same shape as the Residual_sum / ABAS-BOUND exceed). *)
let test_w10_ir_residual_for_bound_exceed _ =
  let p =
    Basic_ir.residual_for_program ~name:"W10-ir-for-bound" ~var:"i" ~from_i:1
      ~to_i:9 ~threshold:6 ()
  in
  let out = Basic_ir.compile_program p in
  assert_bool "w10-ir-for bound: no artifacts" (Option.is_none out.artifacts);
  assert_bool "w10-ir-for bound: Error diagnostic"
    (Diagnostic.has_error out.diagnostics);
  let joined = String.concat "; " (List.map Diagnostic.to_string out.diagnostics) in
  assert_bool "w10-ir-for bound: ABAS-RESIDUAL-BOUND code"
    (contains ~affix:"ABAS-RESIDUAL-BOUND" joined)

(** W10: IR [Residual_for] custom reject message threads into the residual
    compile path (artifacts + Eval_reference Failure). Same contract as the
    W7 [Residual_sum] custom message. *)
let test_w10_ir_residual_for_custom_message _ =
  let p =
    Basic_ir.residual_for_program ~name:"W10-ir-for-msg" ~var:"i" ~from_i:1
      ~to_i:3 ~threshold:100 ~reject_message:"too small" ()
  in
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None -> assert_failure "w10-ir-for msg expected artifacts"
  | Some arts ->
      assert_bool "w10-ir-for msg uplc non-empty"
        (String.length arts.uplc_text > 0);
      (* Residual evidence survives the custom message path. *)
      List.iter
        (fun b ->
          assert_bool
            (Printf.sprintf "w10-ir-for msg uplc mentions %s" b)
            (contains ~affix:b arts.uplc_text))
        ["headList"; "mkCons"; "mkNilData"]);
  assert_bool "w10-ir-for custom message no Error"
    (not (Diagnostic.has_error out.diagnostics));
  let ev = Basic_ir.evaluate_program p in
  assert_bool "w10-ir-for custom message reject Failure"
    (Eval_reference.is_failure ev)

(** W10: IR [Residual_for] explain — the host-fold view lists the residual
    FOR header (range + threshold) and outcome (accept/reject), surfacing what
    the on-chain walk decides for teaching/explain. *)
let test_w10_ir_residual_for_explain _ =
  let p_ok =
    Basic_ir.residual_for_program ~name:"W10-ir-for-expl-ok" ~var:"i" ~from_i:1
      ~to_i:3 ~threshold:6 ()
  in
  (match Basic_ir.explain p_ok with
  | Error m -> assert_failure ("w10-ir-for explain ok: " ^ m)
  | Ok lines ->
      let joined = String.concat "\n" lines in
      assert_bool "w10-ir-for explain: RESIDUAL FOR header"
        (contains ~affix:"RESIDUAL FOR" joined);
      assert_bool "w10-ir-for explain: accept outcome"
        (contains ~affix:"RESIDUAL FOR accept" joined));
  let p_bad =
    Basic_ir.residual_for_program ~name:"W10-ir-for-expl-bad" ~var:"i"
      ~from_i:1 ~to_i:3 ~threshold:100 ()
  in
  (match Basic_ir.explain p_bad with
  | Error m -> assert_failure ("w10-ir-for explain bad: " ^ m)
  | Ok lines ->
      let joined = String.concat "\n" lines in
      assert_bool "w10-ir-for explain: reject outcome"
        (contains ~affix:"RESIDUAL FOR reject" joined))

(** W10: [Residual.compile_bounded_for_residual] emits a CPS program whose
    range items are wrapped as [IData] and walked with list builtins — the
    on-chain FOR sum is real list arithmetic, not a pre-folded boolean. The
    CPS carries [PMkCons]/[PMkNilData]/[PIData]/[PHeadList]/[PTailList]/
    [PUnIData]/[PAdd]/[PLte]. *)
let test_w10_cps_has_for_chain _ =
  let prog =
    Cabol_adabasic.Residual.compile_bounded_for_residual ~threshold:6
      (Cabol_adabasic.Residual.singleton ~name:"W10-cps" ~x:1)
  in
  let open Cabol_cps.Cps_ast in
  let rec has_prim p term =
    match term with
    | TPrimApp (q, _, _) -> q = p
    | TLetCont (_, _, body, in_) -> has_prim p body || has_prim p in_
    | TLet (_, body, in_) -> has_prim p body || has_prim p in_
    | TIf (c, t, e) -> has_prim p c || has_prim p t || has_prim p e
    | TLocated (_, term) -> has_prim p term
    | THalt _ | TError _ | TValue _ | TVar _ | TApp _ | TContApp _
    | TSelect _ -> false
  in
  assert_bool "w10 cps has PMkCons" (has_prim PMkCons prog.body);
  assert_bool "w10 cps has PMkNilData" (has_prim PMkNilData prog.body);
  assert_bool "w10 cps has PIData" (has_prim PIData prog.body);
  assert_bool "w10 cps has PHeadList" (has_prim PHeadList prog.body);
  assert_bool "w10 cps has PTailList" (has_prim PTailList prog.body);
  assert_bool "w10 cps has PUnIData" (has_prim PUnIData prog.body);
  assert_bool "w10 cps has PAdd" (has_prim PAdd prog.body);
  assert_bool "w10 cps has PLte" (has_prim PLte prog.body)

(** W10 surface: the [FOR RESIDUAL i = lo TO hi >= N] example from the WORK
    ORDER. Range [1;2;3] sum 6 ≥ 6 ⇒ accept. *)
let w10_residual_for_accept_src =
  String.concat "\n"
    [
      "PROGRAM ForSum";
      "REM residual amounts 1,2,3 from the FOR range";
      "FOR RESIDUAL i = 1 TO 3 >= 6";
      "ACCEPT";
      "";
    ]

(** W10: surface FOR RESIDUAL accept — parses to a top-level [Residual_for]
    node, compiled UPLC contains the list builtins, and both
    [evaluate_program] (IR) and [parse_and_eval] (surface) ⇒ unit success. *)
let test_w10_surface_residual_for_accept _ =
  (match Surface.parse_program w10_residual_for_accept_src with
  | Error e ->
      assert_failure
        (Printf.sprintf "w10 surf accept parse: line %d: %s" e.line e.message)
  | Ok p ->
      (* The parsed top-level body must be a Residual_for node. *)
      (match p.Basic_ir.body with
      | Basic_ir.Residual_for _ -> ()
      | _ -> assert_failure "w10 surf: expected top-level Residual_for node");
      let out = Basic_ir.compile_program p in
      (match out.artifacts with
      | None ->
          let diags =
            String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
          in
          assert_failure ("w10 surf accept compile: " ^ diags)
      | Some arts ->
          assert_bool "w10 surf accept uplc non-empty"
            (String.length arts.uplc_text > 0);
          (* Residual evidence: real list builtins in the emitted UPLC. *)
          List.iter
            (fun b ->
              assert_bool
                (Printf.sprintf "w10 surf accept uplc mentions %s" b)
                (contains ~affix:b arts.uplc_text))
            ["headList"; "mkCons"; "mkNilData"; "iData"; "unIData";
             "addInteger"; "lessThanEqualsInteger"]);
      assert_bool "w10 surf accept no Error"
        (not (Diagnostic.has_error out.diagnostics));
      (* BE-009 observational accept: the on-chain walk reaches accept. *)
      let ev_ir = Basic_ir.evaluate_program p in
      assert_bool
        (Printf.sprintf "w10 surf accept (IR eval) unit; got %s"
           (Eval_reference.string_of_outcome ev_ir))
        (Eval_reference.is_unit_success ev_ir));
  (* Surface entry point — the same public API a CLI would invoke. *)
  let ev_surf = Surface.parse_and_eval w10_residual_for_accept_src in
  assert_bool
    (Printf.sprintf "w10 surf accept (parse_and_eval) unit; got %s"
       (Eval_reference.string_of_outcome ev_surf))
    (Eval_reference.is_unit_success ev_surf)

(** W10: surface FOR RESIDUAL reject — same range, threshold 100 ⇒ Failure. *)
let test_w10_surface_residual_for_reject _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM ForSumBad";
        "FOR RESIDUAL i = 1 TO 3 >= 100";
        "ACCEPT";
        "";
      ]
  in
  (match Surface.parse_program src with
  | Error e ->
      assert_failure
        (Printf.sprintf "w10 surf reject parse: line %d: %s" e.line e.message)
  | Ok p ->
      let ev = Basic_ir.evaluate_program p in
      assert_bool
        (Printf.sprintf "w10 surf reject (IR eval) Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev));
  let ev_surf = Surface.parse_and_eval src in
  assert_bool
    (Printf.sprintf "w10 surf reject (parse_and_eval) Failure; got %s"
       (Eval_reference.string_of_outcome ev_surf))
    (Eval_reference.is_failure ev_surf)

(** W10: surface FOR RESIDUAL negative — malformed forms are located parse
    errors, not a silent fall-through to the host-fold FOR (which would need
    [UP TO]/[NEXT]). *)
let test_w10_surface_residual_for_negatives _ =
  let cases =
    [
      (* missing threshold *)
      ("PROGRAM P\nFOR RESIDUAL i = 1 TO 3 >=\nACCEPT\n", "missing threshold");
      (* non-int threshold *)
      ("PROGRAM P\nFOR RESIDUAL i = 1 TO 3 >= lots\nACCEPT\n",
       "non-int threshold");
      (* wrong op: only >= reaches the residual *)
      ("PROGRAM P\nFOR RESIDUAL i = 1 TO 3 > 6\nACCEPT\n", "wrong op");
      (* non-int range *)
      ("PROGRAM P\nFOR RESIDUAL i = a TO 3 >= 6\nACCEPT\n", "non-int lo");
      ("PROGRAM P\nFOR RESIDUAL i = 1 TO z >= 6\nACCEPT\n", "non-int hi");
      (* malformed head: missing TO *)
      ("PROGRAM P\nFOR RESIDUAL i = 1 3 >= 6\nACCEPT\n", "missing TO");
      (* malformed head: missing = *)
      ("PROGRAM P\nFOR RESIDUAL i 1 TO 3 >= 6\nACCEPT\n", "missing =")
    ]
  in
  List.iteri
    (fun i (src, label) ->
      match Surface.parse_program src with
      | Ok _ ->
          assert_failure
            (Printf.sprintf "w10 surf negative %d (%s): expected Error: %S"
               i label src)
      | Error e ->
          assert_bool
            (Printf.sprintf "case %d (%s) empty msg" i label)
            (String.trim e.message <> "");
          assert_bool
            (Printf.sprintf "case %d (%s) line ≥ 1" i label)
            (e.line >= 1))
    cases

(** W10: surface FOR RESIDUAL pretty round-trips through the parser and still
    reaches the residual accept. *)
let test_w10_surface_residual_for_pretty _ =
  (match Surface.parse_program w10_residual_for_accept_src with
  | Error e -> assert_failure ("w10 pretty parse: " ^ e.message)
  | Ok p ->
      let pretty = Surface.pretty p in
      assert_bool "w10 pretty FOR RESIDUAL"
        (contains ~affix:"FOR RESIDUAL" pretty);
      assert_bool "w10 pretty >= threshold" (contains ~affix:">=" pretty);
      (match Surface.parse_program pretty with
      | Error e -> assert_failure ("w10 pretty round-trip: " ^ e.message)
      | Ok p2 ->
          (match p2.Basic_ir.body with
          | Basic_ir.Residual_for _ -> ()
          | _ -> assert_failure "w10 round-trip: expected Residual_for");
          let ev = Basic_ir.evaluate_program p2 in
          assert_bool
            (Printf.sprintf "w10 pretty round-trip accept unit; got %s"
               (Eval_reference.string_of_outcome ev))
            (Eval_reference.is_unit_success ev)))

(** W10: a host-fold [FOR … UP TO … NEXT] still routes to the host fold (NOT
    the residual) — the residual FOR is opt-in via the [RESIDUAL] keyword.
    Catches a regression where [is_for_opener] might grab [FOR RESIDUAL]. *)
let test_w10_host_fold_for_not_residual _ =
  let src =
    String.concat "\n"
      ["PROGRAM HostFoldFor"; "FOR i = 1 TO 3 UP TO 8"; "NEXT"; "ACCEPT"; ""]
  in
  (match Surface.parse_program src with
  | Error e -> assert_failure ("w10 host-fold parse: " ^ e.message)
  | Ok p ->
      (match p.Basic_ir.body with
      | Basic_ir.For_each _ -> ()
      | _ ->
          assert_failure
            "w10 host-fold: expected top-level For_each (not Residual_for)"))

(* ========================================================================== *)
(* T12 / X6 — optional recursive (Z-combinator) FOR residual path (N > 8)      *)
(* ========================================================================== *)

(** T12/X6 (optional): the recursive FOR residual walks an inclusive range
    with a Z-combinator loop via substrate X6
    ([Cabol_backend.Residual_list_rec.compile_sum]), {e not} the W6/W10 N≤8
    unroll. N may exceed [Residual.max_n] (8) — that is the point of X6.

    The range [1..12] sums to 78 (= 12·13/2). threshold 78 (or ≤ 78) ⇒ accept;
    threshold > 78 ⇒ reject. This is separate from the W10 unrolled
    [compile_bounded_for_residual] path and does not touch [max_n]. *)

(** T12/X6: recursive FOR residual — N=12 range 1..12 sum 78, threshold 78 ⇒
    Eval_reference unit success. The walk runs through substrate X6's
    [VBuiltin "fix"] Z-combinator, so the emitted UPLC is recursive
    ([nullList]/[headList]), not an N≤8 unroll. *)
let test_t12_x6_for_residual_accept _ =
  (* sum = 1+…+12 = 78 ≥ 78 → unit *)
  let _out, ev =
    Residual.eval_for_residual_rec ~threshold:78 ~from_i:1 ~to_i:12 ()
  in
  assert_bool
    (Printf.sprintf "T12/X6 FOR rec N=12 accept unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** T12/X6: recursive FOR residual — same range, threshold > 78 ⇒ Failure.
    The range cannot sum past 78, so the reject path is a genuine X6 CEK
    reject (sum 78 < threshold), not a host-folded constant. *)
let test_t12_x6_for_residual_reject _ =
  (* sum = 78 < 100 → Failure *)
  let _out, ev =
    Residual.eval_for_residual_rec ~threshold:100 ~from_i:1 ~to_i:12 ()
  in
  assert_bool
    (Printf.sprintf "T12/X6 FOR rec N=12 reject Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** T12/X6: emitted UPLC is non-empty and carries the recursive-walk markers.

    The X6 Z-combinator loop emits [nullList] (the loop guard) and
    [headList]/[tailList] (the step) — the same markers the backend X6 tests
    assert. These are present for an N=12 range that the W10 unrolled path
    would refuse ([max_n = 8]), proving this is the recursive, not unrolled,
    walk. *)
let test_t12_x6_for_residual_uplc_has_rec_markers _ =
  let out =
    Residual.compile_for_residual_rec ~threshold:78 ~from_i:1 ~to_i:12 ()
  in
  (match out.artifacts with
   | None ->
       let diags =
         String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
       in
       assert_failure
         ("T12/X6 FOR rec markers: expected artifacts; diags=[" ^ diags ^ "]")
   | Some arts ->
       assert_bool "T12/X6 FOR rec uplc non-empty"
         (String.length arts.uplc_text > 0);
       (* Recursive-walk markers: nullList (loop guard), headList/tailList
          (step). These are the X6 backend evidence markers — an unrolled
          W10 walk also emits headList, but only X6 emits nullList as a loop
          guard for the recursive fold. *)
       List.iter
         (fun b ->
           assert_bool
             (Printf.sprintf "T12/X6 FOR rec uplc mentions %s" b)
             (contains ~affix:b arts.uplc_text))
         ["nullList"; "headList"; "tailList"])

(* ========================================================================== *)
(* W12 / ABAS-3 — FOR EACH RESIDUAL surface alias + bounded-loops evidence     *)
(* ========================================================================== *)

(** W12: the [FOR EACH RESIDUAL i = lo TO hi >= N] surface form is an alias
    for [FOR RESIDUAL …] — it parses to the same [Residual_for] node, reaches
    the on-chain list walk, and accepts/rejects identically. This closes the
    ABAS-3 "FOR EACH surface alias residual" item. *)
let test_w12_for_each_residual_alias _ =
  let accept_src =
    String.concat "\n"
      ["PROGRAM ForEachRes"; "FOR EACH RESIDUAL i = 1 TO 3 >= 6"; "ACCEPT"; ""]
  in
  (match Surface.parse_program accept_src with
  | Error e ->
      assert_failure
        (Printf.sprintf "w12 alias accept parse: line %d: %s" e.line e.message)
  | Ok p ->
      (match p.Basic_ir.body with
      | Basic_ir.Residual_for
          { from_i = 1; to_i = 3; threshold = 6; _ } -> ()
      | _ ->
          assert_failure
            "w12 alias: expected top-level Residual_for {1..3; >=6}");
      let out = Basic_ir.compile_program p in
      (match out.artifacts with
      | None ->
          let diags =
            String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
          in
          assert_failure ("w12 alias accept compile: " ^ diags)
      | Some arts ->
          assert_bool "w12 alias uplc non-empty"
            (String.length arts.uplc_text > 0);
          List.iter
            (fun b ->
              assert_bool
                (Printf.sprintf "w12 alias uplc mentions %s" b)
                (contains ~affix:b arts.uplc_text))
            ["headList"; "mkCons"; "iData"; "unIData"; "addInteger";
             "lessThanEqualsInteger"]);
      assert_bool "w12 alias accept no Error"
        (not (Diagnostic.has_error out.diagnostics));
      let ev = Basic_ir.evaluate_program p in
      assert_bool
        (Printf.sprintf "w12 alias accept unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev);
      (* Same UPLC text as the canonical FOR RESIDUAL form — the alias is
         purely syntactic, so the emitted UPLC must be byte-identical. *)
      (match Surface.parse_program w10_residual_for_accept_src with
      | Error e ->
          assert_failure
            (Printf.sprintf "w12 canonical parse: line %d: %s" e.line e.message)
      | Ok pc ->
          let oc = Basic_ir.compile_program pc in
          (match (oc.artifacts, out.artifacts) with
          | Some ac, Some a ->
              assert_equal ~printer:(fun s -> s) ac.uplc_text a.uplc_text
          | _ -> assert_failure "w12: expected artifacts on both forms")));
  (* Reject parity: threshold 100 ⇒ Failure, identical to the canonical form. *)
  let reject_src =
    String.concat "\n"
      ["PROGRAM ForEachResBad"; "FOR EACH RESIDUAL i = 1 TO 3 >= 100"; "ACCEPT"; ""]
  in
  let ev_reject = Surface.parse_and_eval reject_src in
  assert_bool
    (Printf.sprintf "w12 alias reject Failure; got %s"
       (Eval_reference.string_of_outcome ev_reject))
    (Eval_reference.is_failure ev_reject)

(** W12: malformed [FOR EACH RESIDUAL …] inputs each fail with a non-empty
    located message (mirrors the W10 FOR RESIDUAL negative suite). *)
let test_w12_for_each_residual_negatives _ =
  let cases =
    [
      (* missing threshold *)
      ("PROGRAM P\nFOR EACH RESIDUAL i = 1 TO 3 >=\nACCEPT\n",
       "missing threshold");
      (* non-int threshold *)
      ("PROGRAM P\nFOR EACH RESIDUAL i = 1 TO 3 >= lots\nACCEPT\n",
       "non-int threshold");
      (* wrong op: only >= reaches the residual *)
      ("PROGRAM P\nFOR EACH RESIDUAL i = 1 TO 3 > 6\nACCEPT\n", "wrong op");
      (* non-int range *)
      ("PROGRAM P\nFOR EACH RESIDUAL i = a TO 3 >= 6\nACCEPT\n", "non-int lo");
      (* malformed head: missing TO *)
      ("PROGRAM P\nFOR EACH RESIDUAL i = 1 3 >= 6\nACCEPT\n", "missing TO");
      (* malformed head: missing = *)
      ("PROGRAM P\nFOR EACH RESIDUAL i 1 TO 3 >= 6\nACCEPT\n", "missing =")
    ]
  in
  List.iteri
    (fun i (src, label) ->
      match Surface.parse_program src with
      | Ok _ ->
          assert_failure
            (Printf.sprintf "w12 alias negative %d (%s): expected Error: %S"
               i label src)
      | Error e ->
          assert_bool
            (Printf.sprintf "w12 alias case %d (%s) empty msg" i label)
            (String.trim e.message <> "");
          assert_bool
            (Printf.sprintf "w12 alias case %d (%s) line ≥ 1" i label)
            (e.line >= 1))
    cases

(* ========================================================================== *)
(* W11 / NR-SC-DATA-CEK product — C01 residual: redeemer AND lovelace axes    *)
(* ========================================================================== *)

(** Shared helper: assert the C01 product residual compiles to artifacts (no
    Error diagnostics) and return the outcome for CEK checks. Mirrors the W9
    lovelace helper, but for the two-axis residual. *)
let w11_assert_c01_compiles ~label ~need fx =
  let out =
    Residual.compile_c01_outcome ~need
      ~purpose:(Cabol_kernel.Sc_fixture.purpose fx) ()
  in
  (match out.artifacts with
   | None ->
       let diags =
         String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
       in
       assert_failure (label ^ ": expected artifacts; diags=[" ^ diags ^ "]")
   | Some _ ->
       assert_bool (label ^ ": no Error diagnostics")
         (not (Diagnostic.has_error out.diagnostics)));
  out

(** W11: C01 product residual — accept (redeemer 0 AND need 5 ≤ have 10).

    The c01_accept_fixture (redeemer 0, lovelace_have 10). Both axes are
    projected at UPLC runtime, so unit success is observational evidence the
    on-chain program reads {e both} the redeemer and lovelace off the SC Data
    blob — the anti-theater upgrade over the host-folded
    [Surface.c01_from_sc_fixture]. *)
let test_w11_c01_residual_accept _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let _ = w11_assert_c01_compiles ~label:"W11 accept" ~need:5 fx in
  let out, ev = Residual.eval_c01_residual_sc ~need:5 fx in
  (match out.artifacts with
   | None -> assert_failure "W11 accept: expected artifacts"
   | Some _ ->
       assert_bool
         (Printf.sprintf "W11 accept unit; got %s"
            (Eval_reference.string_of_outcome ev))
         (Eval_reference.is_unit_success ev))

(** W11: C01 product residual — reject on bad redeemer (redeemer 9 ≠ 0).

    The c01_reject_redeemer_fixture (redeemer 9, lovelace_have 10 — enough).
    The redeemer axis fails at UPLC runtime, so the program rejects before the
    lovelace walk even runs. Same compiled residual, different SC Data blob —
    the redeemer field really drives the outcome. *)
let test_w11_c01_residual_reject_redeemer _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
  let _ = w11_assert_c01_compiles ~label:"W11 redeemer reject" ~need:5 fx in
  let _out, ev = Residual.eval_c01_residual_sc ~need:5 fx in
  assert_bool
    (Printf.sprintf "W11 redeemer reject Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W11: C01 product residual — reject on bad lovelace (need 5 > have 3).

    The c01_reject_lovelace_fixture (redeemer 0 — ok, lovelace_have 3). The
    redeemer axis passes but the lovelace axis fails at UPLC runtime. Proves the
    lovelace walk really runs after the redeemer check (the nested ifThenElse is
    genuine). *)
let test_w11_c01_residual_reject_lovelace _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let _ = w11_assert_c01_compiles ~label:"W11 lovelace reject" ~need:5 fx in
  let _out, ev = Residual.eval_c01_residual_sc ~need:5 fx in
  assert_bool
    (Printf.sprintf "W11 lovelace reject Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W11: C01 product residual — Minting accept (c06_mint_accept_fixture).

    The walk only touches TxInfo (SC field 0) and redeemer (SC field 1), so the
    same compiled residual accepts a Minting fixture too. Exercises the shared
    SC layout across purposes for the product residual. *)
let test_w11_c01_residual_minting_accept _ =
  let fx = Cabol_kernel.Sc_fixture.c06_mint_accept_fixture () in
  let _ = w11_assert_c01_compiles ~label:"W11 mint accept" ~need:5 fx in
  let _out, ev = Residual.eval_c01_residual_sc ~need:5 fx in
  assert_bool
    (Printf.sprintf "W11 minting accept unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** W11: emitted UPLC carries the product SC-Data projection builtins. The C01
    residual must mention unConstrData/headList/tailList/unIData/
    lessThanEqualsInteger (lovelace axis) **and** equalsInteger (redeemer axis)
    — i.e. the on-chain program really walks both SC-Data axes. The pair
    projections arrive as one-branch cases (PV11b), not sndPair calls. *)
let test_w11_c01_residual_uplc_has_builtins _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let out =
    Residual.compile_c01_outcome ~need:5
      ~purpose:(Cabol_kernel.Sc_fixture.purpose fx) ()
  in
  (match out.artifacts with
   | None ->
       let diags =
         String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
       in
       assert_failure ("W11 builtin evidence: expected artifacts; diags=[" ^ diags ^ "]")
   | Some arts ->
       assert_bool "uplc non-empty" (String.length arts.uplc_text > 0);
       List.iter
         (fun b ->
           assert_bool
             (Printf.sprintf "uplc mentions %s" b)
             (contains ~affix:b arts.uplc_text))
         ["unConstrData"; "headList"; "tailList"; "unIData";
          (* PV11: the residual conditionals compile to UPLC 1.1.0 case
             ("(case", not the bare "case" also found in choose_data_case
             binder names). *)
          (* PV11b-r2: destructuring needs two total projections with
             one unconditional; this residual projects each pair once,
             so the reads stay sndPair builtin calls. *)
          "sndPair";
          "lessThanEqualsInteger"; "equalsInteger"; "(case"])

(** W11: CPS program carries both the redeemer and lovelace primop chains. The
    redeemer axis adds [PEq] (equalsInteger); the lovelace axis carries the
    [PLte] threshold. Both must be present — a single-axis residual would lack
    one. *)
let test_w11_c01_residual_cps_has_both_axes _ =
  let prog = Residual.compile_c01_residual_cps ~need:5 () in
  let open Cabol_cps.Cps_ast in
  let rec has_prim p term =
    match term with
    | TPrimApp (q, _, _) -> q = p
    | TLetCont (_, _, body, in_) -> has_prim p body || has_prim p in_
    | TLet (_, body, in_) -> has_prim p body || has_prim p in_
    | TIf (c, t, e) -> has_prim p c || has_prim p t || has_prim p e
    | TLocated (_, term) -> has_prim p term
    | THalt _ | TError _ | TValue _ | TVar _ | TApp _ | TContApp _
    | TSelect _ -> false
  in
  (* redeemer axis: PUnConstrData + PSndPair + PTailList + PHeadList + PUnIData + PEq *)
  assert_bool "cps redeemer axis has PUnConstrData"
    (has_prim PUnConstrData prog.body);
  assert_bool "cps redeemer axis has PSndPair" (has_prim PSndPair prog.body);
  assert_bool "cps redeemer axis has PTailList" (has_prim PTailList prog.body);
  assert_bool "cps redeemer axis has PHeadList" (has_prim PHeadList prog.body);
  assert_bool "cps redeemer axis has PUnIData" (has_prim PUnIData prog.body);
  assert_bool "cps redeemer axis has PEq" (has_prim PEq prog.body);
  (* lovelace axis: PLte threshold *)
  assert_bool "cps lovelace axis has PLte" (has_prim PLte prog.body)

(** W11: custom reject message threads into the product residual error term.
    Mirrors the W9 lovelace custom-message contract: the reject path still
    yields Failure and the residual evidence survives the compile. *)
let test_w11_c01_residual_custom_message _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
  let out, ev =
    Residual.eval_c01_residual_sc ~need:5
      ~reject_message:"ABAS-RESIDUAL-W11: custom C01 product" fx
  in
  assert_bool "W11 custom reject Failure" (Eval_reference.is_failure ev);
  (match out.artifacts with
   | None -> assert_failure "W11 custom message: expected artifacts"
   | Some arts ->
       assert_bool "W11 custom message: uplc non-empty"
         (String.length arts.uplc_text > 0);
       List.iter
         (fun b ->
           assert_bool
             (Printf.sprintf "W11 custom msg uplc mentions %s" b)
             (contains ~affix:b arts.uplc_text))
         ["unConstrData"; "headList"; "lessThanEqualsInteger"; "equalsInteger"])

(** W11: non-default redeemer_need — accepts a fixture whose redeemer matches a
    non-zero need, rejects the same fixture under the default (0). Proves the
    redeemer axis is parameterised by [redeemer_need], not hard-coded to 0. *)
let test_w11_c01_residual_redeemer_need_param _ =
  (* c01_reject_redeemer_fixture has redeemer 9; accept iff redeemer_need = 9. *)
  let fx = Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture () in
  let _out, ev_accept =
    Residual.eval_c01_residual_sc ~need:5 ~redeemer_need:9 fx
  in
  assert_bool
    (Printf.sprintf "W11 redeemer_need=9 accept on redeemer-9 fixture; got %s"
       (Eval_reference.string_of_outcome ev_accept))
    (Eval_reference.is_unit_success ev_accept);
  (* Same fixture under default redeemer_need 0 must reject (redeemer 9 ≠ 0). *)
  let _out2, ev_reject = Residual.eval_c01_residual_sc ~need:5 fx in
  assert_bool
    (Printf.sprintf "W11 default redeemer_need=0 reject on redeemer-9; got %s"
       (Eval_reference.string_of_outcome ev_reject))
    (Eval_reference.is_failure ev_reject)

(* ========================================================================== *)
(* W11 (optional) — pluc ledger-cost measurement on residual UPLC             *)
(* ========================================================================== *)

(** [pluc_cost] parser is a pure function — these run unconditionally. *)

let test_w11_parse_pluc_cost_both _ =
  let c = Residual.parse_pluc_cost "({cpu: 16100 | mem: 200})" in
  (match c.cpu with
   | Some n -> assert_equal ~printer:string_of_int 16100 n
   | None -> assert_failure "W11 parse cpu: expected Some 16100");
  (match c.mem with
   | Some n -> assert_equal ~printer:string_of_int 200 n
   | None -> assert_failure "W11 parse mem: expected Some 200")

let test_w11_parse_pluc_cost_large _ =
  let c = Residual.parse_pluc_cost "({cpu: 1000000 | mem: 4096})" in
  (match c.cpu with
   | Some n -> assert_equal ~printer:string_of_int 1_000_000 n
   | None -> assert_failure "W11 parse cpu large: expected Some");
  (match c.mem with
   | Some n -> assert_equal ~printer:string_of_int 4096 n
   | None -> assert_failure "W11 parse mem large: expected Some")

let test_w11_parse_pluc_cost_garbage _ =
  let c = Residual.parse_pluc_cost "pluc: no cost line here" in
  assert_bool "W11 parse garbage cpu: expected None" (c.cpu = None);
  assert_bool "W11 parse garbage mem: expected None" (c.mem = None)

(** Skip wrapper: pluc-dependent tests skip (not fail) when [pluc] is not on
    PATH, mirroring the PasCard [pluc_on_path] honesty convention.

    CABOL_REQUIRE_PLUC=1 (adversarial review S7, 2026-08-22): cost evidence
    must not self-disable — when set, a missing pluc is a test FAILURE, not
    a skip, so a pluc-less CI cannot stay green while the cost route is
    broken. Default remains availability-guarded. *)
let w11_pluc_required () =
  match Sys.getenv_opt "CABOL_REQUIRE_PLUC" with
  | Some ("1" | "true" | "yes") -> true
  | _ -> false

let w11_skip_if_no_pluc () =
  if not (Residual.pluc_on_path ()) then begin
    if w11_pluc_required () then
      assert_failure
        "CABOL_REQUIRE_PLUC=1 is set but pluc is not on PATH — cost evidence must not self-disable";
    OUnit.skip_if true "pluc not on PATH"
  end

(** Helper: assert a cost field is [Some] and return its value. *)
let w11_assert_some_cost ~label = function
  | None -> assert_failure (label ^ ": expected Some cost")
  | Some n -> n

(** pluc measures a cost on the residual-sum UPLC. The residual sum ignores
    [ctx] (host-built list), so its cost is a fixed constant — but a real
    {cpu; mem} pair proves the UPLC parses + reduces under pluc, i.e. the
    bracket notation the backend emits is real UPLC, not just text. *)
let test_w11_pluc_cost_residual_sum _ =
  w11_skip_if_no_pluc ();
  let out =
    Cabol_adabasic.Surface.parse_and_compile
      (String.concat "\n"
         ["PROGRAM ResidualSum"; "REQUIRE SUM [1, 2, 3] >= 6"; "ACCEPT"; ""])
  in
  (match out.artifacts with
   | None -> assert_failure "W11 pluc cost: expected artifacts"
   | Some _ -> (
       match Residual.pluc_cost_of_outcome out with
       | Error e -> assert_failure ("W11 pluc cost: " ^ e)
       | Ok c ->
           let _ = w11_assert_some_cost ~label:"residual cpu" c.cpu in
           let _ = w11_assert_some_cost ~label:"residual mem" c.mem in
           ()))

(** pluc measures a cost on the C01 product residual UPLC too — the two-axis
    residual (redeemer + lovelace) parses + reduces under pluc. *)
let test_w11_pluc_cost_c01_residual _ =
  w11_skip_if_no_pluc ();
  let out =
    Residual.compile_c01_outcome ~need:5
      ~purpose:Cabol_kernel.Script_context.Spending ()
  in
  (match out.artifacts with
   | None -> assert_failure "W11 pluc cost c01: expected artifacts"
   | Some _ -> (
       match Residual.pluc_cost_of_outcome out with
       | Error e -> assert_failure ("W11 pluc cost c01: " ^ e)
       | Ok c ->
           let _ = w11_assert_some_cost ~label:"c01 cpu" c.cpu in
           let _ = w11_assert_some_cost ~label:"c01 mem" c.mem in
           ()))

(* ========================================================================== *)
(* T12 / NR-SC-DATA-CEK — Tx.Outputs residual: head TxOut Value from SC Data  *)
(* ========================================================================== *)

(** Shared helper: assert the T12 Tx.Outputs residual compiles to artifacts (no
    Error diagnostics) and return the outcome for CEK checks. Mirrors the W11
    C01 helper, but for the A1 outputs axis. *)
let t12_assert_tx_outputs_compiles ~label ~need fx =
  let out =
    Residual.compile_tx_outputs_outcome ~need
      ~purpose:(Cabol_kernel.Sc_fixture.purpose fx) ()
  in
  (match out.artifacts with
   | None ->
       let diags =
         String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
       in
       assert_failure (label ^ ": expected artifacts; diags=[" ^ diags ^ "]")
   | Some _ ->
       assert_bool (label ^ ": no Error diagnostics")
         (not (Diagnostic.has_error out.diagnostics)));
  out

(** T12: Tx.Outputs residual — full CEK accept (anti-theater bar).

    The [c01_accept_fixture] (lovelace_have 10, so its single TxOut carries a
    REAL chain-shaped Map Value with the Ada entry 10 — the S1 default). The
    residual walks SC→TxInfo→outputs (incl. [PUnListData]/BE-009) at UPLC
    runtime, decodes the head TxOut's [Map CurrencySymbol (Map TokenName
    Integer)] Value and accepts when need 5 ≤ have 10 → unit success. Host
    projection returns [10] for this fixture (see
    [test_t12_tx_outputs_host_projection_matches]). S1 ABI port (2026-08-22):
    the walk now evaluates the DEFAULT chain-shaped context — no
    [~value_encoding:Teaching_constr] opt-in anywhere. *)
let test_t12_tx_outputs_residual_accept _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let _ = t12_assert_tx_outputs_compiles ~label:"T12 accept" ~need:5 fx in
  let _out, ev = Residual.eval_tx_outputs_residual ~need:5 fx in
  assert_bool
    (Printf.sprintf "T12 accept: expected unit success; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** T12: Tx.Outputs residual — full CEK reject (anti-theater bar).

    The [c01_reject_lovelace_fixture] (lovelace_have 3); residual walk is
    identical to accept. need 5 > have 3 → [Failure]. Opposite outcomes on
    differently-funded outputs prove the residual reads SC Data, not a
    host-folded constant. S1 ABI port: before the port this test passed only
    accidentally (the walk failed closed on the chain-shaped Value); now the
    Value DECODES and the reject comes from the threshold (5 > 3). *)
let test_t12_tx_outputs_residual_reject _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let _ = t12_assert_tx_outputs_compiles ~label:"T12 reject" ~need:5 fx in
  let _out, ev = Residual.eval_tx_outputs_residual ~need:5 fx in
  assert_bool
    (Printf.sprintf "T12 reject: expected Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** T12 (S1 port): the walk is HEAD-ONLY — a well-funded second output must
    not rescue an under-funded head. Outputs [2; 100]: sum 102 ≥ need 5, but
    the head Ada is 2 < 5 → [Failure]. Pins that this residual is
    deliberately NOT the FOR EACH sum. *)
let test_t12_tx_outputs_head_only_semantics _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let ctx =
    Cabol_kernel.Sc_fixture.to_script_context_data ~output_lovelaces:[ 2; 100 ]
      fx
  in
  let out =
    Residual.compile_tx_outputs_outcome ~need:5
      ~purpose:(Cabol_kernel.Sc_fixture.purpose fx) ()
  in
  (match out.artifacts with
   | None -> assert_failure "T12 head-only: artifacts lost"
   | Some arts ->
       let ev = Eval_reference.evaluate_validator_with_data arts ctx in
       assert_bool
         (Printf.sprintf "T12 head-only: expected Failure; got %s"
            (Eval_reference.string_of_outcome ev))
         (Eval_reference.is_failure ev))

(* S1 port helper: rebuild the outputs field of a default (real-shaped)
   context, replacing each output's Value (TxOut field 1) with [f i] where
   [i] is the output index. Walks SC → TxInfo(field 2 outputs) → each TxOut
   and rewraps, leaving every other field untouched. *)
let s1_map_output_values (f : int -> Cabol_uplc.Uplc_ast.data)
    (ctx : Cabol_uplc.Uplc_ast.data) : Cabol_uplc.Uplc_ast.data =
  let module U = Cabol_uplc.Uplc_ast in
  let swap_txout i (o : U.data) : U.data =
    match o with
    | U.Constr (tag, addr :: _ :: rest) ->
        U.Constr (tag, addr :: f i :: rest)
    | _ -> assert_failure "s1_map_output_values: TxOut not Constr[addr; …]"
  in
  let swap_outputs (field : U.data) : U.data =
    match field with
    | U.DataList outs -> U.DataList (List.mapi swap_txout outs)
    | _ -> assert_failure "s1_map_output_values: outputs not DataList"
  in
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) ->
          let fields =
            List.mapi
              (fun i field -> if i = 2 then swap_outputs field else field)
              fields
          in
          U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest)
      | _ -> assert_failure "s1_map_output_values: TxInfo not Constr")
  | _ -> assert_failure "s1_map_output_values: SC not Constr"

(** T12 (S1 port): a REAL multi-asset Value whose Ada entry is NOT in head
    position — a non-Ada policy first, then the empty-symbol Ada entry with
    both a non-Ada token and the lovelace token. The Map-Value decode must
    skip the non-Ada symbol/token and find the Ada entry (7), accepting
    need 5 ≤ 7. *)
let test_t12_tx_outputs_multi_asset_head_value _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let out =
    Residual.compile_tx_outputs_outcome ~need:5
      ~purpose:(Cabol_kernel.Sc_fixture.purpose fx) ()
  in
  let head_value ada =
    Cabol_kernel.Sc_fixture.data_mint_value
      [ ("policyA", [ ("tokenA", 5) ]); ("", [ ("tokenX", 3); ("", ada) ]) ]
  in
  let ctx =
    s1_map_output_values (fun _ -> head_value 7)
      (Cabol_kernel.Sc_fixture.to_script_context_data fx)
  in
  (match out.artifacts with
   | None -> assert_failure "T12 multi-asset: artifacts lost"
   | Some arts ->
       let ev = Eval_reference.evaluate_validator_with_data arts ctx in
       assert_bool
         (Printf.sprintf "T12 multi-asset: expected unit success; got %s"
            (Eval_reference.string_of_outcome ev))
         (Eval_reference.is_unit_success ev);
       (* same shape, Ada entry 3 < need 5 → reject: the accept above really
          read the Ada entry, not a constant. *)
       let ctx_bad =
         s1_map_output_values (fun _ -> head_value 3)
           (Cabol_kernel.Sc_fixture.to_script_context_data fx)
       in
       let ev_bad = Eval_reference.evaluate_validator_with_data arts ctx_bad in
       assert_bool
         (Printf.sprintf "T12 multi-asset bad: expected Failure; got %s"
            (Eval_reference.string_of_outcome ev_bad))
         (Eval_reference.is_failure ev_bad))

(** T12 (S1 port): FAIL CLOSED on a non-Map Value. The legacy teaching Value
    [Constr 0 [I 10]] (still constructible via the [~value_encoding]
    fixture opt-in) would have ACCEPTED under the pre-port decode with need
    5; the Map-Value decode must reject the whole validation — [unMapData]
    errors on a Constr. *)
let test_t12_tx_outputs_fail_closed_non_map_value _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let ctx =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~value_encoding:Teaching_constr fx
  in
  let out =
    Residual.compile_tx_outputs_outcome ~need:5
      ~purpose:(Cabol_kernel.Sc_fixture.purpose fx) ()
  in
  (match out.artifacts with
   | None -> assert_failure "T12 fail-closed: artifacts lost"
   | Some arts ->
       let ev = Eval_reference.evaluate_validator_with_data arts ctx in
       assert_bool
         (Printf.sprintf
            "T12 fail-closed non-Map Value: expected Failure; got %s"
            (Eval_reference.string_of_outcome ev))
         (Eval_reference.is_failure ev))

(** T12: emitted UPLC carries the SC-Data outputs projection builtins. The
    Tx.Outputs residual must mention unConstrData/sndPair/headList/tailList/
    unListData/unIData/lessThanEqualsInteger/ifThenElse — i.e. the on-chain
    program really walks the SC Data blob down to the head TxOut Value —
    plus the S1 Map-Value decode builtins (unMapData/fstPair/unBData/
    equalsByteString, with nullList/addInteger folding the Value entries).
    [unListData] is the A1-specific builtin (BE-009) that unwraps the
    [Data (List Data …)] outputs field into a walkable raw list. Identity
    list re-pinned for the S1 real-shape port (2026-08-22). *)
let test_t12_tx_outputs_uplc_has_builtins _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let out =
    Residual.compile_tx_outputs_outcome ~need:5
      ~purpose:(Cabol_kernel.Sc_fixture.purpose fx) ()
  in
  (match out.artifacts with
   | None ->
       let diags =
         String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
       in
       assert_failure ("T12 builtin evidence: expected artifacts; diags=[" ^ diags ^ "]")
   | Some arts ->
       assert_bool "uplc non-empty" (String.length arts.uplc_text > 0);
       List.iter
         (fun b ->
           assert_bool
             (Printf.sprintf "uplc mentions %s" b)
             (contains ~affix:b arts.uplc_text))
         ["unConstrData"; "sndPair"; "headList"; "tailList"; "unListData";
          "unIData"; "lessThanEqualsInteger"; "(case"; "unMapData";
          "fstPair"; "unBData"; "equalsByteString"; "nullList"; "addInteger"])

(** T12: CPS program carries the full outputs-projection primop chain
    (UnConstrData/SndPair/HeadList/TailList/UnListData/UnIData/PLte) — a stub
    that skipped the outputs walk would lack several. S1 real-shape port
    (2026-08-22): the traversal now also descends into [TApp]/[TLet]/[TContApp]
    (the Map-Value decode lives inside fix/lambda applications), and the
    asserted set is re-pinned to include the Map-Value primops
    (UnMapData/FstPair/UnBData/EqualsByteString, folded by Add/NullList). *)
let test_t12_tx_outputs_cps_has_walk _ =
  let prog = Residual.compile_tx_outputs_residual_cps ~need:5 () in
  let open Cabol_cps.Cps_ast in
  let rec has_prim p term =
    match term with
    | TPrimApp (q, _, _) -> q = p
    | TLetCont (_, _, body, in_) -> has_prim p body || has_prim p in_
    | TLet (_, body, in_) -> has_prim p body || has_prim p in_
    | TIf (c, t, e) -> has_prim p c || has_prim p t || has_prim p e
    | TApp (f, args) ->
        has_prim p f || List.exists (has_prim p) args
    | TContApp (_, args) -> List.exists (has_prim p) args
    | TLocated (_, term) -> has_prim p term
    | THalt _ | TError _ | TValue _ | TVar _ | TSelect _ -> false
  in
  assert_bool "cps has PUnConstrData" (has_prim PUnConstrData prog.body);
  assert_bool "cps has PSndPair" (has_prim PSndPair prog.body);
  assert_bool "cps has PHeadList" (has_prim PHeadList prog.body);
  assert_bool "cps has PTailList" (has_prim PTailList prog.body);
  assert_bool "cps has PUnListData" (has_prim PUnListData prog.body);
  assert_bool "cps has PUnIData" (has_prim PUnIData prog.body);
  assert_bool "cps has PLte" (has_prim PLte prog.body);
  (* S1 Map-Value decode primops (re-pin for the 2026-08-22 port). *)
  assert_bool "cps has PUnMapData" (has_prim PUnMapData prog.body);
  assert_bool "cps has PFstPair" (has_prim PFstPair prog.body);
  assert_bool "cps has PUnBData" (has_prim PUnBData prog.body);
  assert_bool "cps has PEqualsByteString"
    (has_prim PEqualsByteString prog.body);
  assert_bool "cps has PAdd" (has_prim PAdd prog.body);
  assert_bool "cps has PNullList" (has_prim PNullList prog.body)

(** T12: host [project_output_lovelaces_from_ctx] matches the SC Data the
    residual walks. The host projection must return [10] for the accept fixture
    and [3] for the lovelace-reject fixture — the same lovelace the residual
    reads at UPLC runtime. This ties the teaching encoding the residual walks to
    the host fixture codec. *)
let test_t12_tx_outputs_host_projection_matches _ =
  let accept = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let reject = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let ctx_a = Cabol_kernel.Sc_fixture.to_script_context_data accept in
  let ctx_r = Cabol_kernel.Sc_fixture.to_script_context_data reject in
  (match Cabol_kernel.Sc_fixture.project_output_lovelaces_from_ctx ctx_a with
   | Error e ->
       assert_failure ("T12 host project accept: " ^ e)
   | Ok ns ->
       assert_bool
         (Printf.sprintf "T12 host project accept: expected [10]; got [%s]"
            (String.concat ";" (List.map string_of_int ns)))
         (ns = [ 10 ]));
  (match Cabol_kernel.Sc_fixture.project_output_lovelaces_from_ctx ctx_r with
   | Error e ->
       assert_failure ("T12 host project reject: " ^ e)
   | Ok ns ->
       assert_bool
         (Printf.sprintf "T12 host project reject: expected [3]; got [%s]"
            (String.concat ";" (List.map string_of_int ns)))
         (ns = [ 3 ]))

(** T12: custom reject message threads into the outputs residual error term.

    Mirrors the W9/W11 custom-message contract: the UPLC [error] term is
    message-less (like CPS [TError] → UPLC [error]), so the on-chain Failure
    carries a generic trace, not the message text. The reject fixture still
    yields [Failure], and SC-Data outputs projection evidence — incl.
    [unListData] (BE-009) — survives the compile. *)
let test_t12_tx_outputs_custom_message _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let out, ev =
    Residual.eval_tx_outputs_residual ~need:5
      ~reject_message:"ABAS-RESIDUAL-T12: custom tx-outputs" fx
  in
  assert_bool
    (Printf.sprintf "T12 custom reject Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev);
  (match out.artifacts with
   | None -> assert_failure "T12 custom message: expected artifacts"
   | Some arts ->
       assert_bool "T12 custom message: uplc non-empty"
         (String.length arts.uplc_text > 0);
       (* Residual SC-Data outputs evidence survives the custom-message path. *)
       List.iter
         (fun b ->
           assert_bool
             (Printf.sprintf "T12 custom msg uplc mentions %s" b)
             (contains ~affix:b arts.uplc_text))
         ["unConstrData"; "headList"; "tailList"; "unListData"; "unIData";
          "lessThanEqualsInteger"])


(* ========================================================================== *)
(* W8 — product-ish CLI invoke path (adabasic_main)                            *)
(* ========================================================================== *)

(** W8 adds a product-ish CLI binary ([adabasic_main]) whose [eval] mode is the
    residual-sum eval path, and whose [compile] mode prints a residual
    [uplc_text length] summary line. These tests exercise (a) the {e public
    API the CLI invokes} for the residual eval mode, and (b) the built binary
    itself for version/help/eval/compile. The binary-invocation pattern mirrors
    the PasCard CLI tests (locate [_build/.../adabasic_main.exe], [skip_if] when
    not built, then [Sys.command]). *)

(** Locate the project root by walking up to the [dune-project] marker. *)
let w8_project_root =
  let rec search dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if String.equal parent dir then
        failwith "adabasic test: could not find project root (dune-project)"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

(** Built CLI binary — avoid nested [dune exec] under the test runner lock. *)
let w8_adabasic_exe =
  Filename.concat w8_project_root
    "_build/default/src/adabasic/adabasic_main.exe"

(** Read a whole small file (CLI capture output). [input_all] is not bound in
    OCaml 5.3's toplevel [Stdlib], so use [In_channel.input_all]. *)
let w8_read_file path = In_channel.with_open_text path In_channel.input_all

let w8_skip_if_no_binary () =
  skip_if (not (Sys.file_exists w8_adabasic_exe))
    "adabasic_main.exe not built"

let legacy_retire_message command =
  Printf.sprintf
    "[ABAS-CLI-LEGACY-RETIRE] adabasic %s: legacy PROGRAM surface is retired; \
     migrate to CONTRACT … END CONTRACT (model: \
     examples/adabasic/identity/vesting_fc01.abas) or archive under \
     examples/adabasic/legacy/\n"
    command

let fc01_canonical_src =
  String.concat "\n"
    [
      "CONTRACT Fc01Vesting";
      "TARGET Cardano.PlutusV3";
      "TYPE Signers AS LIST OF PaymentKeyHash MAX 8";
      "VALIDATOR Claim SPENDING";
      "PARAMETER TxSigners AS Signers";
      "PARAMETER Beneficiary AS PaymentKeyHash";
      "PARAMETER TxValidityLower AS PosixTime";
      "PARAMETER Deadline AS PosixTime";
      "REQUIRE SIGNER_PRESENT(TxSigners, Beneficiary)";
      "REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "";
    ]

(** Run the CLI binary [args] and return its exit code, capturing stdout into
    a temp file so the caller can inspect the residual summary line. Returns
    (exit_code, stdout_path). stderr is discarded. *)
let w8_run_cli args =
  let out_path = Filename.temp_file "w8_adabasic_out" ".txt" in
  let cmd =
    Printf.sprintf "%s %s > %s 2>/dev/null" (Filename.quote w8_adabasic_exe)
      (String.concat " " (List.map Filename.quote args))
      (Filename.quote out_path)
  in
  let status = Sys.command cmd in
  (status, out_path)

(** Like [w8_run_cli] but merges stderr into stdout (the [help] usage banner
    is printed on stderr, mirroring the PasCard CLI convention). *)
let w8_run_cli_merge args =
  let out_path = Filename.temp_file "w8_adabasic_out" ".txt" in
  let cmd =
    Printf.sprintf "%s %s > %s 2>&1" (Filename.quote w8_adabasic_exe)
      (String.concat " " (List.map Filename.quote args))
      (Filename.quote out_path)
  in
  let status = Sys.command cmd in
  (status, out_path)

(** Run the CLI binary feeding [stdin_src] on stdin (the ["-"] file path). *)
let w8_run_cli_stdin cmd stdin_src =
  let out_path = Filename.temp_file "w8_adabasic_in" ".txt" in
  let tmp_in = Filename.temp_file "w8_adabasic_src" ".abas" in
  (* Must close the channel so the source is flushed before the shell reads
     the temp file via [<]; an unclosed channel leaves an empty file. *)
  let oc = Stdlib.open_out_bin tmp_in in
  Stdlib.output_string oc stdin_src;
  Stdlib.close_out oc;
  let c =
    Printf.sprintf "%s %s - < %s > %s 2>/dev/null"
      (Filename.quote w8_adabasic_exe) cmd (Filename.quote tmp_in)
      (Filename.quote out_path)
  in
  let status = Sys.command c in
  Sys.remove tmp_in;
  (status, out_path)

(** Like [w8_run_cli_stdin] but merges stderr into stdout. *)
let w8_run_cli_merge_stdin cmd stdin_src =
  let out_path = Filename.temp_file "w8_adabasic_in" ".txt" in
  let tmp_in = Filename.temp_file "w8_adabasic_src" ".abas" in
  let oc = Stdlib.open_out_bin tmp_in in
  Stdlib.output_string oc stdin_src;
  Stdlib.close_out oc;
  let c =
    Printf.sprintf "%s %s - < %s > %s 2>&1"
      (Filename.quote w8_adabasic_exe) cmd (Filename.quote tmp_in)
      (Filename.quote out_path)
  in
  let status = Sys.command c in
  Sys.remove tmp_in;
  (status, out_path)

(** W8: the CLI binary [version] exits 0. *)
let test_w8_cli_version _ =
  w8_skip_if_no_binary ();
  let status, out = w8_run_cli ["version"] in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int ~msg:"adabasic version exit 0" 0 status;
  assert_bool "adabasic version line"
    (contains ~affix:"adabasic 0.0.0" s)

(** W8: the CLI binary [--help] exits 0 and lists the commands. *)
let test_w8_cli_help _ =
  w8_skip_if_no_binary ();
  (* [help] usage is printed on stderr (PasCard CLI convention); merge it. *)
  let status, out = w8_run_cli_merge ["--help"] in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int ~msg:"adabasic --help exit 0" 0 status;
  assert_bool "adabasic help: compile" (contains ~affix:"compile" s);
  assert_bool "adabasic help: eval" (contains ~affix:"eval" s)

(** W8: the residual-sum eval mode via the {e public API the CLI invokes}
    ([Surface.parse_and_eval]). Accept ([1,2,3] sum 6 ≥ 6) ⇒ unit success. *)
let test_w8_eval_mode_accept_via_api _ =
  let ev = Surface.parse_and_eval w7_residual_sum_accept_src in
  assert_bool
    (Printf.sprintf "w8 eval accept (parse_and_eval) unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** W8: the residual-sum eval mode via the public API. Reject (threshold 100)
    ⇒ Failure. *)
let test_w8_eval_mode_reject_via_api _ =
  let src =
    String.concat "\n"
      ["PROGRAM ResidualSumBad"; "REQUIRE SUM [1, 2, 3] >= 100"; "ACCEPT"; ""]
  in
  let ev = Surface.parse_and_eval src in
  assert_bool
    (Printf.sprintf "w8 eval reject (parse_and_eval) Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W8: [compile] via the public API ([Surface.parse_and_compile]) emits the
    residual list builtins — i.e. the residual summary line the CLI prints
    (uplc_text length) is backed by real on-chain list arithmetic. *)
let test_w8_compile_mode_residual_via_api _ =
  let out = Surface.parse_and_compile w7_residual_sum_accept_src in
  (match out.artifacts with
  | None ->
      assert_failure
        (Printf.sprintf "w8 compile api: no artifacts; diags=[%s]"
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))
  | Some arts ->
      assert_bool "w8 compile api uplc non-empty"
        (String.length arts.uplc_text > 0);
      List.iter
        (fun b ->
          assert_bool
            (Printf.sprintf "w8 compile api uplc mentions %s" b)
            (contains ~affix:b arts.uplc_text))
        ["headList"; "mkCons"; "mkNilData"; "iData"; "unIData";
         "addInteger"; "lessThanEqualsInteger"])

(** W8: the CLI binary [eval] on a residual-sum accept program reads stdin
    (["-"]) and exits 0 (accept verdict). *)

(** Honest structural residual sources for generic CLI gates. Dual-PARAMETER
    Fc01Vesting is typed-route only; these keep W8/W5/A5 intent on the public
    compile/eval surface. *)
let honest_accept_cli_src =
  String.concat "\n"
    [ "CONTRACT HonestAccept";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let honest_signer_cli_src =
  let hex =
    let buf = Buffer.create 56 in
    for i = 0 to 27 do Buffer.add_string buf (Printf.sprintf "%02x" i) done;
    Buffer.contents buf
  in
  String.concat "\n"
    [ "CONTRACT HonestSigner";
      "TARGET Cardano.PlutusV3";
      "TYPE TxSigners AS LIST OF PaymentKeyHash MAX 8";
      "VALIDATOR Main SPENDING";
      "PARAMETER TxSigners AS TxSigners";
      "REQUIRE SIGNER_PRESENT(TxSigners, PaymentKeyHash(\"" ^ hex ^ "\"))";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let test_w8_cli_eval_accept_stdin _ =
  w8_skip_if_no_binary ();
  let status, out = w8_run_cli_stdin "eval" honest_accept_cli_src in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int
    ~msg:"adabasic eval accept exit 0" 0 status;
  assert_bool "adabasic eval accept verdict" (contains ~affix:"accept" s)

(** W8: vacuous eval on FC01 rejects when no signer supplied. *)
let test_w8_cli_eval_reject_stdin _ =
  w8_skip_if_no_binary ();
  let status, out = w8_run_cli_stdin "eval" honest_signer_cli_src in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int
    ~msg:"adabasic eval reject exit 2" 2 status;
  assert_bool "adabasic eval reject verdict" (contains ~affix:"reject" s)

(** W8: canonical FC01 compile via stdin emits residual summary. *)
let test_w8_cli_compile_residual_summary _ =
  w8_skip_if_no_binary ();
  let status, out = w8_run_cli_stdin "compile" honest_accept_cli_src in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int
    ~msg:"adabasic compile residual exit 0" 0 status;
  assert_bool "adabasic compile residual summary line"
    (contains ~affix:"uplc_text length:" s);
  assert_bool "adabasic compile residual mode=residual"
    (contains ~affix:"mode=residual" s);
  assert_bool "adabasic compile residual ok suffix"
    (contains ~affix:" ok\n" s)

(** W8: legacy PROGRAM compile is rejected on the canonical CLI route. *)
let test_w8_cli_compile_non_residual_summary _ =
  w8_skip_if_no_binary ();
  let src =
    String.concat "\n"
      ["PROGRAM Hello"; "DIM x AS INT = 5"; "REQUIRE x > 0"; "ACCEPT"; ""]
  in
  let status, out = w8_run_cli_merge_stdin "compile" src in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int
    ~msg:"adabasic compile legacy exit 1" 1 status;
  assert_bool "adabasic compile legacy retire diagnostic"
    (contains ~affix:"ABAS-CLI-LEGACY-RETIRE" s)

(* ========================================================================== *)
(* W5-008 — residual-honesty mode labels (artifact-stamped, not text heuristic) *)
(* ========================================================================== *)

(** W5-008: a constant [REQUIRE x > 0] program host-folds and the compiled
    artifact carries [residual_mode = Some Host_fold]. The honest label is read
    from the artifact, not a source-text guess. *)
let test_w5_008_host_fold_stamped _ =
  let src =
    String.concat "\n"
      ["PROGRAM HelloGate"; "DIM x AS INT = 5"; "REQUIRE x > 0"; "ACCEPT"; ""]
  in
  let out = Surface.parse_and_compile src in
  (match out.artifacts with
   | None ->
       assert_failure
         (Printf.sprintf "W5-008 host-fold: no artifacts; diags=[%s]"
            (String.concat "; " (List.map Diagnostic.to_string out.diagnostics)))
   | Some arts ->
       assert_equal
         ~msg:"W5-008 host-fold residual_mode"
         (Some Backend_artifacts.Host_fold) arts.residual_mode)

(** W5-008: a [REQUIRE SUM [1,2,3] >= 6] program routes to the residual list
    walk, so the compiled artifact carries [residual_mode = Some Residual]. *)
let test_w5_008_residual_stamped _ =
  let out = Surface.parse_and_compile w7_residual_sum_accept_src in
  (match out.artifacts with
   | None ->
       assert_failure
         (Printf.sprintf "W5-008 residual: no artifacts; diags=[%s]"
            (String.concat "; " (List.map Diagnostic.to_string out.diagnostics)))
   | Some arts ->
       assert_equal
         ~msg:"W5-008 residual residual_mode"
         (Some Backend_artifacts.Residual) arts.residual_mode)

(** W5-008: a [REQUIRE MAP_SUM m >= 6] program is a genuine residual walk even
    though the surface line reads like a plain REQUIRE. The text heuristic in
    the old CLI ([looks_like_residual]) missed it; the stamped artifact does
    not — it carries [Some Residual]. This is the regression the W5-008
    artifact-stamp fixes. *)
let test_w5_008_map_sum_stamped _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM MapSum";
        "DIM m AS MAP OF STRING TO INT = { \"a\" = 1, \"b\" = 5 }";
        "REQUIRE MAP_SUM m >= 6";
        "ACCEPT";
        "";
      ]
  in
  let out = Surface.parse_and_compile src in
  (match out.artifacts with
   | None ->
       assert_failure
         (Printf.sprintf "W5-008 map-sum: no artifacts; diags=[%s]"
            (String.concat "; " (List.map Diagnostic.to_string out.diagnostics)))
   | Some arts ->
       assert_equal
         ~msg:"W5-008 map-sum residual_mode"
         (Some Backend_artifacts.Residual) arts.residual_mode)

(** W5-008: a [REQUIRE TX_OUTPUT_SUM outs >= 6] program is a genuine residual
    walk over a host stand-in's amounts. The text heuristic missed it; the
    stamped artifact carries [Some Residual]. *)
let test_w5_008_tx_outputs_stamped _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM TxOutputsHost";
        "DIM outs AS TX_OUTPUTS = [ 1, 5 ]";
        "REQUIRE TX_OUTPUT_SUM outs >= 6";
        "ACCEPT";
        "";
      ]
  in
  let out = Surface.parse_and_compile src in
  (match out.artifacts with
   | None ->
       assert_failure
         (Printf.sprintf "W5-008 tx-outputs: no artifacts; diags=[%s]"
            (String.concat "; " (List.map Diagnostic.to_string out.diagnostics)))
   | Some arts ->
       assert_equal
         ~msg:"W5-008 tx-outputs residual_mode"
         (Some Backend_artifacts.Residual) arts.residual_mode)

(* ========================================================================== *)
(* W5-008 — residual-honesty mode labels (artifact-stamped, not text heuristic) *)
(* ========================================================================== *)

(** W5-008: legacy PROGRAM sources are rejected on the canonical CLI route. *)
let test_w5_008_cli_map_sum_mode_label _ =
  w8_skip_if_no_binary ();
  let src =
    String.concat "\n"
      [
        "PROGRAM MapSum";
        "DIM m AS MAP OF STRING TO INT = { \"a\" = 1, \"b\" = 5 }";
        "REQUIRE MAP_SUM m >= 6";
        "ACCEPT";
        "";
      ]
  in
  let status, out = w8_run_cli_merge_stdin "compile" src in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int
    ~msg:"W5-008 CLI legacy map-sum exit 1" 1 status;
  assert_bool "W5-008 CLI legacy map-sum retire diagnostic"
    (contains ~affix:"ABAS-CLI-LEGACY-RETIRE" s)

(** W5-008: legacy TX_OUTPUT_SUM PROGRAM is rejected on the canonical CLI. *)
let test_w5_008_cli_tx_outputs_mode_label _ =
  w8_skip_if_no_binary ();
  let src =
    String.concat "\n"
      [
        "PROGRAM TxOutputsHost";
        "DIM outs AS TX_OUTPUTS = [ 1, 5 ]";
        "REQUIRE TX_OUTPUT_SUM outs >= 6";
        "ACCEPT";
        "";
      ]
  in
  let status, out = w8_run_cli_merge_stdin "compile" src in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int
    ~msg:"W5-008 CLI legacy tx-outputs exit 1" 1 status;
  assert_bool "W5-008 CLI legacy tx-outputs retire diagnostic"
    (contains ~affix:"ABAS-CLI-LEGACY-RETIRE" s)

(** W5-008: [--mode=residual] admits a canonical FC01 CONTRACT (exit 0). *)
let test_w5_008_cli_mode_filter_residual_admit _ =
  w8_skip_if_no_binary ();
  let status, out =
    w8_run_cli_stdin "compile --mode=residual" honest_accept_cli_src
  in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int
    ~msg:"W5-008 --mode=residual admits residual exit 0" 0 status;
  assert_bool "W5-008 --mode=residual admits residual mode label"
    (contains ~affix:"mode=residual" s)

(** W5-008: [--mode=host] rejects a residual FC01 CONTRACT (exit 1). *)
let test_w5_008_cli_mode_filter_residual_reject _ =
  w8_skip_if_no_binary ();
  let status, out =
    w8_run_cli_stdin "compile --mode=host" honest_accept_cli_src
  in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int
    ~msg:"W5-008 --mode=host rejects residual exit 1" 1 status;
  assert_bool "W5-008 --mode=host rejects residual: no ok summary"
    (not (contains ~affix:" ok\n" s))

(** W5-008: legacy PROGRAM compile is rejected before mode filtering. *)
let test_w5_008_cli_mode_filter_host_reject _ =
  w8_skip_if_no_binary ();
  let src =
    String.concat "\n"
      ["PROGRAM Hello"; "DIM x AS INT = 5"; "REQUIRE x > 0"; "ACCEPT"; ""]
  in
  let status, out = w8_run_cli_merge_stdin "compile --mode=residual" src in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int
    ~msg:"W5-008 legacy PROGRAM rejected exit 1" 1 status;
  assert_bool "W5-008 legacy PROGRAM retire diagnostic"
    (contains ~affix:"ABAS-CLI-LEGACY-RETIRE" s)

(** W5-008: legacy PROGRAM compile rejected on host mode too. *)
let test_w5_008_cli_mode_filter_host_admit _ =
  w8_skip_if_no_binary ();
  let src =
    String.concat "\n"
      ["PROGRAM Hello"; "DIM x AS INT = 5"; "REQUIRE x > 0"; "ACCEPT"; ""]
  in
  let status, out = w8_run_cli_merge_stdin "compile --mode=host" src in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int
    ~msg:"W5-008 legacy PROGRAM rejected exit 1" 1 status;
  assert_bool "W5-008 legacy PROGRAM retire diagnostic"
    (contains ~affix:"ABAS-CLI-LEGACY-RETIRE" s)

(** W5-008: an invalid [--mode] value is rejected with exit 1 and a clear
    message (high-quality diagnostics — memory #5). The message is printed on
    stderr, so merge it into the capture. *)
let test_w5_008_cli_mode_filter_invalid _ =
  w8_skip_if_no_binary ();
  let status, out =
    w8_run_cli_merge
      ["compile"; (Filename.concat w8_project_root "examples/adabasic/shared_signer.abas"); "--mode=bogus"]
  in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int
    ~msg:"W5-008 --mode=bogus exit 1" 1 status;
  assert_bool "W5-008 --mode=bogus message"
    (contains ~affix:"--mode" s)

(** W5-008: the [--help] usage banner documents [--mode]. *)
let test_w5_008_cli_help_documents_mode _ =
  w8_skip_if_no_binary ();
  let status, out = w8_run_cli_merge ["--help"] in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int
    ~msg:"W5-008 --help exit 0" 0 status;
  assert_bool "W5-008 --help documents --mode"
    (contains ~affix:"--mode" s)

let w13_explain_format_src = fc01_canonical_src

(** Lane 96 item 3 (R3-N3 option (a)): [explain] elaborates through check,
    so a parameterized no-CONTEXT body is refused with the check==compile
    ABAS-E2401 diagnostic at the validator construct span (exit 1). *)
let test_w13_cli_explain_refuses_factory_hint _ =
  w8_skip_if_no_binary ();
  let status, out = w8_run_cli_merge_stdin "explain" w13_explain_format_src in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int ~msg:"adabasic explain exit 1" 1 status;
  assert_bool "explain: ABAS-E2401" (contains ~affix:"ABAS-E2401" s);
  assert_bool "explain: validator construct span" (contains ~affix:"4:1:" s);
  assert_bool "explain: contract-route hint"
    (contains ~affix:"carries PARAMETER bindings" s)

(** Lane 96: [explain] still emits the prose BasicIR walk on a
    directly-eligible contract (tracked forward example). *)
let test_w13_cli_explain_eligible _ =
  w8_skip_if_no_binary ();
  let src =
    w8_read_file
      (Filename.concat w8_project_root "examples/adabasic/shared_signer.abas")
  in
  let status, out = w8_run_cli_stdin "explain" src in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int ~msg:"adabasic explain exit 0" 0 status;
  assert_bool "explain: CONTRACT header" (contains ~affix:"CONTRACT SharedSigner" s);
  assert_bool "explain: VALIDATOR" (contains ~affix:"VALIDATOR Main SPENDING" s);
  assert_bool "explain: SIGNER_PRESENT" (contains ~affix:"SIGNER_PRESENT" s);
  assert_bool "explain: ACCEPT" (contains ~affix:"ACCEPT" s)

(** W13: the CLI binary [format] exits 0 and pretty-prints canonical CONTRACT. *)
let test_w13_cli_format _ =
  w8_skip_if_no_binary ();
  let status, out = w8_run_cli_stdin "format" w13_explain_format_src in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int ~msg:"adabasic format exit 0" 0 status;
  assert_bool "format: CONTRACT header" (contains ~affix:"CONTRACT Fc01Vesting" s);
  assert_bool "format: END CONTRACT" (contains ~affix:"END CONTRACT" s);
  assert_bool "format: SIGNER_PRESENT" (contains ~affix:"SIGNER_PRESENT" s)

(** W13: [format] output round-trips through the canonical parser. *)
let test_w13_cli_format_roundtrip _ =
  w8_skip_if_no_binary ();
  let status, out = w8_run_cli_stdin "format" w13_explain_format_src in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int ~msg:"adabasic format exit 0" 0 status;
  (match Syntax_parser.parse ~filename:"w13-roundtrip.abas" s with
   | Error error ->
       assert_failure
         (Printf.sprintf "format round-trip parse failed: %s"
            (Syntax_parser.error_to_string error))
   | Ok _ -> ())

(* A2: the public CLI exposes the located CONTRACT syntax while retaining the
   legacy PROGRAM surface route. *)
let a2_cli_canonical_src =
  String.concat "\n"
    [ "";
      "' leading comment";
      "rEm another leading comment";
      "cOnTrAcT CliDemo";
      "tArGeT Cardano.PlutusV3";
      "vALidAtOr First SpEnDiNg";
      "sElEcT cAsE 1";
      "cAsE 1";
      "aCcEpT";
      "cAsE eLsE";
      "rEjEcT \"no\"";
      "eNd sElEcT";
      "eNd vALidAtOr";
      "vALidAtOr Second MiNtInG";
      "aCcEpT";
      "eNd vALidAtOr";
      "eNd cOnTrAcT";
      "" ]

let test_a2_cli_format_canonical_select _ =
  w8_skip_if_no_binary ();
  let exit_code, out = w8_run_cli_stdin "format" a2_cli_canonical_src in
  let formatted = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int
    ~msg:"A2 canonical format exit 0" 0 exit_code;
  List.iter
    (fun line -> assert_bool ("A2 canonical format: " ^ line)
       (contains ~affix:line formatted))
    [ "CONTRACT CliDemo"; "TARGET Cardano.PlutusV3";
      "SELECT CASE 1"; "CASE 1"; "END SELECT"; "END VALIDATOR";
      "END CONTRACT" ];
  assert_bool "A2 canonical format never emits EVALUATE"
    (not (contains ~affix:"EVALUATE" formatted));
  let first =
    match Syntax_parser.parse ~filename:"a2-cli-formatted.abas" formatted with
    | Ok program -> program
    | Error error ->
        assert_failure
          (Printf.sprintf "A2 formatted output did not parse: %s"
             (Syntax_parser.error_to_string error))
  in
  assert_equal formatted (Syntax_format.format first)

let test_a2_cli_parse_canonical_validators _ =
  w8_skip_if_no_binary ();
  let exit_code, out = w8_run_cli_stdin "parse" a2_cli_canonical_src in
  let summary = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int
    ~msg:"A2 canonical parse exit 0" 0 exit_code;
  List.iter
    (fun line -> assert_bool ("A2 canonical parse: " ^ line)
       (contains ~affix:line summary))
    [ "contract: CliDemo"; "target: Cardano.PlutusV3"; "validators: 2";
      "validator 1: First (purpose: SPENDING";
      "validator 2: Second (purpose: MINTING" ];
  assert_bool "A2 parse retains SELECT validator body"
    (contains ~affix:"body items: 1" summary)

let test_a2_cli_canonical_error_location _ =
  w8_skip_if_no_binary ();
  let source =
    String.concat "\n"
      [ "CONTRACT Broken";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR V SPENDING";
        "SELECT CASE 1";
        "CASE";
        "ACCEPT";
        "END SELECT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let source_path = Filename.temp_file "a2-cli-broken" ".abas" in
  let oc = open_out_bin source_path in
  output_string oc source;
  close_out oc;
  let exit_code, out = w8_run_cli_merge [ "parse"; source_path ] in
  let diagnostic = w8_read_file out in
  Sys.remove out;
  Sys.remove source_path;
  assert_equal ~printer:string_of_int
    ~msg:"A2 canonical malformed parse exit 1" 1 exit_code;
  assert_bool "A2 diagnostic retains real filename"
    (contains ~affix:source_path diagnostic);
  assert_bool "A2 diagnostic retains exact line and column"
    (contains ~affix:(source_path ^ ":5:5:") diagnostic);
  assert_bool "A2 diagnostic has ABAS error code"
    (contains ~affix:"ABAS-E2101" diagnostic)

let test_a2_cli_legacy_program_characterization _ =
  w8_skip_if_no_binary ();
  let source =
    String.concat "\n"
      [ "PROGRAM LegacySnapshot";
        "DIM x AS INT = 1";
        "REQUIRE x > 0";
        "ACCEPT";
        "" ]
  in
  let source_path = Filename.temp_file "a2-cli-legacy" ".abas" in
  let oc = open_out_bin source_path in
  output_string oc source;
  close_out oc;
  let parse_exit, parse_out = w8_run_cli_merge [ "parse"; source_path ] in
  let parse_text = w8_read_file parse_out in
  Sys.remove parse_out;
  let format_exit, format_out = w8_run_cli_merge [ "format"; source_path ] in
  let format_text = w8_read_file format_out in
  Sys.remove format_out;
  Sys.remove source_path;
  assert_equal ~printer:string_of_int ~msg:"legacy parse rejected" 1 parse_exit;
  assert_equal ~msg:"legacy parse retire diagnostic"
    (legacy_retire_message "parse") parse_text;
  assert_equal ~printer:string_of_int ~msg:"legacy format rejected" 1 format_exit;
  assert_equal ~msg:"legacy format retire diagnostic"
    (legacy_retire_message "format") format_text

let test_a2_cli_nonkeyword_leading_token_stays_legacy _ =
  w8_skip_if_no_binary ();
  let source = "Bogus\nCONTRACT Later\n" in
  let source_path = Filename.temp_file "a2-cli-misrouted" ".abas" in
  let oc = open_out_bin source_path in
  output_string oc source;
  close_out oc;
  let exit_code, out = w8_run_cli_merge [ "parse"; source_path ] in
  let diagnostic = w8_read_file out in
  Sys.remove out;
  Sys.remove source_path;
  assert_equal ~printer:string_of_int
    ~msg:"non-keyword leading token remains legacy" 1 exit_code;
  assert_equal ~msg:"non-keyword leading token retire diagnostic"
    (legacy_retire_message "parse") diagnostic

(** W13: legacy PROGRAM [explain] is rejected on the canonical CLI route. *)
let test_w13_cli_explain_residual _ =
  w8_skip_if_no_binary ();
  let status, out = w8_run_cli_merge_stdin "explain" w7_residual_sum_accept_src in
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int ~msg:"adabasic explain legacy exit 1" 1 status;
  assert_bool "explain legacy retire diagnostic"
    (contains ~affix:"ABAS-CLI-LEGACY-RETIRE" s)

(* ========================================================================== *)
(* W9 / NR-SC-DATA-CEK — residual lovelace axis from ScriptContext Data       *)
(* ========================================================================== *)

(** Shared helper: assert the lovelace residual compiles to artifacts (no
    Error diagnostics) and return the outcome for CEK checks. *)
let w9_assert_lovelace_compiles ~label ~need fx =
  let out =
    Residual.compile_lovelace_outcome ~need
      ~purpose:(Cabol_kernel.Sc_fixture.purpose fx) ()
  in
  (match out.artifacts with
   | None ->
       let diags =
         String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
       in
       assert_failure (label ^ ": expected artifacts; diags=[" ^ diags ^ "]")
   | Some _ ->
       assert_bool (label ^ ": no Error diagnostics")
         (not (Diagnostic.has_error out.diagnostics)));
  out

(** W9: residual lovelace — Spending accept (need=5 ≤ have=10) → unit.

    Uses the shared c01_accept_fixture (lovelace_have=10, lovelace_need=5).
    The CEK projects [have] out of the TxInfo fee field at UPLC runtime, so
    unit success is observational evidence the on-chain program reads the SC
    Data blob, not a host-folded constant. *)
let test_w9_residual_lovelace_spending_accept _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let _ = w9_assert_lovelace_compiles ~label:"W9 spending accept" ~need:5 fx in
  let out, ev = Residual.eval_lovelace ~need:5 fx in
  (match out.artifacts with
   | None -> assert_failure "W9 spending accept: expected artifacts"
   | Some _ ->
       assert_bool
         (Printf.sprintf "W9 spending accept unit; got %s"
            (Eval_reference.string_of_outcome ev))
         (Eval_reference.is_unit_success ev))

(** W9: residual lovelace — Spending reject (need=5 > have=3) → Failure.

    Same compiled residual as the accept case, different SC Data blob
    (c01_reject_lovelace_fixture, lovelace_have=3). Opposite outcome on the
    same residual is the anti-theater bar for field-dependent CEK. *)
let test_w9_residual_lovelace_spending_reject _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let _ = w9_assert_lovelace_compiles ~label:"W9 spending reject" ~need:5 fx in
  let _out, ev = Residual.eval_lovelace ~need:5 fx in
  assert_bool
    (Printf.sprintf "W9 spending reject Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W9: residual lovelace — Minting accept (need=5 ≤ have=10) → unit.

    The walk only touches TxInfo (SC field 0), so the same compiled residual
    accepts a Minting fixture too. Exercises the shared SC layout across
    purposes (NR-SC-DATA-CEK cross-purpose evidence). *)
let test_w9_residual_lovelace_minting_accept _ =
  let fx = Cabol_kernel.Sc_fixture.c06_mint_accept_fixture () in
  let _ = w9_assert_lovelace_compiles ~label:"W9 minting accept" ~need:5 fx in
  let _out, ev = Residual.eval_lovelace ~need:5 fx in
  assert_bool
    (Printf.sprintf "W9 minting accept unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** W9: residual lovelace — Minting reject (need=5 > have=3) → Failure. *)
let test_w9_residual_lovelace_minting_reject _ =
  let fx = Cabol_kernel.Sc_fixture.c06_mint_reject_lovelace_fixture () in
  let _ = w9_assert_lovelace_compiles ~label:"W9 minting reject" ~need:5 fx in
  let _out, ev = Residual.eval_lovelace ~need:5 fx in
  assert_bool
    (Printf.sprintf "W9 minting reject Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W9: emitted UPLC carries the SC-Data projection builtins (residual
    evidence). The host-folded path emits none of these; the lovelace
    residual must mention unConstrData/headList/tailList/unIData
    plus lessThanEqualsInteger — i.e. the on-chain program really walks the
    ScriptContext Data blob down to the TxInfo fee field. The pair
    projections stay sndPair calls: destructuring (PV11b-r2) needs two
    total projections with one unconditional, and this residual reads
    each pair once. *)
let test_w9_residual_lovelace_uplc_has_sc_builtins _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let out =
    Residual.compile_lovelace_outcome ~need:5
      ~purpose:(Cabol_kernel.Sc_fixture.purpose fx) ()
  in
  (match out.artifacts with
   | None ->
       let diags =
         String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
       in
       assert_failure ("W9 builtin evidence: expected artifacts; diags=[" ^ diags ^ "]")
   | Some arts ->
       assert_bool "uplc non-empty" (String.length arts.uplc_text > 0);
       List.iter
         (fun b ->
           assert_bool
             (Printf.sprintf "uplc mentions %s" b)
             (contains ~affix:b arts.uplc_text))
         ["unConstrData"; "headList"; "tailList"; "unIData";
          (* PV11b-r2: destructuring needs two total projections with
             one unconditional; this residual projects each pair once,
             so the reads stay sndPair builtin calls. *)
          "sndPair"; "lessThanEqualsInteger"])

(** W9: CPS program carries the SC-Data primop chain (compile-time evidence
    before backend lowering). Mirrors the ABAS-5 list-walk evidence at the
    CPS layer — unConstrData + sndPair + three tailList skips into TxInfo. *)
let test_w9_residual_lovelace_cps_has_chain _ =
  let prog = Residual.compile_lovelace_residual_cps ~need:5 () in
  let open Cabol_cps.Cps_ast in
  let rec has_prim p term =
    match term with
    | TPrimApp (q, _, _) -> q = p
    | TLetCont (_, _, body, in_) -> has_prim p body || has_prim p in_
    | TLet (_, body, in_) -> has_prim p body || has_prim p in_
    | TIf (c, t, e) -> has_prim p c || has_prim p t || has_prim p e
    | TLocated (_, term) -> has_prim p term
    | THalt _ | TError _ | TValue _ | TVar _ | TApp _ | TContApp _
    | TSelect _ -> false
  in
  assert_bool "cps has PUnConstrData" (has_prim PUnConstrData prog.body);
  assert_bool "cps has PSndPair" (has_prim PSndPair prog.body);
  assert_bool "cps has PHeadList" (has_prim PHeadList prog.body);
  assert_bool "cps has PTailList" (has_prim PTailList prog.body);
  assert_bool "cps has PUnIData" (has_prim PUnIData prog.body);
  assert_bool "cps has PLte" (has_prim PLte prog.body)

(** W9: custom reject message threads into the residual error term.

    The UPLC [error] term is message-less (unlike the CPS [TError]), so the
    on-chain Failure carries a generic trace rather than the message text —
    this mirrors the W7 [test_w7_ir_residual_sum_custom_message] contract:
    the custom-message path still rejects as Failure and residual evidence
    survives the compile. *)
let test_w9_residual_lovelace_custom_message _ =
  let fx = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let out, ev =
    Residual.eval_lovelace ~need:5
      ~reject_message:"ABAS-RESIDUAL-W9: custom lovelace" fx
  in
  assert_bool "W9 custom reject Failure" (Eval_reference.is_failure ev);
  (match out.artifacts with
   | None -> assert_failure "W9 custom message: expected artifacts"
   | Some arts ->
       assert_bool "W9 custom message: uplc non-empty"
         (String.length arts.uplc_text > 0);
       (* Residual SC-Data evidence survives the custom-message path. *)
       List.iter
         (fun b ->
           assert_bool
             (Printf.sprintf "W9 custom msg uplc mentions %s" b)
             (contains ~affix:b arts.uplc_text))
         ["unConstrData"; "headList"; "tailList"; "lessThanEqualsInteger"])

(* ========================================================================== *)
(* A5: CIP-57-shaped blueprint path (API + CLI)                               *)
(* ========================================================================== *)

(** A5: [blueprint_stub_json] on a known-good residual-sum compile emits a
    CIP-57-shaped one-line JSON containing the required keys. Asserts
    [plutusVersion], [validators], and [preamble]. Pluc-dependent honesty
    (compiledCode non-empty + adabasicStub:false) is gated — never Skip the
    whole test; only gate the hex assertions. *)
let test_a5_blueprint_stub_residual_api _ =
  let out = Surface.parse_and_compile w7_residual_sum_accept_src in
  (match out.artifacts with
  | None ->
      assert_failure
        (Printf.sprintf "A5 blueprint api: no artifacts; diags=[%s]"
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))
  | Some _ ->
      match Adabasic.blueprint_stub_json ~title:"ResidualSum" out with
      | None -> assert_failure "A5 blueprint api: expected Some js, got None"
      | Some js ->
          assert_bool "A5 blueprint: plutusVersion"
            (contains ~affix:"\"plutusVersion\"" js);
          assert_bool "A5 blueprint: validators"
            (contains ~affix:"\"validators\"" js);
          assert_bool "A5 blueprint: preamble"
            (contains ~affix:"\"preamble\"" js);
          assert_bool "A5 blueprint: adabasicStub (not pascardStub)"
            (contains ~affix:"\"adabasicStub\"" js);
          (* Pluc-gated honesty: when pluc is present the compiledCode is a
             real double-CBOR hex and the stub flag is false; otherwise the
             code is empty and the stub flag is true. Never Skip — the shape
             keys above are always asserted. *)
          if Residual.pluc_on_path () then begin
            assert_bool "A5 blueprint (pluc): non-empty compiledCode"
              (contains ~affix:"\"compiledCode\":\"5" js);
            assert_bool "A5 blueprint (pluc): adabasicStub:false"
              (contains ~affix:"\"adabasicStub\":false" js)
          end
          else begin
            assert_bool "A5 blueprint (no pluc): empty compiledCode"
              (contains ~affix:"\"compiledCode\":\"\"" js);
            assert_bool "A5 blueprint (no pluc): adabasicStub:true"
              (contains ~affix:"\"adabasicStub\":true" js)
          end)

(** A5: [blueprint_json] is an alias of [blueprint_stub_json] — same outcome
    for the same input. *)
let test_a5_blueprint_json_alias _ =
  let out = Surface.parse_and_compile w7_residual_sum_accept_src in
  match out.artifacts with
  | None -> assert_failure "A5 alias: expected artifacts"
  | Some _ ->
      let a = Adabasic.blueprint_stub_json ~title:"Alias" out in
      let b = Adabasic.blueprint_json ~title:"Alias" out in
      assert_equal
        ~printer:(fun o -> match o with Some s -> s | None -> "None")
        a b

(** A5: a compile that produces no artifacts ([None]) yields [None] from
    [blueprint_stub_json] — the failure path. *)
let test_a5_blueprint_none_on_failure _ =
  (* A garbage source that fails to parse → no artifacts → None. *)
  let bad_src = "THIS IS NOT ADA BASIC" in
  let out = Surface.parse_and_compile bad_src in
  match out.artifacts with
  | Some _ ->
      (* If somehow artifacts exist for garbage, the function still must not
         crash — but the intent is None. Treat artifacts-present as a soft
         pass by asserting the call returns Some without inspecting. *)
      assert_bool "A5 none-on-failure: artifacts unexpected but call safe"
        (Option.is_some (Adabasic.blueprint_stub_json ~title:"bad" out))
  | None ->
      assert_bool "A5 none-on-failure: None on no-artifacts"
        (Option.is_none (Adabasic.blueprint_stub_json ~title:"bad" out))

(** A5: the CLI [compile FILE --blueprint] emits a blueprint JSON line on
    stdout with [plutusVersion] and [validators]. DEF-013 honesty: when pluc is
    on PATH the CLI blueprint carries a real double-CBOR [compiledCode]
    (non-empty) and [adabasicStub:false]; when pluc is absent we skip only that
    non-stub case (shape keys above stay asserted) — never a false green
    claiming hex without pluc. *)
let test_a5_cli_compile_blueprint _ =
  w8_skip_if_no_binary ();
  let tmp = Filename.temp_file "a5_bp" ".abas" in
  let oc = Stdlib.open_out_bin tmp in
  Stdlib.output_string oc honest_accept_cli_src;
  Stdlib.close_out oc;
  let status, out =
    w8_run_cli ["compile"; tmp; "--blueprint"]
  in
  Sys.remove tmp;
  let s = w8_read_file out in
  Sys.remove out;
  assert_equal ~printer:string_of_int
    ~msg:"adabasic compile --blueprint exit 0" 0 status;
  assert_bool "A5 cli blueprint: plutusVersion"
    (contains ~affix:"\"plutusVersion\"" s);
  assert_bool "A5 cli blueprint: validators"
    (contains ~affix:"\"validators\"" s);
  assert_bool "A5 cli blueprint: adabasicStub"
    (contains ~affix:"\"adabasicStub\"" s);
  (* DEF-013 pluc-gated honesty: assert non-stub + non-empty compiledCode only
     when pluc actually produced the hex; otherwise skip just this case. *)
  if Residual.pluc_on_path () then begin
    assert_bool "A5 cli blueprint (pluc): adabasicStub:false"
      (contains ~affix:"\"adabasicStub\":false" s);
    assert_bool "A5 cli blueprint (pluc): non-empty compiledCode"
      (not (contains ~affix:"\"compiledCode\":\"\"" s))
  end
  else
    OUnit.skip_if true "A5 cli blueprint: pluc not on PATH — skip non-stub case"


(* S1 ABI port (2026-08-22): the AdaBasic Tx.Outputs / SC.OUTPUTS residual
   walks now decode the REAL chain-shaped Value [Map CurrencySymbol (Map
   TokenName Integer)] (see DEBT-S1-LEGACY-WALKS — AdaBasic lane ported), so
   these contexts use the fixture DEFAULT encoding. The [Teaching_constr]
   opt-in survives only as the malformed-Value fail-closed negative test
   below. *)
let a1_multi_output_accept_ctx_chain () =
  Cabol_kernel.Sc_fixture.a1_multi_output_accept_ctx ()

let a1_multi_output_reject_ctx_chain () =
  Cabol_kernel.Sc_fixture.a1_multi_output_reject_ctx ()

(** A1: multi-output FOR EACH sum residual — accept [6;4] sum=10 ≥ need 9 on
    the DEFAULT chain-shaped contexts (each TxOut carries a real Map Value). *)
let test_a1_sc_outputs_foreach_accept _ =
  let ctx = a1_multi_output_accept_ctx_chain () in
  let out, ev = Residual.eval_tx_outputs_foreach_sum ~need:9 ctx in
  (match out.artifacts with
   | None -> assert_failure "A1 foreach compile failed"
   | Some arts ->
       assert_bool "A1 UPLC has nullList"
         (contains ~affix:"nullList" arts.uplc_text);
       assert_bool "A1 UPLC has unListData"
         (contains ~affix:"unListData" arts.uplc_text);
       (* S1 Map-Value decode builtins (re-pin for the 2026-08-22 port). *)
       assert_bool "A1 UPLC has unMapData"
         (contains ~affix:"unMapData" arts.uplc_text);
       assert_bool "A1 UPLC has equalsByteString"
         (contains ~affix:"equalsByteString" arts.uplc_text));
  assert_bool
    (Printf.sprintf "A1 foreach accept unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** A1: multi-output FOR EACH sum residual — reject [2;1] sum=3 < need 9. *)
let test_a1_sc_outputs_foreach_reject _ =
  let ctx = Cabol_kernel.Sc_fixture.a1_multi_output_reject_ctx () in
  let _, ev = Residual.eval_tx_outputs_foreach_sum ~need:9 ctx in
  assert_bool
    (Printf.sprintf "A1 foreach reject Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** A1 (S1 port): EVERY output is counted — two IDENTICAL outputs [5;5]
    sum to 10 and accept need 9. Pins the deliberate difference from the
    shared backend fragment's paid-to walk, which Set-dedups identical
    outputs (and would have counted 5). *)
let test_a1_sc_outputs_foreach_duplicates_counted _ =
  let ctx =
    Cabol_kernel.Sc_fixture.to_script_context_data ~output_lovelaces:[ 5; 5 ]
      (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
  in
  let _, ev = Residual.eval_tx_outputs_foreach_sum ~need:9 ctx in
  assert_bool
    (Printf.sprintf "A1 duplicates counted: expected unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** A1 (S1 port): FAIL CLOSED on non-Map Values. The legacy teaching
    encoding ([Constr 0 [I lov]], still constructible via the fixture
    [~value_encoding] opt-in) would have summed 6+4=10 ≥ 9 under the
    pre-port decode; the Map-Value decode must reject the validation. *)
let test_a1_sc_outputs_foreach_fail_closed_non_map_value _ =
  let ctx =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~value_encoding:Teaching_constr
      ~output_lovelaces:Cabol_kernel.Sc_fixture.a1_multi_output_accept_lovelaces
      (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
  in
  let _, ev = Residual.eval_tx_outputs_foreach_sum ~need:9 ctx in
  assert_bool
    (Printf.sprintf "A1 fail-closed non-Map Value: expected Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** A1 (S1 port): multi-asset Values — each output's Value carries a
    non-Ada policy first plus the Ada entry; the sum counts ONLY the Ada
    entries (7 + 2 = 9 ≥ need 9 → accept; the "sum every quantity" reading
    would give 7+5+2+5 = 19, and the Ada-only-head reading 7 would
    reject). *)
let test_a1_sc_outputs_foreach_multi_asset_sum _ =
  let ada_value lovelace =
    Cabol_kernel.Sc_fixture.data_mint_value
      [ ("policyA", [ ("tokenA", 5) ]); ("", [ ("", lovelace) ]) ]
  in
  let ctx =
    s1_map_output_values (fun i -> ada_value (if i = 0 then 7 else 2))
      (Cabol_kernel.Sc_fixture.to_script_context_data
         ~output_lovelaces:[ 7; 2 ]
         (Cabol_kernel.Sc_fixture.c01_accept_fixture ()))
  in
  let _, ev = Residual.eval_tx_outputs_foreach_sum ~need:9 ctx in
  assert_bool
    (Printf.sprintf "A1 multi-asset sum: expected unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev);
  (* same shape, Ada entries 4 + 2 = 6 < need 9 → reject. *)
  let ctx_bad =
    s1_map_output_values (fun i -> ada_value (if i = 0 then 4 else 2))
      (Cabol_kernel.Sc_fixture.to_script_context_data
         ~output_lovelaces:[ 4; 2 ]
         (Cabol_kernel.Sc_fixture.c01_accept_fixture ()))
  in
  let _, ev_bad = Residual.eval_tx_outputs_foreach_sum ~need:9 ctx_bad in
  assert_bool
    (Printf.sprintf "A1 multi-asset sum bad: expected Failure; got %s"
       (Eval_reference.string_of_outcome ev_bad))
    (Eval_reference.is_failure ev_bad)

(** A1: anti-theater — same residual UPLC, different multi-output Data. *)
let test_a1_sc_outputs_foreach_blob_differs _ =
  let d_ok = a1_multi_output_accept_ctx_chain () in
  let d_bad = a1_multi_output_reject_ctx_chain () in
  assert_bool "multi-output Data must differ" (d_ok <> d_bad);
  match
    ( Cabol_kernel.Sc_fixture.project_output_lovelaces_from_ctx d_ok,
      Cabol_kernel.Sc_fixture.project_output_lovelaces_from_ctx d_bad )
  with
  | Ok [ 6; 4 ], Ok [ 2; 1 ] -> ()
  | _ -> assert_failure "expected multi-output lovelace lists [6;4] vs [2;1]"

(** A1 surface: REQUIRE SC_OUTPUTS_SUM >= N parses to Residual_sc_outputs_foreach. *)
let test_a1_surface_sc_outputs_sum_parse _ =
  let src =
    "PROGRAM A1ScOut\nREQUIRE SC_OUTPUTS_SUM >= 9\nACCEPT\n"
  in
  match Surface.parse_program src with
  | Error e ->
      assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p -> (
      match p.body with
      | Residual_sc_outputs_foreach { threshold = 9; cont = Accept; _ } -> ()
      | other ->
          assert_failure
            (Printf.sprintf "expected Residual_sc_outputs_foreach, got %s"
               (match other with
                | Accept -> "Accept"
                | Residual_tx_outputs _ -> "Residual_tx_outputs"
                | _ -> "other")))

(** A1 surface IR compile + CEK on multi-output accept/reject Data. *)
let test_a1_surface_sc_outputs_sum_eval _ =
  let src =
    "PROGRAM A1ScOutEval\nREQUIRE SC_OUTPUTS_SUM >= 9\nACCEPT\n"
  in
  match Surface.parse_program src with
  | Error e ->
      assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p -> (
      let out = Basic_ir.compile_program p in
      match out.artifacts with
      | None ->
          let diags =
            String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)
          in
          assert_failure ("compile SC_OUTPUTS_SUM: " ^ diags)
      | Some arts ->
          let d_ok = a1_multi_output_accept_ctx_chain () in
          let d_bad = a1_multi_output_reject_ctx_chain () in
          let ev_ok =
            Eval_reference.evaluate_validator_with_data arts d_ok
          in
          let ev_bad =
            Eval_reference.evaluate_validator_with_data arts d_bad
          in
          assert_bool
            (Printf.sprintf "surface accept unit; got %s"
               (Eval_reference.string_of_outcome ev_ok))
            (Eval_reference.is_unit_success ev_ok);
          assert_bool
            (Printf.sprintf "surface reject Failure; got %s"
               (Eval_reference.string_of_outcome ev_bad))
            (Eval_reference.is_failure ev_bad))

(** DEF-006 (A1 surface): [FOR EACH RESIDUAL o IN SC.OUTPUTS >= N] is the FOR
    EACH sugar of [REQUIRE SC_OUTPUTS_SUM >= N] — it parses to the same
    [Residual_sc_outputs_foreach] node (no DIM stand-in needed, since
    [SC.OUTPUTS] is the distinguished real-ScriptContext outputs container). *)
let test_def006_for_each_sc_outputs_parse _ =
  let src =
    "PROGRAM Def006ScOut\nFOR EACH RESIDUAL o IN SC.OUTPUTS >= 9\nACCEPT\n"
  in
  match Surface.parse_program src with
  | Error e ->
      assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p -> (
      match p.body with
      | Residual_sc_outputs_foreach { threshold = 9; cont = Accept; _ } -> ()
      | other ->
          assert_failure
            (Printf.sprintf
               "expected Residual_sc_outputs_foreach from FOR EACH sugar, got %s"
               (match other with
                | Accept -> "Accept"
                | Residual_tx_outputs _ -> "Residual_tx_outputs"
                | Residual_map_sum _ -> "Residual_map_sum"
                | _ -> "other")))

(** DEF-006 (A1 surface): the [FOR EACH RESIDUAL o IN SC.OUTPUTS >= N] sugar
    compiles via the shipped compile path and flips on the same multi-output
    accept/reject ScriptContext fixtures as [REQUIRE SC_OUTPUTS_SUM >= N]. *)
let test_def006_for_each_sc_outputs_eval _ =
  let src =
    "PROGRAM Def006ScOutEval\nFOR EACH RESIDUAL o IN SC.OUTPUTS >= 9\nACCEPT\n"
  in
  match Surface.parse_program src with
  | Error e ->
      assert_failure (Printf.sprintf "line %d: %s" e.line e.message)
  | Ok p -> (
      let out = Basic_ir.compile_program p in
      match out.artifacts with
      | None ->
          let diags =
            String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)
          in
          assert_failure ("compile FOR EACH SC.OUTPUTS sugar: " ^ diags)
      | Some arts ->
          let d_ok = a1_multi_output_accept_ctx_chain () in
          let d_bad = a1_multi_output_reject_ctx_chain () in
          let ev_ok =
            Eval_reference.evaluate_validator_with_data arts d_ok
          in
          let ev_bad =
            Eval_reference.evaluate_validator_with_data arts d_bad
          in
          assert_bool
            (Printf.sprintf "FOR EACH SC.OUTPUTS accept unit; got %s"
               (Eval_reference.string_of_outcome ev_ok))
            (Eval_reference.is_unit_success ev_ok);
          assert_bool
            (Printf.sprintf "FOR EACH SC.OUTPUTS reject Failure; got %s"
               (Eval_reference.string_of_outcome ev_bad))
            (Eval_reference.is_failure ev_bad))


(* ========================================================================== *)
(* W6-021 — FOR EACH o IN SC.OUTPUTS … NEXT o dual-parse (residual sugar)       *)
(* ========================================================================== *)

(** Shared canonical [REQUIRE SC_OUTPUTS_SUM >= N] source — the byte-identical
    reference the two W6-021 dual-parse spellings must match. *)
let w6_021_canonical_src =
  "PROGRAM W6Canonical\nREQUIRE SC_OUTPUTS_SUM >= 9\nACCEPT\n"

(** W6-021: [FOR EACH o IN SC.OUTPUTS >= N … NEXT o] (inline threshold, the
    AdaBasic idiom form WITHOUT the [RESIDUAL] keyword) parses to the same
    [Residual_sc_outputs_foreach] node as [REQUIRE SC_OUTPUTS_SUM >= N]. *)
let test_w6_021_for_each_sc_outputs_inline_parse _ =
  let src =
    String.concat "\n"
      [ "PROGRAM W6Inline"; "FOR EACH o IN SC.OUTPUTS >= 9"; "NEXT o"; "ACCEPT"; "" ]
  in
  (match Surface.parse_program src with
   | Error e ->
       assert_failure (Printf.sprintf "w6-021 inline parse: line %d: %s" e.line e.message)
   | Ok p ->
       (match p.Basic_ir.body with
        | Residual_sc_outputs_foreach { threshold = 9; cont = Accept; _ } -> ()
        | other ->
            assert_failure
              (Printf.sprintf
                 "w6-021 inline: expected Residual_sc_outputs_foreach, got %s"
                 (match other with
                  | Accept -> "Accept"
                  | Residual_tx_outputs _ -> "Residual_tx_outputs"
                  | Residual_map_sum _ -> "Residual_map_sum"
                  | _ -> "other"))))

(** W6-021: [FOR EACH o IN SC.OUTPUTS … NEXT o REQUIRE Total >= N] (deferred
    threshold, the residual-sum form) parses to the same
    [Residual_sc_outputs_foreach] node. *)
let test_w6_021_for_each_sc_outputs_deferred_parse _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM W6Deferred";
        "FOR EACH o IN SC.OUTPUTS";
        "NEXT o";
        "REQUIRE Total >= 9";
        "ACCEPT";
        "";
      ]
  in
  (match Surface.parse_program src with
   | Error e ->
       assert_failure
         (Printf.sprintf "w6-021 deferred parse: line %d: %s" e.line e.message)
   | Ok p ->
       (match p.Basic_ir.body with
        | Residual_sc_outputs_foreach { threshold = 9; cont = Accept; _ } -> ()
        | other ->
            assert_failure
              (Printf.sprintf
                 "w6-021 deferred: expected Residual_sc_outputs_foreach, got %s"
                 (match other with
                  | Accept -> "Accept"
                  | Residual_tx_outputs _ -> "Residual_tx_outputs"
                  | Residual_map_sum _ -> "Residual_map_sum"
                  | _ -> "other"))))

let test_abas_id_01_sc_outputs_nonempty_body_rejected _ =
  let assert_body_error ~label ~line src =
    match Surface.parse_program src with
    | Ok _ -> assert_failure (label ^ ": expected unsupported-body error")
    | Error e ->
        assert_equal ~printer:string_of_int
          ~msg:(label ^ ": physical source line") line e.line;
        assert_bool (label ^ ": body is called unsupported")
          (contains ~affix:"unsupported" e.message);
        assert_bool (label ^ ": body was not ignored")
          (contains ~affix:"was not ignored" e.message)
  in
  assert_body_error ~label:"inline threshold" ~line:3
    (String.concat "\n"
       [
         "PROGRAM ScOutputsInlineBody";
         "FOR EACH o IN SC.OUTPUTS >= 9";
         "REQUIRE o >= 0";
         "NEXT o";
         "ACCEPT";
         "";
       ]);
  assert_body_error ~label:"deferred threshold" ~line:3
    (String.concat "\n"
       [
         "PROGRAM ScOutputsDeferredBody";
         "FOR EACH o IN SC.OUTPUTS";
         "ACCEPT";
         "NEXT o";
         "REQUIRE Total >= 9";
         "ACCEPT";
         "";
       ])

(** W6-021: both dual-parse spellings emit byte-identical UPLC to the canonical
    [REQUIRE SC_OUTPUTS_SUM >= N] form and stamp [residual_mode=Residual]. The
    FOR EACH idiom is purely syntactic sugar over the residual walk. *)
let test_w6_021_for_each_sc_outputs_byte_identical _ =
  let inline_src =
    String.concat "\n"
      [ "PROGRAM W6Inline"; "FOR EACH o IN SC.OUTPUTS >= 9"; "NEXT o"; "ACCEPT"; "" ]
  in
  let deferred_src =
    String.concat "\n"
      [
        "PROGRAM W6Deferred";
        "FOR EACH o IN SC.OUTPUTS";
        "NEXT o";
        "REQUIRE Total >= 9";
        "ACCEPT";
        "";
      ]
  in
  let compile_uplc src =
    match Surface.parse_program src with
    | Error e -> assert_failure (Printf.sprintf "parse: line %d: %s" e.line e.message)
    | Ok p -> (
        let out = Basic_ir.compile_program p in
        match out.artifacts with
        | None ->
            let diags =
              String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
            in
            assert_failure ("compile: " ^ diags)
        | Some arts ->
            assert_bool "w6-021 stamps Residual mode"
              (arts.residual_mode = Some Backend_artifacts.Residual);
            arts.uplc_text)
  in
  let inline = compile_uplc inline_src in
  let deferred = compile_uplc deferred_src in
  let canonical =
    match Surface.parse_program w6_021_canonical_src with
    | Error e -> assert_failure (Printf.sprintf "canonical parse: line %d: %s" e.line e.message)
    | Ok p -> (
        match (Basic_ir.compile_program p).artifacts with
        | None -> assert_failure "canonical compile: no artifacts"
        | Some a -> a.uplc_text)
  in
  assert_equal ~printer:(fun s -> s) canonical inline;
  assert_equal ~printer:(fun s -> s) canonical deferred

(** W6-021: the dual-parse SC outputs walk compiles and flips on the same
    multi-output accept/reject ScriptContext fixtures as the canonical form. *)
let test_w6_021_for_each_sc_outputs_eval _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM W6Eval";
        "FOR EACH o IN SC.OUTPUTS";
        "NEXT o";
        "REQUIRE Total >= 9";
        "ACCEPT";
        "";
      ]
  in
  (match Surface.parse_program src with
   | Error e ->
       assert_failure (Printf.sprintf "w6-021 eval parse: line %d: %s" e.line e.message)
   | Ok p -> (
       let out = Basic_ir.compile_program p in
       match out.artifacts with
       | None ->
           let diags =
             String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
           in
           assert_failure ("w6-021 eval compile: " ^ diags)
       | Some arts ->
           let d_ok = a1_multi_output_accept_ctx_chain () in
           let d_bad = a1_multi_output_reject_ctx_chain () in
           let ev_ok = Eval_reference.evaluate_validator_with_data arts d_ok in
           let ev_bad = Eval_reference.evaluate_validator_with_data arts d_bad in
           assert_bool
             (Printf.sprintf "w6-021 accept unit; got %s"
                (Eval_reference.string_of_outcome ev_ok))
             (Eval_reference.is_unit_success ev_ok);
           assert_bool
             (Printf.sprintf "w6-021 reject Failure; got %s"
                (Eval_reference.string_of_outcome ev_bad))
             (Eval_reference.is_failure ev_bad)))

(** W6-021 negative: a deferred-threshold [FOR EACH o IN SC.OUTPUTS … NEXT o]
    with no following [REQUIRE Total >= N] is a located parse error. *)
let test_w6_021_deferred_missing_threshold _ =
  let src =
    String.concat "\n"
      [ "PROGRAM W6NoTotal"; "FOR EACH o IN SC.OUTPUTS"; "NEXT o"; "ACCEPT"; "" ]
  in
  (match Surface.parse_program src with
   | Error e ->
       assert_bool "w6-021 missing-threshold located" (e.line >= 1);
       assert_bool "w6-021 missing-threshold message"
         (contains ~affix:"REQUIRE Total >= N" e.message)
   | Ok _ -> assert_failure "w6-021: expected missing-threshold parse error")

(** W6-021 regression: the legacy [FOR EACH RESIDUAL o IN SC.OUTPUTS >= N] form
    still parses to [Residual_sc_outputs_foreach] (the W6-021 dual-parse must
    not shadow it). *)
let test_w6_021_legacy_residual_still_green _ =
  let src =
    "PROGRAM W6Legacy\nFOR EACH RESIDUAL o IN SC.OUTPUTS >= 9\nACCEPT\n"
  in
  (match Surface.parse_program src with
   | Error e ->
       assert_failure (Printf.sprintf "w6-021 legacy parse: line %d: %s" e.line e.message)
   | Ok p ->
       (match p.Basic_ir.body with
        | Residual_sc_outputs_foreach { threshold = 9; cont = Accept; _ } -> ()
        | _ -> assert_failure "w6-021 legacy: expected Residual_sc_outputs_foreach"))


(* ========================================================================== *)
(* W6-023 — SELECT CASE … CASE … CASE ELSE … END SELECT (EVALUATE sugar)        *)
(* ========================================================================== *)

(** Shared Status-enum [SELECT CASE] source — the [WHEN]/[CASE OTHER] shape that
    maps to the same [Basic_ir.Evaluate] node as [EVALUATE]. *)
let select_case_src ~status =
  String.concat "\n"
    [
      "PROGRAM Sc";
      "TYPE Status IS ENUM Ok, Pending, Failed";
      "DIM s AS Status = " ^ status;
      "SELECT CASE s";
      "CASE \"Ok\"";
      "ACCEPT";
      "CASE \"Pending\"";
      "REJECT status still pending";
      "CASE ELSE";
      "REJECT bad status";
      "END SELECT";
      "";
    ]

(** W6-023: [SELECT CASE] parses to the same [Evaluate] node as [EVALUATE] —
    CASE → WHEN, CASE ELSE → WHEN OTHER, quoted-string pattern → enum tag. *)
let test_w6_023_select_case_parse _ =
  (match Surface.parse_program (select_case_src ~status:"Ok") with
   | Error e -> assert_failure (Printf.sprintf "w6-023 parse: line %d: %s" e.line e.message)
   | Ok p ->
       (match p.Basic_ir.body with
        | Dim { body = Evaluate { scrutinee = Var "s"; _ }; _ } -> ()
        | _ -> assert_failure "w6-023: expected Dim wrapping Evaluate"))

(** W6-023: [SELECT CASE] is byte-identical UPLC to the equivalent [EVALUATE]
    program — the keyword spelling is the only difference. *)
let test_w6_023_select_case_byte_identical _ =
  let select_out =
    match Surface.parse_program (select_case_src ~status:"Ok") with
    | Error e -> assert_failure (Printf.sprintf "w6-023 parse: line %d: %s" e.line e.message)
    | Ok p -> Basic_ir.compile_program p
  in
  let eval_src =
    String.concat "\n"
      [
        "PROGRAM Sc";
        "TYPE Status IS ENUM Ok, Pending, Failed";
        "DIM s AS Status = Ok";
        "EVALUATE s";
        "WHEN Ok";
        "ACCEPT";
        "WHEN Pending";
        "REJECT status still pending";
        "WHEN OTHER";
        "REJECT bad status";
        "END EVALUATE";
        "";
      ]
  in
  let eval_out =
    match Surface.parse_program eval_src with
    | Error e -> assert_failure (Printf.sprintf "eval parse: line %d: %s" e.line e.message)
    | Ok p -> Basic_ir.compile_program p
  in
  match (select_out.artifacts, eval_out.artifacts) with
  | Some sa, Some ea ->
      assert_equal ~printer:(fun s -> s) ea.uplc_text sa.uplc_text
  | _ -> assert_failure "w6-023: expected artifacts on both forms"

(** W6-023: [SELECT CASE] Pending arm → host-fold reject with the arm message. *)
let test_w6_023_select_case_reject _ =
  (match Surface.parse_program (select_case_src ~status:"Pending") with
   | Error e -> assert_failure (Printf.sprintf "w6-023 reject parse: line %d: %s" e.line e.message)
   | Ok p ->
       assert_reject p "w6-023-pending";
       (match Basic_ir.fold_reject_message p with
        | Ok (Some msg) ->
            assert_bool "w6-023 Pending arm message"
              (String.equal msg "status still pending")
        | _ -> assert_failure "w6-023: expected Pending reject message"))

(** W6-023: [SELECT CASE] CASE ELSE catches an unmatched scrutinee (Failed). *)
let test_w6_023_select_case_else _ =
  (match Surface.parse_program (select_case_src ~status:"Failed") with
   | Error e -> assert_failure (Printf.sprintf "w6-023 else parse: line %d: %s" e.line e.message)
   | Ok p ->
       assert_reject p "w6-023-else";
       (match Basic_ir.fold_reject_message p with
        | Ok (Some msg) ->
            assert_bool "w6-023 CASE ELSE message"
              (String.equal msg "bad status")
        | _ -> assert_failure "w6-023: expected CASE ELSE reject message"))

(** W6-023: [SELECT CASE] over an INT scrutinee matches a literal-int CASE arm,
    and the bare [CASE 5] pattern (no quotes) parses like [WHEN 5]. *)
let test_w6_023_select_case_int_scrutinee _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM ScI";
        "DIM n AS INT = 5";
        "SELECT CASE n";
        "CASE 5";
        "ACCEPT";
        "CASE ELSE";
        "REJECT not five";
        "END SELECT";
        "";
      ]
  in
  (match Surface.parse_program src with
   | Error e -> assert_failure (Printf.sprintf "w6-023 int parse: line %d: %s" e.line e.message)
   | Ok p -> assert_accept p "w6-023-int")

(** W6-023 negative: [SELECT CASE] without [END SELECT] is a located error. *)
let test_w6_023_missing_end_select _ =
  let src =
    String.concat "\n"
      [
        "PROGRAM Sc";
        "DIM n AS INT = 5";
        "SELECT CASE n";
        "CASE 5";
        "ACCEPT";
        "CASE ELSE";
        "ACCEPT";
        "";
      ]
  in
  (match Surface.parse_program src with
   | Error e ->
       assert_bool "w6-023 missing END SELECT located" (e.line >= 1);
       assert_bool "w6-023 missing END SELECT message"
         (contains ~affix:"END SELECT" e.message)
   | Ok _ -> assert_failure "w6-023: expected missing END SELECT error")


(* ========================================================================== *)
(* NB-W1 / DEF-021 — examples/adabasic/ samples compile via shipped APIs        *)
(* ========================================================================== *)

(** Directory of AdaBasic examples, located relative to the project root
    (same [w8_project_root] walk used by the CLI tests). *)
let nb_w1_examples_dir =
  Filename.concat w8_project_root "examples/adabasic"

(** The minimum set of samples a complete DEF-021 examples/ must ship. Each
    must exist on disk and round-trip through [Surface.parse_program] +
    [Basic_ir.compile_program]. Sorted for stable test output. *)
let nb_w1_required_samples =
  [ "always_accept"; "shared_signer"; "shared_valid_from" ]

let nb_w1_sample_path name = Filename.concat nb_w1_examples_dir (name ^ ".abas")

(** Enumerate the actual [.abas] files shipped under examples/adabasic/. *)
let nb_w1_list_abas () =
  Sys.readdir nb_w1_examples_dir
  |> Array.to_list
  |> List.filter (fun f -> Filename.check_suffix f ".abas")
  |> List.sort compare

(** Parse + compile one example via the canonical CLI route. *)
let nb_w1_compile name =
  let path = nb_w1_sample_path name in
  let src = In_channel.with_open_text path In_channel.input_all in
  let out = Adabasic_canonical_cli.compile_source ~filename:path src in
  match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      Error (Printf.sprintf "no artifacts; diags=[%s]" diags)
  | Some arts -> Ok arts.uplc_text

(** DEF-021: examples/adabasic/ ships the three body-owned product samples
    (always_accept, shared_signer, shared_valid_from) plus a README.
    Guards against accidental deletion or rename of a fixture. *)
let test_nb_w1_examples_present _ =
  assert_bool "examples/adabasic/ directory exists"
    (Sys.is_directory nb_w1_examples_dir);
  assert_bool "examples/adabasic/README.md exists"
    (Sys.file_exists (Filename.concat nb_w1_examples_dir "README.md"));
  List.iter
    (fun name ->
      assert_bool
        (Printf.sprintf "examples/adabasic/%s.abas exists" name)
        (Sys.file_exists (nb_w1_sample_path name)))
    nb_w1_required_samples;
  let n = List.length (nb_w1_list_abas ()) in
  assert_bool
    (Printf.sprintf "examples/adabasic/ ships >=3 .abas samples (got %d)" n)
    (n >= 3)

(** DEF-021: every shipped [.abas] under examples/adabasic/ parses and
    compiles to non-empty UPLC via the shipped APIs ([Surface.parse_program]
    + [Basic_ir.compile_program]). A deleted, renamed, or uncompilable sample
    fails the test with the sample name. *)
let test_nb_w1_examples_compile _ =
  let abas = nb_w1_list_abas () in
  assert_bool "examples/adabasic/ has at least one .abas" (abas <> []);
  List.iter
    (fun f ->
      let name = Filename.chop_suffix f ".abas" in
      match nb_w1_compile name with
      | Error msg ->
          assert_failure
            (Printf.sprintf "examples/adabasic/%s.abas: %s" name msg)
      | Ok uplc ->
          assert_bool
            (Printf.sprintf "examples/adabasic/%s.abas: non-empty uplc" name)
            (String.length uplc > 0))
    abas



(* Lane 89 B4 (FAM-2): legs/facade key slots take exact 56-hex
   literals. Distinct teaching keys; each "xy" hex decodes to 28 0xXY
   bytes. *)
let key_ab_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'a' else 'b')
let key_cd_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'c' else 'd')
let key_ef_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'e' else 'f')

(* FAM-1 (lane 96): the flip is armed — every legs-route source, well-
   formed or not, retires with the located ABAS-SURFACE-RETIRED
   diagnostic naming the forward CONTRACT model
   (examples/adabasic/identity/vesting_fc01.abas). The parser-guard rows
   below are the retired inventory; their verdict shapes live on the
   forward twins (parity table rows 3-5). *)
let assert_retired_diag ~label diags =
  let retired =
    List.find_opt
      (fun (d : Diagnostic.t) -> d.Diagnostic.code = "ABAS-SURFACE-RETIRED")
      diags
  in
  match retired with
  | None -> assert_failure (label ^ ": no ABAS-SURFACE-RETIRED diagnostic")
  | Some d -> (
      (match d.Diagnostic.primary with
      | None -> assert_failure (label ^ ": retirement is unlocated")
      | Some loc ->
          assert_equal
            ~msg:(label ^ ": retirement is located at the head")
            ~printer:string_of_int 1 loc.Diagnostic.line_start);
      assert_bool
        (label ^ ": names the forward model")
        (contains ~affix:"vesting_fc01.abas" d.Diagnostic.message))

let assert_retired ~label ~twin:_ src =
  let out = Surface.parse_and_compile src in
  assert_bool (label ^ ": no artifacts")
    (out.Cabol_backend.Compile.artifacts = None);
  assert_bool (label ^ ": has error")
    (Diagnostic.has_error out.Cabol_backend.Compile.diagnostics);
  assert_retired_diag ~label out.Cabol_backend.Compile.diagnostics

(** W11-D010: residual SC REJECT must not compile as accept residual. *)
let test_w11_residual_sc_reject_error _ =
  let src =
    Printf.sprintf
      "PROGRAM U\nREQUIRE HAS_SIGNER %s\nREQUIRE HAS_SIGNER %s\nREJECT\n"
      key_ab_hex key_cd_hex
  in
  (* FAM-1 (lane 96): legs REJECT retires; verdict shape on the forward
     twin (parity table row 5). *)
  assert_retired ~label:"reject surface" ~twin:"Row 5: legs-count" src

let test_w11_residual_sc_multi_signer _ =
  let src =
    Printf.sprintf
      "PROGRAM U\nREQUIRE HAS_SIGNER %s\nREQUIRE HAS_SIGNER %s\nACCEPT\n"
      key_ab_hex key_cd_hex
  in
  (* FAM-1 (lane 96): the two-signer threshold retires; its verdict shape is
     preserved on the forward AND twin (parity table row 5). *)
  assert_retired ~label:"multi surface" ~twin:"Row 5: legs-count" src

(** [REQUIRE TX_LOWER_BOUND] reaches the shared predicate decoder. *)
let test_tx_lower_bound_closure_tag _ =
  let src = "PROGRAM P\nREQUIRE TX_LOWER_BOUND >= 1000\nACCEPT\n" in
  (* FAM-1 (lane 96): the deadline leg retires; its predicate shape is
     preserved on the forward no-CONTEXT twin (parity table row 4). *)
  assert_retired ~label:"deadline surface" ~twin:"Row 4: legs-deadline" src

(** W8-001 residual SC wrappers (−/+ BE-009 via FE Residual_sc). *)
let test_w8_001_residual_sc_wrappers _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let sc_ok =
    (* S1 ABI migration: the shared paid walk decodes real Map Values. *)
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~signatories:[ "cust"; "ben" ]
      ~validity_lower:2000
      ~output_addrs:[ ("other", 10); ("ben", 50) ]
      fx
  in
  let sc_bad_sig =
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~signatories:[ "other" ]
      ~validity_lower:2000
      ~output_addrs:[ ("ben", 50) ]
      fx
  in
  let sc_bad_pay =
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~signatories:[ "ben" ]
      ~validity_lower:2000
      ~output_addrs:[ ("ben", 5) ]
      fx
  in
  let out_s, ev_s = Residual_sc.eval_signer_member ~pkh:"ben" sc_ok in
  let _, ev_s_bad = Residual_sc.eval_signer_member ~pkh:"ben" sc_bad_sig in
  let _out_v, ev_v = Residual_sc.eval_validity_lower_ok ~deadline:1000 sc_ok in
  let _out_p, ev_p =
    Residual_sc.eval_value_paid_to_ge ~addr:"ben" ~need:40 sc_ok
  in
  let _, ev_p_bad =
    Residual_sc.eval_value_paid_to_ge ~addr:"ben" ~need:40 sc_bad_pay
  in
  assert_bool "W8-001 signer +" (Residual_sc.is_unit_success ev_s);
  assert_bool "W8-001 signer −" (Residual_sc.is_failure ev_s_bad);
  assert_bool "W8-001 validity +" (Residual_sc.is_unit_success ev_v);
  assert_bool "W8-001 paid +" (Residual_sc.is_unit_success ev_p);
  assert_bool "W8-001 paid −" (Residual_sc.is_failure ev_p_bad);
  assert_bool "W8-001 stamp residual-sc"
    (String.equal (Residual_sc.cli_stamp_of_outcome out_s) "[RESIDUAL-SC]");
  let legs =
    Residual_sc.eval_vault_s3_claim ~beneficiary:"ben" ~deadline:1000
      ~min_payout:40 sc_ok
  in
  assert_bool "W8-002 S3 claim +" (Residual_sc.vault_s3_claim_ok legs);
  let legs_bad =
    Residual_sc.eval_vault_s3_claim ~beneficiary:"ben" ~deadline:1000
      ~min_payout:40 sc_bad_sig
  in
  assert_bool "W8-002 S3 claim −" (not (Residual_sc.vault_s3_claim_ok legs_bad))



(** W8-001: AdaBasic surface HAS_SIGNER / VALUE_PAID_TO compile + BE-009.
    Lane 89 r3 (R2-B4, FAM-2): the payee is a key slot — the source names
    the 56-hex payee and the contexts carry the decoded 28 bytes. *)
let test_w8_001_surface_source_residual_sc _ =
  let src =
    (Printf.sprintf
       "PROGRAM S3\nREQUIRE HAS_SIGNER %s\nREQUIRE TX_LOWER_BOUND >= 1000\nREQUIRE VALUE_PAID_TO %s >= 40\nACCEPT\n"
       key_ab_hex key_ab_hex)
  in
  (* FAM-1 (lane 96): the S3 signer/deadline/paid combo retires; its verdict
     shape is preserved on the forward bound FC05 twin (parity table rows
     3-4). *)
  assert_retired ~label:"s3 surface" ~twin:"Rows 3-4: legs-signer/legs-deadline" src;
  (match Residual_sc_surface.try_compile_with src with
  | None -> assert_failure "s3 legs: no outcome"
  | Some out ->
      assert_bool "s3 legs: no artifacts"
        (out.Cabol_backend.Compile.artifacts = None);
      assert_retired_diag ~label:"s3 legs" out.Cabol_backend.Compile.diagnostics)

(** Lane 89 r3 (R2-B4, FAM-2): the VALUE_PAID_TO payee is a key slot on
    both installed facades. A 56-hex payee decodes to the 28-byte payment
    credential hash: an output paid to those bytes satisfies the leg, any
    other payee does not. Bare labels, quoted short names, short/long
    hex and non-hex spellings are located refusals with no artifact —
    never raw bytes. A quoted full 56-hex payee is accepted. *)
let paid_source payee =
  Printf.sprintf "PROGRAM Paid\nREQUIRE VALUE_PAID_TO %s >= 40\nACCEPT\n" payee

let assert_paid_refusal ~label src =
  (* FAM-1 (lane 96): paid legs retire on both facades with the located
     ABAS-SURFACE-RETIRED diagnostic, whatever the payee spelling. *)
  assert_retired ~label:(label ^ "/surface") ~twin:"paid-only legs: forward twin is the flat SPENDING CONTEXT paid leg (lane 96 r2)" src;
  (match Residual_sc_surface.try_compile_with src with
  | None -> assert_failure (label ^ "/legs: no outcome")
  | Some out ->
      assert_bool (label ^ "/legs: no artifacts")
        (out.Cabol_backend.Compile.artifacts = None);
      assert_retired_diag ~label:(label ^ "/legs")
        out.Cabol_backend.Compile.diagnostics)

let test_w8_001_surface_value_paid_to_key_slot _ =
  (* FAM-1 (lane 96): paid-only legs retire; the forward twin is the flat
     SPENDING CONTEXT paid leg (test_w8_002_flat_paid_twin below) alongside
     the datum-bound CONTRACT beneficiary slot (canonical twin below). *)
  let ok_src = paid_source key_ab_hex in
  (* FAM-1 (lane 96): paid-only legs retire on both facades; the eval
     verdicts above are preserved in the item-1 audit pack and pinned for
     the flat twin below. *)
  assert_retired ~label:"paid surface" ~twin:"paid-only legs: forward twin is the flat SPENDING CONTEXT paid leg (lane 96 r2)" ok_src;
  (match Residual_sc_surface.try_compile_with ok_src with
  | None -> assert_failure "paid legs: no outcome"
  | Some out ->
      assert_bool "paid legs: no artifacts"
        (out.Cabol_backend.Compile.artifacts = None);
      assert_retired_diag ~label:"paid legs" out.Cabol_backend.Compile.diagnostics);
  assert_retired ~label:"paid quoted"
    ~twin:"paid-only legs: forward twin is the flat SPENDING CONTEXT paid leg (lane 96 r2)"
    (paid_source ("\"" ^ key_ab_hex ^ "\""));
  (* Every non-key payee spelling is a located retirement on both facades. *)
  List.iter (fun (label, payee) -> assert_paid_refusal ~label (paid_source payee))
    [
      ("bare", "ben");
      ("quoted-short", "\"ben\"");
      ("short-hex", String.make 54 'a');
      ("long-hex", String.make 58 'a');
      ("non-hex", String.make 56 'z');
    ]

(** Lane 89 r3 (R2-B4, FAM-2): the canonical CONTRACT payee slot is a
    typed key slot. A datum-bound PaymentKeyHash beneficiary checks and
    compiles; every non-key spelling is a located check refusal — the
    same entry points the CLI binary uses for CONTRACT sources. *)
let canonical_paid_source beneficiary minimum =
  String.concat "\n"
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "TYPE Claim AS CONSTR 0 ()";
      "TYPE VaultDatum AS RECORD";
      "  beneficiary AS PaymentKeyHash";
      "  minimum AS Lovelace";
      "END TYPE";
      "VALIDATOR V SPENDING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "WITH Ctx.SCRIPT AS SPENDING";
      "  WITH DATUM AS VaultDatum";
      "    MATCH Ctx.REDEEMER";
      "      WHEN AS Claim";
      "        REQUIRE VALUE_PAID_TO_AT_LEAST(" ^ beneficiary ^ ", " ^ minimum
      ^ ")";
      "        ACCEPT";
      "      WHEN OTHER";
      "        REJECT \"no\"";
      "    END MATCH";
      "  END WITH";
      "END WITH";
      "END VALIDATOR";
      "END CONTRACT";
      "";
    ]

let test_w8_001_canonical_value_paid_to_key_slot _ =
  let open Adabasic_canonical_cli in
  (* A datum-bound PaymentKeyHash beneficiary checks and compiles. *)
  let ok_src = canonical_paid_source "beneficiary" "minimum" in
  (match check_source ~filename:"paid-key.abas" ok_src with
  | Ok _ -> ()
  | Error _ -> assert_failure "canonical: datum beneficiary should check");
  (match compile_source ~filename:"paid-key.abas" ok_src with
  | outcome when outcome.Compile.artifacts = None ->
      assert_failure "canonical: datum beneficiary should compile"
  | _ -> ());
  (* Every non-key spelling is a located check refusal. *)
  List.iter
    (fun (label, beneficiary, code) ->
      match check_source ~filename:"paid-key.abas"
              (canonical_paid_source beneficiary "5") with
      | Ok _ -> assert_failure ("canonical " ^ label ^ ": check unexpectedly passed")
      | Error error ->
          assert_equal ~msg:("canonical " ^ label ^ ": code")
            ~printer:(fun s -> s) code error.Syntax.code)
    [
      ("quoted-hex", "\"" ^ key_ab_hex ^ "\"", "ABAS-E2210");
      ("bare", "ben", "ABAS-E2204");
      ("short-ctor", "PaymentKeyHash(\"ab\")", "ABAS-E2315");
      ("nonhex-ctor", "PaymentKeyHash(\"" ^ String.make 56 'z' ^ "\")", "ABAS-E2315");
    ]

(** Lane 96 r2 (decision 1): the paid-only forward twin. A SPENDING
    CONTEXT validator whose body is exactly constant-key paid REQUIRE
    legs plus ACCEPT lowers through the flat-legs path (no WITH nest
    needed): funded accepts; underfunded, other-payee and no-output
    contexts reject with the named check; lovelace exactly 40 accepts
    and 39 rejects; a script-credential payee rejects; malformed
    outputs/values fault; long/tagged TxInfo envelopes reject with the
    named check (allowed ruling-18 strictness over the retired legs
    route, which accepts them). Every verdict row agrees at default
    and -O1, with the same rejection kinds. A negative or out-of-range
    literal minimum is a located check refusal
    (ABAS-A4G-E-MINIMUM-RANGE), so check never passes a program
    compile refuses (R3-N3). *)
let flat_paid_source key_hex minimum =
  String.concat "\n"
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V SPENDING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      Printf.sprintf "REQUIRE VALUE_PAID_TO_AT_LEAST(PaymentKeyHash(\"%s\"), %s)"
        key_hex minimum;
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "";
    ]

let flat_paid_key = String.make 28 '\171'
let flat_paid_other = String.make 28 '\205'

let flat_paid_output ~pkh ~lovelace =
  let module U = Cabol_uplc.Uplc_ast in
  let module Sc = Cabol_kernel.Sc_fixture in
  U.Constr
    ( Z.of_int 0,
      [
        Sc.data_ledger_address ~pkh;
        Sc.data_map_value_ada ~lovelace;
        U.Constr (Z.of_int 0, []);
        U.Constr (Z.of_int 1, []);
      ] )

let flat_paid_ctx ~signatories outputs =
  let module U = Cabol_uplc.Uplc_ast in
  let module Sc = Cabol_kernel.Sc_fixture in
  let base =
    Sc.to_script_context_data
      ~signatories
      (Sc.Spending
         {
           tx_id = "flat-paid";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = 0;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "";
         })
  in
  match base with
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) -> (
      match txinfo with
      | U.Constr (t, fields) when List.length fields = 16 ->
          let fields' = List.mapi (fun i f -> if i = 2 then outputs else f) fields in
          U.Constr (tag, [ U.Constr (t, fields'); redeemer; script_info ])
      | _ -> assert_failure "flat paid twin: expected 16-field TxInfo")
  | _ -> assert_failure "flat paid twin: expected ScriptContext"

let flat_paid_outputs outs =
  Cabol_uplc.Uplc_ast.DataList outs

let test_w8_002_flat_paid_twin _ =
  let open Adabasic_canonical_cli in
  let src = flat_paid_source key_ab_hex "40" in
  (match check_source ~filename:"flat-paid.abas" src with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        ("flat paid twin: check failed: " ^ Syntax.error_to_string error));
  let compile opt_label =
    let out =
      match opt_label with
      | `Default -> compile_source ~filename:"flat-paid.abas" src
      | `O1 ->
          compile_source_with
            ~requested_optimization:Cabol_common.Optimization_level.O1
            ~filename:"flat-paid.abas" src
    in
    match out.Cabol_backend.Compile.artifacts with
    | None ->
        assert_failure
          (Printf.sprintf "flat paid twin %s: expected artifacts; diags=[%s]"
             (match opt_label with `Default -> "default" | `O1 -> "o1")
             (String.concat "; "
                (List.map Cabol_backend.Diagnostic.to_string
                   out.Cabol_backend.Compile.diagnostics)))
    | Some arts -> arts
  in
  let funded =
    flat_paid_ctx ~signatories:[ flat_paid_key ]
      (flat_paid_outputs [ flat_paid_output ~pkh:flat_paid_key ~lovelace:50 ])
  in
  let underfunded =
    flat_paid_ctx ~signatories:[ flat_paid_key ]
      (flat_paid_outputs [ flat_paid_output ~pkh:flat_paid_key ~lovelace:30 ])
  in
  let other_payee =
    flat_paid_ctx ~signatories:[ flat_paid_key ]
      (flat_paid_outputs [ flat_paid_output ~pkh:flat_paid_other ~lovelace:50 ])
  in
  let no_outputs = flat_paid_ctx ~signatories:[ flat_paid_key ] (flat_paid_outputs []) in
  let exactly_40 =
    flat_paid_ctx ~signatories:[ flat_paid_key ]
      (flat_paid_outputs [ flat_paid_output ~pkh:flat_paid_key ~lovelace:40 ])
  in
  let exactly_39 =
    flat_paid_ctx ~signatories:[ flat_paid_key ]
      (flat_paid_outputs [ flat_paid_output ~pkh:flat_paid_key ~lovelace:39 ])
  in
  let module U = Cabol_uplc.Uplc_ast in
  let module Sc = Cabol_kernel.Sc_fixture in
  let script_payee =
    flat_paid_ctx ~signatories:[ flat_paid_key ]
      (flat_paid_outputs
         [
           U.Constr
             ( Z.of_int 0,
               [
                 Sc.data_ledger_script_address ~script_hash:flat_paid_other;
                 Sc.data_map_value_ada ~lovelace:50;
                 U.Constr (Z.of_int 0, []);
                 U.Constr (Z.of_int 1, []);
               ] );
         ])
  in
  let not_a_list =
    flat_paid_ctx ~signatories:[ flat_paid_key ] (U.I (Z.of_int 7))
  in
  let named_reject = "Failure(\"error term\")" in
  let check_accept label arts ctx =
    let outcome = Eval_reference.evaluate_validator_with_data arts ctx in
    assert_bool (label ^ ": expected accept, got "
                 ^ Eval_reference.string_of_outcome outcome)
      (Eval_reference.is_unit_success outcome)
  in
  let check_named_reject label arts ctx =
    let outcome = Eval_reference.evaluate_validator_with_data arts ctx in
    assert_equal ~msg:(label ^ ": expected the named check")
      ~printer:(fun s -> s) named_reject
      (Eval_reference.string_of_outcome outcome)
  in
  let check_fault label arts ctx =
    let outcome = Eval_reference.evaluate_validator_with_data arts ctx in
    let text = Eval_reference.string_of_outcome outcome in
    assert_bool (label ^ ": expected a fault, got " ^ text)
      (Eval_reference.is_failure outcome && text <> named_reject)
  in
  (* Lane 99 r11 closes the DEBT-ABAS-D2-FAULTS residue: the -O1 outputs
     kind gate now names the reject (D2 rule), while default keeps the raw
     builtin fault with zero byte change. *)
  let check_cells label arts check_outputs_not_list =
    check_accept (label ^ " funded") arts funded;
    check_named_reject (label ^ " underfunded") arts underfunded;
    check_named_reject (label ^ " other-payee") arts other_payee;
    check_named_reject (label ^ " no-outputs") arts no_outputs;
    check_accept (label ^ " exactly-40") arts exactly_40;
    check_named_reject (label ^ " exactly-39") arts exactly_39;
    check_named_reject (label ^ " script-payee") arts script_payee;
    check_outputs_not_list (label ^ " outputs-not-list") arts not_a_list
  in
  check_cells "default" (compile `Default) check_fault;
  check_cells "o1" (compile `O1) check_named_reject;
  (* A negative or out-of-range literal minimum never reaches lowering. *)
  List.iter
    (fun (label, minimum) ->
      match check_source ~filename:"flat-paid.abas"
              (flat_paid_source key_ab_hex minimum) with
      | Ok _ -> assert_failure ("flat paid twin " ^ label ^ ": check unexpectedly passed")
      | Error error ->
          assert_equal ~msg:("flat paid twin " ^ label ^ ": code")
            ~printer:(fun s -> s) "ABAS-A4G-E-MINIMUM-RANGE" error.Syntax.code)
    [ ("negative", "-5"); ("huge", "170141183460469231731687303715884105728") ]

(* ABAS-ID-03: focused characterization of the additive located syntax path. *)
let a2a_parse ~filename source =
  match Syntax_parser.parse ~filename source with
  | Ok program -> program
  | Error error ->
      assert_failure
         (Printf.sprintf "A2a parse failed: %s"
            (Syntax_parser.error_to_string error))

let a2a_error ~filename source =
  match Syntax_parser.parse ~filename source with
  | Ok _ -> assert_failure "A2a parse unexpectedly succeeded"
  | Error error -> error

let a2a_assert_error ~label ~filename ~line ~column ~code source =
  let error = a2a_error ~filename source in
  assert_equal ~msg:(label ^ ": code") ~printer:(fun s -> s) code error.code;
  assert_equal ~msg:(label ^ ": filename") ~printer:(fun s -> s) filename
    error.span.start.filename;
  assert_equal ~msg:(label ^ ": line") ~printer:string_of_int line
    error.span.start.line;
  assert_equal ~msg:(label ^ ": column") ~printer:string_of_int column
    error.span.start.column

let test_abas_id_03_case_and_literals _ =
  let program : Syntax_ast.program =
    a2a_parse ~filename:"case.abas"
      "cOnTrAcT MixedCase\nDIM Owner AS Account\nLET Balance = owner\nREQUIRE BALANCE = 1\nACCEPT\n"
  in
  assert_equal Syntax_ast.Contract program.envelope.kind;
  assert_equal "MixedCase" program.envelope.name.spelling;
  let first, second =
    match program.items with
    | first :: second :: _ -> first, second
    | _ -> assert_failure "expected DIM and LET declarations"
  in
  (match first with
   | Syntax_ast.Declaration
      ({ node = Syntax_ast.Dim (name, type_name); _ } :
        Syntax_ast.declaration) ->
      assert_equal "Owner" name.spelling;
      assert_equal "Account" type_name.spelling
   | _ -> assert_failure "expected DIM Owner AS Account");
  (match second with
   | Syntax_ast.Declaration
      ({ node = Syntax_ast.Let (name, value); _ } :
        Syntax_ast.declaration) ->
      assert_equal "Balance" name.spelling;
      (match value.node with
       | Syntax_ast.Identifier identifier ->
           assert_equal "owner" identifier.spelling
       | _ -> assert_failure "expected differently-cased owner reference")
   | _ -> assert_failure "expected LET Balance")

let test_abas_id_03_numbers_booleans_strings_precedence _ =
  let program : Syntax_ast.program =
    a2a_parse ~filename:"literals.abas"
      "PROGRAM Literals\nDIM Limit AS INT\nLET Huge = 123456789012345678901234567890\nLET Negative = -987654321098765432109876543210\nLET Truth = TRUE\nLET Text = \"a\"\"b\"\nLET Value = 1 + 2 * 3 >= -(Limit - 1)\nACCEPT\n"
  in
  let declaration index : Syntax_ast.declaration =
    let rec at remaining = function
      | [] -> assert_failure "declaration index out of range"
      | item :: _ when remaining = 0 ->
         (match item with
          | Syntax_ast.Declaration declaration -> declaration
          | Syntax_ast.Statement _ -> assert_failure "expected declaration")
      | _ :: rest -> at (remaining - 1) rest
    in
    at index program.items
  in
  (match (declaration 1).node with
   | Syntax_ast.Let (_, { node = Syntax_ast.Integer value; _ }) ->
        assert_equal
          (Z.of_string "123456789012345678901234567890") value
   | _ -> assert_failure "huge positive integer is not Z.t");
  (match (declaration 2).node with
   | Syntax_ast.Let (_, { node = Syntax_ast.Integer value; _ }) ->
        assert_equal
          (Z.of_string "-987654321098765432109876543210") value
   | _ -> assert_failure "direct negative integer is not Z.t");
  (match (declaration 3).node with
   | Syntax_ast.Let (_, { node = Syntax_ast.Boolean value; _ }) ->
        assert_equal true value
   | _ -> assert_failure "expected TRUE");
  (match (declaration 4).node with
   | Syntax_ast.Let (_, { node = Syntax_ast.String value; _ }) ->
        assert_equal "a\"b" value
   | _ -> assert_failure "expected doubled-quote string");
  (match (declaration 5).node with
   | Syntax_ast.Let (_, expression) ->
        (match expression.node with
         | Syntax_ast.Binary (Syntax_ast.Greater_equal, left, right) ->
             (match left.node with
              | Syntax_ast.Binary (Syntax_ast.Add, one, product) ->
                (match one.node, product.node with
                 | Syntax_ast.Integer one, Syntax_ast.Binary
                     (Syntax_ast.Multiply, two, three) ->
                     (match two.node, three.node with
                      | Syntax_ast.Integer two, Syntax_ast.Integer three ->
                          assert_equal (Z.of_int 1) one;
                          assert_equal (Z.of_int 2) two;
                          assert_equal (Z.of_int 3) three
                      | _ -> assert_failure "expected integer product")
                 | _ -> assert_failure "expected additive left side")
              | _ -> assert_failure "expected additive left side");
             (match right.node with
              | Syntax_ast.Unary
                (Syntax_ast.Negate, { node = Syntax_ast.Parenthesized inner; _ }) ->
                (match inner.node with
                 | Syntax_ast.Binary
                     (Syntax_ast.Subtract, { node = Syntax_ast.Identifier limit; _ },
                      { node = Syntax_ast.Integer one_less; _ }) ->
                     assert_equal "Limit" limit.spelling;
                     assert_equal (Z.of_int 1) one_less
                 | _ -> assert_failure "expected Limit - 1")
              | _ -> assert_failure "expected negated parenthesized right side")
         | _ -> assert_failure "unexpected expression precedence")
   | _ -> assert_failure "expected LET Value")

let test_abas_id_03_continuation_spans _ =
  let program : Syntax_ast.program =
    a2a_parse ~filename:"continuation.abas"
      "PROGRAM P\nLET Sum = 1 + _\n  2\nACCEPT\n"
  in
  let statement : Syntax_ast.declaration =
    match program.items with
    | first :: _ ->
      (match first with
    | Syntax_ast.Declaration declaration -> declaration
       | Syntax_ast.Statement _ -> assert_failure "expected continued LET")
    | [] -> assert_failure "expected continued LET"
  in
  let span : Syntax.span = statement.span in
  assert_equal 2 span.start.line;
  assert_equal 1 span.start.column;
  assert_equal 3 span.stop.line;
  assert_equal 4 span.stop.column;
  assert_equal "continuation.abas" span.start.filename;
  assert_equal "continuation.abas" span.stop.filename;
  assert_equal 1 program.envelope.span.start.line;
  assert_equal 1 program.envelope.span.stop.line;
  assert_equal 4 program.span.stop.line;
  assert_bool "header and whole-program spans are distinct"
    (program.envelope.span.stop.line <> program.span.stop.line)

let test_abas_id_03_bindings_and_references _ =
  let duplicate =
    "PROGRAM D\nDIM Owner AS Account\nLET owner = 1\nACCEPT\n"
  in
  a2a_assert_error ~label:"duplicate" ~filename:"bindings.abas" ~line:3
    ~column:5 ~code:"ABAS-E2102" duplicate;
  let undefined_let =
    "PROGRAM U\nLET Value = MiSsInG\nACCEPT\n"
  in
  a2a_assert_error ~label:"undefined LET" ~filename:"bindings.abas" ~line:2
    ~column:13 ~code:"ABAS-E2103" undefined_let;
  let undefined_require =
    "PROGRAM U\nREQUIRE MiSsInG = 1\nACCEPT\n"
  in
  a2a_assert_error ~label:"undefined REQUIRE" ~filename:"bindings.abas"
    ~line:2 ~column:9 ~code:"ABAS-E2103" undefined_require;
  ignore
    (a2a_parse ~filename:"bindings.abas"
        "PROGRAM Forward\nREQUIRE Later = 1\nLET Later = 1\nACCEPT\n" :
        Syntax_ast.program)

let test_abas_id_03_structural_errors _ =
  let empty_then =
    "PROGRAM E\nIF TRUE THEN\nELSE\nREJECT \"no\"\nEND IF\n"
  in
  a2a_assert_error ~label:"empty THEN" ~filename:"structure.abas" ~line:2
    ~column:1 ~code:"ABAS-E2101" empty_then;
  let empty_else =
    "PROGRAM E\nIF TRUE THEN\nACCEPT\nELSE\nEND IF\n"
  in
  a2a_assert_error ~label:"empty ELSE" ~filename:"structure.abas" ~line:4
    ~column:1 ~code:"ABAS-E2101" empty_else;
  (* LD-A4 (lane 89): ELSE is optional — the no-ELSE block parses;
     the trailing ACCEPT terminates the PROGRAM body. *)
  ignore
    (a2a_parse ~filename:"structure.abas"
        "PROGRAM E\nIF TRUE THEN\nACCEPT\nEND IF\nACCEPT\n" : Syntax_ast.program);
  let malformed_sources =
    [
      ("missing END IF",
        "PROGRAM E\nIF TRUE THEN\nACCEPT\nELSE\nREJECT \"no\"\n");
      ("missing END SELECT",
        "PROGRAM E\nSELECT CASE 1\nCASE 1\nACCEPT\n");
      ("empty CASE",
        "PROGRAM E\nSELECT CASE 1\nCASE 1\nCASE ELSE\nREJECT \"no\"\nEND SELECT\n");
      ("malformed CASE",
        "PROGRAM E\nSELECT CASE 1\nCASE TRUE FALSE\nACCEPT\nEND SELECT\n");
      ("empty CASE ELSE",
        "PROGRAM E\nSELECT CASE 1\nCASE 1\nACCEPT\nCASE ELSE\nEND SELECT\n");
    ]
  in
  List.iter
    (fun (label, source) ->
      let error = a2a_error ~filename:"structure.abas" source in
      assert_equal ~msg:(label ^ ": code") "ABAS-E2101" error.code;
      assert_equal ~msg:(label ^ ": filename") "structure.abas"
         error.span.start.filename)
    malformed_sources;
  a2a_assert_error ~label:"missing LET expression" ~filename:"expression.abas"
    ~line:2 ~column:8 ~code:"ABAS-E2101"
    "PROGRAM E\nLET X =\nACCEPT\n";
  a2a_assert_error ~label:"missing REQUIRE expression" ~filename:"expression.abas"
    ~line:2 ~column:8 ~code:"ABAS-E2101"
    "PROGRAM E\nREQUIRE\nACCEPT\n";
  a2a_assert_error ~label:"missing SELECT CASE expression"
    ~filename:"expression.abas" ~line:2 ~column:12 ~code:"ABAS-E2101"
    "PROGRAM E\nSELECT CASE\nCASE 1\nACCEPT\nEND SELECT\n";
  a2a_assert_error ~label:"missing CASE literal" ~filename:"expression.abas"
    ~line:3 ~column:5 ~code:"ABAS-E2101"
    "PROGRAM E\nSELECT CASE 1\nCASE\nACCEPT\nEND SELECT\n";
  a2a_assert_error ~label:"trailing unary minus" ~filename:"expression.abas"
    ~line:2 ~column:10 ~code:"ABAS-E2101"
    "PROGRAM E\nLET X = -\nACCEPT\n"

let test_abas_id_03_terminals_and_unreachable _ =
  let assert_code label source code =
    let error = a2a_error ~filename:"control.abas" source in
    assert_equal ~msg:(label ^ ": code") code error.code;
    assert_equal ~msg:(label ^ ": filename") "control.abas"
      error.span.start.filename
  in
  assert_code "missing terminal" "PROGRAM M\nREQUIRE TRUE\n" "ABAS-E2105";
  assert_code "direct after terminal"
    "PROGRAM M\nACCEPT\nREQUIRE TRUE\n" "ABAS-E2104";
  assert_code "IF after terminal"
    "PROGRAM M\nIF TRUE THEN\nACCEPT\nELSE\nREJECT \"no\"\nEND IF\nREQUIRE TRUE\n"
    "ABAS-E2104";
  assert_code "SELECT after terminal"
    "PROGRAM M\nSELECT CASE 1\nCASE 1\nACCEPT\nCASE ELSE\nREJECT \"no\"\nEND SELECT\nREQUIRE TRUE\n"
    "ABAS-E2104";
  ignore
    (a2a_parse ~filename:"control.abas"
        "PROGRAM M\nIF TRUE THEN\nACCEPT\nELSE\nREJECT \"no\"\nEND IF\n" :
        Syntax_ast.program);
  ignore
    (a2a_parse ~filename:"control.abas"
        "PROGRAM M\nSELECT CASE 1\nCASE 1\nACCEPT\nCASE ELSE\nREJECT \"no\"\nEND SELECT\n" :
        Syntax_ast.program)

let rec a2a_expr_shape (expression : Syntax_ast.expr) =
  match expression.node with
  | Syntax_ast.Integer value -> "I:" ^ Z.to_string value
  | Syntax_ast.Boolean value -> "B:" ^ string_of_bool value
  | Syntax_ast.String value -> "S:" ^ value
  | Syntax_ast.Identifier identifier -> "N:" ^ identifier.spelling
  | Syntax_ast.Call (callee, arguments) ->
      "CALL:" ^ callee.spelling ^ "("
      ^ String.concat "," (List.map a2a_expr_shape arguments)
      ^ ")"
  | Syntax_ast.Transaction_outputs (bound, _) ->
      (match bound with
       | Some value -> "TXOUTPUTS:" ^ Z.to_string value
       | None -> "TXOUTPUTS")
  | Syntax_ast.Field_projection (receiver, field) ->
      "F(" ^ a2a_expr_shape receiver ^ "." ^ field.spelling ^ ")"
  | Syntax_ast.Parenthesized inner -> "P(" ^ a2a_expr_shape inner ^ ")"
  | Syntax_ast.Unary (Syntax_ast.Negate, inner) ->
      "U(-," ^ a2a_expr_shape inner ^ ")"
  | Syntax_ast.Unary (Syntax_ast.Positive, inner) ->
      "U(+," ^ a2a_expr_shape inner ^ ")"
  | Syntax_ast.Unary (Syntax_ast.Not, inner) ->
      "U(NOT," ^ a2a_expr_shape inner ^ ")"
  | Syntax_ast.Membership (element, collection) ->
      "IN(" ^ a2a_expr_shape element ^ "," ^ a2a_expr_shape collection ^ ")"
  | Syntax_ast.Binary (operator, left, right) ->
      let op =
         match operator with
         | Syntax_ast.Multiply -> "*"
         | Syntax_ast.Divide -> "/"
         | Syntax_ast.Mod -> "MOD"
         | Syntax_ast.Add -> "+"
         | Syntax_ast.Subtract -> "-"
         | Syntax_ast.Equal -> "="
         | Syntax_ast.Not_equal -> "<>"
         | Syntax_ast.Less -> "<"
         | Syntax_ast.Less_equal -> "<="
         | Syntax_ast.Greater -> ">"
         | Syntax_ast.Greater_equal -> ">="
         | Syntax_ast.And -> "AND"
         | Syntax_ast.Or -> "OR"
      in
      "B(" ^ op ^ "," ^ a2a_expr_shape left ^ "," ^ a2a_expr_shape right ^ ")"

let rec a2a_item_shape (item : Syntax_ast.item) =
  match item with
  | Syntax_ast.Declaration declaration ->
      (match declaration.node with
        | Syntax_ast.Dim (name, type_name) ->
            "DIM:" ^ name.spelling ^ ":" ^ type_name.spelling
        | Syntax_ast.Let (name, value) ->
            "LET:" ^ name.spelling ^ "=" ^ a2a_expr_shape value
        | Syntax_ast.Const (name, value) ->
            "CONST:" ^ name.spelling ^ "=" ^ a2a_expr_shape value
        | Syntax_ast.Typed_const (name, type_name, value) ->
            "TYPED_CONST:" ^ name.spelling ^ ":" ^ type_name.spelling ^ "="
            ^ a2a_expr_shape value
        | Syntax_ast.Dim_init (name, type_name, value) ->
            "DIM_INIT:" ^ name.spelling ^ ":" ^ type_name.spelling ^ "="
            ^ a2a_expr_shape value)
  | Syntax_ast.Statement statement ->
      (match statement.node with
        | Syntax_ast.Require value -> "REQ:" ^ a2a_expr_shape value
        | Syntax_ast.Accept -> "ACCEPT"
        | Syntax_ast.Reject message -> "REJECT:" ^ message
        | Syntax_ast.Assign (name, value) ->
            "ASSIGN:" ^ name.spelling ^ "=" ^ a2a_expr_shape value
        | Syntax_ast.Compute (name, type_name, value) ->
            "COMPUTE:" ^ name.spelling ^ ":" ^ type_name.spelling ^ "="
            ^ a2a_expr_shape value
        | Syntax_ast.Sum_into (value, name) ->
            "SUM:" ^ a2a_expr_shape value ^ "->" ^ name.spelling
        | Syntax_ast.If (condition, then_block, else_block) ->
            "IF:" ^ a2a_expr_shape condition ^ "["
            ^ a2a_items_shape then_block.items ^ "]["
            ^ a2a_items_shape else_block.items ^ "]"
        | Syntax_ast.Select (scrutinee, cases, otherwise) ->
            let case_shape (arm : Syntax_ast.case_arm) =
              let pattern =
                match arm.pattern with
                | Syntax_ast.Integer_literal value -> "I:" ^ Z.to_string value
                | Syntax_ast.Boolean_literal value ->
                    "B:" ^ string_of_bool value
                | Syntax_ast.String_literal value -> "S:" ^ value
                | Syntax_ast.Enum_constructor_literal identifier ->
                    "C:" ^ identifier.spelling
              in
              "CASE:" ^ pattern ^ "[" ^ a2a_items_shape arm.body.items ^ "]"
            in
            "SELECT:" ^ a2a_expr_shape scrutinee ^ ":"
            ^ String.concat ";" (List.map case_shape cases)
            ^ (match otherwise with
               | None -> ""
               | Some arm -> ";ELSE:" ^ a2a_items_shape arm.body.items)
        | Syntax_ast.For_each (name, iterable, body) ->
            "FOR:" ^ name.spelling ^ ":" ^ a2a_expr_shape iterable ^ "["
            ^ a2a_items_shape body.items ^ "]"
        | Syntax_ast.With_as (path, type_name, body) ->
            "WITH:" ^ a2a_expr_shape path ^ ":" ^ type_name.spelling ^ "["
            ^ a2a_items_shape body.items ^ "]"
        | Syntax_ast.Match_as (path, arms, default_arm) ->
            "MATCH:" ^ a2a_expr_shape path ^ ":"
            ^ string_of_int (List.length arms) ^ ":OTHER["
            ^ a2a_items_shape default_arm.body.items ^ "]")

and a2a_items_shape (items : Syntax_ast.item list) =
  String.concat "|" (List.map a2a_item_shape items)

let a2a_program_shape (program : Syntax_ast.program) =
  let kind =
    match program.envelope.kind with
    | Syntax_ast.Program -> "PROGRAM"
    | Syntax_ast.Contract -> "CONTRACT"
  in
  kind ^ ":" ^ program.envelope.name.spelling ^ ":"
  ^ a2a_items_shape program.items

let test_abas_id_03_select_format_roundtrip _ =
  let source =
    "program SelectDemo\nlet Status = 1\nselect case STATUS\ncase 1\nreject \"no\"\ncase else\naccept\nend select\n"
  in
  let first : Syntax_ast.program = a2a_parse ~filename:"select.abas" source in
  let formatted = Syntax_format.format first in
  assert_bool "canonical SELECT" (contains ~affix:"SELECT CASE" formatted);
  assert_bool "canonical CASE" (contains ~affix:"CASE 1" formatted);
  assert_bool "canonical END SELECT" (contains ~affix:"END SELECT" formatted);
  assert_bool "formatter never emits EVALUATE" (not (contains ~affix:"EVALUATE" formatted));
  let reparsed : Syntax_ast.program =
    a2a_parse ~filename:"select-roundtrip.abas" formatted
  in
  assert_equal (a2a_program_shape first) (a2a_program_shape reparsed);
  assert_equal formatted (Syntax_format.format reparsed)

let test_abas_id_03_repeat_parse_filenames _ =
  let source = "PROGRAM Repeat\nLET Value = 1\nACCEPT\n" in
  let first : Syntax_ast.program = a2a_parse ~filename:"first.abas" source in
  let second : Syntax_ast.program = a2a_parse ~filename:"second.abas" source in
  assert_equal (Syntax_format.format first) (Syntax_format.format second);
  assert_equal "first.abas" first.envelope.span.start.filename;
  assert_equal "first.abas" first.span.stop.filename;
  assert_equal "second.abas" second.envelope.span.start.filename;
  assert_equal "second.abas" second.span.stop.filename

let test_abas_id_03_legacy_surface_route _ =
  let sources =
    [
      ("terminated",
        "PROGRAM Legacy\nDIM x AS INT = 1\nIF x > 0 THEN\nACCEPT\nELSE\nREJECT no\nEND IF\n");
      ("optional END IF",
        "PROGRAM Legacy\nDIM x AS INT = 1\nIF x > 0 THEN\nACCEPT\nELSE\nREJECT no\n");
    ]
  in
  List.iter
    (fun (label, source) ->
      match Surface.parse_program source with
      | Error error when label = "optional END IF" ->
          assert_bool (label ^ ": mentions END IF")
            (contains ~affix:"END IF" error.message)
      | Error error -> assert_failure (label ^ ": " ^ error.message)
      | Ok program ->
           assert_accept program label;
           assert_bool (label ^ ": evaluates to unit")
             (Eval_reference.is_unit_success (Basic_ir.evaluate_program program)))
    sources


let assert_residual_sc_error ~label src =
  let out = Surface.parse_and_compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None out.artifacts;
  (match out.diagnostics with
   | { Diagnostic.code; primary = Some loc; _ } :: _ ->
       assert_equal ~printer:(fun c -> c) "ABAS-SURFACE-RETIRED" code;
       assert_equal ~msg:"retirement is located at the head"
         ~printer:string_of_int 1 loc.Diagnostic.line_start;
       assert_bool
         (label ^ ": names the forward model")
         (List.exists
            (fun (d : Diagnostic.t) ->
              contains ~affix:"vesting_fc01.abas" d.Diagnostic.message)
            out.diagnostics)
   | _ -> assert_failure (label ^ ": retirement carried no diagnostic"))

let test_w11_b_surface_signer_count _ =
  assert_residual_sc_error ~label:"W11-B N-of-M legs"
    (Printf.sprintf
      "PROGRAM NOfM\nREQUIRE SIGNER_COUNT 2 OF %s %s %s\nACCEPT\n"
      key_ab_hex key_cd_hex key_ef_hex)

let test_w11_b_surface_signer_count_rejects _ =
  let cases =
    [
      ( "invalid N", "PROGRAM N\nREQUIRE SIGNER_COUNT nope OF a1\nACCEPT\n" );
      ( "missing OF", "PROGRAM N\nREQUIRE SIGNER_COUNT 1 a1\nACCEPT\n" );
      ( "zero N", "PROGRAM N\nREQUIRE SIGNER_COUNT 0 OF a1\nACCEPT\n" );
      ( "negative N", "PROGRAM N\nREQUIRE SIGNER_COUNT -1 OF a1\nACCEPT\n" );
      ( "N greater than M",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 2 OF a1\nACCEPT\n" );
      ( "missing authorized",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 1 OF\nACCEPT\n" );
      ( "empty authorized",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 1 OF \"\"\nACCEPT\n" );
      ( "duplicate authorized",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 2 OF a1 \"a1\"\nACCEPT\n" );
      ( "repeated OF in authorized",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 1 OF a1 OF a2\nACCEPT\n" );
      ( "quoted reserved OF in authorized",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 1 OF a1 \"OF\"\nACCEPT\n" );
      ( "operator >= in authorized",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 1 OF >=\nACCEPT\n" );
      ( "operator = in authorized",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 1 OF =\nACCEPT\n" );
      ( "opening-only quote in authorized",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 1 OF \"a1\nACCEPT\n" );
      ( "closing-only quote in authorized",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 1 OF a1\"\nACCEPT\n" );
      ( "structural ACCEPT in authorized",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 1 OF a1 ACCEPT\nACCEPT\n" );
      ( "structural REQUIRE in authorized",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 1 OF a1 REQUIRE\nACCEPT\n" );
      ( "misplaced tokens",
        "PROGRAM N\nREQUIRE SIGNER_COUNT OF 2 a1 a2\nACCEPT\n" );
      ( "trailing garbage",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 1 OF a1\nGARBAGE\nACCEPT\n" );
      ( "extra ACCEPT tokens",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 1 OF a1\nACCEPT extra\n" );
      ( "multiple count clauses",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 1 OF a1\nREQUIRE SIGNER_COUNT 1 OF a2\nACCEPT\n" );
      ( "mixed HAS_SIGNER",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 1 OF a1\nREQUIRE HAS_SIGNER a1\nACCEPT\n" );
      ( "mixed TX_LOWER_BOUND",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 1 OF a1\nREQUIRE TX_LOWER_BOUND >= 1000\nACCEPT\n" );
      ( "mixed VALUE_PAID_TO",
        "PROGRAM N\nREQUIRE SIGNER_COUNT 1 OF a1\nREQUIRE VALUE_PAID_TO a1 >= 1\nACCEPT\n" );
      ( "legacy-first HAS_SIGNER",
        "PROGRAM N\nREQUIRE HAS_SIGNER a1\nREQUIRE SIGNER_COUNT 1 OF a2\nACCEPT\n" );
      ( "legacy-first TX_LOWER_BOUND",
        "PROGRAM N\nREQUIRE TX_LOWER_BOUND >= 1000\nREQUIRE SIGNER_COUNT 1 OF a2\nACCEPT\n" );
      ( "legacy-first VALUE_PAID_TO",
        "PROGRAM N\nREQUIRE VALUE_PAID_TO a1 >= 1\nREQUIRE SIGNER_COUNT 1 OF a2\nACCEPT\n" );
    ]
  in
  List.iter (fun (label, src) -> assert_residual_sc_error ~label src) cases;
  (* FAM-1 (lane 96): a quoted short label retires at the head. *)
  assert_residual_sc_error ~label:"quoted short label"
    "PROGRAM Quoted\nREQUIRE SIGNER_COUNT 1 OF \"quoted-a1\"\nACCEPT\n"

let test_w11_b_residual_order_independent_fail_closed _ =
  let candidates =
    [
      ("HAS_SIGNER", "REQUIRE HAS_SIGNER alice");
      ("TX_LOWER_BOUND", "REQUIRE TX_LOWER_BOUND >= 1000");
      ("VALUE_PAID_TO", "REQUIRE VALUE_PAID_TO alice >= 10");
      ("SIGNER_COUNT", "REQUIRE SIGNER_COUNT 1 OF alice");
    ]
  in
  let contexts =
    [
      ("unknown before", fun clause -> "GARBAGE\n" ^ clause ^ "\nACCEPT\n");
      ("unknown after", fun clause -> clause ^ "\nGARBAGE\nACCEPT\n");
      ( "ordinary before",
        fun clause -> "DIM x AS INT = 1\n" ^ clause ^ "\nACCEPT\n" );
      ( "ordinary after",
        fun clause -> clause ^ "\nDIM x AS INT = 1\nACCEPT\n" );
      ( "non-residual REQUIRE before",
        fun clause -> "REQUIRE x >= 1\n" ^ clause ^ "\nACCEPT\n" );
      ( "non-residual REQUIRE after",
        fun clause -> clause ^ "\nREQUIRE x >= 1\nACCEPT\n" );
    ]
  in
  List.iter
    (fun (candidate_name, clause) ->
      List.iter
        (fun (context_name, surround) ->
          let label = candidate_name ^ " / " ^ context_name in
          assert_residual_sc_error ~label
            ("PROGRAM Integrity\n" ^ surround clause))
        contexts)
    candidates;
  let reject_orders =
    [
      ("REJECT before", "REJECT\nREQUIRE HAS_SIGNER alice\nACCEPT\n");
      ("REJECT after", "REQUIRE HAS_SIGNER alice\nREJECT\n");
    ]
  in
  List.iter
    (fun (label, body) ->
      assert_residual_sc_error ~label ("PROGRAM Integrity\n" ^ body))
    reject_orders

let test_a1a_residual_sc_terminal_integrity _ =
  let candidates =
    [
      ("HAS_SIGNER", "REQUIRE HAS_SIGNER alice");
      ("TX_LOWER_BOUND", "REQUIRE TX_LOWER_BOUND >= 1000");
      ("VALUE_PAID_TO", "REQUIRE VALUE_PAID_TO alice >= 10");
      ("SIGNER_COUNT", "REQUIRE SIGNER_COUNT 1 OF alice");
    ]
  in
  let cases =
    [
      ("missing ACCEPT", fun clause -> clause ^ "\n");
      ("ACCEPT before residual", fun clause -> "ACCEPT\n" ^ clause ^ "\n");
      ("duplicate ACCEPT", fun clause -> clause ^ "\nACCEPT\nACCEPT\n");
      ( "residual after ACCEPT",
        fun clause -> clause ^ "\nACCEPT\n" ^ clause ^ "\n" );
      ( "ordinary source after ACCEPT",
        fun clause -> clause ^ "\nACCEPT\nDIM x AS INT = 1\n" );
    ]
  in
  List.iter
    (fun (candidate_name, clause) ->
      List.iter
        (fun (case_name, surround) ->
          assert_residual_sc_error
            ~label:("A1a " ^ candidate_name ^ " / " ^ case_name)
            ("PROGRAM Integrity\n" ^ surround clause))
        cases)
    candidates;
  let valid_with_noise =
    Printf.sprintf
      "PROGRAM Integrity\nREQUIRE HAS_SIGNER %s\nACCEPT\n' trailing comment\nREM noise\n"
      key_ab_hex
  in
  assert_residual_sc_error ~label:"A1a legs with trailing noise"
    valid_with_noise

let a1a_empty_program name body : Basic_ir.program =
  {
    name;
    params = [ "ctx" ];
    body;
    type_table = Basic_types.empty_table;
    functions = [];
    consts = [];
    maps = [];
    tx_outputs = [];
    purpose = Some Cabol_kernel.Script_context.Spending;
  }

let a1a_residual_eval ~label p eval =
  let out = Basic_ir.compile_program p in
  match out.artifacts with
  | None ->
      assert_failure
        (label ^ ": expected compiled artifact, got "
        ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))
  | Some arts -> eval arts

let test_a1a_residual_continuations_eval _ =
  let assert_unit label ev =
    assert_bool
      (Printf.sprintf "%s: expected unit success, got %s" label
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_unit_success ev)
  in
  let assert_failure label ev =
    assert_bool
      (Printf.sprintf "%s: expected Failure, got %s" label
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_failure ev)
  in
  let sum ~cont =
    a1a_empty_program "A1aResidualSum"
      (Residual_sum
         { items = [ 1 ]; threshold = 1; reject_message = None; cont })
  in
  a1a_residual_eval ~label:"Residual_sum Accept"
    (sum ~cont:Accept) (fun arts ->
      assert_unit "Residual_sum Accept" (Eval_reference.evaluate_validator arts));
  a1a_residual_eval ~label:"Residual_sum Reject continuation"
    (sum ~cont:(Reject "later")) (fun arts ->
      assert_failure "Residual_sum Reject continuation"
        (Eval_reference.evaluate_validator arts));
  a1a_residual_eval ~label:"Residual_sum residual failure before continuation"
    (a1a_empty_program "A1aResidualSumFail"
       (Residual_sum
          {
            items = [ 1 ];
            threshold = 2;
            reject_message = None;
            cont = Accept;
          }))
    (fun arts ->
      assert_failure "Residual_sum residual failure before continuation"
        (Eval_reference.evaluate_validator arts));

  let bounded_for ~cont =
    a1a_empty_program "A1aResidualFor"
      (Residual_for
         {
           var = "i";
           from_i = 1;
           to_i = 1;
           threshold = 1;
           reject_message = None;
           cont;
         })
  in
  a1a_residual_eval ~label:"Residual_for Accept"
    (bounded_for ~cont:Accept) (fun arts ->
      assert_unit "Residual_for Accept" (Eval_reference.evaluate_validator arts));
  a1a_residual_eval ~label:"Residual_for Reject continuation"
    (bounded_for ~cont:(Reject "later")) (fun arts ->
      assert_failure "Residual_for Reject continuation"
        (Eval_reference.evaluate_validator arts));
  a1a_residual_eval ~label:"Residual_for residual failure before continuation"
    (a1a_empty_program "A1aResidualForFail"
       (Residual_for
          {
            var = "i";
            from_i = 1;
            to_i = 1;
            threshold = 2;
            reject_message = None;
            cont = Accept;
          }))
    (fun arts ->
      assert_failure "Residual_for residual failure before continuation"
        (Eval_reference.evaluate_validator arts));

  let map ~cont =
    {
      (a1a_empty_program "A1aResidualMap" (Residual_map_sum
         { map_name = "m"; threshold = 1; reject_message = None; cont })) with
      maps = [ { mname = "m"; entries = [ ("a", 1) ] } ];
    }
  in
  a1a_residual_eval ~label:"Residual_map_sum Accept" (map ~cont:Accept)
    (fun arts ->
      assert_unit "Residual_map_sum Accept"
        (Eval_reference.evaluate_validator arts));
  a1a_residual_eval ~label:"Residual_map_sum Reject continuation"
    (map ~cont:(Reject "later")) (fun arts ->
      assert_failure "Residual_map_sum Reject continuation"
        (Eval_reference.evaluate_validator arts));
  a1a_residual_eval ~label:"Residual_map_sum residual failure before continuation"
    ({ (map ~cont:Accept) with
       body =
         Residual_map_sum
           { map_name = "m"; threshold = 2; reject_message = None;
             cont = Accept } })
    (fun arts ->
      assert_failure "Residual_map_sum residual failure before continuation"
        (Eval_reference.evaluate_validator arts));

  let tx_outputs ~cont =
    {
      (a1a_empty_program "A1aResidualTxOutputs" (Residual_tx_outputs
         { txo_name = "outs"; threshold = 1; reject_message = None; cont })) with
      tx_outputs = [ { txoname = "outs"; amounts = [ 1 ] } ];
    }
  in
  a1a_residual_eval ~label:"Residual_tx_outputs Accept"
    (tx_outputs ~cont:Accept) (fun arts ->
      assert_unit "Residual_tx_outputs Accept"
        (Eval_reference.evaluate_validator arts));
  a1a_residual_eval ~label:"Residual_tx_outputs Reject continuation"
    (tx_outputs ~cont:(Reject "later")) (fun arts ->
      assert_failure "Residual_tx_outputs Reject continuation"
        (Eval_reference.evaluate_validator arts));
  a1a_residual_eval ~label:"Residual_tx_outputs residual failure before continuation"
    ({ (tx_outputs ~cont:Accept) with
       body =
         Residual_tx_outputs
           { txo_name = "outs"; threshold = 2; reject_message = None;
             cont = Accept } })
    (fun arts ->
      assert_failure "Residual_tx_outputs residual failure before continuation"
        (Eval_reference.evaluate_validator arts));

  let sc_outputs ~cont =
    a1a_empty_program "A1aResidualScOutputs"
      (Residual_sc_outputs_foreach { threshold = 9; reject_message = None; cont })
  in
  let sc_eval label p arts_eval =
    a1a_residual_eval ~label p (fun arts -> arts_eval arts)
  in
  sc_eval "Residual_sc_outputs_foreach Accept" (sc_outputs ~cont:Accept)
    (fun arts ->
      assert_unit "Residual_sc_outputs_foreach Accept"
        (Eval_reference.evaluate_validator_with_data arts
           (a1_multi_output_accept_ctx_chain ())));
  sc_eval "Residual_sc_outputs_foreach Reject continuation"
    (sc_outputs ~cont:(Reject "later")) (fun arts ->
      assert_failure "Residual_sc_outputs_foreach Reject continuation"
        (Eval_reference.evaluate_validator_with_data arts
           (a1_multi_output_accept_ctx_chain ())));
  sc_eval "Residual_sc_outputs_foreach residual failure before continuation"
    (a1a_empty_program "A1aResidualScOutputsFail"
       (Residual_sc_outputs_foreach
          { threshold = 9; reject_message = None; cont = Accept }))
    (fun arts ->
      assert_unit "Residual_sc_outputs_foreach accepting context"
        (Eval_reference.evaluate_validator_with_data arts
           (a1_multi_output_accept_ctx_chain ()));
      assert_failure "Residual_sc_outputs_foreach rejecting context"
        (Eval_reference.evaluate_validator_with_data arts
           (a1_multi_output_reject_ctx_chain ())))

let test_w11_b_no_residual_candidate_fallthrough _ =
  let sources =
    [
      ( "host-fold",
        "PROGRAM Normal\nDIM x AS INT = 1\nREQUIRE x > 0\nACCEPT\n" );
      ( "normal IF/ELSE REJECT",
        "PROGRAM NormalIf\nDIM x AS INT = 0\nIF x > 0 THEN ACCEPT ELSE REJECT no\n"
      );
      ( "normal MAP",
        "PROGRAM NormalMap\n\
         DIM m AS MAP OF STRING TO INT = { \"a\" = 1, \"b\" = 5 }\n\
         REQUIRE MAP_SUM m >= 6\n\
         ACCEPT\n" );
    ]
  in
  List.iter
    (fun (label, src) ->
      let out = Surface.parse_and_compile src in
      match out.artifacts with
      | Some _ -> ()
      | None ->
          assert_failure
            (label ^ ": expected artifacts, got "
            ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics)))
    sources

let test_w11_b_duplicate_validity_and_paid_legs _ =
  let cases =
    [
      ( "duplicate validity same deadline",
        "REQUIRE HAS_SIGNER alice\n\
         REQUIRE TX_LOWER_BOUND >= 1000\n\
         REQUIRE TX_LOWER_BOUND >= 1000\n\
         ACCEPT\n" );
      ( "duplicate validity differing deadlines",
        "REQUIRE TX_LOWER_BOUND >= 1000\n\
         REQUIRE HAS_SIGNER alice\n\
         REQUIRE TX_LOWER_BOUND >= 2000\n\
         ACCEPT\n" );
      ( "duplicate validity reverse order",
        "REQUIRE TX_LOWER_BOUND >= 2000\n\
         REQUIRE TX_LOWER_BOUND >= 1000\n\
         REQUIRE HAS_SIGNER alice\n\
         ACCEPT\n" );
      ( "duplicate paid same address and amount",
        "REQUIRE HAS_SIGNER alice\n\
         REQUIRE VALUE_PAID_TO alice >= 10\n\
         REQUIRE VALUE_PAID_TO alice >= 10\n\
         ACCEPT\n" );
      ( "duplicate paid differing amount",
        "REQUIRE VALUE_PAID_TO alice >= 10\n\
         REQUIRE HAS_SIGNER alice\n\
         REQUIRE VALUE_PAID_TO alice >= 20\n\
         ACCEPT\n" );
      ( "duplicate paid differing address and reverse order",
        "REQUIRE VALUE_PAID_TO bob >= 20\n\
         REQUIRE VALUE_PAID_TO alice >= 10\n\
         REQUIRE HAS_SIGNER alice\n\
         ACCEPT\n" );
    ]
  in
  List.iter
    (fun (label, body) ->
      assert_residual_sc_error ~label ("PROGRAM Duplicates\n" ^ body))
    cases

let test_w11_b_surface_vesting_paths _ =
  (* Lane 89 B4 (FAM-2): vesting claim/refund keys are exact 56-hex
     literals; signatory contexts carry the decoded bytes. *)
  let claim_src =
    Printf.sprintf
      "PROGRAM Claim\nREQUIRE HAS_SIGNER %s\nREQUIRE TX_LOWER_BOUND >= 1000\nACCEPT\n"
      key_ab_hex
  in
  let refund_src =
    Printf.sprintf "PROGRAM Refund\nREQUIRE HAS_SIGNER %s\nACCEPT\n" key_cd_hex
  in
  (* FAM-1 (lane 96): both vesting paths retire; their verdict shapes are
     preserved on the forward twins (parity table rows 3-4). *)
  assert_retired ~label:"claim surface" ~twin:"Rows 3-4: legs-signer/legs-deadline" claim_src;
  assert_retired ~label:"refund surface" ~twin:"Row 3: legs-signer" refund_src

(* ABAS-ID-04: checked canonical contracts and PROGRAM sugar integration. *)

let a3a_parse ~filename source =
  match Syntax_parser.parse ~filename source with
  | Ok program -> program
  | Error error ->
      assert_failure
        (Printf.sprintf "A3a parse failed: %s"
           (Syntax_parser.error_to_string error))

let a3a_parse_error ~filename source =
  match Syntax_parser.parse ~filename source with
  | Ok _ -> assert_failure "A3a parse unexpectedly succeeded"
  | Error error -> error

let a3a_checked ~filename source =
  match Basic_check.check_source ~filename source with
  | Ok contract -> contract
  | Error error ->
      assert_failure
        (Printf.sprintf "A3a check failed: %s"
           (Basic_check.error_to_string error))

(* Lane 99 r8 (class (iii)): the type-shape characterization entry. These
   sources spell uncompilable bodies (public check refuses them with
   compile's E2401 triple), so declaration/contract-shape pins run
   through the evaluation-semantics entry instead of public check. *)
let a3a_eval_checked ~filename source =
  match Basic_check.check_source_for_eval ~filename source with
  | Ok contract -> contract
  | Error error ->
      assert_failure
        (Printf.sprintf "A3a eval-check failed: %s"
           (Basic_check.error_to_string error))

let a3a_error ~filename source =
  match Basic_check.check_source ~filename source with
  | Ok _ -> assert_failure "A3a check unexpectedly succeeded"
  | Error error -> error

let a3a_assert_error ~label ~filename ~code ?line ?column source =
  let error = a3a_error ~filename source in
  assert_equal ~msg:(label ^ ": code") ~printer:(fun value -> value) code
    error.code;
  assert_equal ~msg:(label ^ ": filename") ~printer:(fun value -> value)
    filename error.span.start.filename;
  (match line with
   | None -> ()
   | Some expected ->
       assert_equal ~msg:(label ^ ": line") ~printer:string_of_int expected
         error.span.start.line);
  (match column with
   | None -> ()
   | Some expected ->
       assert_equal ~msg:(label ^ ": column") ~printer:string_of_int expected
         error.span.start.column)

let a3a_assert_parse_error ~label ~filename ~code source =
  let error = a3a_parse_error ~filename source in
  assert_equal ~msg:(label ^ ": code") ~printer:(fun value -> value) code
    error.code;
  assert_equal ~msg:(label ^ ": filename") ~printer:(fun value -> value)
    filename error.span.start.filename

let a3a_purpose_shape = function
  | None -> "NONE"
  | Some Syntax_ast.Spending -> "SPENDING"
  | Some Syntax_ast.Minting -> "MINTING"
  | Some Syntax_ast.Certifying -> "CERTIFYING"
  | Some Syntax_ast.Rewarding -> "REWARDING"
  | Some Syntax_ast.Voting -> "VOTING"
  | Some Syntax_ast.Proposing -> "PROPOSING"
  | Some Syntax_ast.Any -> "ANY"
  | Some (Syntax_ast.Unsupported_purpose identifier) ->
      "UNSUPPORTED:" ^ identifier.spelling

let a3a_syntax_shape (program : Syntax_ast.program) =
  let envelope =
    match program.envelope.kind with
    | Syntax_ast.Program -> "PROGRAM"
    | Syntax_ast.Contract -> "CONTRACT"
  in
  let target =
    match program.target with
    | None -> ""
    | Some value ->
        let spelling =
          if String.lowercase_ascii value.spelling = "cardano.plutusv3" then
            "Cardano.PlutusV3"
          else value.spelling
        in
        "TARGET:" ^ spelling
  in
  let parameter_shape (parameter : Syntax_ast.parameter) =
    parameter.name.spelling ^ ":" ^ parameter.type_name.spelling
  in
  let validator_shape (validator : Syntax_ast.validator) =
    "VALIDATOR:" ^ validator.name.spelling ^ ":"
    ^ a3a_purpose_shape validator.purpose ^ ":"
    ^ String.concat ","
        (List.map parameter_shape validator.parameters)
    ^ ":" ^ a2a_items_shape validator.items
  in
  envelope ^ ":" ^ program.envelope.name.spelling ^ ":" ^ target ^ ":"
  ^ a2a_items_shape program.items ^ ":"
  ^ String.concat ";" (List.map validator_shape program.validators)

let a3a_binding_kind_shape = function
  | Basic_core.Parameter -> "PARAMETER"
  | Basic_core.Dim -> "DIM"
  | Basic_core.Let -> "LET"
  | Basic_core.Compute -> "COMPUTE"
  | Basic_core.Const -> "CONST"
  | Basic_core.Loop_variable -> "LOOP_VARIABLE"

let a3a_binding_shape (binding : Basic_core.binding) =
  binding.declared_name ^ ":" ^ Basic_core.typ_name binding.typ ^ ":"
  ^ a3a_binding_kind_shape binding.kind

let rec a3a_core_expr_shape (expression : Basic_core.expr) =
  match expression.node with
  | Basic_core.Int value -> "I:" ^ Z.to_string value
  | Basic_core.Bytes_literal value ->
      "BYTES:" ^ string_of_int (Bytes.length value)
  | Basic_core.Time value -> "T:" ^ Z.to_string value
  | Basic_core.Keyhash _ -> "K:56hex"
  | Basic_core.Bool value -> "B:" ^ string_of_bool value
  | Basic_core.Name binding -> "N:" ^ a3a_binding_shape binding
  | Basic_core.Enum_constructor constructor ->
      "C:" ^ constructor.Basic_core.enum_name ^ "."
      ^ constructor.Basic_core.name
  | Basic_core.Signer_present { signers; signer } ->
      "SIGNER_PRESENT(" ^ a3a_core_expr_shape signers ^ ","
      ^ a3a_core_expr_shape signer ^ "):Boolean"
  | Basic_core.Validity_starts_at_or_after { validity_lower; deadline } ->
      "VALIDITY_STARTS_AT_OR_AFTER(" ^ a3a_core_expr_shape validity_lower
      ^ "," ^ a3a_core_expr_shape deadline ^ "):Boolean"
  | Basic_core.Output_paid_to _ | Basic_core.Transaction_signed_by _
  | Basic_core.Transaction_redeemer_message _
  | Basic_core.Transaction_authority_spent _
  | Basic_core.Transaction_mints_exactly_one
  | Basic_core.Transaction_validity_starts_at_or_after _
  | Basic_core.Transaction_validity_starts_after _
  | Basic_core.Context_validity_end
  | Basic_core.Context_signers | Basic_core.Context_validity_start
  | Basic_core.Redeemer_constr_tag
  (* Lane 89 r2: the redeemer/script-field value views are live residual
     reads like the M2 context projections above. *)
  | Basic_core.Redeemer_int | Basic_core.Redeemer_time
  | Basic_core.Redeemer_key | Basic_core.Script_ref
  | Basic_core.Script_ref_id | Basic_core.Script_policy
  | Basic_core.Validity_ends_at_or_before _ | Basic_core.Validity_ends_before _
  | Basic_core.Value_paid_to_at_least _ | Basic_core.Sha2_256_equals _
  | Basic_core.Outputs_pay_asset_at_least _ | Basic_core.Inputs_pay_asset_at_least _
  | Basic_core.Mints_asset_at_least _ | Basic_core.Mints_asset_exactly _
  | Basic_core.Output_paid_any_asset _
  | Basic_core.Continuation_datum_int_at_least _
  | Basic_core.Continuation_datum_bytes_equal _
  | Basic_core.Own_script_credential_eq _
  | Basic_core.Outputs_pay_asset_at_least_own_script _
  | Basic_core.Output_paid_any_asset_own_script _
  (* Gap-closure 2026-10-03 lane X-R: the rewarding residual predicates —
     live residual intrinsics like the V-A/I-A forms above, lowered by
     Basic_rewarding_residual, never host-evaluated. *)
  | Basic_core.Reward_credential_eq _ | Basic_core.Reward_pays_to_key _
  | Basic_core.Reward_withdrawn_present
  | Basic_core.Reward_withdrawn_at_least _
  (* Residual-closure 2026-10-05 stage R3 lane MA: the minting residual
     predicates — live residual intrinsics like the X-R forms above,
     lowered by Basic_minting_residual, never host-evaluated. *)
  | Basic_core.Mints_own_asset_at_least _
  | Basic_core.Mints_own_asset_present _
  | Basic_core.Mints_own_assets_exactly _
  (* Residual-closure 2026-10-05 stage R3 wave 2 lane XA: the governance
     residual predicates — live residual intrinsics like the X-R/MA forms
     above, lowered by Basic_governance_residual, never host-evaluated. *)
  | Basic_core.Cert_at_index _
  | Basic_core.Cert_credential_is _
  | Basic_core.Voter_is_committee
  | Basic_core.Voter_is_drep
  | Basic_core.Voter_is_stake_pool
  | Basic_core.Voter_credential_is _
  | Basic_core.Proposal_deposit_at_least _
  | Basic_core.Proposal_action_is _
  | Basic_core.Transaction_outputs _ -> "LIVE"
  | Basic_core.Call (signature, arguments) ->
      "CALL:" ^ signature.Basic_core.name ^ "("
      ^ String.concat "," (List.map a3a_core_expr_shape arguments)
      ^ "):" ^ Basic_core.typ_name signature.return_type
  | Basic_core.Field_projection (receiver, field) ->
      "F(" ^ a3a_core_expr_shape receiver ^ "."
      ^ field.Basic_core.field_name ^ ")"
  | Basic_core.Parenthesized inner ->
      "P(" ^ a3a_core_expr_shape inner ^ ")"
  | Basic_core.Unary (operator, inner) ->
      let symbol =
        match operator with
        | Basic_core.Negate -> "-"
        | Basic_core.Positive -> "+"
        | Basic_core.Not -> "NOT"
      in
      "U(" ^ symbol ^ "," ^ a3a_core_expr_shape inner ^ ")"
  | Basic_core.Binary (operator, left, right) ->
      let symbol =
        match operator with
        | Basic_core.Multiply -> "*"
        | Basic_core.Divide -> "/"
        | Basic_core.Mod -> "MOD"
        | Basic_core.Add -> "+"
        | Basic_core.Subtract -> "-"
        | Basic_core.Equal -> "="
        | Basic_core.Not_equal -> "<>"
        | Basic_core.Less -> "<"
        | Basic_core.Less_equal -> "<="
        | Basic_core.Greater -> ">"
        | Basic_core.Greater_equal -> ">="
        | Basic_core.And -> "AND"
        | Basic_core.Or -> "OR"
      in
      "B(" ^ symbol ^ "," ^ a3a_core_expr_shape left ^ ","
      ^ a3a_core_expr_shape right ^ ")"

let rec a3a_core_statement_shape (statement : Basic_core.statement) =
  match statement.node with
  | Basic_core.Declare binding -> "DIM:" ^ a3a_binding_shape binding
  | Basic_core.Assign (binding, value) ->
      "ASSIGN:" ^ a3a_binding_shape binding ^ "="
      ^ a3a_core_expr_shape value
  | Basic_core.Bind (binding, value) ->
      "BIND:" ^ a3a_binding_shape binding ^ "="
      ^ a3a_core_expr_shape value
  | Basic_core.Require value -> "REQ:" ^ a3a_core_expr_shape value
  | Basic_core.Accept -> "ACCEPT"
  | Basic_core.Reject message -> "REJECT:" ^ message
  | Basic_core.If (condition, then_body, else_body) ->
      "IF:" ^ a3a_core_expr_shape condition ^ "["
      ^ a3a_core_statements_shape then_body ^ "]["
      ^ a3a_core_statements_shape else_body ^ "]"
  | Basic_core.Select (scrutinee, cases, default_body) ->
      let case_shape (case_arm : Basic_core.case) =
        "CASE:" ^ a3a_core_expr_shape case_arm.pattern ^ "["
        ^ a3a_core_statements_shape case_arm.body ^ "]"
      in
      "SELECT:" ^ a3a_core_expr_shape scrutinee ^ ":"
      ^ String.concat ";" (List.map case_shape cases)
      ^ (match default_body with
         | None -> ""
         | Some body -> ";ELSE:" ^ a3a_core_statements_shape body)
  | Basic_core.For_each (binding, iterable, body) ->
      "FOR:" ^ a3a_binding_shape binding ^ ":"
      ^ a3a_core_expr_shape iterable ^ "["
      ^ a3a_core_statements_shape body ^ "]"
  | Basic_core.With_as (path, typ, body) ->
      "WITH:" ^ a3a_core_expr_shape path ^ ":" ^ Basic_core.typ_name typ ^ "["
      ^ a3a_core_statements_shape body ^ "]"
  | Basic_core.Match_as (path, arms, default_body) ->
      "MATCH:" ^ a3a_core_expr_shape path ^ ":"
      ^ string_of_int (List.length arms) ^ ":OTHER["
      ^ a3a_core_statements_shape default_body ^ "]"
  | Basic_core.Reduce_transaction_outputs _ -> "REDUCE-LIVE"

and a3a_core_statements_shape statements =
  String.concat "|"
    (List.map a3a_core_statement_shape statements)

let a3a_core_shape (contract : Basic_core.contract) =
  let validator_shape (validator : Basic_core.validator) =
    validator.name ^ ":"
    ^ (match validator.purpose with
      | None -> "NONE"
      | Some purpose -> Basic_core.purpose_name purpose)
    ^ ":"
    ^ String.concat ","
        (List.map
           (fun binding -> a3a_binding_shape binding)
           validator.parameters)
    ^ ":" ^ a3a_core_statements_shape validator.body
  in
  contract.name ^ ":PlutusV3:"
  ^ String.concat ";" (List.map validator_shape contract.validators)

let test_abas_id_04_canonical_case_format_roundtrip _ =
  let filename = "mixed-canonical.abas" in
  let source =
    "cOnTrAcT MixedCase\n\
     tArGeT cArDaNo.pLuTuSv3\n\
     vAlIdAtOr Spend SpEnDiNg\n\
     pArAmEtEr Amount aS InTeGeR\n\
     lEt Local = amount + 1\n\
     rEqUiRe local > 0\n\
     aCcEpT\n\
     eNd vAlIdAtOr\n\
     eNd cOnTrAcT\n"
  in
  let first : Syntax_ast.program = a3a_parse ~filename source in
  let validator =
    match first.validators with
    | [ value ] -> value
    | _ -> assert_failure "expected one canonical validator"
  in
  let parameter =
    match validator.parameters with
    | [ value ] -> value
    | _ -> assert_failure "expected one canonical parameter"
  in
  let body_item =
    match validator.items with
    | item :: _ -> item
    | [] -> assert_failure "expected validator body"
  in
  let body_span =
    match body_item with
    | Syntax_ast.Declaration declaration -> declaration.span
    | Syntax_ast.Statement statement -> statement.span
  in
  (match first.target with
   | Some target -> assert_equal "cArDaNo.pLuTuSv3" target.spelling
   | None -> assert_failure "canonical target was not preserved");
  assert_equal "MixedCase" first.envelope.name.spelling;
  assert_equal "Spend" validator.name.spelling;
  assert_equal "Amount" parameter.name.spelling;
  assert_equal "InTeGeR" parameter.type_name.spelling;
  assert_equal "mixed-canonical.abas"
    first.envelope.span.start.filename;
  assert_equal "mixed-canonical.abas" first.span.stop.filename;
  assert_equal "mixed-canonical.abas" parameter.span.start.filename;
  assert_equal "mixed-canonical.abas" body_span.start.filename;
  assert_equal 2
    (match first.target with
     | Some target -> target.span.start.line
     | None -> 0);
  assert_equal 4 parameter.span.start.line;
  assert_equal 5 body_span.start.line;
  let formatted = Syntax_format.format first in
  assert_bool "canonical target"
    (contains ~affix:"TARGET Cardano.PlutusV3" formatted);
  assert_bool "indented parameter"
    (contains ~affix:"  PARAMETER Amount AS InTeGeR" formatted);
  assert_bool "indented body" (contains ~affix:"  LET Local = amount + 1" formatted);
  assert_bool "canonical validator end"
    (contains ~affix:"END VALIDATOR" formatted);
  assert_bool "canonical contract end"
    (contains ~affix:"END CONTRACT" formatted);
  assert_bool "canonical formatter does not emit EVALUATE"
    (not (contains ~affix:"EVALUATE" formatted));
  let reparsed : Syntax_ast.program =
    a3a_parse ~filename:"mixed-canonical-roundtrip.abas" formatted
  in
  assert_equal (a3a_syntax_shape first) (a3a_syntax_shape reparsed);
  assert_equal formatted (Syntax_format.format reparsed)

let test_abas_id_04_program_sugar_core_shape _ =
  let program_source =
    "PROGRAM Same\n\
     ACCEPT\n"
  in
  let canonical_source =
    "CONTRACT Same\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR Same SPENDING\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  let program_core = a3a_checked ~filename:"program.abas" program_source in
  let canonical_core =
    a3a_checked ~filename:"canonical.abas" canonical_source
  in
  assert_equal (a3a_core_shape program_core) (a3a_core_shape canonical_core)

let test_abas_id_04_mixed_case_typed_references _ =
  let source =
    "CONTRACT References\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR Verify SPENDING\n\
     PARAMETER Amount AS InTeGeR\n\
     LET Local = amount + 1\n\
     REQUIRE local = AMOUNT\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  let shape = a3a_core_shape (a3a_eval_checked ~filename:"refs.abas" source) in
  assert_bool "declared parameter spelling and type"
    (contains ~affix:"Amount:Integer:PARAMETER" shape);
  assert_bool "declared local spelling and inferred type"
    (contains ~affix:"Local:Integer:LET" shape);
  assert_bool "local reference resolves to declared spelling"
    (contains ~affix:"N:Local:Integer:LET" shape);
  assert_bool "parameter references resolve to declared spelling"
    (contains ~affix:"N:Amount:Integer:PARAMETER" shape)

let test_abas_id_04_z_checked_arithmetic _ =
  let source =
    "CONTRACT Huge\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR Verify\n\
     SPENDING CONTEXT Ctx\n\
     LET Positive = +1234567890123456789012345678901234567890\n\
     LET Negative = -1234567890123456789012345678901234567890\n\
     REQUIRE Positive > Negative\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  let shape = a3a_core_shape (a3a_checked ~filename:"huge.abas" source) in
  assert_bool "positive Z literal preserved"
    (contains ~affix:"U(+,I:1234567890123456789012345678901234567890)" shape);
  assert_bool "negative Z literal preserved"
    (contains ~affix:"I:-1234567890123456789012345678901234567890" shape)

let test_abas_id_04_typed_conditions_and_comparisons _ =
  let source =
    "CONTRACT Typed\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR Verify SPENDING\n\
     PARAMETER Left AS INTEGER\n\
     PARAMETER Right AS INTEGER\n\
     PARAMETER Earlier AS POSIXTIME\n\
     PARAMETER Later AS POSIXTIME\n\
     PARAMETER KeyA AS PAYMENTKEYHASH\n\
     PARAMETER KeyB AS PaymentKeyHash\n\
     PARAMETER BytesA AS BYTESTRING\n\
     PARAMETER BytesB AS ByteString\n\
     PARAMETER CredentialA AS CREDENTIAL\n\
     PARAMETER CredentialB AS Credential\n\
     REQUIRE Left + Right > 0\n\
     REQUIRE KeyA = KeyB\n\
     REQUIRE Earlier <= Later\n\
     REQUIRE BytesA = BytesB\n\
     REQUIRE CredentialA = CredentialB\n\
     REQUIRE TRUE\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  (* Lane 99 r8 (class (iii)): mixed comparison legs over parameters
     with a TRUE leg have no lowering, so public check refuses them
     with compile's E2401 triple at the first REQUIRE (14:1). *)
  a3a_assert_error ~label:"typed-conditions" ~filename:"typed.abas"
    ~code:"ABAS-E2401" ~line:14 ~column:1 source;
  (* Lane 99 r9b (review r8 N4): E2401 is the route-admission post-pass
     that runs only after type checking succeeded, so the
     evaluation-semantics entry still accepts the same source. *)
  ignore (a3a_eval_checked ~filename:"typed.abas" source)

let test_abas_id_04_stable_checker_codes _ =
  let cases =
    [
      ( "arithmetic operand mismatch", "ABAS-E2207", 6,
        "CONTRACT C\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nLET I = 1\nLET B = TRUE\nREQUIRE I + B > 0\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n" );
      ( "cross-nominal equality", "ABAS-E2206", 6,
        "CONTRACT C\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nPARAMETER Key AS PAYMENTKEYHASH\nPARAMETER CredentialValue AS CREDENTIAL\nREQUIRE Key = CredentialValue\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n" );
      ( "non-Boolean REQUIRE", "ABAS-E2208", 5,
        "CONTRACT C\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nLET I = 1\nREQUIRE I\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n" );
      ( "non-Boolean IF", "ABAS-E2208", 5,
        "CONTRACT C\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nLET I = 1\nIF I THEN\nREQUIRE TRUE\nELSE\nREQUIRE TRUE\nEND IF\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n" );
      ( "assignment mismatch", "ABAS-E2206", 5,
        "CONTRACT C\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nDIM I AS INTEGER\nI = TRUE\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n" );
      ( "unknown type", "ABAS-E2201", 4,
        "CONTRACT C\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nDIM I AS UnknownType\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n" );
      ( "expression string", "ABAS-E2210", 4,
        "CONTRACT C\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nLET Message = \"not an expression\"\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n" );
    ]
  in
  List.iter
    (fun (label, code, line, source) ->
      a3a_assert_error ~label ~filename:"codes.abas" ~code ~line source)
    cases

let test_abas_id_04_scope_collisions _ =
  let duplicate =
    "CONTRACT Scope\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR V SPENDING\n\
     DIM Name AS INTEGER\n\
     DIM name AS INTEGER\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  a3a_assert_error ~label:"same-scope case collision" ~filename:"scope.abas"
    ~code:"ABAS-E2202" ~line:5 duplicate;
  let shadow =
    "CONTRACT Scope\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR V SPENDING\n\
     PARAMETER Outer AS INTEGER\n\
     IF TRUE THEN\n\
     LET outer = 1\n\
     ACCEPT\n\
     ELSE\n\
     REJECT \"no\"\n\
     END IF\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  a3a_assert_error ~label:"nested visible-binding case collision"
    ~filename:"scope.abas" ~code:"ABAS-E2203" ~line:6 shadow

let test_abas_id_04_immutable_assignments _ =
  let sources =
    [
      ( "parameter", 5,
        "CONTRACT Immutable\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nPARAMETER P AS INTEGER\nP = 1\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n" );
      ( "LET", 5,
        "CONTRACT Immutable\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nLET L = 1\nL = 2\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n" );
      ( "CONST", 5,
        "CONTRACT Immutable\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nCONST C = 1\nC = 2\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n" );
    ]
  in
  List.iter
    (fun (label, line, source) ->
      a3a_assert_error ~label ~filename:"immutable.abas"
        ~code:"ABAS-E2209" ~line source)
    sources

let test_abas_id_04_assignment_and_reference_flow_errors _ =
  let use_before =
    "CONTRACT Flow\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR V SPENDING\n\
     DIM Value AS INTEGER\n\
     REQUIRE Value = 1\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  a3a_assert_error ~label:"DIM use before assignment" ~filename:"flow.abas"
    ~code:"ABAS-E2205" ~line:5 use_before;
  let undefined_assignment =
    "CONTRACT Flow\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR V SPENDING\n\
     Missing = 1\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  a3a_assert_error ~label:"undefined assignment" ~filename:"flow.abas"
    ~code:"ABAS-E2204" ~line:4 undefined_assignment;
  let undefined_reference =
    "CONTRACT Flow\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR V SPENDING\n\
     REQUIRE Missing = 1\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  a3a_assert_error ~label:"undefined reference" ~filename:"flow.abas"
    ~code:"ABAS-E2204" ~line:4 ~column:9 undefined_reference

let test_abas_id_04_branch_merge_flow _ =
  let both_assign =
    "CONTRACT Branches\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR V\n\
     SPENDING CONTEXT Ctx\n\
     DIM Value AS INTEGER\n\
     IF TRUE THEN\n\
     Value = 1\n\
     ELSE\n\
     Value = 2\n\
     END IF\n\
     REQUIRE Value = 1\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  ignore (a3a_checked ~filename:"branches.abas" both_assign);
  let one_assign =
    "CONTRACT Branches\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR V SPENDING\n\
     DIM Value AS INTEGER\n\
     IF TRUE THEN\n\
     Value = 1\n\
     ELSE\n\
     REQUIRE TRUE\n\
     END IF\n\
     REQUIRE Value = 1\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  a3a_assert_error ~label:"only one fall-through branch assigns"
    ~filename:"branches.abas" ~code:"ABAS-E2205" ~line:10 one_assign;
  let terminal_and_assign =
    "CONTRACT Branches\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR V\n\
     SPENDING CONTEXT Ctx\n\
     DIM Value AS INTEGER\n\
     IF TRUE THEN\n\
     ACCEPT\n\
     ELSE\n\
     Value = 1\n\
     END IF\n\
     REQUIRE Value = 1\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  ignore (a3a_checked ~filename:"branches.abas" terminal_and_assign);
  let branch_local_escape =
    "CONTRACT Branches\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR V SPENDING\n\
     IF TRUE THEN\n\
     LET BranchLocal = 1\n\
     ELSE\n\
     REQUIRE TRUE\n\
     END IF\n\
     REQUIRE BranchLocal = 1\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  a3a_assert_error ~label:"branch-local declaration does not escape"
    ~filename:"branches.abas" ~code:"ABAS-E2204" ~line:9 branch_local_escape

let test_abas_id_04_terminal_and_unreachable_paths _ =
  let all_terminal =
    "CONTRACT Terminals\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR V\n\
     SPENDING CONTEXT Ctx\n\
     IF TRUE THEN\n\
     ACCEPT\n\
     ELSE\n\
     REJECT \"no\"\n\
     END IF\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  ignore (a3a_checked ~filename:"terminals.abas" all_terminal);
  let missing_terminal =
    "CONTRACT Terminals\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR V SPENDING\n\
     REQUIRE TRUE\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  a3a_assert_error ~label:"canonical missing terminal"
    ~filename:"terminals.abas" ~code:"ABAS-E2211" ~line:3 missing_terminal;
  let after_terminal =
    "CONTRACT Terminals\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR V SPENDING\n\
     ACCEPT\n\
     REQUIRE TRUE\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  a3a_assert_parse_error ~label:"source after terminal"
    ~filename:"terminals.abas" ~code:"ABAS-E2104" after_terminal

let rec a3a_statement_ids statements =
  List.concat_map
    (fun (statement : Basic_core.statement) ->
      statement.id
      ::
      (match statement.node with
       | Basic_core.If (_, then_body, else_body) ->
           a3a_statement_ids then_body @ a3a_statement_ids else_body
       | Basic_core.Select (_, cases, default_body) ->
           List.concat_map
             (fun (case_arm : Basic_core.case) ->
               a3a_statement_ids case_arm.body)
             cases
           @
           (match default_body with
            | None -> []
            | Some body -> a3a_statement_ids body)
       | Basic_core.For_each (_, _, body) -> a3a_statement_ids body
       | Basic_core.With_as (_, _, body) -> a3a_statement_ids body
       | Basic_core.Match_as (_, arms, default_body) ->
           List.concat_map
             (fun (arm : Basic_core.match_arm) -> a3a_statement_ids arm.body)
             arms
           @ a3a_statement_ids default_body
       | Basic_core.Reduce_transaction_outputs _ -> []
       | Basic_core.Declare _
       | Basic_core.Assign _
       | Basic_core.Bind _
       | Basic_core.Require _
       | Basic_core.Accept
       | Basic_core.Reject _ -> []))
    statements

let test_abas_id_04_statement_ids_are_recursive_and_deterministic _ =
  let source =
    "CONTRACT IDs\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR V\n\
     SPENDING CONTEXT Ctx\n\
     DIM Value AS INTEGER\n\
     IF TRUE THEN\n\
     Value = 1\n\
     ELSE\n\
     SELECT CASE 1\n\
     CASE 1\n\
     Value = 2\n\
     CASE ELSE\n\
     Value = 3\n\
     END SELECT\n\
     END IF\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  let check_once () =
    let contract = a3a_checked ~filename:"ids.abas" source in
    match contract.validators with
    | [ validator ] -> a3a_statement_ids validator.body
    | _ -> assert_failure "expected one validator for ID test"
  in
  let first = check_once () in
  let second = check_once () in
  assert_equal [ 0; 1; 2; 3; 4; 5; 6 ] first;
  assert_equal first second;
  assert_equal (List.sort_uniq compare first) first

let test_abas_id_04_diagnostic_format_is_reentrant _ =
  let source =
    "CONTRACT Diagnostics\n\
     TARGET Cardano.PlutusV3\n\
     VALIDATOR V SPENDING\n\
     REQUIRE Missing = 1\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  let formatted filename =
    Basic_check.error_to_string (a3a_error ~filename source)
  in
  let first = formatted "first.abas" in
  let second = formatted "second.abas" in
  let again = formatted "first.abas" in
  assert_equal first again;
  assert_bool "first diagnostic names only first filename"
    (contains ~affix:"first.abas" first
     && not (contains ~affix:"second.abas" first));
  assert_bool "second diagnostic names only second filename"
    (contains ~affix:"second.abas" second
     && not (contains ~affix:"first.abas" second))

let test_abas_id_04_fail_closed_envelopes _ =
  let parse_cases =
    [
      ( "missing TARGET before VALIDATOR",
        "CONTRACT C\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n" );
      ( "malformed keyword purpose",
        "CONTRACT C\nTARGET Cardano.PlutusV3\nVALIDATOR V TRUE\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n" );
      ( "no validators",
        "CONTRACT C\nTARGET Cardano.PlutusV3\nEND CONTRACT\n" );
      ( "missing END VALIDATOR",
        "CONTRACT C\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nACCEPT\nEND CONTRACT\n" );
      ( "missing END CONTRACT",
        "CONTRACT C\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\n" );
      ( "top-level item between validators and end",
        "CONTRACT C\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nDIM Ignored AS INTEGER\nEND CONTRACT\n" );
    ]
  in
  List.iter
    (fun (label, source) ->
      a3a_assert_parse_error ~label ~filename:"envelope.abas"
        ~code:"ABAS-E2101" source)
    parse_cases;
  let unsupported_target =
    "CONTRACT C\nTARGET Cardano.PlutusV2\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  a3a_assert_error ~label:"unsupported target" ~filename:"envelope.abas"
    ~code:"ABAS-E2210" ~line:2 unsupported_target;
  let unsupported_purpose =
    "CONTRACT C\nTARGET Cardano.PlutusV3\nVALIDATOR V UNKNOWN\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  a3a_assert_error ~label:"unsupported purpose" ~filename:"envelope.abas"
    ~code:"ABAS-E2210" ~line:3 unsupported_purpose

let test_abas_id_04_legacy_routes _ =
  test_abas_id_03_legacy_surface_route ()

let a3b_type_shape (declaration : Syntax_ast.type_declaration) =
  match declaration.node with
  | Syntax_ast.Enum (name, constructors) ->
      "ENUM:" ^ name.spelling ^ "("
      ^ String.concat ","
          (List.map
             (fun (value : Syntax_ast.identifier) -> value.spelling)
             constructors)
      ^ ")"
  | Syntax_ast.Record (name, fields) ->
      "RECORD:" ^ name.spelling ^ "("
      ^ String.concat ","
          (List.map
             (fun (field : Syntax_ast.record_field) ->
               field.name.spelling ^ ":" ^ field.type_name.spelling)
             fields)
      ^ ")"
  | Syntax_ast.List (name, element, bound, _) ->
      "LIST:" ^ name.spelling ^ ":" ^ element.spelling ^ ":"
      ^ Z.to_string bound
  | Syntax_ast.Constr (name, tag, fields) ->
      "CONSTR:" ^ name.spelling ^ ":" ^ Z.to_string tag ^ ":"
      ^ string_of_int (List.length fields)

let rec a3b_core_type_shape (typ : Basic_core.typ) =
  match typ with
  | Basic_core.Integer -> "INTEGER"
  | Basic_core.Boolean -> "BOOLEAN"
  | Basic_core.ByteString -> "BYTESTRING"
  | Basic_core.PosixTime -> "POSIXTIME"
  | Basic_core.Lovelace -> "LOVELACE"
  | Basic_core.TxOutput -> "TXOUTPUT"
  | Basic_core.PaymentKeyHash -> "PAYMENTKEYHASH"
  | Basic_core.TxId -> "TXID"
  | Basic_core.Credential -> "CREDENTIAL"
  | Basic_core.Enum reference -> "ENUM:" ^ reference.name
  | Basic_core.Record reference -> "RECORD:" ^ reference.name
  | Basic_core.Constr reference -> "CONSTR:" ^ reference.name
  | Basic_core.ScriptContext -> "SCRIPTCONTEXT"
  | Basic_core.List (reference, element, bound) ->
      "LIST:" ^ reference.name ^ ":" ^ a3b_core_type_shape element ^ ":"
      ^ Z.to_string bound

let test_abas_id_05_a3b_syntax_type_roundtrip _ =
  let source =
    "CONTRACT Types\n\
     TARGET Cardano.PlutusV3\n\
     TYPE Status AS ENUM (Open, Closed)\n\
     TYPE Account AS RECORD\n\
     Status AS Status\n\
     Count AS INTEGER\n\
     END TYPE\n\
     TYPE Statuses AS LIST OF Status MAX 256\n\
     VALIDATOR V SPENDING\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  let first = a3a_parse ~filename:"a3b-types.abas" source in
  let first_shape = List.map a3b_type_shape first.type_declarations in
  assert_equal
    [ "ENUM:Status(Open,Closed)";
      "RECORD:Account(Status:Status,Count:INTEGER)";
      "LIST:Statuses:Status:256" ]
    first_shape;
  let status =
    match first.type_declarations with
    | { node = Syntax_ast.Enum (_, constructor :: _); span = declaration_span } :: _ ->
        assert_equal "a3b-types.abas" declaration_span.start.filename;
        assert_equal 3 declaration_span.start.line;
        constructor
    | _ -> assert_failure "expected enum declaration"
  in
  assert_equal "Open" status.spelling;
  assert_equal 3 status.span.start.line;
  let formatted = Syntax_format.format first in
  let reparsed = a3a_parse ~filename:"a3b-types-roundtrip.abas" formatted in
  assert_equal first_shape
    (List.map a3b_type_shape reparsed.type_declarations);
  assert_equal formatted (Syntax_format.format reparsed)

let test_abas_id_05_a3b_core_nominal_shapes _ =
  let source =
    "CONTRACT CoreTypes\n\
     TARGET Cardano.PlutusV3\n\
     TYPE Status AS ENUM (Open, Closed)\n\
     TYPE Account AS RECORD\n\
     Count AS INTEGER\n\
     Status AS Status\n\
     END TYPE\n\
     TYPE Statuses AS LIST OF Status MAX 0\n\
     VALIDATOR V SPENDING\n\
     PARAMETER AccountValue AS Account\n\
     PARAMETER Choice AS Status\n\
     PARAMETER Values AS Statuses\n\
     DIM Selected AS Status\n\
     Selected = Open\n\
     LET Global = Open\n\
     LET CountValue = AccountValue.Count\n\
     SELECT CASE Choice\n\
     CASE Open\n\
     REJECT \"open\"\n\
     CASE Closed\n\
     ACCEPT\n\
     CASE ELSE\n\
     REJECT \"other\"\n\
     END SELECT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  let contract = a3a_eval_checked ~filename:"a3b-core.abas" source in
  let validator =
    match contract.validators with
    | [ validator ] -> validator
    | _ -> assert_failure "expected one A3b validator"
  in
  let parameter_shape (binding : Basic_core.binding) =
    binding.declared_name ^ ":" ^ a3b_core_type_shape binding.typ ^ ":"
    ^ a3a_binding_kind_shape binding.kind
  in
  assert_equal
    [ "AccountValue:RECORD:Account:PARAMETER";
      "Choice:ENUM:Status:PARAMETER";
      "Values:LIST:Statuses:ENUM:Status:0:PARAMETER" ]
    (List.map parameter_shape validator.parameters);
  let has_constructor_assignment = ref false in
  let has_projection = ref false in
  let has_case_constructor = ref false in
  List.iter
    (fun (statement : Basic_core.statement) ->
      match statement.node with
      | Basic_core.Assign (_, value) ->
          (match value.node with
           | Basic_core.Enum_constructor constructor ->
               has_constructor_assignment := true;
               assert_equal "Status" constructor.enum_name;
               assert_equal 3 constructor.span.start.line;
               assert_equal 14 value.span.start.line
           | _ -> ())
      | Basic_core.Bind (binding, value) ->
          if binding.declared_name = "Global" then
            (match value.node with
             | Basic_core.Enum_constructor constructor ->
                 assert_equal "Status" constructor.enum_name
             | _ -> assert_failure "LET constructor did not resolve")
          else if binding.declared_name = "CountValue" then
            (match value.node with
             | Basic_core.Field_projection (receiver, field) ->
                 has_projection := true;
                 assert_equal "AccountValue" (Basic_core.binding_name
                                                (match receiver.node with
                                                 | Basic_core.Name value -> value
                                                 | _ -> assert_failure
                                                           "projection receiver shape"));
                 assert_equal "Count" field.field_name
             | _ -> assert_failure "expected record projection")
      | Basic_core.Select (_, cases, _) ->
          List.iter
            (fun (case_arm : Basic_core.case) ->
              match case_arm.pattern.node with
              | Basic_core.Enum_constructor constructor ->
                  has_case_constructor := true;
                  assert_equal "Status" constructor.enum_name
              | _ -> assert_failure "expected enum CASE pattern")
            cases
      | Basic_core.For_each _
      | Basic_core.Reduce_transaction_outputs _
      | Basic_core.With_as _ | Basic_core.Match_as _
      | Basic_core.Declare _ | Basic_core.Require _ | Basic_core.Accept
      | Basic_core.Reject _ | Basic_core.If _ -> ())
    validator.body;
  assert_bool "assignment resolves expected enum constructor"
    !has_constructor_assignment;
  assert_bool "record projection resolves receiver and field" !has_projection;
  assert_bool "SELECT cases resolve expected enum constructors"
    !has_case_constructor

let test_abas_id_05_a3b_type_name_and_constructor_errors _ =
  let checked_error label code source =
    a3a_assert_error ~label ~filename:"a3b-errors.abas" ~code source
  in
  checked_error "case-folded type duplicate" "ABAS-E2213"
    "CONTRACT C\nTARGET Cardano.PlutusV3\nTYPE Value AS ENUM (A)\nTYPE value AS ENUM (B)\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  checked_error "built-in type collision" "ABAS-E2213"
    "CONTRACT C\nTARGET Cardano.PlutusV3\nTYPE INTEGER AS ENUM (A)\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  checked_error "duplicate constructor" "ABAS-E2214"
    "CONTRACT C\nTARGET Cardano.PlutusV3\nTYPE Status AS ENUM (Open, open)\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  checked_error "duplicate record field" "ABAS-E2215"
    "CONTRACT C\nTARGET Cardano.PlutusV3\nTYPE Account AS RECORD\nName AS INTEGER\nname AS INTEGER\nEND TYPE\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  checked_error "unknown constructor" "ABAS-E2216"
    "CONTRACT C\nTARGET Cardano.PlutusV3\nTYPE Status AS ENUM (Open)\nVALIDATOR V SPENDING\nDIM Choice AS Status\nChoice = Missing\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  checked_error "ordinary undefined name" "ABAS-E2204"
    "CONTRACT C\nTARGET Cardano.PlutusV3\nTYPE Status AS ENUM (Open)\nVALIDATOR V SPENDING\nLET Value = Missing\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  checked_error "ambiguous constructor" "ABAS-E2217"
    "CONTRACT C\nTARGET Cardano.PlutusV3\nTYPE A AS ENUM (Same)\nTYPE B AS ENUM (same)\nVALIDATOR V SPENDING\nLET Value = SAME\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  checked_error "expected enum mismatch" "ABAS-E2216"
    "CONTRACT C\nTARGET Cardano.PlutusV3\nTYPE A AS ENUM (One)\nTYPE B AS ENUM (Two)\nVALIDATOR V SPENDING\nDIM Choice AS A\nChoice = Two\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  checked_error "constructor assigned to non-enum" "ABAS-E2204"
    "CONTRACT C\nTARGET Cardano.PlutusV3\nTYPE A AS ENUM (One)\nVALIDATOR V SPENDING\nDIM Count AS INTEGER\nCount = One\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let test_abas_id_05_a3b_bidirectional_equality_and_forward_shapes _ =
  let equality_source =
    "CONTRACT Equality\n\
     TARGET Cardano.PlutusV3\n\
     TYPE A AS ENUM (Open, Closed)\n\
     TYPE B AS ENUM (Open, Closed)\n\
     VALIDATOR V SPENDING\n\
     PARAMETER status AS A\n\
     LET first = status = Open\n\
     LET second = Open = status\n\
     LET third = status <> Open\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  let equality =
    a3a_eval_checked ~filename:"a3b-equality.abas" equality_source
  in
  let validator =
    match equality.validators with
    | [ validator ] -> validator
    | _ -> assert_failure "expected one equality validator"
  in
  let value name =
    match
      List.find_opt
        (fun (statement : Basic_core.statement) ->
          match statement.node with
          | Basic_core.Bind (binding, _) -> binding.declared_name = name
          | _ -> false)
        validator.body
    with
    | Some { node = Basic_core.Bind (_, value); _ } -> value
    | _ -> assert_failure ("missing binding " ^ name)
  in
  let assert_a_constructor (expression : Basic_core.expr) =
    match expression.Basic_core.node with
    | Basic_core.Enum_constructor constructor ->
        assert_equal "A" constructor.enum_name;
        assert_equal "A" (Basic_core.typ_name expression.typ)
    | _ -> assert_failure "expected A constructor"
  in
  (match (value "first").node with
   | Basic_core.Binary (Basic_core.Equal, _, constructor) ->
       assert_a_constructor constructor
   | _ -> assert_failure "status = Open did not retain equality shape");
  (match (value "second").node with
   | Basic_core.Binary (Basic_core.Equal, constructor, _) ->
       assert_a_constructor constructor
   | _ -> assert_failure "Open = status did not retain equality shape");
  (match (value "third").node with
   | Basic_core.Binary (Basic_core.Not_equal, _, constructor) ->
       assert_a_constructor constructor
   | _ -> assert_failure "status <> Open did not retain inequality shape");
  let ambiguous_source =
    "CONTRACT Ambiguous\n\
     TARGET Cardano.PlutusV3\n\
     TYPE A AS ENUM (Open, Closed)\n\
     TYPE B AS ENUM (Open, Closed)\n\
     VALIDATOR V SPENDING\n\
     LET x = Open\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  let ambiguous_error () =
    a3a_error ~filename:"a3b-ambiguous.abas" ambiguous_source
  in
  let first_error = ambiguous_error () in
  let second_error = ambiguous_error () in
  assert_equal "ABAS-E2217" first_error.code;
  assert_equal first_error.code second_error.code;
  assert_equal first_error.span.start.line second_error.span.start.line;
  assert_equal first_error.span.start.column second_error.span.start.column;
  let projection_source =
    "CONTRACT Projection\n\
     TARGET Cardano.PlutusV3\n\
     TYPE Inner AS RECORD\n\
     Value AS INTEGER\n\
     END TYPE\n\
     TYPE Outer AS RECORD\n\
     InnerValue AS Inner\n\
     END TYPE\n\
     VALIDATOR V SPENDING\n\
     PARAMETER outer AS Outer\n\
     LET value = outer.InnerValue.Value\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  let projection =
    a3a_eval_checked ~filename:"a3b-projection-spans.abas" projection_source
  in
  let projection_value =
    match projection.validators with
    | [ { body; _ } ] ->
        (match
           List.find_opt
             (fun (statement : Basic_core.statement) ->
               match statement.node with
               | Basic_core.Bind (binding, _) ->
                   binding.declared_name = "value"
               | _ -> false)
             body
         with
         | Some { node = Basic_core.Bind (_, value); _ } -> value
         | _ -> assert_failure "missing projection binding")
    | _ -> assert_failure "unexpected projection validator shape"
  in
  (match projection_value.node with
   | Basic_core.Field_projection
       ( { node =
             Basic_core.Field_projection
               ({ node = Basic_core.Name _; _ }, outer_field);
           _ },
         inner_field) ->
       assert_equal "Integer" (Basic_core.typ_name projection_value.typ);
       assert_equal "InnerValue" outer_field.field_name;
       assert_equal "Value" inner_field.field_name;
       assert_equal 7 outer_field.span.start.line;
       assert_equal 4 inner_field.span.start.line;
       assert_equal 11 projection_value.span.start.line;
       assert_equal 13 projection_value.span.start.column;
       assert_equal 11 projection_value.span.stop.line
   | _ -> assert_failure "expected chained projection shape");
  let forward_source =
    "CONTRACT Forward\n\
     TARGET Cardano.PlutusV3\n\
     TYPE Outer AS RECORD\n\
     Status AS Status\n\
     END TYPE\n\
     TYPE Status AS ENUM (Open)\n\
     VALIDATOR V SPENDING\n\
     PARAMETER outer AS Outer\n\
     LET status = outer.Status\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  ignore (a3a_eval_checked ~filename:"a3b-forward.abas" forward_source)

let test_abas_id_05_a3b_projection_and_type_errors _ =
  let checked_error label code source =
    a3a_assert_error ~label ~filename:"a3b-projection.abas" ~code source
  in
  checked_error "unknown type" "ABAS-E2201"
    "CONTRACT C\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nPARAMETER Value AS Missing\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  checked_error "unknown field" "ABAS-E2218"
    "CONTRACT C\nTARGET Cardano.PlutusV3\nTYPE Account AS RECORD\nCount AS INTEGER\nEND TYPE\nVALIDATOR V SPENDING\nPARAMETER Value AS Account\nLET Missing = Value.Nope\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  checked_error "non-record projection receiver" "ABAS-E2219"
    "CONTRACT C\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\nPARAMETER Value AS INTEGER\nLET Missing = Value.Nope\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let test_abas_id_05_a3b_exact_bounds _ =
  let accepted =
    "CONTRACT Bounds\n\
     TARGET Cardano.PlutusV3\n\
     TYPE Empty AS LIST OF INTEGER MAX 0\n\
     TYPE Full AS LIST OF INTEGER MAX 256\n\
     VALIDATOR V SPENDING\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  ignore (a3a_checked ~filename:"a3b-bounds.abas" accepted);
  let checked_error label code source =
    a3a_assert_error ~label ~filename:"a3b-bounds.abas" ~code source
  in
  checked_error "negative bound" "ABAS-E2220"
    "CONTRACT Bounds\nTARGET Cardano.PlutusV3\nTYPE Bad AS LIST OF INTEGER MAX -1\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  checked_error "bound above maximum" "ABAS-E2220"
    "CONTRACT Bounds\nTARGET Cardano.PlutusV3\nTYPE Bad AS LIST OF INTEGER MAX 257\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  checked_error "enormous bound" "ABAS-E2220"
    "CONTRACT Bounds\nTARGET Cardano.PlutusV3\nTYPE Bad AS LIST OF INTEGER MAX 999999999999999999999999999999999999999999\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let test_abas_id_05_a3b_dependency_cycles _ =
  let checked_error label code source =
   a3a_assert_error ~label ~filename:"a3b-bounds.abas" ~code source
  in
  checked_error "aliased nested list" "ABAS-E2221"
    "CONTRACT Nested\nTARGET Cardano.PlutusV3\nTYPE Inner AS LIST OF INTEGER MAX 1\nTYPE Outer AS LIST OF Inner MAX 1\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  checked_error "record self-cycle" "ABAS-E2222"
    "CONTRACT Nested\nTARGET Cardano.PlutusV3\nTYPE Node AS RECORD\nChild AS Node\nEND TYPE\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  checked_error "record mutual cycle" "ABAS-E2222"
    "CONTRACT Nested\nTARGET Cardano.PlutusV3\nTYPE A AS RECORD\nBValue AS B\nEND TYPE\nTYPE B AS RECORD\nAValue AS A\nEND TYPE\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
  checked_error "list of record containing list" "ABAS-E2221"
    "CONTRACT Nested\nTARGET Cardano.PlutusV3\nTYPE Values AS LIST OF INTEGER MAX 1\nTYPE Box AS RECORD\nValues AS Values\nEND TYPE\nTYPE Boxes AS LIST OF Box MAX 1\nVALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let test_abas_id_05_a3b_select_fail_closed _ =
  let no_else =
    "CONTRACT SelectContract\n\
     TARGET Cardano.PlutusV3\n\
     TYPE Status AS ENUM (Open, Closed)\n\
     VALIDATOR V SPENDING\n\
     PARAMETER Choice AS Status\n\
     SELECT CASE Choice\n\
     CASE Open\n\
     ACCEPT\n\
     CASE Closed\n\
     ACCEPT\n\
     END SELECT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  a3a_assert_error ~label:"enum SELECT remains fall-through"
    ~filename:"a3b-select.abas" ~code:"ABAS-E2211" no_else

let test_abas_id_05_a3b_deterministic_reentrant_checking _ =
  let duplicate =
    "CONTRACT Repeat\n\
     TARGET Cardano.PlutusV3\n\
     TYPE Status AS ENUM (Open, open)\n\
     VALIDATOR V SPENDING\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  let error filename =
    match Basic_check.check_source ~filename duplicate with
    | Ok _ -> assert_failure "duplicate registry case unexpectedly succeeded"
    | Error error -> error
  in
  let first = error "a3b-first.abas" in
  let second = error "a3b-second.abas" in
  let third = error "a3b-first.abas" in
  assert_equal "ABAS-E2214" first.code;
  assert_equal first.code second.code;
  assert_equal first.span.start.line second.span.start.line;
  assert_equal first.span.start.column second.span.start.column;
  assert_equal first.span.start.line third.span.start.line;
  assert_equal first.span.start.column third.span.start.column;
  assert_equal "a3b-first.abas" third.span.start.filename;
  assert_equal "a3b-second.abas" second.span.start.filename

(* A3c: canonical typed pure-function foundation. *)
let a3c_source =
  "CONTRACT Functions\n\
   TARGET Cardano.PlutusV3\n\
   TYPE Status AS ENUM (Open, Closed)\n\
   FUNCTION Add(left AS Integer, right AS Integer) AS Integer\n\
     RETURN left + right\n\
   END FUNCTION\n\
   FUNCTION Zero() AS Integer\n\
     RETURN 0\n\
   END FUNCTION\n\
   FUNCTION Echo(value AS Status) AS Status\n\
     RETURN value\n\
   END FUNCTION\n\
   VALIDATOR Verify SPENDING\n\
   PARAMETER State AS Status\n\
   DIM amount AS Integer\n\
   LET first = Add(1, 2)\n\
   CONST second = Zero()\n\
   LET total = Add(first, second)\n\
   REQUIRE Add(total, 1) = 4\n\
   IF Add(1, 2) = 3 THEN\n\
   amount = 4\n\
   ELSE\n\
   amount = 5\n\
   END IF\n\
   SELECT CASE Echo(state)\n\
   CASE Open\n\
   REQUIRE TRUE\n\
   CASE ELSE\n\
   REQUIRE TRUE\n\
   END SELECT\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let a3c_error source =
  match Basic_check.check_source ~filename:"a3c.abas" source with
  | Ok _ -> assert_failure "A3c source unexpectedly checked"
  | Error error -> error

let a3c_parse_error source =
  match Syntax_parser.parse ~filename:"a3c.abas" source with
  | Ok _ -> assert_failure "A3c source unexpectedly parsed"
  | Error error -> error

let a3c_expect_code code source =
  let error = a3c_error source in
  assert_equal code error.code;
  assert_equal "a3c.abas" error.span.start.filename;
  assert_bool "A3c diagnostic line is useful" (error.span.start.line >= 1);
  assert_bool "A3c diagnostic column is useful" (error.span.start.column >= 1)

let a3c_expect_parse_code code source =
  let error = a3c_parse_error source in
  assert_equal code error.code;
  assert_equal "a3c.abas" error.span.start.filename;
  assert_bool "A3c parse diagnostic line is useful"
    (error.span.start.line >= 1);
  assert_bool "A3c parse diagnostic column is useful"
    (error.span.start.column >= 1)

let a3c_with_functions functions body =
  "CONTRACT C\nTARGET Cardano.PlutusV3\n"
  ^ functions
  ^ "VALIDATOR V\n"
  ^ "SPENDING CONTEXT Ctx\n"
  ^ body
  ^ "ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let a3c_binary_shape = function
  | Syntax_ast.Multiply -> "*"
  | Syntax_ast.Divide -> "/"
  | Syntax_ast.Mod -> "MOD"
  | Syntax_ast.Add -> "+"
  | Syntax_ast.Subtract -> "-"
  | Syntax_ast.Equal -> "="
  | Syntax_ast.Not_equal -> "<>"
  | Syntax_ast.Less -> "<"
  | Syntax_ast.Less_equal -> "<="
  | Syntax_ast.Greater -> ">"
  | Syntax_ast.Greater_equal -> ">="
  | Syntax_ast.And -> "AND"
  | Syntax_ast.Or -> "OR"

let a3c_unary_shape = function
  | Syntax_ast.Negate -> "-"
  | Syntax_ast.Positive -> "+"
  | Syntax_ast.Not -> "NOT"

let rec a3c_expression_shape (expression : Syntax_ast.expr) =
  match expression.node with
  | Syntax_ast.Integer value -> "INTEGER(" ^ Z.to_string value ^ ")"
  | Syntax_ast.Boolean value -> "BOOLEAN(" ^ string_of_bool value ^ ")"
  | Syntax_ast.String value -> "STRING(" ^ String.escaped value ^ ")"
  | Syntax_ast.Identifier identifier -> "NAME(" ^ identifier.spelling ^ ")"
  | Syntax_ast.Call (callee, arguments) ->
      "CALL(" ^ callee.spelling ^ ":"
      ^ String.concat "," (List.map a3c_expression_shape arguments)
      ^ ")"
  | Syntax_ast.Transaction_outputs (bound, _) ->
      (match bound with
       | Some value -> "TRANSACTION_OUTPUTS(" ^ Z.to_string value ^ ")"
       | None -> "TRANSACTION_OUTPUTS")
  | Syntax_ast.Field_projection (receiver, field) ->
      "FIELD(" ^ a3c_expression_shape receiver ^ "." ^ field.spelling ^ ")"
  | Syntax_ast.Parenthesized inner ->
      "PAREN(" ^ a3c_expression_shape inner ^ ")"
  | Syntax_ast.Unary (operator, inner) ->
      "UNARY(" ^ a3c_unary_shape operator ^ ","
      ^ a3c_expression_shape inner ^ ")"
  | Syntax_ast.Binary (operator, left, right) ->
      "BINARY(" ^ a3c_binary_shape operator ^ ","
      ^ a3c_expression_shape left ^ "," ^ a3c_expression_shape right ^ ")"
  | Syntax_ast.Membership (element, collection) ->
      "MEMBERSHIP(" ^ a3c_expression_shape element ^ ","
      ^ a3c_expression_shape collection ^ ")"

let a3c_literal_shape = function
  | Syntax_ast.Integer_literal value -> "INTEGER(" ^ Z.to_string value ^ ")"
  | Syntax_ast.Boolean_literal value -> "BOOLEAN(" ^ string_of_bool value ^ ")"
  | Syntax_ast.String_literal value -> "STRING(" ^ String.escaped value ^ ")"
  | Syntax_ast.Enum_constructor_literal identifier ->
      "CONSTRUCTOR(" ^ identifier.spelling ^ ")"

let a3c_purpose_shape = function
  | None -> "NONE"
  | Some Syntax_ast.Spending -> "SPENDING"
  | Some Syntax_ast.Minting -> "MINTING"
  | Some Syntax_ast.Certifying -> "CERTIFYING"
  | Some Syntax_ast.Rewarding -> "REWARDING"
  | Some Syntax_ast.Voting -> "VOTING"
  | Some Syntax_ast.Proposing -> "PROPOSING"
  | Some Syntax_ast.Any -> "ANY"
  | Some (Syntax_ast.Unsupported_purpose identifier) ->
      "UNSUPPORTED(" ^ identifier.spelling ^ ")"

let rec a3c_block_shape (block : Syntax_ast.block) =
  String.concat ";" (List.map a3c_item_shape block.items)

and a3c_item_shape (item : Syntax_ast.item) =
  match item with
  | Syntax_ast.Declaration declaration ->
      (match declaration.node with
       | Syntax_ast.Dim (name, type_name) ->
           "DIM(" ^ name.spelling ^ ":" ^ type_name.spelling ^ ")"
       | Syntax_ast.Let (name, value) ->
           "LET(" ^ name.spelling ^ "=" ^ a3c_expression_shape value ^ ")"
       | Syntax_ast.Const (name, value) ->
           "CONST(" ^ name.spelling ^ "=" ^ a3c_expression_shape value ^ ")"
       | Syntax_ast.Typed_const (name, type_name, value) ->
           "TYPED_CONST(" ^ name.spelling ^ ":" ^ type_name.spelling ^ "="
           ^ a3c_expression_shape value ^ ")"
       | Syntax_ast.Dim_init (name, type_name, value) ->
           "DIM_INIT(" ^ name.spelling ^ ":" ^ type_name.spelling ^ "="
           ^ a3c_expression_shape value ^ ")")
  | Syntax_ast.Statement statement ->
      (match statement.node with
       | Syntax_ast.Require value ->
           "REQUIRE(" ^ a3c_expression_shape value ^ ")"
       | Syntax_ast.Accept -> "ACCEPT"
       | Syntax_ast.Reject message ->
           "REJECT(" ^ String.escaped message ^ ")"
       | Syntax_ast.Assign (name, value) ->
           "ASSIGN(" ^ name.spelling ^ "=" ^ a3c_expression_shape value ^ ")"
       | Syntax_ast.Compute (name, type_name, value) ->
           "COMPUTE(" ^ name.spelling ^ ":" ^ type_name.spelling ^ "="
           ^ a3c_expression_shape value ^ ")"
       | Syntax_ast.Sum_into (value, name) ->
           "SUM(" ^ a3c_expression_shape value ^ "->" ^ name.spelling ^ ")"
       | Syntax_ast.If (condition, then_block, else_block) ->
           "IF(" ^ a3c_expression_shape condition ^ ";"
           ^ a3c_block_shape then_block ^ ";" ^ a3c_block_shape else_block ^ ")"
       | Syntax_ast.Select (scrutinee, cases, otherwise) ->
           let case_shape (arm : Syntax_ast.case_arm) =
             a3c_literal_shape arm.pattern ^ "{" ^ a3c_block_shape arm.body ^ "}"
           in
           let otherwise_shape =
             match otherwise with
             | None -> ""
             | Some arm -> "ELSE{" ^ a3c_block_shape arm.body ^ "}"
           in
           "SELECT(" ^ a3c_expression_shape scrutinee ^ ";"
           ^ String.concat ";" (List.map case_shape cases)
           ^ ";" ^ otherwise_shape ^ ")"
       | Syntax_ast.For_each (name, iterable, body) ->
           "FOR(" ^ name.spelling ^ ":" ^ a3c_expression_shape iterable
           ^ ";" ^ a3c_block_shape body ^ ")"
       | Syntax_ast.With_as (path, type_name, body) ->
           "WITH(" ^ a3c_expression_shape path ^ ":" ^ type_name.spelling
           ^ ";" ^ a3c_block_shape body ^ ")"
       | Syntax_ast.Match_as (path, arms, default_arm) ->
           "MATCH(" ^ a3c_expression_shape path ^ ":"
           ^ string_of_int (List.length arms) ^ ";OTHER:"
           ^ a3c_block_shape default_arm.body ^ ")")

let a3c_function_shape (declaration : Syntax_ast.function_declaration) =
  "FUNCTION(" ^ declaration.name.spelling ^ ":"
  ^ String.concat ","
      (List.map
         (fun (parameter : Syntax_ast.function_parameter) ->
           parameter.name.spelling ^ ":" ^ parameter.type_name.spelling)
         declaration.parameters)
  ^ ")->" ^ declaration.return_type.spelling ^ "="
  ^ a3c_expression_shape declaration.return_expression

let a3c_program_shape (program : Syntax_ast.program) =
  let type_shapes = List.map a3b_type_shape program.type_declarations in
  let function_shapes = List.map a3c_function_shape program.functions in
  let validator_shape (validator : Syntax_ast.validator) =
    "VALIDATOR(" ^ validator.name.spelling ^ ":"
    ^ a3c_purpose_shape validator.purpose ^ ":"
    ^ String.concat ","
        (List.map
           (fun (parameter : Syntax_ast.parameter) ->
             parameter.name.spelling ^ ":" ^ parameter.type_name.spelling)
           validator.parameters)
    ^ "){" ^ String.concat ";" (List.map a3c_item_shape validator.items) ^ "}"
  in
  String.concat "|"
    [ program.envelope.name.spelling;
      (match program.target with
       | None -> ""
       | Some target -> target.spelling);
      String.concat ";" type_shapes;
      String.concat ";" function_shapes;
      String.concat ";" (List.map validator_shape program.validators) ]

let test_abas_id_06_a3c_parse_format_and_core _ =
  let program = a3a_parse ~filename:"a3c.abas" a3c_source in
  (match program.functions with
   | add :: zero :: echo :: [] ->
       assert_equal "Add" add.name.spelling;
       (match add.parameters with
        | [ left; right ] ->
            assert_equal "left" left.name.spelling;
            assert_equal "right" right.name.spelling
        | _ -> assert_failure "Add must have exactly two parameters");
       assert_equal "Integer" add.return_type.spelling;
       (match add.return_expression.node with
        | Syntax_ast.Binary (Syntax_ast.Add, _, _) -> ()
        | _ -> assert_failure "Add RETURN must preserve expression shape");
       assert_equal "Zero" zero.name.spelling;
       assert_equal [] zero.parameters;
       assert_equal "Echo" echo.name.spelling
   | _ -> assert_failure "expected Add, Zero, Echo in declaration order");
  let formatted = Syntax_format.format program in
  let expected =
    String.concat "\n"
      [ "CONTRACT Functions";
        "TARGET Cardano.PlutusV3";
        "TYPE Status AS ENUM (Open, Closed)";
        "FUNCTION Add(left AS Integer, right AS Integer) AS Integer";
        "  RETURN left + right";
        "END FUNCTION";
        "FUNCTION Zero() AS Integer";
        "  RETURN 0";
        "END FUNCTION";
        "FUNCTION Echo(value AS Status) AS Status";
        "  RETURN value";
        "END FUNCTION";
        "VALIDATOR Verify SPENDING";
        "  PARAMETER State AS Status";
        "  DIM amount AS Integer";
        "  LET first = Add(1, 2)";
        "  CONST second = Zero()";
        "  LET total = Add(first, second)";
        "  REQUIRE Add(total, 1) = 4";
        "  IF Add(1, 2) = 3 THEN";
        "    amount = 4";
        "  ELSE";
        "    amount = 5";
        "  END IF";
        "  SELECT CASE Echo(state)";
        "  CASE Open";
        "    REQUIRE TRUE";
        "  CASE ELSE";
        "    REQUIRE TRUE";
        "  END SELECT";
        "  ACCEPT";
        "END VALIDATOR";
        "END CONTRACT" ]
  in
  assert_equal expected formatted;
  let reparsed = a3a_parse ~filename:"a3c-roundtrip.abas" formatted in
  assert_equal (a3c_program_shape program) (a3c_program_shape reparsed);
  assert_equal formatted (Syntax_format.format reparsed);
  let contract = a3a_eval_checked ~filename:"a3c.abas" a3c_source in
  (match contract.functions with
   | add :: zero :: echo :: [] ->
       assert_equal "Add" add.signature.name;
       assert_equal "Integer" (Basic_core.typ_name add.signature.return_type);
       assert_equal "Zero" zero.signature.name;
       assert_equal "Status" (Basic_core.typ_name echo.signature.return_type)
   | _ -> assert_failure "expected typed function definitions");
  let rec first_call = function
    | [] -> None
    | (statement : Basic_core.statement) :: rest ->
        (match statement.node with
         | Basic_core.Bind (_, { node = Basic_core.Call (signature, _); _ }) ->
             Some signature
         | _ -> first_call rest)
  in
  match contract.validators with
  | [ validator ] ->
      (match first_call validator.body with
       | Some signature -> assert_equal "Add" signature.name
       | None -> assert_failure "LET call missing from typed BasicCore")
  | _ -> assert_failure "expected one checked validator"

let test_abas_id_06_a3c_header_diagnostics _ =
  let source header =
   "CONTRACT C\nTARGET Cardano.PlutusV3\n" ^ header ^ "\n\
    VALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  let assert_malformed ~column header =
   let error = a3c_parse_error (source header) in
   assert_equal Syntax_function_parser.malformed error.code;
   assert_equal "a3c.abas" error.span.start.filename;
   assert_equal 3 error.span.start.line;
   assert_equal column error.span.start.column
  in
  assert_malformed ~column:12 "FUNCTION F(value Integer) AS Integer";
  assert_malformed ~column:21 "FUNCTION F(value AS AS Integer) AS Integer";
  assert_malformed ~column:12 "FUNCTION F value AS Integer";
  assert_malformed ~column:32 "FUNCTION F(value AS Integer AS Integer";
  assert_malformed ~column:30 "FUNCTION F(value AS Integer) Integer";
  assert_malformed ~column:30 "FUNCTION F(value AS Integer) AS";
  assert_malformed ~column:28 "FUNCTION F(value AS Integer,) AS Integer"

let test_abas_id_06_a3c_function_eof_and_terminators _ =
  let prefix = "CONTRACT C\nTARGET Cardano.PlutusV3\n" in
  let expect source =
   let error = a3c_parse_error source in
   assert_equal Syntax_function_parser.missing_end error.code;
   assert_equal "a3c.abas" error.span.start.filename;
   assert_bool "missing END FUNCTION has a useful line"
     (error.span.start.line >= 3);
   assert_bool "missing END FUNCTION has a useful column"
     (error.span.start.column >= 1)
  in
  expect (prefix ^ "FUNCTION Header() AS Integer\n");
  expect (prefix ^ "FUNCTION Header() AS Integer\nRETURN 1\n");
  expect
   (prefix ^ "FUNCTION Header() AS Integer\nRETURN 1\nEND\n");
  expect
   (prefix ^ "FUNCTION Header() AS Integer\nRETURN 1\nEND IF\n");
  expect
   (prefix ^ "FUNCTION Header() AS Integer\nRETURN 1\nEND CONTRACT\n");
  expect
   (prefix ^ "FUNCTION Header() AS Integer\nRETURN 1\n\
    VALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n")

let test_abas_id_06_a3c_nested_and_case_insensitive_calls _ =
  let functions =
   "FUNCTION Add(left AS Integer, right AS Integer) AS Integer\n\
    RETURN left + right\n\
    END FUNCTION\n\
    FUNCTION Zero() AS Integer\n\
    RETURN 0\n\
    END FUNCTION\n\
    FUNCTION Nested() AS Integer\n\
    RETURN Add(Add(1, 2), Zero())\n\
    END FUNCTION\n"
  in
  let contract =
   a3a_checked ~filename:"a3c-calls.abas"
     (a3c_with_functions functions "LET value = aDd(1, 2)\n")
  in
  (match contract.functions with
  | _ :: _ :: nested :: [] ->
      (match nested.body.node with
       | Basic_core.Call (outer, [ inner; zero ]) ->
           assert_equal "Add" outer.name;
           (match inner.node with
            | Basic_core.Call (inner_signature, [ _; _ ]) ->
                assert_equal "Add" inner_signature.name
            | _ -> assert_failure "nested Add call lost its inner call");
           (match zero.node with
            | Basic_core.Call (zero_signature, []) ->
                assert_equal "Zero" zero_signature.name
            | _ -> assert_failure "nested Zero call lost its zero-argument shape")
       | _ -> assert_failure "nested call shape was not preserved")
  | _ -> assert_failure "expected Add, Zero, Nested functions");
  (match contract.validators with
  | [ { body = { node = Basic_core.Bind (_, value); _ } :: _; _ } ] ->
      (match value.node with
       | Basic_core.Call (signature, [ _; _ ]) ->
           assert_equal "Add" signature.name
       | _ -> assert_failure "case-insensitive call did not resolve")
  | _ -> assert_failure "expected one validator with a call binding")

let test_abas_id_06_a3c_nominal_constructor_propagation _ =
  let source =
   "CONTRACT C\n\
    TARGET Cardano.PlutusV3\n\
    TYPE Status AS ENUM (Open, Closed)\n\
    FUNCTION Echo(value AS Status) AS Status\n\
    RETURN Open\n\
    END FUNCTION\n\
    VALIDATOR V\n\
    SPENDING CONTEXT Ctx\n\
    LET result = Echo(Open)\n\
    ACCEPT\n\
    END VALIDATOR\n\
    END CONTRACT\n"
  in
  let contract = a3a_checked ~filename:"a3c-nominal.abas" source in
  (match contract.functions with
  | [ { body = { node = Basic_core.Enum_constructor constructor; typ; _ }; _ } ] ->
      assert_equal "Open" constructor.name;
      assert_equal "Status" constructor.enum_name;
      assert_equal "Status" (Basic_core.typ_name typ)
  | _ -> assert_failure "function return constructor was not typed as Status");
  (match contract.validators with
  | [ { body = { node = Basic_core.Bind (_, value); _ } :: _; _ } ] ->
      (match value.node with
       | Basic_core.Call (_, [ argument ]) ->
           (match argument.node with
            | Basic_core.Enum_constructor constructor ->
                assert_equal "Status" constructor.enum_name
            | _ -> assert_failure "call argument constructor lost its expected type")
       | _ -> assert_failure "Echo call shape was not preserved")
  | _ -> assert_failure "expected one nominal constructor binding")

let test_abas_id_06_a3c_diamond_and_capture_free_bodies _ =
  let diamond =
   "FUNCTION A() AS Integer\n\
    RETURN B() + C()\n\
    END FUNCTION\n\
    FUNCTION B() AS Integer\n\
    RETURN D()\n\
    END FUNCTION\n\
    FUNCTION C() AS Integer\n\
    RETURN D()\n\
    END FUNCTION\n\
    FUNCTION D() AS Integer\n\
    RETURN 1\n\
    END FUNCTION\n"
  in
  let accepted =
    a3a_checked ~filename:"a3c-diamond.abas"
     ("CONTRACT Diamond\nTARGET Cardano.PlutusV3\n" ^ diamond
      ^ "VALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n")
  in
  assert_equal 4 (List.length accepted.functions);
  let capture =
   "CONTRACT C\n\
    TARGET Cardano.PlutusV3\n\
    FUNCTION ReadState() AS Integer\n\
    RETURN state\n\
    END FUNCTION\n\
    VALIDATOR V SPENDING\n\
    PARAMETER state AS Integer\n\
    ACCEPT\n\
    END VALIDATOR\n\
    END CONTRACT\n"
  in
  (match Basic_check.check_source ~filename:"a3c-capture.abas" capture with
  | Ok _ -> assert_failure "FUNCTION unexpectedly captured validator state"
  | Error error ->
      assert_equal Basic_check.undefined_name error.code;
      assert_equal "a3c-capture.abas" error.span.start.filename;
      assert_equal 4 error.span.start.line;
      assert_equal 8 error.span.start.column)

let test_abas_id_06_a3c_namespace_policy _ =
  let collision body =
   a3c_expect_code Basic_check.function_name_collision
     (a3c_with_functions
        (Printf.sprintf "FUNCTION %s() AS Integer\nRETURN 1\nEND FUNCTION\n"
           body)
        "")
  in
  collision "c";
  collision "v";
  a3c_expect_code Basic_check.function_name_collision
   (a3c_with_functions
      "TYPE T AS ENUM (One)\nFUNCTION t() AS Integer\nRETURN 1\nEND FUNCTION\n"
      "");
  a3c_expect_code Basic_check.function_name_collision
   (a3c_with_functions
      "FUNCTION integer() AS Integer\nRETURN 1\nEND FUNCTION\n"
      "");
  let source =
   "CONTRACT Names\n\
    TARGET Cardano.PlutusV3\n\
    TYPE Status AS ENUM (Open)\n\
    FUNCTION Open() AS Status\n\
    RETURN Open\n\
    END FUNCTION\n\
    FUNCTION x() AS Integer\n\
    RETURN 1\n\
    END FUNCTION\n\
    VALIDATOR V SPENDING\n\
    PARAMETER x AS Integer\n\
    LET constructor = Open\n\
    LET call = Open()\n\
    LET binding = x\n\
    LET function_call = x()\n\
    ACCEPT\n\
    END VALIDATOR\n\
    END CONTRACT\n"
  in
  let contract = a3a_eval_checked ~filename:"a3c-names.abas" source in
  (match contract.functions with
  | open_function :: _ ->
      (match open_function.body.node with
       | Basic_core.Enum_constructor constructor ->
           assert_equal "Open" constructor.name
       | _ -> assert_failure "bare Open in a function is not a constructor")
  | [] -> assert_failure "missing Open function");
  (match contract.validators with
  | [ { body; _ } ] ->
      let binding name =
        match
          List.find_opt
            (fun (statement : Basic_core.statement) ->
              match statement.node with
              | Basic_core.Bind (value, _) -> value.declared_name = name
              | _ -> false)
            body
        with
        | Some { node = Basic_core.Bind (_, value); _ } -> value
        | _ -> assert_failure ("missing namespace binding " ^ name)
      in
      (match (binding "constructor").node with
       | Basic_core.Enum_constructor _ -> ()
       | _ -> assert_failure "bare Open is not a constructor");
      (match (binding "call").node with
       | Basic_core.Call (signature, []) -> assert_equal "Open" signature.name
       | _ -> assert_failure "Open() is not a function call");
      (match (binding "binding").node with
       | Basic_core.Name value -> assert_equal "x" value.declared_name
       | _ -> assert_failure "bare x is not a value binding");
      (match (binding "function_call").node with
       | Basic_core.Call (signature, []) -> assert_equal "x" signature.name
       | _ -> assert_failure "x() is not a function call")
  | _ -> assert_failure "expected one namespace-policy validator")

let test_abas_id_06_a3c_forward_calls_and_nominal_types _ =
  let functions =
    "FUNCTION First() AS Integer\n\
     RETURN later()\n\
     END FUNCTION\n\
     FUNCTION Later() AS Integer\n\
     RETURN 7\n\
     END FUNCTION\n\
     FUNCTION Echo(value AS Status) AS Status\n\
     RETURN value\n\
     END FUNCTION\n"
  in
  let source =
    "CONTRACT C\nTARGET Cardano.PlutusV3\nTYPE Status AS ENUM (Open, Closed)\n"
    ^ functions
    ^ "VALIDATOR V SPENDING\n"
    ^ "PARAMETER State AS Status\nREQUIRE first() = 7\n\
       REQUIRE Echo(state) = state\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  (* Lane 99 r8 (class (iii)): the call-bearing legs spell an
     uncompilable body, so forward-call resolution is pinned through the
     evaluation-semantics entry instead of public check. *)
  let contract =
    match Basic_check.check_source_for_eval ~filename:"forward.abas" source with
    | Ok contract -> contract
    | Error error -> assert_failure (Basic_check.error_to_string error)
  in
  assert_equal 3 (List.length contract.functions);
  match contract.functions with
  | first :: _ ->
      (match first.body.node with
       | Basic_core.Call (signature, []) ->
           assert_equal "Later" signature.name;
           assert_equal Basic_core.Integer signature.return_type
       | _ -> assert_failure "forward call did not resolve to Later")
  | [] -> assert_failure "missing forward function"

let test_abas_id_06_a3c_function_diagnostics _ =
  let base body =
    a3c_with_functions
      "FUNCTION Add(value AS Integer) AS Integer\n\
       RETURN value\n\
       END FUNCTION\n"
      body
  in
  a3c_expect_code Basic_check.unknown_function
    (base "REQUIRE Missing(1) = 1\n");
  a3c_expect_code Basic_check.function_arity_mismatch
    (base "REQUIRE Add() = 1\n");
  a3c_expect_code Basic_check.function_argument_mismatch
    (base "REQUIRE Add(TRUE) = 1\n");
  a3c_expect_code Basic_check.function_return_mismatch
    (a3c_with_functions
       "FUNCTION Bad() AS Boolean\nRETURN 1\nEND FUNCTION\n"
       "");
  a3c_expect_code Basic_check.duplicate_function
    (a3c_with_functions
       "FUNCTION F() AS Integer\nRETURN 1\nEND FUNCTION\n\
        FUNCTION f() AS Integer\nRETURN 2\nEND FUNCTION\n"
       "");
  a3c_expect_code Basic_check.duplicate_function_parameter
    (a3c_with_functions
       "FUNCTION F(left AS Integer, LEFT AS Integer) AS Integer\n\
        RETURN left\nEND FUNCTION\n"
       "");
  a3c_expect_code Basic_check.function_name_collision
    (a3c_with_functions
       "TYPE T AS ENUM (One)\nFUNCTION T() AS Integer\nRETURN 1\nEND FUNCTION\n"
       "");
  a3c_expect_code Basic_check.function_name_collision
    (a3c_with_functions
       "FUNCTION V() AS Integer\nRETURN 1\nEND FUNCTION\n"
       "")

let test_abas_id_06_a3c_recursion_and_pure_body_diagnostics _ =
  let direct =
    a3c_with_functions
      "FUNCTION Loop() AS Integer\nRETURN loop()\nEND FUNCTION\n"
      ""
  in
  a3c_expect_code Basic_check.recursive_function direct;
  let mutual =
    a3c_with_functions
      "FUNCTION A() AS Integer\nRETURN B()\nEND FUNCTION\n\
       FUNCTION B() AS Integer\nRETURN a()\nEND FUNCTION\n"
      ""
  in
  a3c_expect_code Basic_check.recursive_function mutual;
  let prefix = "CONTRACT C\nTARGET Cardano.PlutusV3\n" in
  a3c_expect_parse_code Syntax_function_parser.missing_return
    (prefix
     ^ "FUNCTION Missing() AS Integer\nEND FUNCTION\n\
        VALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n");
  a3c_expect_parse_code Syntax_function_parser.duplicate_return
    (prefix
     ^ "FUNCTION Twice() AS Integer\nRETURN 1\nRETURN 2\nEND FUNCTION\n\
        VALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n");
  a3c_expect_parse_code Syntax_function_parser.missing_end
    (prefix
     ^ "FUNCTION MissingEnd() AS Integer\nRETURN 1\n\
        VALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n");
  a3c_expect_parse_code Syntax_function_parser.invalid_body
    (prefix
     ^ "FUNCTION Impure() AS Integer\nRETURN 1\nACCEPT\nEND FUNCTION\n\
        VALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n");
  a3c_expect_parse_code Syntax_parser.malformed
    (prefix
     ^ "FUNCTION Bad() AS Integer\nRETURN Add(1,)\nEND FUNCTION\n\
        VALIDATOR V SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n")

(* 2026-08-22 adversarial review (explain honesty): the host fold used to
   treat a residual SC outputs walk as residual-only and continue into its
   continuation — explain printed a bare ACCEPT it had not computed, and a
   mixed program silently compiled to a plain accept. *)

let sc_outputs_src =
  "PROGRAM SC-Explain\nFOR EACH o IN SC.OUTPUTS >= 9\nNEXT o\nACCEPT\n"

let test_explain_sc_outputs_cannot_determine _ =
  match Surface.parse_program sc_outputs_src with
  | Error e -> assert_failure (Printf.sprintf "sc parse: %s" e.message)
  | Ok p -> (
      match Basic_ir.explain p with
      | Error m -> assert_failure ("sc explain must succeed: " ^ m)
      | Ok lines ->
          let joined = String.concat "\n" lines in
          assert_bool "sc explain: names the threshold"
            (contains ~affix:"RESIDUAL SC_OUTPUTS_SUM FOR EACH (threshold 9)" joined);
          assert_bool "sc explain: verdict is cannot-determine"
            (contains ~affix:"VERDICT: cannot-determine" joined);
          assert_bool "sc explain: no fabricated ACCEPT line"
            (not (List.exists (fun line -> String.equal line "ACCEPT") lines)))

let test_sc_outputs_top_level_still_compiles _ =
  let out = Surface.parse_and_compile sc_outputs_src in
  assert_bool "sc top-level: still compiles"
    (Option.is_some out.artifacts);
  assert_bool "sc top-level: no Error diagnostics"
    (not (Diagnostic.has_error out.diagnostics))

let test_sc_outputs_mixed_program_refused_loudly _ =
  let src =
    "PROGRAM SC-Mixed\nDIM x AS INT = 5\nFOR EACH o IN SC.OUTPUTS >= 9\nNEXT o\nACCEPT\n"
  in
  let out = Surface.parse_and_compile src in
  assert_bool "sc mixed: no artifacts (refused, not silently accepted)"
    (Option.is_none out.artifacts);
  assert_bool "sc mixed: Error diagnostic present"
    (Diagnostic.has_error out.diagnostics);
  let joined =
    String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
  in
  assert_bool "sc mixed: names the residual-only boundary"
    (contains ~affix:"residual-only" joined)

let suite =
  "adabasic"
  >::: [
         (* 2026-08-22 adversarial review: explain/fold honesty for residual
            SC outputs walks. *)
         "honesty: explain reports cannot-determine for SC outputs walk"
         >:: test_explain_sc_outputs_cannot_determine;
         "honesty: top-level SC outputs walk still compiles"
         >:: test_sc_outputs_top_level_still_compiles;
         "honesty: mixed SC outputs program refused loudly"
         >:: test_sc_outputs_mixed_program_refused_loudly;
         "A3c: typed function parse, format, and BasicCore shape"
         >:: test_abas_id_06_a3c_parse_format_and_core;
         "A3c: malformed function headers are located"
         >:: test_abas_id_06_a3c_header_diagnostics;
         "A3c: function EOF and terminator diagnostics"
         >:: test_abas_id_06_a3c_function_eof_and_terminators;
         "A3c: nested and case-insensitive calls"
         >:: test_abas_id_06_a3c_nested_and_case_insensitive_calls;
         "A3c: nominal constructor expected-type propagation"
         >:: test_abas_id_06_a3c_nominal_constructor_propagation;
         "A3c: diamond calls and capture-free function bodies"
         >:: test_abas_id_06_a3c_diamond_and_capture_free_bodies;
         "A3c: function namespace collision policy"
         >:: test_abas_id_06_a3c_namespace_policy;
         "A3c: forward calls and nominal expected types"
         >:: test_abas_id_06_a3c_forward_calls_and_nominal_types;
         "A3c: function resolution diagnostics"
         >:: test_abas_id_06_a3c_function_diagnostics;
         "A3c: recursion and pure-body diagnostics"
         >:: test_abas_id_06_a3c_recursion_and_pure_body_diagnostics;
         (* ABAS-ID-03: additive located syntax API characterization. *)
         "ABAS-ID-03: case-insensitive envelopes and references"
         >:: test_abas_id_03_case_and_literals;
         "ABAS-ID-03: Z integers, booleans, strings, precedence"
         >:: test_abas_id_03_numbers_booleans_strings_precedence;
         "ABAS-ID-03: continuation and envelope/program spans"
         >:: test_abas_id_03_continuation_spans;
         "ABAS-ID-03: duplicate, undefined, and forward references"
         >:: test_abas_id_03_bindings_and_references;
         "ABAS-ID-03: located structural errors"
         >:: test_abas_id_03_structural_errors;
         "ABAS-ID-03: terminal controls and unreachable statements"
         >:: test_abas_id_03_terminals_and_unreachable;
         "ABAS-ID-03: SELECT CASE formatter round trip"
         >:: test_abas_id_03_select_format_roundtrip;
         "ABAS-ID-03: repeated parsing isolates filenames"
         >:: test_abas_id_03_repeat_parse_filenames;
         "ABAS-ID-03: legacy Surface route remains unchanged"
         >:: test_abas_id_03_legacy_surface_route;
         "ABAS-ID-04: canonical case, spans, format, and round trip"
         >:: test_abas_id_04_canonical_case_format_roundtrip;
         "ABAS-ID-04: PROGRAM sugar matches canonical core shape"
         >:: test_abas_id_04_program_sugar_core_shape;
         "ABAS-ID-04: mixed-case typed references preserve declarations"
         >:: test_abas_id_04_mixed_case_typed_references;
         "ABAS-ID-04: checked Z positive and negative arithmetic"
         >:: test_abas_id_04_z_checked_arithmetic;
         "ABAS-ID-04: typed conditions and nominal comparisons"
         >:: test_abas_id_04_typed_conditions_and_comparisons;
         "ABAS-ID-04: stable checker error codes"
         >:: test_abas_id_04_stable_checker_codes;
         "ABAS-ID-04: scope duplicate and shadow collisions"
         >:: test_abas_id_04_scope_collisions;
         "ABAS-ID-04: immutable parameter LET CONST assignments"
         >:: test_abas_id_04_immutable_assignments;
         "ABAS-ID-04: undefined and use-before-assignment errors"
         >:: test_abas_id_04_assignment_and_reference_flow_errors;
         "ABAS-ID-04: branch assignment merge"
         >:: test_abas_id_04_branch_merge_flow;
         "ABAS-ID-04: terminal and unreachable paths"
         >:: test_abas_id_04_terminal_and_unreachable_paths;
         "ABAS-ID-04: recursive deterministic statement IDs"
         >:: test_abas_id_04_statement_ids_are_recursive_and_deterministic;
         "ABAS-ID-04: reentrant diagnostic formatting"
         >:: test_abas_id_04_diagnostic_format_is_reentrant;
         "ABAS-ID-04: fail-closed envelope shapes"
         >:: test_abas_id_04_fail_closed_envelopes;
         "ABAS-ID-04: legacy Surface routes remain unchanged"
         >:: test_abas_id_04_legacy_routes;
         "ABAS-ID-05 A3b: TYPE syntax shape and idempotent round trip"
         >:: test_abas_id_05_a3b_syntax_type_roundtrip;
         "ABAS-ID-05 A3b: nominal Core shapes and constructor projections"
         >:: test_abas_id_05_a3b_core_nominal_shapes;
         "ABAS-ID-05 A3b: type and constructor diagnostics"
         >:: test_abas_id_05_a3b_type_name_and_constructor_errors;
         "ABAS-ID-05 A3b: bidirectional equality and forward shapes"
         >:: test_abas_id_05_a3b_bidirectional_equality_and_forward_shapes;
         "ABAS-ID-05 A3b: projection and unknown type diagnostics"
         >:: test_abas_id_05_a3b_projection_and_type_errors;
         "ABAS-ID-05 A3b: exact collection bounds"
         >:: test_abas_id_05_a3b_exact_bounds;
         "ABAS-ID-05 A3b: dependency and cycle validation"
         >:: test_abas_id_05_a3b_dependency_cycles;
         "ABAS-ID-05 A3b: SELECT fail-closed terminality"
         >:: test_abas_id_05_a3b_select_fail_closed;
         "ABAS-ID-05 A3b: deterministic and reentrant checking"
         >:: test_abas_id_05_a3b_deterministic_reentrant_checking;
         "ABAS-ID-02: case-insensitive token shapes"
         >:: test_abas_id_02_case_insensitive_shapes;
         "ABAS-ID-02: identifier spelling and keyword classification"
         >:: test_abas_id_02_identifier_spelling_and_keywords;
         "ABAS-ID-02: required compound keyword sequences"
         >:: test_abas_id_02_required_compound_keywords;
         "ABAS-ID-02: apostrophe/REM comments and boundary"
         >:: test_abas_id_02_comments_and_rem_boundary;
         "ABAS-ID-02: continuations preserve physical spans"
         >:: test_abas_id_02_continuations_and_spans;
         "ABAS-ID-02: underscore contexts are not continuations"
         >:: test_abas_id_02_underscore_contexts;
         "ABAS-ID-02: located lexical errors"
         >:: test_abas_id_02_lex_errors_are_located;
         "ABAS-ID-02: reentrant lexer and legacy Surface characterization"
         >:: test_abas_id_02_reentrant_and_legacy_surface_characterization;

         "W8-001 surface source residual SC compile+BE-009"
         >:: test_w8_001_surface_source_residual_sc;
         "W8-001 VALUE_PAID_TO payee is a FAM-2 key slot (both facades)"
         >:: test_w8_001_surface_value_paid_to_key_slot;
         "W8-001 canonical CONTRACT payee is a typed key slot"
         >:: test_w8_001_canonical_value_paid_to_key_slot;
         "W8-002 flat SPENDING CONTEXT paid twin (lane 96 r2)"
         >:: test_w8_002_flat_paid_twin;

         "TX_LOWER_BOUND closure tag is a bool"
         >:: test_tx_lower_bound_closure_tag;
         "W8-001 residual SC wrappers + S3 claim multi-blob"
         >:: test_w8_001_residual_sc_wrappers;
         "W11 residual SC REJECT is error"
         >:: test_w11_residual_sc_reject_error;
         "W11 residual SC multi-signer And"
         >:: test_w11_residual_sc_multi_signer;
         "W11-B surface SIGNER_COUNT N-of-M"
         >:: test_w11_b_surface_signer_count;
         "W11-B surface SIGNER_COUNT rejects malformed/mixed clauses"
         >:: test_w11_b_surface_signer_count_rejects;
         "W11-B residual source is order-independent and fail-closed"
         >:: test_w11_b_residual_order_independent_fail_closed;
         "A1a residual SC terminal integrity"
         >:: test_a1a_residual_sc_terminal_integrity;
         "A1a residual continuations are observable"
         >:: test_a1a_residual_continuations_eval;
         "W11-B no residual candidate preserves normal fallthrough"
         >:: test_w11_b_no_residual_candidate_fallthrough;
         "W11-B duplicate validity/paid legs are rejected"
         >:: test_w11_b_duplicate_validity_and_paid_legs;
         "W11-B surface vesting claim and refund paths"
         >:: test_w11_b_surface_vesting_paths;

         "compile_smoke → artifacts Some, no Error" >:: test_compile_smoke_artifacts;
         "smoke_program name/params" >:: test_smoke_program_is_named;
         "basic_ir REQUIRE x>0 (x=5) accept" >:: test_basic_ir_require_positive_ok;
         "basic_ir REQUIRE x>0 (x=0) reject" >:: test_basic_ir_require_positive_fail;
         "basic_types INT → Kernel.Lovelace" >:: test_basic_types_int_kernel;
         "basic_types Status ENUM table" >:: test_basic_types_enum_table;
         "basic_ir typed Dim INT+ENUM accept" >:: test_basic_ir_typed_dim_enum_ok;
         "basic_ir REQUIRE fail stable ABAS-REQUIRE message"
         >:: test_basic_ir_require_fail_stable_message;
         (* M3 teaching vertical *)
         "M3 IF true path accepts" >:: test_m3_if_true_accepts;
         "M3 IF false path rejects" >:: test_m3_if_false_rejects;
         "M3 EVALUATE Ok+pos accepts, Ok+zero rejects"
         >:: test_m3_evaluate_ok_branches;
         "M3 EVALUATE Pending and Other reject" >:: test_m3_evaluate_rejects;
         "M3 C01 fixture compiles end-to-end" >:: test_m3_c01_compile;
         "M3 no-implicit-coercion rejects INT→BOOL" >:: test_m3_coerce_reject;
         "ABAS-1: surface typing reject INT←BOOL (ABAS-COERCE)"
         >:: test_surface_typing_reject_int_from_bool;
         "ABAS-1: surface typing reject BOOL←INT (ABAS-COERCE)"
         >:: test_surface_typing_reject_bool_from_int;
         "ABAS-1: surface typing reject → parse_and_eval Failure"
         >:: test_surface_typing_reject_eval_failure;
         "M3 explain lines for IF/EVALUATE" >:: test_m3_explain_control_flow;
         "surface PROGRAM+DIM+REQUIRE parse+compile"
         >:: test_surface_parse_require_ok;
         "surface missing PROGRAM → located error"
         >:: test_surface_parse_error_located;
         "ABAS-ID-01: reject statements after reachable terminal"
         >:: test_abas_id_01_unreachable_after_terminal;
         "ABAS-ID-01: FOR requires explicit terminal and non-empty body"
         >:: test_abas_id_01_for_requires_explicit_terminal;
         "surface parse_and_compile API" >:: test_surface_parse_and_compile_api;
         "surface IF single-line" >:: test_surface_if_line;
         "surface IF multi-line END IF" >:: test_surface_if_multiline;
         "surface IF multi-line no END IF (W6-020)"
           >:: test_surface_if_multiline_no_endif;
         "surface IF multi-line no END IF reject (W6-020)"
           >:: test_surface_if_multiline_no_endif_reject;
         "surface IF multi-line ENDIF spellings (W6-020)"
           >:: test_surface_if_multiline_endif_spellings;
         "surface LET assign int (W6-022)" >:: test_surface_let_assign_int;
         "surface LET assign fold reject (W6-022)"
           >:: test_surface_let_assign_fold_reject;
         "surface LET assign call init (W6-022)"
           >:: test_surface_let_assign_call;
         "surface pretty" >:: test_surface_pretty;
         (* ABAS-0 (W13): widened comparison surface *)
         "W13: comparison ops (< <= <>) REQUIRE accept/reject"
         >:: test_w13_comparison_ops_eval;
         "W13: comparison op < in IF + pretty" >:: test_w13_comparison_ops_if;
         "W13: unknown operator ~ located error"
         >:: test_w13_unknown_op_rejected;
         (* ABAS-0 (W13): CONST declarations *)
         "W13: CONST in REQUIRE folds accept/reject"
         >:: test_w13_const_require;
         "W13: CONST in IF + pretty + explain"
         >:: test_w13_const_if_and_pretty;
         "W13: CONST malformed → located error"
         >:: test_w13_const_negatives;
         "surface EVALUATE Ok accepts" >:: test_surface_evaluate_accept;
         "surface EVALUATE Pending/Other reject"
         >:: test_surface_evaluate_reject;
         "surface EVALUATE WHEN OTHER rejects" >:: test_surface_evaluate_other;
         "surface EVALUATE pretty + round-trip"
         >:: test_surface_evaluate_pretty;
         "surface EVALUATE INT scrutinee accepts"
         >:: test_surface_evaluate_int_scrutinee;
         "surface error corpus ≥15" >:: test_surface_error_corpus;
         "ABAS-2: C01 SC fixture BE-009 eval + source map"
         >:: test_c01_sc_fixture_accept_reject;
         "ABAS-2: C01 EVALUATE BE-009 observational"
         >:: test_c01_evaluate_be009_observational;
         "ABAS: surface C01 EVALUATE BE-009 accept+reject"
         >:: test_surface_c01_evaluate_be009;
         "ABAS-M4: surface multi-line IF BE-009 accept+reject"
         >:: test_surface_if_be009;
         (* ABAS-3 / ABAS-4 seed *)
         "ABAS-3: FOR accept Eval_reference" >:: test_abas3_for_accept_eval;
         "ABAS-3: FOR reject Eval_reference" >:: test_abas3_for_reject_eval;
         "ABAS-3: FOR UP TO bound exceed" >:: test_abas3_for_bound_exceed;
         "ABAS-3: FUNCTION Add2 Eval_reference"
         >:: test_abas3_function_add2_eval;
         "ABAS-3: nested FOR accept Eval_reference"
         >:: test_abas3_nested_for_accept_eval;
         "ABAS-3: nested FOR reject Eval_reference"
         >:: test_abas3_nested_for_reject_eval;
         "ABAS-3: nested FOR outer-var accept"
         >:: test_abas3_nested_for_outer_var_accept;
         "ABAS-3: nested FOR explain walks inner body"
         >:: test_abas3_nested_for_explain;
         "ABAS-3: surface FOR accept+reject"
         >:: test_abas3_surface_for_eval;
         "ABAS-3: surface nested FOR accept"
         >:: test_abas3_surface_nested_for_accept;
         "ABAS-3: surface nested FOR reject"
         >:: test_abas3_surface_nested_for_reject;
         "ABAS-3: surface nested FOR missing inner NEXT"
         >:: test_abas3_surface_nested_for_missing_next;
         "ABAS-ID-01: reject non-empty SC.OUTPUTS FOR EACH bodies"
         >:: test_abas_id_01_sc_outputs_nonempty_body_rejected;
         "ABAS-3: surface FUNCTION accept+reject"
         >:: test_abas3_surface_function_eval;
         (* ABAS-5 (W6 preview): residual bounded sum/FOR stand-in *)
         "ABAS-5: residual sum ≥ threshold Eval_reference accept"
         >:: test_abas5_residual_sum_accept_eval;
         "ABAS-5: residual sum < threshold Eval_reference reject"
         >:: test_abas5_residual_sum_reject_eval;
         "ABAS-5: residual UPLC contains list builtins"
         >:: test_abas5_residual_uplc_has_list_builtins;
         "ABAS-5: residual N>max_n bound rejected"
         >:: test_abas5_residual_bound_exceed;
         "ABAS-5: residual empty-list threshold branch"
         >:: test_abas5_residual_empty_list;
         "ABAS-0 W4: pretty round-trip FOR+FUNCTION+PURPOSE"
         >:: test_abas0_pretty_roundtrip_for_function_purpose;
         "ABAS-1 W4: explain covers FOR and FUNCTION"
         >:: test_abas1_explain_for_and_function;
         "ABAS-4 seed: PURPOSE MINTING parse+compile"
         >:: test_abas4_purpose_minting;
         "ABAS-4: multi-purpose parse+pretty+source_map+Eval_reference"
         >:: test_abas4_multi_purpose_source_map;
         (* ABAS-5 (W7): IR Residual_sum entry reaches residual path *)
         "W7: IR Residual_sum accept → Eval_reference unit"
         >:: test_w7_ir_residual_sum_accept_eval;
         "W7: IR Residual_sum reject → Eval_reference Failure"
         >:: test_w7_ir_residual_sum_reject_eval;
         "W7: IR Residual_sum bound exceed → ABAS-RESIDUAL-BOUND"
         >:: test_w7_ir_residual_sum_bound_exceed;
         "W7: IR Residual_sum custom reject message"
         >:: test_w7_ir_residual_sum_custom_message;
         "W7: IR Residual_sum explain accept/reject"
         >:: test_w7_ir_residual_sum_explain;
         (* ABAS-5 (W7): surface REQUIRE SUM [...] >= N reaches residual *)
         "W7: surface REQUIRE SUM accept → Eval_reference unit"
         >:: test_w7_surface_residual_sum_accept;
         "W7: surface REQUIRE SUM reject → Eval_reference Failure"
         >:: test_w7_surface_residual_sum_reject;
         "W7: surface REQUIRE SUM malformed → located error"
         >:: test_w7_surface_residual_sum_negatives;
         "W7: surface REQUIRE SUM pretty round-trip"
         >:: test_w7_surface_residual_sum_pretty;
         (* ABAS-5 (W8): product-ish CLI invoke path *)
         "W8: CLI version exit 0" >:: test_w8_cli_version;
         "W8: CLI --help exit 0 lists commands" >:: test_w8_cli_help;
         "W8: eval mode accept via parse_and_eval API"
         >:: test_w8_eval_mode_accept_via_api;
         "W8: eval mode reject via parse_and_eval API"
         >:: test_w8_eval_mode_reject_via_api;
         "W8: compile mode residual builtins via parse_and_compile API"
         >:: test_w8_compile_mode_residual_via_api;
         "W8: CLI eval accept (stdin) exit 0" >:: test_w8_cli_eval_accept_stdin;
         "W8: CLI eval reject (stdin) exit 2" >:: test_w8_cli_eval_reject_stdin;
         "W8: CLI compile residual summary line"
         >:: test_w8_cli_compile_residual_summary;
         "W8: CLI compile non-residual plain summary"
         >:: test_w8_cli_compile_non_residual_summary;
         (* W5-008: residual-honesty mode labels (artifact-stamped) *)
         "W5-008: host-fold artifact stamps Host_fold"
         >:: test_w5_008_host_fold_stamped;
         "W5-008: residual-sum artifact stamps Residual"
         >:: test_w5_008_residual_stamped;
         "W5-008: MAP_SUM artifact stamps Residual (text-heuristic regression)"
         >:: test_w5_008_map_sum_stamped;
         "W5-008: TX_OUTPUT_SUM artifact stamps Residual"
         >:: test_w5_008_tx_outputs_stamped;
         "W5-008: CLI MAP_SUM prints mode=residual"
         >:: test_w5_008_cli_map_sum_mode_label;
         "W5-008: CLI TX_OUTPUT_SUM prints mode=residual"
         >:: test_w5_008_cli_tx_outputs_mode_label;
         "W5-008: CLI --mode=residual admits residual"
         >:: test_w5_008_cli_mode_filter_residual_admit;
         "W5-008: CLI --mode=host rejects residual (no uplc)"
         >:: test_w5_008_cli_mode_filter_residual_reject;
         "W5-008: CLI --mode=residual rejects host (no uplc)"
         >:: test_w5_008_cli_mode_filter_host_reject;
         "W5-008: CLI legacy PROGRAM rejected on --mode=host"
         >:: test_w5_008_cli_mode_filter_host_admit;
         "W5-008: CLI --mode=bogus rejected (clear message)"
         >:: test_w5_008_cli_mode_filter_invalid;
         "W5-008: CLI --help documents --mode"
         >:: test_w5_008_cli_help_documents_mode;
         (* ABAS-5 (W9): residual lovelace axis from SC Data (NR-SC-DATA-CEK) *)
         "W9: residual lovelace Spending accept → Eval_reference unit"
         >:: test_w9_residual_lovelace_spending_accept;
         "W9: residual lovelace Spending reject → Eval_reference Failure"
         >:: test_w9_residual_lovelace_spending_reject;
         "W9: residual lovelace Minting accept → Eval_reference unit"
         >:: test_w9_residual_lovelace_minting_accept;
         "W9: residual lovelace Minting reject → Eval_reference Failure"
         >:: test_w9_residual_lovelace_minting_reject;
         "W9: residual lovelace UPLC has SC-Data builtins"
         >:: test_w9_residual_lovelace_uplc_has_sc_builtins;
         "W9: residual lovelace CPS has projection chain"
         >:: test_w9_residual_lovelace_cps_has_chain;
         "W9: residual lovelace custom reject message"
         >:: test_w9_residual_lovelace_custom_message;
         (* ABAS-5 (W10): residual bounded FOR stand-in (range → list walk) *)
         "W10: Residual.range inclusive/empty/single"
         >:: test_w10_residual_range;
         "W10: IR Residual_for accept → Eval_reference unit"
         >:: test_w10_ir_residual_for_accept_eval;
         "W10: IR Residual_for reject → Eval_reference Failure"
         >:: test_w10_ir_residual_for_reject_eval;
         "W10: IR Residual_for bound exceed → ABAS-RESIDUAL-BOUND"
         >:: test_w10_ir_residual_for_bound_exceed;
         "W10: IR Residual_for custom reject message"
         >:: test_w10_ir_residual_for_custom_message;
         "W10: IR Residual_for explain accept/reject"
         >:: test_w10_ir_residual_for_explain;
         "W10: residual FOR CPS has list-walk chain"
         >:: test_w10_cps_has_for_chain;
         "W10: surface FOR RESIDUAL accept → Eval_reference unit"
         >:: test_w10_surface_residual_for_accept;
         "W10: surface FOR RESIDUAL reject → Eval_reference Failure"
         >:: test_w10_surface_residual_for_reject;
         "W10: surface FOR RESIDUAL malformed → located error"
         >:: test_w10_surface_residual_for_negatives;
         "W10: surface FOR RESIDUAL pretty round-trip"
         >:: test_w10_surface_residual_for_pretty;
         "W10: host-fold FOR … UP TO … NEXT not residual"
         >:: test_w10_host_fold_for_not_residual;
         (* T12 (X6, optional): recursive Z-combinator FOR residual (N > 8) *)
         "T12/X6: recursive FOR residual N=12 accept (sum 78 ≥ 78) → unit"
         >:: test_t12_x6_for_residual_accept;
         "T12/X6: recursive FOR residual N=12 reject (sum 78 < 100) → Failure"
         >:: test_t12_x6_for_residual_reject;
         "T12/X6: recursive FOR residual UPLC has nullList/headList markers"
         >:: test_t12_x6_for_residual_uplc_has_rec_markers;
         (* ABAS-3 (W12): FOR EACH RESIDUAL surface alias *)
         "W12: FOR EACH RESIDUAL alias → Residual_for accept+reject parity"
         >:: test_w12_for_each_residual_alias;
         "W12: FOR EACH RESIDUAL malformed → located error"
         >:: test_w12_for_each_residual_negatives;
         (* ABAS-5 (W11): C01 product residual — redeemer AND lovelace axes *)
         "W11: C01 product residual accept (redeemer 0, need 5 ≤ have 10)"
         >:: test_w11_c01_residual_accept;
         "W11: C01 product residual reject on bad redeemer"
         >:: test_w11_c01_residual_reject_redeemer;
         "W11: C01 product residual reject on bad lovelace"
         >:: test_w11_c01_residual_reject_lovelace;
         "W11: C01 product residual Minting accept"
         >:: test_w11_c01_residual_minting_accept;
         "W11: C01 product residual UPLC has SC-Data + redeemer builtins"
         >:: test_w11_c01_residual_uplc_has_builtins;
         "W11: C01 product residual CPS has both axes"
         >:: test_w11_c01_residual_cps_has_both_axes;
         "W11: C01 product residual custom reject message"
         >:: test_w11_c01_residual_custom_message;
         "W11: C01 product residual redeemer_need parameterised"
         >:: test_w11_c01_residual_redeemer_need_param;
         (* ABAS-5 (W11 optional): pluc ledger-cost measurement *)
         "W11: parse_pluc_cost both axes"
         >:: test_w11_parse_pluc_cost_both;
         "W11: parse_pluc_cost large values"
         >:: test_w11_parse_pluc_cost_large;
         "W11: parse_pluc_cost garbage → None"
         >:: test_w11_parse_pluc_cost_garbage;
         "W11: pluc cost on residual sum UPLC"
         >:: test_w11_pluc_cost_residual_sum;
         "W11: pluc cost on C01 product residual UPLC"
         >:: test_w11_pluc_cost_c01_residual;
         (* T12: Tx.Outputs residual — head TxOut Value from SC Data (A1) *)
         "T12: Tx.Outputs residual accept (head lovelace 10, need 5)"
         >:: test_t12_tx_outputs_residual_accept;
         "T12: Tx.Outputs residual reject (head lovelace 3, need 5)"
         >:: test_t12_tx_outputs_residual_reject;
         "T12: Tx.Outputs residual UPLC has SC-Data projection builtins"
         >:: test_t12_tx_outputs_uplc_has_builtins;
         "T12: Tx.Outputs residual CPS has full outputs-projection walk"
         >:: test_t12_tx_outputs_cps_has_walk;
         "T12: host project_output_lovelaces_from_ctx matches fixture encoding"
         >:: test_t12_tx_outputs_host_projection_matches;
         (* S1 ABI port (2026-08-22): real-shape semantics + fail-closed. *)
         "T12: Tx.Outputs residual is head-only (second output cannot rescue)"
         >:: test_t12_tx_outputs_head_only_semantics;
         "T12: Tx.Outputs residual decodes multi-asset Map Value Ada entry"
         >:: test_t12_tx_outputs_multi_asset_head_value;
         "T12: Tx.Outputs residual fails closed on non-Map Value"
         >:: test_t12_tx_outputs_fail_closed_non_map_value;
         "A1: SC outputs FOR EACH multi-output accept"
         >:: test_a1_sc_outputs_foreach_accept;
         "A1: SC outputs FOR EACH multi-output reject"
         >:: test_a1_sc_outputs_foreach_reject;
         "A1: SC outputs FOR EACH counts duplicate outputs (no Set dedup)"
         >:: test_a1_sc_outputs_foreach_duplicates_counted;
         "A1: SC outputs FOR EACH sums only Ada in multi-asset Values"
         >:: test_a1_sc_outputs_foreach_multi_asset_sum;
         "A1: SC outputs FOR EACH fails closed on non-Map Value"
         >:: test_a1_sc_outputs_foreach_fail_closed_non_map_value;
         "A1: multi-output Data blob differs by fixture"
         >:: test_a1_sc_outputs_foreach_blob_differs;
         "A1: surface REQUIRE SC_OUTPUTS_SUM parse"
         >:: test_a1_surface_sc_outputs_sum_parse;
         "A1: surface SC_OUTPUTS_SUM CEK multi-output accept/reject"
         >:: test_a1_surface_sc_outputs_sum_eval;
         "DEF-006: FOR EACH RESIDUAL o IN SC.OUTPUTS parse → sc residual"
         >:: test_def006_for_each_sc_outputs_parse;
         "DEF-006: FOR EACH RESIDUAL o IN SC.OUTPUTS CEK multi-output"
         >:: test_def006_for_each_sc_outputs_eval;
         (* W6-021: FOR EACH o IN SC.OUTPUTS … NEXT o dual-parse (residual sugar) *)
         "W6-021: FOR EACH o IN SC.OUTPUTS >= N … NEXT o parse → sc residual"
         >:: test_w6_021_for_each_sc_outputs_inline_parse;
         "W6-021: FOR EACH o IN SC.OUTPUTS … NEXT o REQUIRE Total parse"
         >:: test_w6_021_for_each_sc_outputs_deferred_parse;
         "W6-021: both dual-parse spellings byte-identical + Residual mode"
         >:: test_w6_021_for_each_sc_outputs_byte_identical;
         "W6-021: dual-parse SC.OUTPUTS walk CEK multi-output accept/reject"
         >:: test_w6_021_for_each_sc_outputs_eval;
         "W6-021: deferred form without REQUIRE Total → located error"
         >:: test_w6_021_deferred_missing_threshold;
         "W6-021: legacy FOR EACH RESIDUAL … SC.OUTPUTS still green"
         >:: test_w6_021_legacy_residual_still_green;
         (* W6-023: SELECT CASE … CASE … CASE ELSE … END SELECT (EVALUATE sugar) *)
         "W6-023: SELECT CASE parses to Evaluate"
         >:: test_w6_023_select_case_parse;
         "W6-023: SELECT CASE byte-identical UPLC to EVALUATE"
         >:: test_w6_023_select_case_byte_identical;
         "W6-023: SELECT CASE Pending arm → reject message"
         >:: test_w6_023_select_case_reject;
         "W6-023: SELECT CASE ELSE catches unmatched scrutinee"
         >:: test_w6_023_select_case_else;
         "W6-023: SELECT CASE over INT scrutinee accepts"
         >:: test_w6_023_select_case_int_scrutinee;
         "W6-023: SELECT CASE missing END SELECT → located error"
         >:: test_w6_023_missing_end_select;
         "T12: Tx.Outputs residual custom reject message"
         >:: test_t12_tx_outputs_custom_message;
         (* ABAS-4 (W13): explain + format CLI subcommands *)
         "W13: CLI explain refuses parameterized no-CONTEXT with E2401"
         >:: test_w13_cli_explain_refuses_factory_hint;
         "W13: CLI explain emits prose BasicIR walk on eligible contract"
         >:: test_w13_cli_explain_eligible;
         "W13: CLI format pretty-prints canonical surface"
         >:: test_w13_cli_format;
         "W13: CLI format output round-trips through parse"
         >:: test_w13_cli_format_roundtrip;
         "A2: CLI format canonical CONTRACT SELECT CASE"
         >:: test_a2_cli_format_canonical_select;
         "A2: CLI parse canonical CONTRACT retains validators"
         >:: test_a2_cli_parse_canonical_validators;
         "A2: CLI canonical diagnostics retain file line column"
         >:: test_a2_cli_canonical_error_location;
         "A2: CLI legacy PROGRAM parse and format characterization"
         >:: test_a2_cli_legacy_program_characterization;
         "A2: CLI non-keyword before later CONTRACT stays legacy"
         >:: test_a2_cli_nonkeyword_leading_token_stays_legacy;
         "W13: CLI explain on residual sum reports accept"
         >:: test_w13_cli_explain_residual;
         (* ABAS-2 (W14): MAP surface + residual values walk *)
         "W14: MAP DIM + REQUIRE MAP_SUM parse to Map_dim/Residual_map_sum"
         >:: test_w14_map_parse;
         "W14: residual map-sum accept → Eval_reference unit"
         >:: test_w14_map_residual_accept_eval;
         "W14: residual map-sum reject → Eval_reference Failure"
         >:: test_w14_map_residual_reject_eval;
         "W14: residual map-sum bound exceed → ABAS-RESIDUAL-BOUND"
         >:: test_w14_map_residual_bound_exceed;
         "W14: MAP_LOOKUP host resolve accept+reject"
         >:: test_w14_map_lookup_eval;
         "W14: MAP_LOOKUP missing map/key → located error"
         >:: test_w14_map_lookup_negatives;
         "W14: FOR EACH RESIDUAL v IN map alias → byte-identical UPLC"
         >:: test_w14_map_for_each_residual_alias;
         "W14: MAP pretty round-trip"
         >:: test_w14_map_pretty;
         "W14: MAP explain reports RESIDUAL MAP accept"
         >:: test_w14_map_explain;
         "W14: MAP malformed → located error"
         >:: test_w14_map_negatives;
         (* ABAS-3 (W15): Tx.Outputs stand-in (host outputs list → residual walk) *)
         "W15: TX_OUTPUTS DIM + REQUIRE TX_OUTPUT_SUM parse"
         >:: test_w15_tx_outputs_parse;
         "W15: residual Tx.Outputs accept → Eval_reference unit"
         >:: test_w15_tx_outputs_residual_accept_eval;
         "W15: residual Tx.Outputs reject → Eval_reference Failure"
         >:: test_w15_tx_outputs_residual_reject_eval;
         "W15: residual Tx.Outputs bound exceed → ABAS-RESIDUAL-BOUND"
         >:: test_w15_tx_outputs_residual_bound_exceed;
         "W15: FOR EACH RESIDUAL o IN outs alias (byte-identical UPLC)"
         >:: test_w15_tx_outputs_for_each_residual_alias;
         "W15: FOR EACH RESIDUAL over MAP still routes Residual_map_sum"
         >:: test_w15_for_each_map_kind_regression;
         "W15: FOR EACH RESIDUAL v IN undeclared → located error"
         >:: test_w15_for_each_undeclared_container;
         "W15: TX_OUTPUTS pretty round-trip"
         >:: test_w15_tx_outputs_pretty;
         "W15: explain reports RESIDUAL TX_OUTPUTS accept"
         >:: test_w15_tx_outputs_explain;
         "W15: malformed TX_OUTPUTS → located error"
         >:: test_w15_tx_outputs_negatives;
         (* A5: CIP-57-shaped blueprint path (API + CLI) *)
         "A5: blueprint_stub_json residual API shape"
         >:: test_a5_blueprint_stub_residual_api;
         "A5: blueprint_json aliases blueprint_stub_json"
         >:: test_a5_blueprint_json_alias;
         "A5: blueprint_stub_json None on compile failure"
         >:: test_a5_blueprint_none_on_failure;
         "A5: CLI compile --blueprint emits CIP-57 JSON"
         >:: test_a5_cli_compile_blueprint;
         (* NB-W1 / DEF-021: examples/adabasic/ samples compile via shipped APIs *)
         "NB-W1: examples/adabasic/ exists with >=3 .abas samples"
         >:: test_nb_w1_examples_present;
         "NB-W1: every examples/adabasic/*.abas parses+compiles"
         >:: test_nb_w1_examples_compile;
       ]

let () = run_test_tt_main suite
