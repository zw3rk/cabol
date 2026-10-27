(** CONTAINS over a positional LINKAGE OCCURS list (compile-examples class 1).

    The corpus declares the TxInfo signatories as a positional child —
    [03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC] —
    because LD-C3 bans FIELD-INDEX inside ordered tagged groups.
    [with_iter_list] only navigated FIELD-INDEX targets and fell back
    to [lookup_var]'s identity for anything else, so [IF SIGNATORY
    CONTAINS x] died at every -O level with [[BE-CPS-WF] Free variable
    in CPS (compiler bug): SIGNATORY] (CU-017/032/041/061/106/144).

    Each minimal-program test below compiles end to end through
    [Compile.compile_from_cps] at one level and evaluates the emitted
    UPLC with the real [pluc] on PATH (fail closed when absent): the
    wanted key among the signatories accepts, a foreign key and an
    empty signatory list reject with the script error term.

    The collision and control programs below became illegal with
    CBL-61 (user decision 2026-10-25): each declares SIGNATORY in
    WORKING-STORAGE ([01 SIGNATORY ... OCCURS 1 TIMES]) and again in
    LINKAGE, so the name is ambiguous. The eight collision/control
    tests now pin the located CBL-61 refusal at each level instead of
    the old accept verdict: the [CBL-61] rule code, the name
    SIGNATORY, the exact line:col of the reported (first LINKAGE)
    declaration, and both declaration locations named in the message.
    The guard-selection coverage the old tests carried is not
    reachable by a legal program now: without the WORKING-STORAGE
    SIGNATORY the same earlier-non-OCCURS/later-OCCURS-DYNAMIC shape
    fails to lower at base with [[BE-CPS-WF] Free variable in CPS
    (compiler bug): SIGNATORY], so no new guard test is pinned. *)

open OUnit2
open Cabol_parser
open Cabol_cps

module Backend = Cabol_backend
module Opt = Cabol_common.Optimization_level

let minimal_source = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. MIN-CONTAINS.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-PARAMS.
          05 WS-WANT            PIC X(28) VALUE "WANT-KEY-0123456789-ABCDEF12".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 TIME-RANGE     USAGE POSIX-TIME-RANGE.
             03 SIGNATORY
                PIC X(28) USAGE PAYMENT-KEY-HASH
                OCCURS DYNAMIC.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
          02 REDEEMER          USAGE DATA.
          02 SPENDING-INFO     USAGE DATA TAG SPENDING.
             03 SPENDING-REF   USAGE DATA TAG 0.
                04 TX-ID       PIC X(32) USAGE BYTE-STRING.
                04 TX-INDEX    USAGE INTEGER.
             03 FILLER         USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           IF SIGNATORY CONTAINS WS-WANT
               ACCEPT
           ELSE
               REJECT BECAUSE "NOT SIGNED"
           END-IF.
       END CONTRACT MIN-CONTAINS.
|}

let want_hex =
  let hex_of_char c = Printf.sprintf "%02x" (Char.code c) in
  let buf = Buffer.create 56 in
  String.iter (fun c -> Buffer.add_string buf (hex_of_char c)) "WANT-KEY-0123456789-ABCDEF12";
  Buffer.contents buf

let other_hex = String.concat "" (List.init 28 (fun _ -> "11"))

let txinfo sigs =
  let vrange =
    "Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], \
     Constr 0 [Constr 2 [], Constr 1 []]]"
  in
  Printf.sprintf
    "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], %s, \
     %s, Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"
    vrange sigs

let spending_ctx tx =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I 0], \
     Constr 0 [Constr 0 [I 42]]]]))"
    tx

let ctx_accept = spending_ctx (txinfo (Printf.sprintf "List [B #%s]" want_hex))
let ctx_reject = spending_ctx (txinfo (Printf.sprintf "List [B #%s]" other_hex))
let ctx_empty = spending_ctx (txinfo "List []")

let () = assert (String.length want_hex = 56)

type capture = { status : int; stdout : string; stderr : string }

let read_file path = In_channel.with_open_text path In_channel.input_all

let run_command command =
  let stdout_path = Filename.temp_file "contains_occurs_" ".stdout" in
  let stderr_path = Filename.temp_file "contains_occurs_" ".stderr" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun path -> try Sys.remove path with Sys_error _ -> ())
        [ stdout_path; stderr_path ])
    (fun () ->
      let shell_command =
        Printf.sprintf "%s > %s 2> %s" command (Filename.quote stdout_path)
          (Filename.quote stderr_path)
      in
      let status = Sys.command shell_command in
      { status; stdout = read_file stdout_path; stderr = read_file stderr_path })

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    assert_failure
      "CONTAINS linkage-OCCURS gate requires pluc on PATH; refusing to \
       silently skip"

let compile_source_at_level ~label ~source level =
  match Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: parse error: %s" label (Parse.format_error err))
  | Ok program ->
      let cps, _synthetic_locs =
        Transform.transform_program_with_locations program
      in
      let field_info = Field_analysis.analyze_program program cps in
      let input : Backend.Backend_input.t =
        { program = cps;
          source_files =
            [ { path = label ^ ".cabol"; content = Some source } ];
          field_strategy = Backend.Backend_input.Cabol_fields field_info;
          language_id = "cabol";
          language_version = "0.0.0";
          purpose = None;
          source_map_locs = None }
      in
      let config =
        { (Backend.Backend_config.default ()) with optimization = level }
      in
      let outcome = Backend.Compile.compile_from_cps config input in
      (match outcome.artifacts with
      | Some arts -> arts.Backend.Backend_artifacts.uplc_text
      | None ->
          assert_failure
            (Printf.sprintf "%s: compile failed: %s" label
               (String.concat "; "
                  (List.map Backend.Diagnostic.to_string
                     outcome.diagnostics))))

let eval_uplc ~label uplc_text arg =
  let uplc_path = Filename.temp_file "contains_occurs_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let command =
        Printf.sprintf "pluc --timeout 60 %s --arg %s"
          (Filename.quote uplc_path) (Filename.quote arg)
      in
      let result = run_command command in
      Printf.printf "%s status=%d stderr=%s\n%!" label result.status
        (String.trim result.stderr);
      result)

let is_unit_accept stdout =
  match String.split_on_char '\n' (String.trim stdout) with
  | first :: _ -> String.trim first = "(program 1.1.0 (con unit ()))"
  | [] -> false

let compile_at_level ~label level =
  compile_source_at_level ~label ~source:minimal_source level

let test_level level _ =
  require_pluc ();
  let tag = Opt.to_string level in
  let uplc = compile_at_level ~label:("min-contains-" ^ tag) level in
  let accept =
    eval_uplc ~label:(tag ^ " accept") uplc ctx_accept
  in
  assert_equal ~msg:(tag ^ ": signatory present accepts") 0 accept.status;
  assert_bool
    (tag ^ ": accept yields unit")
    (is_unit_accept accept.stdout);
  let reject =
    eval_uplc ~label:(tag ^ " reject") uplc ctx_reject
  in
  assert_bool
    (tag ^ ": foreign signatory rejects")
    (reject.status <> 0);
  let empty = eval_uplc ~label:(tag ^ " empty") uplc ctx_empty in
  assert_bool (tag ^ ": empty signatories reject") (empty.status <> 0)

(** Collision: an earlier non-OCCURS LINKAGE SIGNATORY plus a later
    OCCURS DYNAMIC one — and a WORKING-STORAGE SIGNATORY, which is
    what makes the program illegal under CBL-61. The tests pin the
    refusal; the source is kept so the shape stays visible. *)
let collision_source = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. MIN-CONTAINS.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-COUNT PIC 9(2) VALUE 0.
       01 SIGNATORY PIC 9(2) OCCURS 1 TIMES VALUE 0.
       01 WS-PARAMS.
          05 WS-WANT            PIC X(28) VALUE "WANT-KEY-0123456789-ABCDEF12".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
             03 SIGNATORY      USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 TIME-RANGE     USAGE POSIX-TIME-RANGE.
             03 SIGNATORY
                PIC X(28) USAGE PAYMENT-KEY-HASH
                OCCURS DYNAMIC.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
          02 REDEEMER          USAGE DATA.
          02 SPENDING-INFO     USAGE DATA TAG SPENDING.
             03 SPENDING-REF   USAGE DATA TAG 0.
                04 TX-ID       PIC X(32) USAGE BYTE-STRING.
                04 TX-INDEX    USAGE INTEGER.
             03 FILLER         USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           COMPUTE WS-COUNT = LENGTH OF SIGNATORY.
           IF WS-COUNT = 1
               ACCEPT
           ELSE
               REJECT BECAUSE "WRONG LENGTH"
           END-IF.
       END CONTRACT MIN-CONTAINS.
|}

(** Control: only the later OCCURS item is renamed. The
    WORKING-STORAGE SIGNATORY still clashes with the earlier LINKAGE
    SIGNATORY, so this program is likewise illegal under CBL-61; the
    tests pin its (single-location LINKAGE list) refusal. *)
let control_source = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. MIN-CONTAINS.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-COUNT PIC 9(2) VALUE 0.
       01 SIGNATORY PIC 9(2) OCCURS 1 TIMES VALUE 0.
       01 WS-PARAMS.
          05 WS-WANT            PIC X(28) VALUE "WANT-KEY-0123456789-ABCDEF12".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
             03 SIGNATORY      USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 TIME-RANGE     USAGE POSIX-TIME-RANGE.
             03 LATER-SIGNATORIES
                PIC X(28) USAGE PAYMENT-KEY-HASH
                OCCURS DYNAMIC.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
          02 REDEEMER          USAGE DATA.
          02 SPENDING-INFO     USAGE DATA TAG SPENDING.
             03 SPENDING-REF   USAGE DATA TAG 0.
                04 TX-ID       PIC X(32) USAGE BYTE-STRING.
                04 TX-INDEX    USAGE INTEGER.
             03 FILLER         USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           COMPUTE WS-COUNT = LENGTH OF SIGNATORY.
           IF WS-COUNT = 1
               ACCEPT
           ELSE
               REJECT BECAUSE "WRONG LENGTH"
           END-IF.
       END CONTRACT MIN-CONTAINS.
|}

(** CBL-61 refusal pin: the program must be refused before lowering,
    with exactly one diagnostic located at the first LINKAGE
    declaration of SIGNATORY, naming every declaration of the name in
    both sections. No evaluation happens, so pluc is not required. *)
let test_guard_refusal ~label ~source ~body level _ =
  let tag = Opt.to_string level in
  let label_tag = label ^ "-" ^ tag in
  let filename = label_tag ^ ".cabol" in
  (* D4 (user decision 2026-10-27): printed columns are 1-based. *)
  let expected = filename ^ ":16:17: error: [CBL-61] " ^ body in
  (match Parse.parse_string ~filename source with
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: parse error: %s" label_tag
           (Parse.format_error err))
  | Ok program -> (
      let outcome =
        try
          let _ = Transform.transform_program_with_locations program in
          `Compiled
        with Cabol_cps.Transform_error.Error e -> `Refused e
      in
      match outcome with
      | `Compiled ->
          assert_failure
            (Printf.sprintf "%s: expected [CBL-61] refusal, compiled ok"
               label_tag)
      | `Refused
            (Cabol_cps.Transform_error.DuplicateWsLinkage [ _ ] as err) ->
          let actual = Cabol_cps.Transform_error.to_string err in
          assert_equal ~msg:(label_tag ^ ": CBL-61 refusal text") expected
            actual
      | `Refused other ->
          assert_failure
            (Printf.sprintf "%s: expected one [CBL-61] diagnostic, got %s"
               label_tag
               (Cabol_cps.Transform_error.to_string other))))

let levels = [ Opt.O0; Opt.O1; Opt.O2; Opt.O3 ]

let collision_body =
  "SIGNATORY is declared in both WORKING-STORAGE (10:11) and LINKAGE \
   (16:17, 24:17); rename one (an unqualified SIGNATORY is ambiguous)."

let control_body =
  "SIGNATORY is declared in both WORKING-STORAGE (10:11) and LINKAGE \
   (16:17); rename one (an unqualified SIGNATORY is ambiguous)."

let suite =
  "contains-linkage-occurs"
  >::: List.map
         (fun level ->
           Opt.to_string level >:: test_level level)
         levels
       @ List.map
           (fun level ->
             "collision-" ^ Opt.to_string level
             >:: test_guard_refusal ~label:"collision"
                  ~source:collision_source ~body:collision_body level)
           levels
       @ List.map
           (fun level ->
             "control-" ^ Opt.to_string level
             >:: test_guard_refusal ~label:"control" ~source:control_source
                  ~body:control_body level)
           levels

let () = run_test_tt_main suite
