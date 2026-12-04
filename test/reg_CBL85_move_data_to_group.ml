(** reg_CBL85_move_data_to_group — CBL-85: MOVE of a USAGE DATA value
    into a group is a located compile error (user decision 2026-11-11).

    Message style:
    [prog.cabol:24:12: error: [CBL-85] cannot MOVE a USAGE DATA value
    into the group GD; MOVE it into a USAGE DATA item or a PIC field.]

    Before: the scalar form compiled as a silent no-op (group members
    kept their VALUE defaults) and the table-element form faulted at
    run time ([unIData]/[Expected integer constant]). The refusal
    covers the scalar and the element form alike (LINKAGE or WS
    source, qualified or not, pasted and shared path, default and
    budget-0 budgets). MOVE of a group into a USAGE DATA item, and
    group-to-group MOVE, are out of scope and unchanged.

    The suite also keeps lane 72's M2 matrix (a USAGE DATA table
    element into a USAGE DATA item copies the Data unchanged; into a
    PIC scalar it unwraps by the destination PIC) and the N3 nested
    case (a USAGE DATA leaf under a static OCCURS group, e.g.
    [20 ROW OCCURS 3 TIMES. 25 DV USAGE DATA.], reads raw Data like an
    own-OCCURS table leaf). Formerly
    test/reg_CBL72_move_data_element.ml (renamed: CBL-72 is the
    UNSTRING-numeric rule, not a lane number).

    Value cells evaluate with the exact nix [pluc] binary (fail closed
    when absent). Refusal cells pin the exact [file:line:col: error:
    [CBL-85] ...] text in a forked child (budget override must never
    touch this process's environment). *)

open OUnit2
open Cabol_parser
open Cabol_cps

module Backend = Cabol_backend
module Opt = Cabol_common.Optimization_level
module Transform_error = Cabol_cps.Transform_error

let pluc_bin =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let require_pluc () =
  if Sys.command (Printf.sprintf "test -x %s" (Filename.quote pluc_bin)) <> 0
  then
    assert_failure
      "reg_CBL85_move_data_to_group requires the exact pluc binary; \
       refusing to silently skip"

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

(* Compile [source] to UPLC text, letting a transform refusal escape as
   [Refused] (the exact [Transform_error.to_string] text) instead of
   asserting, so refusal cells can pin it. *)
let compile_result ~label ~source level =
  match Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Error err -> `Parse_fail (Parse.format_error err)
  | Ok program -> (
      try
        let cps, _synthetic_locs =
          Transform.transform_program_with_locations program
        in
        let field_info = Field_analysis.analyze_program program cps in
        let input : Backend.Backend_input.t =
          {
            program = cps;
            source_files =
              [ { path = label ^ ".cabol"; content = Some source } ];
            field_strategy = Backend.Backend_input.Cabol_fields field_info;
            language_id = "cabol";
            language_version = "0.0.0";
            purpose = None;
            source_map_locs = None;
          }
        in
        let config =
          { (Backend.Backend_config.default ()) with optimization = level }
        in
        let outcome = Backend.Compile.compile_from_cps config input in
        match outcome.artifacts with
        | Some arts -> `Ok arts.Backend.Backend_artifacts.uplc_text
        | None ->
            `Diagnostics
              (List.map Backend.Diagnostic.to_string outcome.diagnostics)
      with Transform_error.Error err ->
        `Refused (Transform_error.to_string err))

let compile_source ~label ~source level =
  match compile_result ~label ~source level with
  | `Ok uplc -> uplc
  | `Refused msg ->
      assert_failure (Printf.sprintf "%s: unexpected refusal: %s" label msg)
  | `Parse_fail msg ->
      assert_failure (Printf.sprintf "%s: parse error: %s" label msg)
  | `Diagnostics diags ->
      assert_failure
        (Printf.sprintf "%s: compile failed: %s" label (String.concat "; " diags))

(* Compile [source] in a forked child with [budget] installed
   ([CABOL_DEBUG_PERFORM_CALL_BUDGET]); the parent never touches its
   own environment. Returns the UPLC text or the refusal text. *)
let fork_compile ~label ~source ~budget =
  let uplc_path = Filename.temp_file "reg_c85_" ".uplc" in
  let out_path = Filename.temp_file "reg_c85_" ".txt" in
  let write_out text =
    let oc = open_out_bin out_path in
    Fun.protect
      ~finally:(fun () -> close_out_noerr oc)
      (fun () -> output_string oc text)
  in
  match Unix.fork () with
  | 0 -> (
      (try
         match budget with
         | Some n ->
             Unix.putenv "CABOL_DEBUG_PERFORM_CALL_BUDGET" (string_of_int n)
         | None -> ()
       with _ -> ());
      (try
         match compile_result ~label ~source Opt.default with
         | `Ok uplc ->
             let oc = open_out_bin uplc_path in
             Fun.protect
               ~finally:(fun () -> close_out_noerr oc)
               (fun () -> output_string oc uplc);
             exit 0
         | `Refused text ->
             write_out text;
             exit 0
         | `Parse_fail msg ->
             write_out ("PARSE-FAIL: " ^ msg);
             exit 0
         | `Diagnostics diags ->
             write_out ("NO-ARTIFACTS: " ^ String.concat "; " diags);
             exit 0
       with exn ->
         write_out ("OTHER: " ^ Printexc.to_string exn);
         exit 0))
  | pid -> (
      let _, status = Unix.waitpid [] pid in
      let text = try read_file out_path with Sys_error _ -> "" in
      (try Sys.remove out_path with Sys_error _ -> ());
      (match status with
      | Unix.WEXITED 0 -> ()
      | _ -> assert_failure (label ^ ": fork child failed"));
      let has_uplc =
        try (Unix.stat uplc_path).Unix.st_size > 0 with _ -> false
      in
      if has_uplc then (
        let uplc = read_file uplc_path in
        (try Sys.remove uplc_path with Sys_error _ -> ());
        `Ok uplc)
      else (
        (try Sys.remove uplc_path with Sys_error _ -> ());
        if text = "" then `Child_failed "empty child output"
        else if
          String.length text >= 11 && String.sub text 0 11 = "PARSE-FAIL:"
        then `Child_failed text
        else if
          String.length text >= 6 && String.sub text 0 6 = "OTHER:"
        then `Child_failed text
        else `Refused text))

let eval_uplc uplc_text arg =
  let uplc_path = Filename.temp_file "reg_c85_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_c85_" ".out" in
      let stderr_path = Filename.temp_file "reg_c85_" ".err" in
      Fun.protect
        ~finally:(fun () ->
          (try Sys.remove stdout_path with Sys_error _ -> ());
          (try Sys.remove stderr_path with Sys_error _ -> ()))
        (fun () ->
          let status =
            Sys.command
              (Printf.sprintf "%s --timeout 60 %s --arg %s > %s 2>%s"
                 (Filename.quote pluc_bin)
                 (Filename.quote uplc_path) (Filename.quote arg)
                 (Filename.quote stdout_path)
                 (Filename.quote stderr_path))
          in
          let err =
            try read_file stderr_path with Sys_error _ -> ""
          in
          (status, read_file stdout_path ^ "\n[stderr]\n" ^ err)))

(* A byte-identity pin: the compiled UPLC must hash to the BASE
   md5 recorded when the cell was generated (OCaml Digest = MD5).
   Cells that claim byte-identical UPLC call this; fault and
   diagnostic cells are value-only with byte identity per matrix. *)
(* A byte-identity pin: the in-suite compiled UPLC must hash to the
   md5 recorded when the cell was generated (OCaml Digest = MD5).
   The in-suite compiler keeps every D2 check (transform
   optimization None) while the CLI compiles at O3, so these pins
   are over in-suite bytes; CLI-level BASE-vs-HEAD byte identity for
   the same sources is established per matrix_r4. Pins are stable
   under focused and full-suite runs (fresh names reset per
   compilation). Fault and diagnostic cells are value-only with byte
   identity per matrix. *)
(** UPLC md5 pins track the current compiler output for these
    datum-ignoring spending programs (re-pinned at lane 95 r2 N2 for
    the list-case-first Maybe dispatch, and at lane 95 r3 B1 for the
    TLet-unit dispatch); the value checks below each pin still prove
    the verdicts. The actual md5 rides in the failure message so a
    dispatch-shape change is re-pinnable from the test output.
    Lane 86 r32 B4: re-pinned for the single-use-continuation move
    (continuations jumped to once are moved, not copied: same term,
    new binder numbering, smaller artifacts). Values are proved by
    the per-cell check_accept_value asserts, which run green on the
    re-pinned bytes. *)
let check_accept_hash ~label ~uplc ~md5 =
  assert_equal
    ~msg:(label ^ ": UPLC md5 (BASE byte identity), actual "
          ^ Digest.to_hex (Digest.string uplc))
    md5
    (Digest.to_hex (Digest.string uplc))

let count_sub needle haystack =
  let n = String.length needle and h = String.length haystack in
  let rec go i acc =
    if i + n > h then acc
    else if String.sub haystack i n = needle then go (i + 1) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

(** 1-based line, 0-based column of the [needle] occurrence: the lexer
    reports a token where it starts. *)
let line_col_of_index source idx =
  let before = String.sub source 0 idx in
  let line = 1 + (List.length (String.split_on_char '\n' before) - 1) in
  let bol =
    match String.rindex_opt before '\n' with Some i -> i + 1 | None -> 0
  in
  (line, idx - bol)

let index_of ~label source needle =
  let n = String.length needle in
  let rec find i =
    if i + n > String.length source then
      assert_failure (label ^ ": needle not found: " ^ needle)
    else if String.sub source i n = needle then i
    else find (i + 1)
  in
  find 0

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

(* Spending context whose datum is [datum_data] (UPLC Data text). *)
let spending_arg datum_data =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [%s]]]))"
    txinfo datum_data

(* Minting context (no datum payload). *)
let minting_arg =
  Printf.sprintf "(con data (Constr 0 [%s, Constr 0 [], Constr 0 [B #00]]))"
    txinfo

let linkage_rec2 =
  "       LINKAGE SECTION.\n\
  \       01 SCRIPT-CONTEXT.\n\
  \       05 TX.\n\
  \          10 FILLER PIC X.\n\
  \       05 RDM.\n\
  \          10 FILLER PIC X.\n\
  \       05 SCRIPT-INFO.\n\
  \          10 DATUM.\n\
  \             15 REC2.\n\
  \                20 DN USAGE DATA OCCURS 3 TIMES.\n\
  \             15 EXPECTED USAGE DATA.\n"

(* N3 layout: a USAGE DATA leaf under a static OCCURS group. *)
let linkage_n3 =
  "       LINKAGE SECTION.\n\
  \       01 SCRIPT-CONTEXT.\n\
  \       05 TX.\n\
  \          10 FILLER PIC X.\n\
  \       05 RDM.\n\
  \          10 FILLER PIC X.\n\
  \       05 SCRIPT-INFO.\n\
  \          10 DATUM.\n\
  \             15 REC2.\n\
  \                20 ROW OCCURS 3 TIMES.\n\
  \                   25 DV USAGE DATA.\n\
  \             15 EXPECTED USAGE DATA.\n"

let prog ~id ~ws ?(link = linkage_rec2) ?(select = "") ?(purpose = "SPENDING")
    body =
  Printf.sprintf
    {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. %s.
       SCRIPT-PURPOSE. %s.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
%s       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
%s
%s
       PROCEDURE DIVISION.
       MAIN-LOGIC.
%s
       END CONTRACT %s.
|}
    id purpose select ws link body id

let ret1 =
  "           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.\n\
  \           GOBACK RETURNING L."

let goback = "           GOBACK RETURNING L.\n"

(* Datum elements: [I 100, Constr 3 [I 200], I 300]. *)
let d_constr =
  "Constr 0 [Constr 0 [List [I 100, Constr 3 [I 200], I 300]], Constr \
   3 [I 200]]"

let d_int300 =
  "Constr 0 [Constr 0 [List [I 100, Constr 3 [I 200], I 300]], I 300]"

let d_neg999 =
  "Constr 0 [Constr 0 [List [I 100, Constr 3 [I 200], I 300]], I 999]"

(* N3 datum: ROW holds one group per element; EXPECTED is Constr. *)
let d_n3 =
  "Constr 0 [Constr 0 [List [Constr 0 [I 100], Constr 0 [Constr 3 [I \
   200]], Constr 0 [I 300]]], Constr 3 [I 200]]"

(* N3 WS datum: same ROW list; EXPECTED is the integer. *)
let d_n3_int300 =
  "Constr 0 [Constr 0 [List [Constr 0 [I 100], Constr 0 [Constr 3 [I \
   200]], Constr 0 [I 300]]], I 300]"

let first_line s =
  match String.split_on_char '\n' s with h :: _ -> h | [] -> ""

let check_accept_value ~label ~uplc ~arg ~want =
  let status, out = eval_uplc uplc arg in
  assert_bool
    (Printf.sprintf "%s: expected ACCEPT (status 0), got %d out %s"
       label status
       (String.sub out 0 (min 200 (String.length out))))
    (status = 0);
  assert_bool
    (Printf.sprintf "%s: expected value %s, got %s" label want
       (first_line out))
    (first_line out = want)

(* A malformed twin: must still reject (pluc exit <> 0) with the
   pinned fault head — the integer-kind twin keeps the exact BASE
   head; the bytes-kind twins use the destination-PIC head the scalar
   M2 path already used. *)
let check_fault ~label ~uplc ~arg ~head =
  let status, out = eval_uplc uplc arg in
  assert_bool
    (Printf.sprintf "%s: expected REJECT (status <> 0), got %d out %s"
       label status
       (String.sub out 0 (min 200 (String.length out))))
    (status <> 0);
  assert_bool
    (Printf.sprintf "%s: expected fault head %s, got %s" label head
       (String.sub out 0 (min 200 (String.length out))))
    (count_sub head out > 0)

let check_unwrap_counts ~label ~uplc ~unb ~uni =
  let got_b = count_sub "unBData" uplc
  and got_i = count_sub "unIData" uplc in
  assert_equal ~msg:(label ^ ": unBData count") unb got_b;
  assert_equal ~msg:(label ^ ": unIData count") uni got_i

let one = "(program 1.1.0 (con integer 1))"

(* A CBL-85 refusal cell: the exact file:line:col text, where
   line:col is the MOVE statement's own start. *)
let check_refusal ~label ~source ~needle ~group ~budget =
  let expected =
    let idx = index_of ~label source needle in
    let line, col0 = line_col_of_index source idx in
    Printf.sprintf
      "%s.cabol:%d:%d: error: [CBL-85] cannot MOVE a USAGE DATA value \
       into the group %s; MOVE it into a USAGE DATA item or a PIC field."
      label line (col0 + 1) group
  in
  match fork_compile ~label ~source ~budget with
  | `Ok _ ->
      assert_failure (label ^ ": expected CBL-85 refusal, but compiled clean")
  | `Refused text ->
      assert_equal
        ~msg:(label ^ ": refusal text and location")
        expected text
  | `Parse_fail msg -> assert_failure (label ^ ": parse failed: " ^ msg)
  | `Diagnostics diags ->
      assert_failure
        (label ^ ": compiled without artifacts: " ^ String.concat "; " diags)
  | `Child_failed msg -> assert_failure (label ^ ": child failed: " ^ msg)

(* An exact-refusal cell for non-CBL-85 controls (generated r3 probes):
   pins the full diagnostic text with the suite-local file name. *)
let check_exact_refusal ~label ~source ~budget ~expected =
  match fork_compile ~label ~source ~budget with
  | `Ok _ ->
      assert_failure (label ^ ": expected refusal, but compiled clean")
  | `Refused text ->
      assert_equal ~msg:(label ^ ": refusal text and location") expected
        (String.trim text)
  | `Parse_fail msg -> assert_failure (label ^ ": parse failed: " ^ msg)
  | `Diagnostics diags ->
      assert_failure
        (label ^ ": compiled without artifacts: " ^ String.concat "; " diags)
  | `Child_failed msg -> assert_failure (label ^ ": child failed: " ^ msg)

(* A parser-level refusal cell (e.g. unimplemented INITIALIZE):
   pins the fork child's PARSE-FAIL text, which is identical on
   BASE and HEAD for the same source. *)
let check_exact_parse_fail ~label ~source ~budget ~expected =
  match fork_compile ~label ~source ~budget with
  | `Child_failed text ->
      let prefix = "PARSE-FAIL: " in
      let stripped =
        if
          String.length text >= String.length prefix
          && String.sub text 0 (String.length prefix) = prefix
        then
          String.sub text (String.length prefix)
            (String.length text - String.length prefix)
        else text
      in
      assert_equal ~msg:(label ^ ": parse diagnostic") expected
        (String.trim stripped)
  | `Ok _ ->
      assert_failure (label ^ ": expected parse failure, but compiled clean")
  | `Refused text ->
      assert_failure (label ^ ": expected parse failure, got refusal: " ^ text)
  | `Diagnostics diags ->
      assert_failure
        (label ^ ": expected parse failure, got diagnostics: "
       ^ String.concat "; " diags)

(* A shared-path program: the key MOVE runs in a twice-performed
   paragraph M (the shared lowering route at budget 0). *)
let shared_prog ~id ~ws ?(link = linkage_rec2) ?(select = "")
    ?(purpose = "SPENDING") key tail =
  let body =
    "           PERFORM M.\n           PERFORM M.\n" ^ tail
    ^ "       M.\n" ^ key
  in
  prog ~id ~ws ~link ~select ~purpose body

let gd_ws =
  "       01 GD.\n          05 GA PIC 9(5) VALUE 0.\n          05 GB PIC X(3) VALUE \"abc\".\n"

(* ---------- Kept lane-72 M2 matrix (unchanged behavior) ---------- *)

(* LINKAGE USAGE DATA element holding Constr 3 [I 200] into a USAGE
   DATA item: the Data value copies unchanged. BASE faults
   [unIData((Constr 3 [I 200]))]. *)
let test_lk_elem_constr_to_data _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D72-LKU" ~ws:"       01 WD USAGE DATA.\n"
      ("           MOVE DN(2) TO WD.\n\
       \           CALL \"data-equals\" USING WD EXPECTED RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d72-lku" ~source:src Opt.default in
  check_accept_value ~label:"d72-lku" ~uplc
    ~arg:(spending_arg d_constr) ~want:one;
  check_unwrap_counts ~label:"d72-lku" ~uplc ~unb:0 ~uni:0

(* Qualified twin: DN OF REC2 (2). BASE faults the same way. *)
let test_lk_elem_qual_constr_to_data _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D72-LKQ" ~ws:"       01 WD USAGE DATA.\n"
      ("           MOVE DN OF REC2 (2) TO WD.\n\
       \           CALL \"data-equals\" USING WD EXPECTED RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d72-lkq" ~source:src Opt.default in
  check_accept_value ~label:"d72-lkq" ~uplc
    ~arg:(spending_arg d_constr) ~want:one;
  check_unwrap_counts ~label:"d72-lkq" ~uplc ~unb:0 ~uni:0

(* LINKAGE USAGE DATA element holding an integer into a USAGE DATA
   item. BASE binds a native integer and [data-equals] faults
   "Expected data constant". *)
let test_lk_elem_int_to_data _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D72-LKI" ~ws:"       01 WD USAGE DATA.\n"
      ("           MOVE DN(3) TO WD.\n\
       \           CALL \"data-equals\" USING WD EXPECTED RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d72-lki" ~source:src Opt.default in
  check_accept_value ~label:"d72-lki" ~uplc
    ~arg:(spending_arg d_int300) ~want:one;
  check_unwrap_counts ~label:"d72-lki" ~uplc ~unb:0 ~uni:0

(* WORKING-STORAGE USAGE DATA element holding an integer into a USAGE
   DATA item. BASE faults the same way as the LINKAGE twin. *)
let test_ws_elem_int_to_data _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D72-WSU"
      ~ws:"       01 WS-T USAGE DATA OCCURS 3 TIMES.\n       01 WD USAGE DATA.\n"
      ("           MOVE 300 TO WS-T(2).\n\
       \           MOVE WS-T(2) TO WD.\n\
       \           CALL \"data-equals\" USING WD EXPECTED RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d72-wsu" ~source:src Opt.default in
  check_accept_value ~label:"d72-wsu" ~uplc
    ~arg:(spending_arg d_int300) ~want:one;
  check_unwrap_counts ~label:"d72-wsu" ~uplc ~unb:0 ~uni:0

(* Qualified WORKING-STORAGE twin. BASE faults; MAIN cannot resolve
   the qualified WS read at all. *)
let test_ws_elem_qual_int_to_data _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D72-WSQ"
      ~ws:
        "       01 G2.\n          05 WTQ USAGE DATA OCCURS 3 TIMES.\n       01 WD USAGE DATA.\n"
      ("           MOVE 300 TO WTQ(2).\n\
       \           MOVE WTQ OF G2 (2) TO WD.\n\
       \           CALL \"data-equals\" USING WD DN(3) RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d72-wsq" ~source:src Opt.default in
  check_accept_value ~label:"d72-wsq" ~uplc
    ~arg:(spending_arg d_constr) ~want:one;
  check_unwrap_counts ~label:"d72-wsq" ~uplc ~unb:0 ~uni:0

(* Value-real negative leg: a different EXPECTED compares unequal in
   the script's own branch (L = 9), not in a fault. *)
let test_lk_elem_constr_negative _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D72-LKN" ~ws:"       01 WD USAGE DATA.\n"
      ("           MOVE DN(2) TO WD.\n\
       \           CALL \"data-equals\" USING WD EXPECTED RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d72-lkn" ~source:src Opt.default in
  check_accept_value ~label:"d72-lkn" ~uplc
    ~arg:(spending_arg d_neg999)
    ~want:"(program 1.1.0 (con integer 9))"

(* Controls: scalar and FUNCTION Data sources already bound raw on
   BASE; they must keep BASE behavior (values asserted below). *)
let test_lk_scalar_to_data _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D72-LKS" ~ws:"       01 WD USAGE DATA.\n"
      ("           MOVE EXPECTED TO WD.\n\
       \           CALL \"data-equals\" USING WD DN(2) RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d72-lks" ~source:src Opt.default in
  check_accept_value ~label:"d72-lks" ~uplc
    ~arg:(spending_arg d_constr) ~want:one

let test_data_elem_int_to_pic9 _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D72-N" ~ws:"       01 WN PIC 9(5) VALUE 0.\n"
      "           MOVE DN(3) TO WN.\n\
      \           IF WN = 300 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.\n\
      \           GOBACK RETURNING L."
  in
  let uplc = compile_source ~label:"d72-n" ~source:src Opt.default in
  check_accept_value ~label:"d72-n" ~uplc
    ~arg:(spending_arg d_constr) ~want:one;
  check_unwrap_counts ~label:"d72-n" ~uplc ~unb:0 ~uni:1

(* Malformed twins: a wrong-kind Data value where a PIC target needs
   its kind still rejects. The integer-kind twin keeps the exact BASE
   head; the bytes-kind twins use the destination-PIC head the scalar
   M2 path already used (LKSC-TO-X faults [unBData] on BASE). *)
let test_malformed_constr_to_pic9 _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D72-MN" ~ws:"       01 WN PIC 9(5) VALUE 0.\n"
      "           MOVE DN(2) TO WN.\n           GOBACK RETURNING WN."
  in
  let uplc = compile_source ~label:"d72-mn" ~source:src Opt.default in
  check_fault ~label:"d72-mn" ~uplc
    ~arg:(spending_arg d_constr) ~head:"unIData";
  check_unwrap_counts ~label:"d72-mn" ~uplc ~unb:0 ~uni:1

let test_malformed_constr_to_picx _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D72-MX" ~ws:"       01 WO PIC X(3).\n"
      "           MOVE DN(2) TO WO.\n           GOBACK RETURNING L."
  in
  let uplc = compile_source ~label:"d72-mx" ~source:src Opt.default in
  check_fault ~label:"d72-mx" ~uplc
    ~arg:(spending_arg d_constr) ~head:"unBData";
  check_unwrap_counts ~label:"d72-mx" ~uplc ~unb:1 ~uni:0

let test_malformed_int_to_picx _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D72-MXN" ~ws:"       01 WO PIC X(3).\n"
      "           MOVE DN(3) TO WO.\n           GOBACK RETURNING L."
  in
  let uplc = compile_source ~label:"d72-mxn" ~source:src Opt.default in
  check_fault ~label:"d72-mxn" ~uplc
    ~arg:(spending_arg d_constr) ~head:"unBData";
  check_unwrap_counts ~label:"d72-mxn" ~uplc ~unb:1 ~uni:0

(* ---------- N3: USAGE DATA leaf under a static OCCURS group ---------- *)

(* A LINKAGE USAGE DATA leaf under [ROW OCCURS 3 TIMES] reads raw
   Data like an own-OCCURS table leaf. Before, the MOVE applied
   [unIData] and faulted on every compiler. *)
let test_n3_nested_to_data _ =
  require_pluc ();
  let src =
    prog ~id:"REG-C85-N3" ~ws:"       01 WD USAGE DATA.\n" ~link:linkage_n3
      ("           MOVE DV(2) TO WD.\n\
       \           CALL \"data-equals\" USING WD EXPECTED RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"c85-n3" ~source:src Opt.default in
  check_accept_value ~label:"c85-n3" ~uplc
    ~arg:(spending_arg d_n3) ~want:one;
  check_unwrap_counts ~label:"c85-n3" ~uplc ~unb:0 ~uni:0

(* The same nested read on the shared path at budget 0: the key MOVE
   runs in a twice-performed paragraph M. *)
let test_n3_nested_shared_b0 _ =
  require_pluc ();
  let key =
    "           MOVE DV(2) TO WD.\n\
    \           CALL \"data-equals\" USING WD EXPECTED RETURNING K.\n"
  in
  let src =
    shared_prog ~id:"REG-C85-N3S" ~ws:"       01 WD USAGE DATA.\n"
      ~link:linkage_n3 key (ret1 ^ "\n")
  in
  match fork_compile ~label:"REG-C85-N3S" ~source:src ~budget:(Some 0) with
  | `Ok uplc ->
      check_accept_value ~label:"c85-n3s" ~uplc
        ~arg:(spending_arg d_n3) ~want:one;
      check_unwrap_counts ~label:"c85-n3s" ~uplc ~unb:0 ~uni:0
  | `Refused text ->
      assert_failure ("c85-n3s: unexpected refusal: " ^ text)
  | `Parse_fail msg -> assert_failure ("c85-n3s: parse failed: " ^ msg)
  | `Diagnostics diags ->
      assert_failure
        ("c85-n3s: compiled without artifacts: " ^ String.concat "; " diags)
  | `Child_failed msg -> assert_failure ("c85-n3s: child failed: " ^ msg)

(* Qualified nested twin: DV OF ROW (2). *)
let test_n3_nested_qualified _ =
  require_pluc ();
  let src =
    prog ~id:"REG-C85-N3Q" ~ws:"       01 WD USAGE DATA.\n" ~link:linkage_n3
      ("           MOVE DV OF ROW (2) TO WD.\n\
       \           CALL \"data-equals\" USING WD EXPECTED RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"c85-n3q" ~source:src Opt.default in
  check_accept_value ~label:"c85-n3q" ~uplc
    ~arg:(spending_arg d_n3) ~want:one;
  check_unwrap_counts ~label:"c85-n3q" ~uplc ~unb:0 ~uni:0

(* WORKING-STORAGE nested twin: a USAGE DATA leaf under a WS OCCURS
   group round-trips through a USAGE DATA item. *)
let test_n3_nested_ws _ =
  require_pluc ();
  let src =
    prog ~id:"REG-C85-N3W"
      ~ws:
        "       01 WROW OCCURS 3 TIMES.\n          05 WDV USAGE DATA.\n       01 WD USAGE DATA.\n"
      ("           MOVE 300 TO WDV(2).\n\
       \           MOVE WDV(2) TO WD.\n\
       \           CALL \"data-equals\" USING WD EXPECTED RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"c85-n3w" ~source:src Opt.default in
  check_accept_value ~label:"c85-n3w" ~uplc
    ~arg:(spending_arg d_n3_int300) ~want:one;
  check_unwrap_counts ~label:"c85-n3w" ~uplc ~unb:0 ~uni:0

(* Malformed N3 twin: a Constr element where a PIC 9 target needs an
   integer still rejects with the scalar route's head. *)
let test_n3_malformed_to_pic9 _ =
  require_pluc ();
  let src =
    prog ~id:"REG-C85-N3M" ~ws:"       01 WN PIC 9(5) VALUE 0.\n"
      ~link:linkage_n3 "           MOVE DV(2) TO WN.\n           GOBACK RETURNING WN."
  in
  let uplc = compile_source ~label:"c85-n3m" ~source:src Opt.default in
  check_fault ~label:"c85-n3m" ~uplc
    ~arg:(spending_arg d_n3) ~head:"unIData";
  check_unwrap_counts ~label:"c85-n3m" ~uplc ~unb:0 ~uni:1

(* ---------- CBL-85 refusal cells (message + line:col) ---------- *)

(* One refusal case: [move] is the single key MOVE statement (with
   trailing newline); pasted runs it inline, shared in a
   twice-performed paragraph M. *)
let refusal_case ~tag ~ws ~link ~move ~budget ~shared =
  let id = "REG-C85-" ^ tag in
  let src =
    if shared then shared_prog ~id ~ws ~link move goback
    else prog ~id ~ws ~link (move ^ goback)
  in
  tag
  >:: (fun _ ->
        check_refusal ~label:id ~source:src
          ~needle:(String.trim move) ~group:"GD" ~budget)

(* SELECT-environment twin of [refusal_case]: the key MOVE reads a
   SELECT-bound name. *)
let refusal_case_select ~tag ~ws ~link ~select ~move ~budget ~shared =
  let id = "REG-C85-" ^ tag in
  let src =
    if shared then shared_prog ~id ~ws ~link ~select move goback
    else prog ~id ~ws ~link ~select (move ^ goback)
  in
  tag
  >:: (fun _ ->
        check_refusal ~label:id ~source:src
          ~needle:(String.trim move) ~group:"GD" ~budget)

(* ---------- Lane 76: CBL-85 for every Data-valued source ---------- *)

let select_keyhash =
  "       ON-CHAIN-IO SECTION.\n\
  \       REFERENCE-SCRIPT-CONTROL.\n\
  \       SELECT SLX ASSIGN TO KEY-HASH \"4142\".\n"

let select_utxo =
  "       ON-CHAIN-IO SECTION.\n\
  \       REFERENCE-INPUT-CONTROL.\n\
  \       SELECT SLU ASSIGN TO UTXO-REFERENCE \"0000000000000000000000000000000000000000000000000000000000000000#2\".\n"

let linkage_flat_datum body =
  "       LINKAGE SECTION.\n\
  \       01 SCRIPT-CONTEXT.\n\
  \       05 TX.\n\
  \          10 FILLER PIC X.\n\
  \       05 RDM.\n\
  \          10 FILLER PIC X.\n\
  \       05 SCRIPT-INFO.\n\
  \          10 DATUM.\n"
  ^ body

(* MAP-OF BYTESTRING TO DATA under DATUM (flat). *)
let linkage_mapd =
  linkage_flat_datum "             15 MD2 MAP-OF BYTESTRING TO DATA.\n"

(* MAP-OF INTEGER TO INTEGER under DATUM (flat): not a Data binder. *)
let linkage_mapi =
  linkage_flat_datum "             15 MI MAP-OF INTEGER TO INTEGER.\n"

(* MAP-OF BYTESTRING TO DATA loop map (flat). *)
let linkage_map =
  linkage_flat_datum "             15 MD MAP-OF BYTESTRING TO DATA.\n"

(* USAGE DATA scalar under DATUM (flat) for EVALUATE MATCHING. *)
let linkage_mm = linkage_flat_datum "             15 MM USAGE DATA.\n"

(* Datum whose EXPECTED is bytes B #"abc". *)
let d_babc =
  "Constr 0 [Constr 0 [List [I 100, Constr 3 [I 200], I 300]], B #616263]"

(* Datum whose EXPECTED is bytes B #"zzz". *)
let d_bzz =
  "Constr 0 [Constr 0 [List [I 100, Constr 3 [I 200], I 300]], B #7a7a7a]"

(* Datum whose DATUM is a one-entry Data map keyed "k". *)
let d_mapd = "Constr 0 [Map [(B #6b, Constr 3 [I 200])]]"

(* Datum whose DATUM is a one-entry integer map. *)
let d_mapi = "Constr 0 [Map [(I 1, I 2)]]"

(* Datum whose DATUM scalar is Constr 0 [I 42]. *)
let d_mm = "Constr 0 [Constr 0 [I 42]]"

let d_int7 =
  "Constr 0 [Constr 0 [List [I 100, Constr 3 [I 200], I 300]], I 7]"
let d_mapd_elem =
  "Constr 0 [Map [(B #6b, Constr 3 [I 200])]]"
let d_rebind_int =
  "Constr 0 [Map [(B #6b, Constr 3 [I 200])], Map [(B #6b, I 42)]]"
let d_rebind_bytes =
  "Constr 0 [Map [(B #6b, Constr 3 [I 200])], Map [(B #6b, B #616263)]]"
let d_fnarg_link =
  "Constr 0 [Constr 0 [List [B #616263, Constr 3 [I 200], I 300]], Constr 3 [I 200]]"
let d_bytes_abc =
  "Constr 0 [Constr 0 [B #616263]]"

(* Lane 76 r4 datums (review-r3 new probes). *)
let d_mapd_mm =
  "Constr 0 [Map [(B #6b, Constr 3 [I 200])], Constr 0 [I 42]]"
let d_map_int =
  "Constr 0 [Map [(B #6b, I 42)]]"
let d_map_bytes =
  "Constr 0 [Map [(B #6b, B #616263)]]"
let seven = "(program 1.1.0 (con integer 7))"

(* Lane 76 r2 (N1): a SELECT ... TO UTXO-REFERENCE binder holds a
   TxOutRef Data term, so MOVE of it into a group is CBL-85, inside
   its scope. *)
let test_sel_utxo_to_group _ =
  let src =
    prog ~id:"REG-D76-SELU" ~ws:gd_ws ~select:select_utxo ~link:linkage_rec2
      ("           MOVE SLU TO GD.\n" ^ goback)
  in
  check_refusal ~label:"d76-selu" ~source:src ~needle:"MOVE SLU TO GD"
    ~group:"GD" ~budget:None

(* Lane 76 r2 (N1) shared twin at budget 0. *)
let test_sel_utxo_to_group_shared_b0 _ =
  let src =
    shared_prog ~id:"REG-D76-SELUS" ~ws:gd_ws ~select:select_utxo
      ~link:linkage_rec2 "           MOVE SLU TO GD.\n" goback
  in
  check_refusal ~label:"d76-selus-b0" ~source:src ~needle:"MOVE SLU TO GD"
    ~group:"GD" ~budget:(Some 0)

(* Lane 76 r2 (N2): CURRENT-SPENDING-UTXO under Spending holds a
   TxOutRef Data term, so MOVE of it into a group is CBL-85. *)
let test_spending_utxo_to_group _ =
  let src =
    prog ~id:"REG-D76-CSU" ~ws:gd_ws ~link:linkage_rec2
      ("           MOVE CURRENT-SPENDING-UTXO TO GD.\n" ^ goback)
  in
  check_refusal ~label:"d76-csu" ~source:src
    ~needle:"MOVE CURRENT-SPENDING-UTXO TO GD" ~group:"GD" ~budget:None

(* Lane 76 r2 (N2) shared twin at budget 0. *)
let test_spending_utxo_to_group_shared_b0 _ =
  let src =
    shared_prog ~id:"REG-D76-CSUS" ~ws:gd_ws ~link:linkage_rec2
      "           MOVE CURRENT-SPENDING-UTXO TO GD.\n" goback
  in
  check_refusal ~label:"d76-csus-b0" ~source:src
    ~needle:"MOVE CURRENT-SPENDING-UTXO TO GD" ~group:"GD" ~budget:(Some 0)

(* Lane 76 r2 (N2): CURRENT-POLICY-ID under Minting is a bytestring,
   not Data, so MOVE of it into a group keeps the
   alphanumeric-to-group behaviour (members keep their VALUE
   defaults, GOBACK 7). *)
let test_policy_id_to_group_ok _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-CPI" ~ws:gd_ws ~link:linkage_rec2 ~purpose:"MINTING"
      ("           MOVE CURRENT-POLICY-ID TO GD.\n           MOVE 7 TO L.\n"
      ^ goback)
  in
  let uplc = compile_source ~label:"d76-cpi" ~source:src Opt.default in
  check_accept_value ~label:"d76-cpi" ~uplc ~arg:minting_arg ~want:seven

(* MAP-OF MapData iteration value binder into a group. *)
let test_map_data_to_group _ =
  let src =
    prog ~id:"REG-D76-MAPP" ~ws:gd_ws ~link:linkage_map
      ("           PERFORM VARYING KD, VD IN MD\n\
       \               MOVE VD TO GD\n\
       \           END-PERFORM.\n"
      ^ goback)
  in
  check_refusal ~label:"d76-mapp" ~source:src ~needle:"MOVE VD TO GD"
    ~group:"GD" ~budget:None

(* Shared twin at budget 0: the loop runs inside performed M. *)
let test_map_data_to_group_shared_b0 _ =
  let src =
    shared_prog ~id:"REG-D76-MAPS" ~ws:gd_ws ~link:linkage_map
      ("           PERFORM VARYING KD2, VD2 IN MD\n\
       \               MOVE VD2 TO GD\n\
       \           END-PERFORM.\n")
      goback
  in
  check_refusal ~label:"d76-maps-b0" ~source:src ~needle:"MOVE VD2 TO GD"
    ~group:"GD" ~budget:(Some 0)

(* MAP-OF integer iteration value binder into a group: not Data. *)
let test_map_int_to_group_ok _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-MAPI" ~ws:gd_ws ~link:linkage_mapi
      ("           PERFORM VARYING KI, VI IN MI\n\
       \               MOVE VI TO GD\n\
       \           END-PERFORM.\n\
       \           MOVE 7 TO L.\n"
      ^ goback)
  in
  let uplc = compile_source ~label:"d76-mapi" ~source:src Opt.default in
  check_accept_value ~label:"d76-mapi" ~uplc
    ~arg:(spending_arg d_mapi) ~want:seven

(* Lane 76 r7: HEAD refuses CBL-85 — a raw EVALUATE MATCHING arm
   bind (no-PIC) holds a Data field, so the reaching value is Data
   (ITEM A). Supersedes the r3/r4 leniency for the q2-match shape
   (DEBT-CBL85-MARK-FLOW-LENIENCY). Controller ratification
   pending. *)
let test_match_data_to_group_ok _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-MATP" ~ws:gd_ws ~link:linkage_mm
      ("           EVALUATE MATCHING MM\n\
       \               WHEN CONSTR 0 (MBIND)\n\
       \                   MOVE MBIND TO GD\n\
       \               WHEN OTHER\n\
       \                   MOVE 0 TO L\n\
       \           END-EVALUATE.\n"
      ^ goback)
  in
  check_refusal ~label:"d76-matp" ~source:src ~needle:"MOVE MBIND TO GD"
    ~group:"GD" ~budget:None

(* Lane 76 r7: shared twin at budget 0, refused like the pasted
   shape (reaching Data). See d76-matp. Controller ratification
   pending. *)
let test_match_data_to_group_shared_b0 _ =
  require_pluc ();
  let src =
    shared_prog ~id:"REG-D76-MATS" ~ws:gd_ws ~link:linkage_mm
      ("           EVALUATE MATCHING MM\n\
       \               WHEN CONSTR 0 (MBIND2)\n\
       \                   MOVE MBIND2 TO GD\n\
       \               WHEN OTHER\n\
       \                   MOVE 0 TO L\n\
       \           END-EVALUATE.\n")
      goback
  in
  check_refusal ~label:"d76-mats-b0" ~source:src ~needle:"MOVE MBIND2 TO GD"
    ~group:"GD" ~budget:(Some 0)

(* CALL ... RETURNING a Data-marked name (declared PIC X) into a group. *)
(* Lane 76 r4 (controller ruling, review r3 B3): a PIC-declared name
   written by CALL RETURNING keeps BASE behaviour byte-for-byte — the
   group MOVE is a silent no-op. BASE returns (program 1.1.0 (con
   integer 0)); HEAD same, byte-identical UPLC (md5s asserted below). *)
let test_call_data_to_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. REG-D76-CALLP.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(10).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".

       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.

       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE MV TO GD.
           GOBACK RETURNING L.

       END CONTRACT REG-D76-CALLP.
|} in
  let uplc =
    match fork_compile ~label:"d76-callp" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("d76-callp: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("d76-callp: child failed: " ^ msg)
  in
  check_accept_hash ~label:"d76-callp" ~uplc ~md5:"f94118087151cc2ee37718073706f236";
  check_accept_value ~label:"d76-callp" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 0))"

(* Shared twin at budget 0. *)
let test_call_data_to_group_shared_b0 _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. REG-D76-CALLS.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV2 PIC X(10).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".

       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.

       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV2.
           MOVE MV2 TO GD.

       END CONTRACT REG-D76-CALLS.
|} in
  let uplc =
    match fork_compile ~label:"d76-calls-b0" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("d76-calls-b0: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("d76-calls-b0: child failed: " ^ msg)
  in
  check_accept_hash ~label:"d76-calls-b0" ~uplc ~md5:"7edb6d602eb9f89e04fc80237849058d";
  check_accept_value ~label:"d76-calls-b0" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 0))"

(* FUNCTION B-DATA result into a group. *)
let test_fn_bdata_to_group _ =
  let src =
    prog ~id:"REG-D76-FNBP" ~ws:gd_ws ~link:linkage_rec2
      ("           MOVE FUNCTION B-DATA(\"a\") TO GD.\n" ^ goback)
  in
  check_refusal ~label:"d76-fnbp" ~source:src
    ~needle:"MOVE FUNCTION B-DATA(\"a\") TO GD" ~group:"GD" ~budget:None

(* Shared twin at budget 0. *)
let test_fn_bdata_to_group_shared_b0 _ =
  let src =
    shared_prog ~id:"REG-D76-FNBS" ~ws:gd_ws ~link:linkage_rec2
      "           MOVE FUNCTION B-DATA(\"a\") TO GD.\n" goback
  in
  check_refusal ~label:"d76-fnbs-b0" ~source:src
    ~needle:"MOVE FUNCTION B-DATA(\"a\") TO GD" ~group:"GD" ~budget:(Some 0)

(* FUNCTION I-DATA result into a group. *)
let test_fn_idata_to_group _ =
  let src =
    prog ~id:"REG-D76-FNIP" ~ws:gd_ws ~link:linkage_rec2
      ("           MOVE FUNCTION I-DATA(5) TO GD.\n" ^ goback)
  in
  check_refusal ~label:"d76-fnip" ~source:src
    ~needle:"MOVE FUNCTION I-DATA(5) TO GD" ~group:"GD" ~budget:None

(* FUNCTION CONSTR-DATA result into a group: refused even though the
   nested call faults at run time on BASE. *)
let test_fn_constr_to_group _ =
  let src =
    prog ~id:"REG-D76-FNCP" ~ws:gd_ws ~link:linkage_rec2
      ("           MOVE FUNCTION CONSTR-DATA(3, FUNCTION LIST-DATA(FUNCTION \
       I-DATA(1))) TO GD.\n"
      ^ goback)
  in
  check_refusal ~label:"d76-fncp" ~source:src
    ~needle:"MOVE FUNCTION CONSTR-DATA" ~group:"GD" ~budget:None

(* FUNCTION non-Data result into a group: stays legal. *)
let test_fn_int_to_group_ok _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-FNXP" ~ws:gd_ws ~link:linkage_rec2
      ("           MOVE FUNCTION LENGTH-BYTESTRING(\"a\") TO GD.\n\
       \           MOVE 7 TO L.\n"
      ^ goback)
  in
  let uplc = compile_source ~label:"d76-fnxp" ~source:src Opt.default in
  check_accept_value ~label:"d76-fnxp" ~uplc
    ~arg:(spending_arg d_constr) ~want:seven

(* SELECT-bound Data name into a USAGE DATA item: same value as
   BASE, value round-trips (value-only cell). *)
let test_sel_data_to_data_ok _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-NGSEL" ~ws:"       01 WD-NG USAGE DATA.\n"
      ~select:select_keyhash ~link:linkage_rec2
      ("           MOVE SLX TO WD-NG.\n\
       \           CALL \"data-equals\" USING WD-NG WD-NG RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d76-ngsel" ~source:src Opt.default in
  check_accept_value ~label:"d76-ngsel" ~uplc
    ~arg:(spending_arg d_constr) ~want:one

(* FUNCTION B-DATA result into a USAGE DATA item. *)
let test_fn_data_to_data_ok _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-NGFN" ~ws:"       01 WD-NG USAGE DATA.\n"
      ~link:linkage_rec2
      ("           MOVE FUNCTION B-DATA(\"a\") TO WD-NG.\n\
       \           CALL \"data-equals\" USING WD-NG WD-NG RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d76-ngfn" ~source:src Opt.default in
  check_accept_value ~label:"d76-ngfn" ~uplc
    ~arg:(spending_arg d_constr) ~want:one

(* EVALUATE MATCHING Data bind into a USAGE DATA item. *)
let test_match_data_to_data_ok _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-NGMAT" ~ws:"       01 WD USAGE DATA.\n" ~link:linkage_mm
      ("           EVALUATE MATCHING MM\n\
       \               WHEN CONSTR 0 (MBX)\n\
       \                   MOVE MBX TO WD\n\
       \               WHEN OTHER\n\
       \                   MOVE 0 TO L\n\
       \           END-EVALUATE.\n\
       \           CALL \"data-equals\" USING WD WD RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d76-ngmat" ~source:src Opt.default in
  check_accept_value ~label:"d76-ngmat" ~uplc ~arg:(spending_arg d_mm)
    ~want:one

(* CALL ... RETURNING Data name into a USAGE DATA item. *)
let test_call_data_to_data_ok _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-NGCALL"
      ~ws:"       01 MV3 PIC X(10).\n       01 WD USAGE DATA.\n"
      ~link:linkage_mapd
      ("           CALL \"map-value-of-key\" USING MD2 \"k\" RETURNING MV3.\n\
       \           MOVE MV3 TO WD.\n\
       \           CALL \"data-equals\" USING WD WD RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d76-ngcall" ~source:src Opt.default in
  check_accept_value ~label:"d76-ngcall" ~uplc ~arg:(spending_arg d_mapd)
    ~want:one

(* ---------- Lane 76 r2 (B1): rewritten/homonym marks are not Data ---------- *)

(* A CALL ... RETURNING name rewritten with bytes holds bytes at the
   group MOVE: no CBL-85. The IF pins the moved value (review r1
   q1-call-rewrite). *)
let test_call_rewritten_to_group_ok _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-CALLRW" ~ws:("       01 MV PIC X(3).\n" ^ gd_ws)
      ~link:linkage_mapd
      ("           CALL \"map-value-of-key\" USING MD2 \"k\" RETURNING MV.\n\
       \           MOVE \"xyz\" TO MV.\n\
       \           MOVE MV TO GD.\n\
       \           IF MV = \"xyz\" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d76-callrw" ~source:src Opt.default in
  check_accept_value ~label:"d76-callrw" ~uplc ~arg:(spending_arg d_mapd)
    ~want:one

(* Shared twin at budget 0 (review r1 q1-call-rewrite-shared). *)
let test_call_rewritten_to_group_shared_b0 _ =
  require_pluc ();
  let src =
    shared_prog ~id:"REG-D76-CALLRWS"
      ~ws:("       01 MV2 PIC X(3).\n" ^ gd_ws)
      ~link:linkage_mapd
      ("           CALL \"map-value-of-key\" USING MD2 \"k\" RETURNING MV2.\n\
       \           MOVE \"xyz\" TO MV2.\n\
       \           MOVE MV2 TO GD.\n\
       \           IF MV2 = \"xyz\" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.\n")
      ret1
  in
  let uplc =
    match fork_compile ~label:"d76-callrws-b0" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("d76-callrws-b0: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("d76-callrws-b0: child failed: " ^ msg)
  in
  check_accept_value ~label:"d76-callrws-b0" ~uplc
    ~arg:(spending_arg d_mapd) ~want:one

(* A MAP-OF ... TO DATA loop binder with a WS homonym: after
   END-PERFORM the name resolves to the WS item, so MOVE of it into
   a group is the alphanumeric move, not CBL-85. The IF pins the WS
   value (review r1 q1-map-homonym). *)
let test_map_homonym_to_group_ok _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-MAPHM"
      ~ws:("       01 VD PIC X(3) VALUE \"zzz\".\n" ^ gd_ws)
      ~link:linkage_map
      ("           PERFORM VARYING KD, VD IN MD\n\
       \               MOVE 1 TO K\n\
       \           END-PERFORM.\n\
       \           MOVE VD TO GD.\n\
       \           IF VD = \"zzz\" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d76-maphm" ~source:src Opt.default in
  check_accept_value ~label:"d76-maphm" ~uplc ~arg:(spending_arg d_mapd)
    ~want:one

(* Shared twin of the homonym accept at budget 0. *)
let test_map_homonym_to_group_shared_b0 _ =
  require_pluc ();
  let src =
    shared_prog ~id:"REG-D76-MAPHMS"
      ~ws:("       01 VD PIC X(3) VALUE \"zzz\".\n" ^ gd_ws)
      ~link:linkage_map
      ("           PERFORM VARYING KD, VD IN MD\n\
       \               MOVE 1 TO K\n\
       \           END-PERFORM.\n\
       \           MOVE VD TO GD.\n\
       \           IF VD = \"zzz\" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.\n")
      ret1
  in
  let uplc =
    match fork_compile ~label:"d76-maphms-b0" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("d76-maphms-b0: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("d76-maphms-b0: child failed: " ^ msg)
  in
  check_accept_value ~label:"d76-maphms-b0" ~uplc ~arg:(spending_arg d_mapd)
    ~want:one

(* A MATCHING-bound name rewritten with an integer holds the integer
   at the group MOVE: no CBL-85. The IF pins the moved value
   (review r1 q1-match-binary). *)
let test_match_rewritten_to_group_ok _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-MATRB" ~ws:("       01 MB USAGE BINARY VALUE 5.\n" ^ gd_ws)
      ~link:linkage_mm
      ("           EVALUATE MATCHING MM\n\
       \               WHEN CONSTR 0 (MB)\n\
       \                   MOVE 1 TO K\n\
       \               WHEN OTHER\n\
       \                   MOVE 0 TO K\n\
       \           END-EVALUATE.\n\
       \           MOVE 5 TO MB.\n\
       \           MOVE MB TO GD.\n\
       \           IF MB = 5 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d76-matrb" ~source:src Opt.default in
  check_accept_value ~label:"d76-matrb" ~uplc ~arg:(spending_arg d_mm)
    ~want:one

(* Shared twin of the match-rewrite accept at budget 0. *)
let test_match_rewritten_to_group_shared_b0 _ =
  require_pluc ();
  let src =
    shared_prog ~id:"REG-D76-MATRBS"
      ~ws:("       01 MB USAGE BINARY VALUE 5.\n" ^ gd_ws)
      ~link:linkage_mm
      ("           EVALUATE MATCHING MM\n\
       \               WHEN CONSTR 0 (MB)\n\
       \                   MOVE 1 TO K\n\
       \               WHEN OTHER\n\
       \                   MOVE 0 TO K\n\
       \           END-EVALUATE.\n\
       \           MOVE 5 TO MB.\n\
       \           MOVE MB TO GD.\n\
       \           IF MB = 5 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.\n")
      ret1
  in
  let uplc =
    match fork_compile ~label:"d76-matrbs-b0" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("d76-matrbs-b0: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("d76-matrbs-b0: child failed: " ^ msg)
  in
  check_accept_value ~label:"d76-matrbs-b0" ~uplc ~arg:(spending_arg d_mm)
    ~want:one

(* Lane 76 r7: HEAD wraps bData and succeeds — the literal rewrite
   after the CALL RETURNING is the reaching write, so MV provably
   holds bytes (authorized ITEM B repair). This supersedes the r4
   flow-insensitive leniency for the rewrite case
   (DEBT-CBL85-ITEMB-UNPROVEN-BYTES): a CALL-written name with NO
   later rewrite keeps BASE behaviour (Unknown). Controller
   ratification pending. *)
let test_call_rewritten_to_data_elem_ok _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-CALLRWE"
      ~ws:
        ("       01 MV PIC X(3).\n\
        \       01 WS-T USAGE DATA OCCURS 3 TIMES.\n\
        \       01 WO PIC X(3).\n")
      ~link:linkage_mapd
      ("           CALL \"map-value-of-key\" USING MD2 \"k\" RETURNING MV.\n\
       \           MOVE \"xyz\" TO MV.\n\
       \           MOVE MV TO WS-T(2).\n\
       \           MOVE WS-T(2) TO WO.\n\
       \           IF WO = \"xyz\" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d76-callrwe" ~source:src Opt.default in
  check_accept_value ~label:"d76-callrwe" ~uplc ~arg:(spending_arg d_mapd)
    ~want:one

(* ---------- Lane 76 ITEM B: DATA table element write kind ---------- *)

let ws_data_table =
  "       01 WS-T USAGE DATA OCCURS 3 TIMES.\n       01 WD USAGE DATA.\n"

(* Bytes literal into a WS USAGE DATA element stores bData. BASE
   wraps with iData and faults [Expected integer]. *)
let test_wbytes_to_data_elem _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-WB" ~ws:ws_data_table ~link:linkage_rec2
      ("           MOVE \"abc\" TO WS-T(2).\n\
       \           MOVE WS-T(2) TO WD.\n\
       \           CALL \"data-equals\" USING WD EXPECTED RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d76-wb" ~source:src Opt.default in
  check_accept_value ~label:"d76-wb" ~uplc ~arg:(spending_arg d_babc)
    ~want:one

(* Shared twin at budget 0. *)
let test_wbytes_to_data_elem_shared_b0 _ =
  require_pluc ();
  let src =
    shared_prog ~id:"REG-D76-WBS" ~ws:ws_data_table ~link:linkage_rec2
      ("           MOVE \"abc\" TO WS-T(2).\n\
       \           MOVE WS-T(2) TO WD.\n\
       \           CALL \"data-equals\" USING WD EXPECTED RETURNING K.\n\
       \           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.\n")
      goback
  in
  let uplc =
    match fork_compile ~label:"d76-wbs-b0" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("d76-wbs-b0: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("d76-wbs-b0: child failed: " ^ msg)
  in
  check_accept_value ~label:"d76-wbs-b0" ~uplc ~arg:(spending_arg d_babc)
    ~want:one

(* PIC X scalar into a WS USAGE DATA element stores bData. *)
let test_wpicx_to_data_elem _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-WX"
      ~ws:
        ("       01 WS-T USAGE DATA OCCURS 3 TIMES.\n\
        \       01 WA PIC X(3) VALUE \"zzz\".\n\
        \       01 WD USAGE DATA.\n")
      ~link:linkage_rec2
      ("           MOVE WA TO WS-T(2).\n\
       \           MOVE WS-T(2) TO WD.\n\
       \           CALL \"data-equals\" USING WD EXPECTED RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d76-wx" ~source:src Opt.default in
  check_accept_value ~label:"d76-wx" ~uplc ~arg:(spending_arg d_bzz)
    ~want:one

(* A value that is already Data stores raw (no wrap). *)
let test_wdata_to_data_elem _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-WD" ~ws:ws_data_table ~link:linkage_rec2
      ("           MOVE DN(3) TO WS-T(2).\n\
       \           MOVE WS-T(2) TO WD.\n\
       \           CALL \"data-equals\" USING WD EXPECTED RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d76-wd" ~source:src Opt.default in
  check_accept_value ~label:"d76-wd" ~uplc ~arg:(spending_arg d_int300)
    ~want:one

(* Dynamic subscript takes the same writes' kind (bytes here). *)
let test_wdyn_bytes_to_data_elem _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-WDYB"
      ~ws:
        ("       01 WS-T USAGE DATA OCCURS 3 TIMES.\n\
        \       01 IX PIC 9(3) VALUE 2.\n\
        \       01 WD USAGE DATA.\n")
      ~link:linkage_rec2
      ("           MOVE \"abc\" TO WS-T(IX).\n\
       \           MOVE WS-T(2) TO WD.\n\
       \           CALL \"data-equals\" USING WD EXPECTED RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d76-wdyb" ~source:src Opt.default in
  check_accept_value ~label:"d76-wdyb" ~uplc ~arg:(spending_arg d_babc)
    ~want:one

(* Dynamic subscript with an already-Data value stores raw. *)
let test_wdyn_data_to_data_elem _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-WDYD"
      ~ws:
        ("       01 WS-T USAGE DATA OCCURS 3 TIMES.\n\
        \       01 IX PIC 9(3) VALUE 2.\n\
        \       01 WD USAGE DATA.\n")
      ~link:linkage_rec2
      ("           MOVE DN(3) TO WS-T(IX).\n\
       \           MOVE WS-T(2) TO WD.\n\
       \           CALL \"data-equals\" USING WD EXPECTED RETURNING K.\n"
      ^ ret1)
  in
  let uplc = compile_source ~label:"d76-wdyd" ~source:src Opt.default in
  check_accept_value ~label:"d76-wdyd" ~uplc ~arg:(spending_arg d_int300)
    ~want:one

(* Malformed twin: bytes-written element read as an integer faults. *)
let test_wbytes_elem_to_pic9 _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-WBM"
      ~ws:
        ("       01 WS-T USAGE DATA OCCURS 3 TIMES.\n\
        \       01 WN PIC 9(3).\n")
      ~link:linkage_rec2
      ("           MOVE \"abc\" TO WS-T(2).\n\
       \           MOVE WS-T(2) TO WN.\n" ^ goback)
  in
  let uplc = compile_source ~label:"d76-wbm" ~source:src Opt.default in
  check_fault ~label:"d76-wbm" ~uplc
    ~arg:(spending_arg d_babc) ~head:"unIData";
  check_unwrap_counts ~label:"d76-wbm" ~uplc ~unb:0 ~uni:1

(* Malformed twin: Data-written element read as an integer faults. An
   integer Data would unwrap cleanly, so the twin stores Constr. *)
let test_wdata_elem_to_pic9 _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-WDM"
      ~ws:
        ("       01 WS-T USAGE DATA OCCURS 3 TIMES.\n\
        \       01 WN PIC 9(3).\n")
      ~link:linkage_rec2
      ("           MOVE DN(2) TO WS-T(2).\n\
       \           MOVE WS-T(2) TO WN.\n" ^ goback)
  in
  let uplc = compile_source ~label:"d76-wdm" ~source:src Opt.default in
  check_fault ~label:"d76-wdm" ~uplc
    ~arg:(spending_arg d_constr) ~head:"unIData";
  check_unwrap_counts ~label:"d76-wdm" ~uplc ~unb:0 ~uni:1

(* Malformed twin: integer-written element read as bytes faults. *)
let test_wint_elem_to_picx _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D76-WIM"
      ~ws:
        ("       01 WS-T USAGE DATA OCCURS 3 TIMES.\n\
        \       01 WO PIC X(3).\n")
      ~link:linkage_rec2
      ("           MOVE 300 TO WS-T(2).\n\
       \           MOVE WS-T(2) TO WO.\n" ^ goback)
  in
  let uplc = compile_source ~label:"d76-wim" ~source:src Opt.default in
  check_fault ~label:"d76-wim" ~uplc
    ~arg:(spending_arg d_int300) ~head:"unBData";
  check_unwrap_counts ~label:"d76-wim" ~uplc ~unb:1 ~uni:0

(* ---------- Lane 76 r3: round-1 and review-r2 probes ---------- *)

(* Lane 76 r4 (controller ruling, review r3 B3): CALL-written PIC name
   keeps BASE behaviour byte-for-byte. BASE returns (program 1.1.0
   (con integer 7)); HEAD same, byte-identical UPLC (md5 06f82f6e4863093c67d64b1e768467c1, asserted below). *)
let test_r1_call_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-CALL-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(10).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE MV TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-CALL-P.
|} in
  let uplc =
    match fork_compile ~label:"r1-call-pasted" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r1-call-pasted: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r1-call-pasted: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r1-call-pasted" ~uplc ~md5:"06f82f6e4863093c67d64b1e768467c1";
  check_accept_value ~label:"r1-call-pasted" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r4 (controller ruling, review r3 B3): CALL-written PIC name
   keeps BASE behaviour byte-for-byte (shared path, budget 0). BASE
   returns (program 1.1.0 (con integer 7)); HEAD same, byte-identical
   UPLC (md5 35844a38a3c39d673b3cc01b12a2d3d5, asserted below). *)
let test_r1_call_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-CALL-S.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV2 PIC X(10).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       M.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV2.
           MOVE MV2 TO GD.
       END CONTRACT M-CALL-S.
|} in
  let uplc =
    match fork_compile ~label:"r1-call-shared" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r1-call-shared: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r1-call-shared: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r1-call-shared" ~uplc ~md5:"35844a38a3c39d673b3cc01b12a2d3d5";
  check_accept_value ~label:"r1-call-shared" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r1/ctrl-grp-pasted: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4_r1). *)
let test_r1_ctrl_grp_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-GRP-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       01 GS.
          05 SA PIC 9(5) VALUE 1.
          05 SB PIC X(3) VALUE "xyz".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE GS TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-GRP-P.
|} in
  let uplc =
    match fork_compile ~label:"r1-ctrl-grp-pasted" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r1-ctrl-grp-pasted: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r1-ctrl-grp-pasted: child failed: " ^ msg)
  in
  check_accept_value ~label:"r1-ctrl-grp-pasted" ~uplc ~arg:(spending_arg d_constr)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r1/ctrl-pic9-pasted: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4_r1). *)
let test_r1_ctrl_pic9_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-PIC9-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WN PIC 9(5) VALUE 4.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE WN TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-PIC9-P.
|} in
  let uplc =
    match fork_compile ~label:"r1-ctrl-pic9-pasted" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r1-ctrl-pic9-pasted: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r1-ctrl-pic9-pasted: child failed: " ^ msg)
  in
  check_accept_value ~label:"r1-ctrl-pic9-pasted" ~uplc ~arg:(spending_arg d_constr)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r1/ctrl-pic9-shared: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4_r1). *)
let test_r1_ctrl_pic9_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-PIC9-S.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WN PIC 9(5) VALUE 4.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       M.
           MOVE WN TO GD.
       END CONTRACT M-PIC9-S.
|} in
  let uplc =
    match fork_compile ~label:"r1-ctrl-pic9-shared" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r1-ctrl-pic9-shared: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r1-ctrl-pic9-shared: child failed: " ^ msg)
  in
  check_accept_value ~label:"r1-ctrl-pic9-shared" ~uplc ~arg:(spending_arg d_constr)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r1/ctrl-table-pasted: HEAD refuses (non-CBL-85 control, identical on BASE).) *)
let test_r1_ctrl_table_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-TBL-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE WS-T TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-TBL-P.
|} in
  check_exact_refusal ~label:"r1-ctrl-table-pasted" ~source:src ~budget:None
    ~expected:"r1-ctrl-table-pasted.cabol:28:17: error: [CBL-62] WS-T is a table field (WS-T OCCURS 3); use WS-T(n)"

(* Lane 76 r3 probe r1/ctrl-wsd-pasted: HEAD refuses CBL-85 at 28:12; BASE refuses.) *)
let test_r1_ctrl_wsd_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-WSD-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-D USAGE DATA.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE WS-D TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-WSD-P.
|} in
  check_refusal ~label:"r1-ctrl-wsd-pasted" ~source:src ~needle:"MOVE WS-D TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r1/ctrl-wsd-shared: HEAD refuses CBL-85 at 33:12; BASE refuses.) *)
let test_r1_ctrl_wsd_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-WSD-S.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-D USAGE DATA.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       M.
           MOVE WS-D TO GD.
       END CONTRACT M-WSD-S.
|} in
  check_refusal ~label:"r1-ctrl-wsd-shared" ~source:src ~needle:"MOVE WS-D TO GD."
    ~group:"GD" ~budget:(Some 0)

(* Lane 76 r3 probe r1/ctrl-wsel-pasted: HEAD refuses CBL-85 at 28:12; BASE refuses.) *)
let test_r1_ctrl_wsel_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-WSEL-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE WS-T(2) TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-WSEL-P.
|} in
  check_refusal ~label:"r1-ctrl-wsel-pasted" ~source:src ~needle:"MOVE WS-T(2) TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r1/fn-bdata-pasted: HEAD refuses CBL-85 at 27:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r1_fn_bdata_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-FNB-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION B-DATA("a") TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-FNB-P.
|} in
  check_refusal ~label:"r1-fn-bdata-pasted" ~source:src ~needle:"MOVE FUNCTION B-DATA(\"a\") TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r1/fn-constr-pasted: HEAD refuses CBL-85 at 27:12; BASE faults Type mismatch: Expected integer constant.) *)
let test_r1_fn_constr_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-FNC-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION CONSTR-DATA(3, FUNCTION LIST-DATA()) TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-FNC-P.
|} in
  check_refusal ~label:"r1-fn-constr-pasted" ~source:src ~needle:"MOVE FUNCTION CONSTR-DATA(3, FUNCTION LIST-DATA()) TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r1/fn-head-pasted: HEAD refuses CBL-85 at 28:12; BASE faults Type mismatch: Expected integer constant.) *)
let test_r1_fn_head_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-FNH-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 HL USAGE DATA.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION HEAD-LIST(FUNCTION LIST-DATA(1, 2)) TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-FNH-P.
|} in
  check_refusal ~label:"r1-fn-head-pasted" ~source:src ~needle:"MOVE FUNCTION HEAD-LIST(FUNCTION LIST-DATA(1, 2)) TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r1/fn-idata-pasted: HEAD refuses CBL-85 at 27:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r1_fn_idata_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-FNI-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(5) TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-FNI-P.
|} in
  check_refusal ~label:"r1-fn-idata-pasted" ~source:src ~needle:"MOVE FUNCTION I-DATA(5) TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r1/fn-int-pasted: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4_r1). *)
let test_r1_fn_int_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-FNX-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION LENGTH-BYTESTRING("a") TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-FNX-P.
|} in
  let uplc =
    match fork_compile ~label:"r1-fn-int-pasted" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r1-fn-int-pasted: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r1-fn-int-pasted: child failed: " ^ msg)
  in
  check_accept_value ~label:"r1-fn-int-pasted" ~uplc ~arg:(spending_arg d_constr)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r1/fn-shared: HEAD refuses CBL-85 at 32:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r1_fn_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-FN-S.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       M.
           MOVE FUNCTION B-DATA("a") TO GD.
       END CONTRACT M-FN-S.
|} in
  check_refusal ~label:"r1-fn-shared" ~source:src ~needle:"MOVE FUNCTION B-DATA(\"a\") TO GD."
    ~group:"GD" ~budget:(Some 0)

(* Lane 76 r3 probe r1/map-int-pasted: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4_r1). *)
let test_r1_map_int_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-MAPI-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MI MAP-OF INTEGER TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KI, VI IN MI
               MOVE VI TO GD
           END-PERFORM.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-MAPI-P.
|} in
  let uplc =
    match fork_compile ~label:"r1-map-int-pasted" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r1-map-int-pasted: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r1-map-int-pasted: child failed: " ^ msg)
  in
  check_accept_value ~label:"r1-map-int-pasted" ~uplc ~arg:(spending_arg d_mapi)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r1/map-pasted: HEAD refuses CBL-85 at 26:16; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r1_map_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-MAP-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KD, VD IN MD
               MOVE VD TO GD
           END-PERFORM.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-MAP-P.
|} in
  check_refusal ~label:"r1-map-pasted" ~source:src ~needle:"MOVE VD TO GD"
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r1/map-shared: HEAD refuses CBL-85 at 31:16; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r1_map_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-MAP-S.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       M.
           PERFORM VARYING KD2, VD2 IN MD
               MOVE VD2 TO GD
           END-PERFORM.
       END CONTRACT M-MAP-S.
|} in
  check_refusal ~label:"r1-map-shared" ~source:src ~needle:"MOVE VD2 TO GD"
    ~group:"GD" ~budget:(Some 0)

(* Lane 76 r7: HEAD refuses CBL-85 — the MATCHING arm binds a raw
   Data field (undeclared binder, no unwrap), so the reaching value
   is Data (ITEM A). Supersedes the r4 flow-insensitive leniency for
   pure MATCHING arm binds (DEBT-CBL85-MARK-FLOW-LENIENCY).
   Controller ratification pending. *)
let test_r1_match_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-MAT-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           EVALUATE MATCHING MM
               WHEN CONSTR 0 (MBIND)
                   MOVE MBIND TO GD
               WHEN OTHER
                   MOVE 0 TO L
           END-EVALUATE.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-MAT-P.
|} in
  check_refusal ~label:"r1-match-pasted" ~source:src
    ~needle:"MOVE MBIND TO GD" ~group:"GD" ~budget:None

(* Lane 76 r7: HEAD refuses CBL-85 (shared path, budget 0) — the
   MATCHING arm binds a raw Data field, so the reaching value is
   Data (ITEM A). Supersedes the r4 flow-insensitive leniency for
   pure MATCHING arm binds (DEBT-CBL85-MARK-FLOW-LENIENCY).
   Controller ratification pending. *)
let test_r1_match_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-MAT-S.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       M.
           EVALUATE MATCHING MM
               WHEN CONSTR 0 (MBIND2)
                   MOVE MBIND2 TO GD
               WHEN OTHER
                   MOVE 0 TO L
           END-EVALUATE.
       END CONTRACT M-MAT-S.
|} in
  check_refusal ~label:"r1-match-shared" ~source:src
    ~needle:"MOVE MBIND2 TO GD" ~group:"GD" ~budget:(Some 0)

(* Lane 76 r3 probe r1/ng-fn-to-data: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4_r1). *)
let test_r1_ng_fn_to_data _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-NGFN-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WD-NG USAGE DATA.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION B-DATA("a") TO WD-NG.
           CALL "data-equals" USING WD-NG WD-NG RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT M-NGFN-P.
|} in
  let uplc =
    match fork_compile ~label:"r1-ng-fn-to-data" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r1-ng-fn-to-data: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r1-ng-fn-to-data: child failed: " ^ msg)
  in
  check_accept_value ~label:"r1-ng-fn-to-data" ~uplc ~arg:(spending_arg d_constr)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r1/ng-fn-to-picx: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4_r1). *)
let test_r1_ng_fn_to_picx _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-NGFX-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WO PIC X(3).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION B-DATA("a") TO WO.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-NGFX-P.
|} in
  let uplc =
    match fork_compile ~label:"r1-ng-fn-to-picx" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r1-ng-fn-to-picx: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r1-ng-fn-to-picx: child failed: " ^ msg)
  in
  check_accept_value ~label:"r1-ng-fn-to-picx" ~uplc ~arg:(spending_arg d_constr)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r1/ng-sel-to-data: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4_r1). *)
let test_r1_ng_sel_to_data _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-NGSEL-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-SCRIPT-CONTROL.
       SELECT SLX ASSIGN TO KEY-HASH "4142".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WD-NG USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE SLX TO WD-NG.
           CALL "data-equals" USING WD-NG WD-NG RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT M-NGSEL-P.
|} in
  let uplc =
    match fork_compile ~label:"r1-ng-sel-to-data" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r1-ng-sel-to-data: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r1-ng-sel-to-data: child failed: " ^ msg)
  in
  check_accept_value ~label:"r1-ng-sel-to-data" ~uplc ~arg:(spending_arg d_constr)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r1/scriptparam-pasted: HEAD refuses CBL-85 at 37:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r1_scriptparam_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-SP-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       SCRIPT-PARAMETERS SECTION.
       05 SP-PARAM USAGE DATA.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
          02 TX-INFO USAGE DATA TAG 0.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
          02 REDEEMER USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN-LOGIC.
           MOVE SP-PARAM TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-SP-P.
|} in
  check_refusal ~label:"r1-scriptparam-pasted" ~source:src ~needle:"MOVE SP-PARAM TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r1/sel-pasted: HEAD refuses CBL-85 at 19:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r1_sel_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-SEL-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-SCRIPT-CONTROL.
       SELECT SLX ASSIGN TO KEY-HASH "4142".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE SLX TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-SEL-P.
|} in
  check_refusal ~label:"r1-sel-pasted" ~source:src ~needle:"MOVE SLX TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r1/sel-shared: HEAD refuses CBL-85 at 24:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r1_sel_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-SEL-S.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-SCRIPT-CONTROL.
       SELECT SLX ASSIGN TO KEY-HASH "4142".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       M.
           MOVE SLX TO GD.
       END CONTRACT M-SEL-S.
|} in
  check_refusal ~label:"r1-sel-shared" ~source:src ~needle:"MOVE SLX TO GD."
    ~group:"GD" ~budget:(Some 0)

(* Lane 76 r3 probe r1/sel-utxo-pasted: HEAD refuses CBL-85 at 19:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r1_sel_utxo_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-SELU-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-INPUT-CONTROL.
       SELECT SLU ASSIGN TO UTXO-REFERENCE "0000000000000000000000000000000000000000000000000000000000000000#2".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE SLU TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-SELU-P.
|} in
  check_refusal ~label:"r1-sel-utxo-pasted" ~source:src ~needle:"MOVE SLU TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r1/w-bytes-pasted: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); faults Type mismatch: Expected integer constant.) *)
let test_r1_w_bytes_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-WB-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE "abc" TO WS-T(2).
           MOVE WS-T(2) TO WD.
           CALL "data-equals" USING WD EXPECTED RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.       END CONTRACT M-WB-P.
|} in
  let uplc =
    match fork_compile ~label:"r1-w-bytes-pasted" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r1-w-bytes-pasted: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r1-w-bytes-pasted: child failed: " ^ msg)
  in
  check_accept_value ~label:"r1-w-bytes-pasted" ~uplc ~arg:(spending_arg d_babc)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r1/w-bytes-shared: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); faults Type mismatch: Expected integer constant.) *)
let test_r1_w_bytes_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-WB-S.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           MOVE "abc" TO WS-T(2).
           MOVE WS-T(2) TO WD.
           CALL "data-equals" USING WD EXPECTED RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
       END CONTRACT M-WB-S.
|} in
  let uplc =
    match fork_compile ~label:"r1-w-bytes-shared" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r1-w-bytes-shared: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r1-w-bytes-shared: child failed: " ^ msg)
  in
  check_accept_value ~label:"r1-w-bytes-shared" ~uplc ~arg:(spending_arg d_babc)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r1/w-data-pasted: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); faults Type mismatch: Expected integer constant.) *)
let test_r1_w_data_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-WD-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE DN(3) TO WS-T(2).
           MOVE WS-T(2) TO WD.
           CALL "data-equals" USING WD EXPECTED RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.       END CONTRACT M-WD-P.
|} in
  let uplc =
    match fork_compile ~label:"r1-w-data-pasted" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r1-w-data-pasted: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r1-w-data-pasted: child failed: " ^ msg)
  in
  check_accept_value ~label:"r1-w-data-pasted" ~uplc ~arg:(spending_arg d_int300)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r1/w-int-pasted: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4_r1). *)
let test_r1_w_int_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-WI-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 300 TO WS-T(2).
           MOVE WS-T(2) TO WD.
           CALL "data-equals" USING WD EXPECTED RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.       END CONTRACT M-WI-P.
|} in
  let uplc =
    match fork_compile ~label:"r1-w-int-pasted" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r1-w-int-pasted: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r1-w-int-pasted: child failed: " ^ msg)
  in
  check_accept_value ~label:"r1-w-int-pasted" ~uplc ~arg:(spending_arg d_int300)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r1/w-pic9-pasted: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4_r1). *)
let test_r1_w_pic9_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-WN2-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WN2 PIC 9(3) VALUE 7.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE WN2 TO WS-T(2).
           MOVE WS-T(2) TO WD.
           CALL "data-equals" USING WD EXPECTED RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.       END CONTRACT M-WN2-P.
|} in
  let uplc =
    match fork_compile ~label:"r1-w-pic9-pasted" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r1-w-pic9-pasted: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r1-w-pic9-pasted: child failed: " ^ msg)
  in
  check_accept_value ~label:"r1-w-pic9-pasted" ~uplc ~arg:(spending_arg d_int7)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r1/w-picx-pasted: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); faults Type mismatch: Expected integer constant.) *)
let test_r1_w_picx_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-WX-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WA PIC X(3) VALUE "zzz".
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE WA TO WS-T(2).
           MOVE WS-T(2) TO WD.
           CALL "data-equals" USING WD EXPECTED RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.       END CONTRACT M-WX-P.
|} in
  let uplc =
    match fork_compile ~label:"r1-w-picx-pasted" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r1-w-picx-pasted: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r1-w-picx-pasted: child failed: " ^ msg)
  in
  check_accept_value ~label:"r1-w-picx-pasted" ~uplc ~arg:(spending_arg d_bzz)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/a-ctrl-wsd-pasted: HEAD refuses CBL-85 at 28:12; BASE refuses.) *)
let test_r2_a_ctrl_wsd_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-WSD-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-D USAGE DATA.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE WS-D TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-WSD-P.
|} in
  check_refusal ~label:"r2-a-ctrl-wsd-pasted" ~source:src ~needle:"MOVE WS-D TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r2/a-ctrl-wsel-pasted: HEAD refuses CBL-85 at 28:12; BASE refuses.) *)
let test_r2_a_ctrl_wsel_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-WSEL-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE WS-T(2) TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-WSEL-P.
|} in
  check_refusal ~label:"r2-a-ctrl-wsel-pasted" ~source:src ~needle:"MOVE WS-T(2) TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r2/a-fn-bdata-pasted: HEAD refuses CBL-85 at 27:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r2_a_fn_bdata_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-FNB-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION B-DATA("a") TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-FNB-P.
|} in
  check_refusal ~label:"r2-a-fn-bdata-pasted" ~source:src ~needle:"MOVE FUNCTION B-DATA(\"a\") TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r2/a-fn-constr-pasted: HEAD refuses CBL-85 at 27:12; BASE faults Type mismatch: Expected integer constant.) *)
let test_r2_a_fn_constr_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-FNC-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION CONSTR-DATA(3, FUNCTION LIST-DATA()) TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-FNC-P.
|} in
  check_refusal ~label:"r2-a-fn-constr-pasted" ~source:src ~needle:"MOVE FUNCTION CONSTR-DATA(3, FUNCTION LIST-DATA()) TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r2/a-fn-head-pasted: HEAD refuses CBL-85 at 28:12; BASE faults Type mismatch: Expected integer constant.) *)
let test_r2_a_fn_head_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-FNH-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 HL USAGE DATA.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION HEAD-LIST(FUNCTION LIST-DATA(1, 2)) TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-FNH-P.
|} in
  check_refusal ~label:"r2-a-fn-head-pasted" ~source:src ~needle:"MOVE FUNCTION HEAD-LIST(FUNCTION LIST-DATA(1, 2)) TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r2/a-fn-idata-pasted: HEAD refuses CBL-85 at 27:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r2_a_fn_idata_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-FNI-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(5) TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-FNI-P.
|} in
  check_refusal ~label:"r2-a-fn-idata-pasted" ~source:src ~needle:"MOVE FUNCTION I-DATA(5) TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r2/a-scriptparam-pasted: HEAD refuses CBL-85 at 37:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r2_a_scriptparam_pasted _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M-SP-P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       SCRIPT-PARAMETERS SECTION.
       05 SP-PARAM USAGE DATA.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
          02 TX-INFO USAGE DATA TAG 0.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
             03 FILLER USAGE DATA.
          02 REDEEMER USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN-LOGIC.
           MOVE SP-PARAM TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT M-SP-P.
|} in
  check_refusal ~label:"r2-a-scriptparam-pasted" ~source:src ~needle:"MOVE SP-PARAM TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r2/q1-call-rewrite: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q1_call_rewrite _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q1CR.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE "xyz" TO MV.
           MOVE MV TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q1CR.
|} in
  let uplc =
    match fork_compile ~label:"r2-q1-call-rewrite" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q1-call-rewrite: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q1-call-rewrite: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q1-call-rewrite" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r7 probe r2/q1-call-rewrite-elem: HEAD wraps bData and
   returns 1; BASE faults Expected integer constant (authorized
   ITEM B repair — the literal rewrite is the reaching write, so
   MV provably holds bytes). Supersedes the r4 flow-insensitive
   leniency for the rewrite case
   (DEBT-CBL85-ITEMB-UNPROVEN-BYTES). Controller ratification
   pending. *)
let test_r2_q1_call_rewrite_elem _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q1CRE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WO PIC X(3).
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE "xyz" TO MV.
           MOVE MV TO WS-T(2).
           MOVE WS-T(2) TO WO.
           IF WO = "xyz" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q1CRE.
|} in
  let uplc =
    match fork_compile ~label:"r2-q1-call-rewrite-elem" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q1-call-rewrite-elem: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q1-call-rewrite-elem: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q1-call-rewrite-elem" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:one

(* Lane 76 r3 probe r2/q1-call-rewrite-holds: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q1_call_rewrite_holds _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q1CRH.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 WO PIC X(3).
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE "xyz" TO MV.
           IF MV = "xyz" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q1CRH.
|} in
  let uplc =
    match fork_compile ~label:"r2-q1-call-rewrite-holds" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q1-call-rewrite-holds: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q1-call-rewrite-holds: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q1-call-rewrite-holds" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q1-call-rewrite-para: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q1_call_rewrite_para _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q1CRP.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM P1.
           MOVE "xyz" TO MV.
           PERFORM P2.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       P1.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
       P2.
           MOVE MV TO GD.
       END CONTRACT Q1CRP.
|} in
  let uplc =
    match fork_compile ~label:"r2-q1-call-rewrite-para" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q1-call-rewrite-para: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q1-call-rewrite-para: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q1-call-rewrite-para" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r2/q1-call-rewrite-shared: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q1_call_rewrite_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q1CRS.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE "xyz" TO MV.
           MOVE MV TO GD.
           MOVE 7 TO L.
       END CONTRACT Q1CRS.
|} in
  let uplc =
    match fork_compile ~label:"r2-q1-call-rewrite-shared" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q1-call-rewrite-shared: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q1-call-rewrite-shared: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q1-call-rewrite-shared" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r2/q1-map-after: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q1_map_after _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q1MA.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KD, VD IN MD
               MOVE 1 TO K
           END-PERFORM.
           MOVE VD TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q1MA.
|} in
  let uplc =
    match fork_compile ~label:"r2-q1-map-after" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q1-map-after: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q1-map-after: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q1-map-after" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r2/q1-map-homonym: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q1_map_homonym _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q1MH.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 VD PIC X(3) VALUE "zzz".
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KD, VD IN MD
               MOVE 1 TO K
           END-PERFORM.
           MOVE VD TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q1MH.
|} in
  let uplc =
    match fork_compile ~label:"r2-q1-map-homonym" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q1-map-homonym: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q1-map-homonym: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q1-map-homonym" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r2/q1-map-homonym-holds: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q1_map_homonym_holds _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q1MHH.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 VD PIC X(3) VALUE "zzz".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KD, VD IN MD
               MOVE 1 TO L
           END-PERFORM.
           IF VD = "zzz" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q1MHH.
|} in
  let uplc =
    match fork_compile ~label:"r2-q1-map-homonym-holds" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q1-map-homonym-holds: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q1-map-homonym-holds: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q1-map-homonym-holds" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q1-map-homonym-shared-r2: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q1_map_homonym_shared_r2 _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q1MH.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 VD PIC X(3) VALUE "zzz".
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           PERFORM VARYING KD, VD IN MD
               MOVE 1 TO K
           END-PERFORM.
           MOVE VD TO GD.
           MOVE 7 TO L.
       END CONTRACT Q1MH.
|} in
  let uplc =
    match fork_compile ~label:"r2-q1-map-homonym-shared-r2" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q1-map-homonym-shared-r2: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q1-map-homonym-shared-r2: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q1-map-homonym-shared-r2" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r2/q1-match-binary: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q1_match_binary _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q1MB.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MB USAGE BINARY VALUE 5.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           EVALUATE MATCHING MM
               WHEN CONSTR 0 (MB)
                   MOVE 1 TO K
               WHEN OTHER
                   MOVE 0 TO K
           END-EVALUATE.
           MOVE 5 TO MB.
           MOVE MB TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q1MB.
|} in
  let uplc =
    match fork_compile ~label:"r2-q1-match-binary" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q1-match-binary: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q1-match-binary: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q1-match-binary" ~uplc ~arg:(spending_arg d_mm)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r2/q1-match-binary-holds: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q1_match_binary_holds _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q1MBH.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MB USAGE BINARY VALUE 5.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           EVALUATE MATCHING MM
               WHEN CONSTR 0 (MB)
                   MOVE 1 TO L
               WHEN OTHER
                   MOVE 0 TO L
           END-EVALUATE.
           MOVE 6 TO MB.
           IF MB = 6 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q1MBH.
|} in
  let uplc =
    match fork_compile ~label:"r2-q1-match-binary-holds" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q1-match-binary-holds: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q1-match-binary-holds: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q1-match-binary-holds" ~uplc ~arg:(spending_arg d_mm)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q1-match-binary-shared-r2: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q1_match_binary_shared_r2 _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q1MB.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MB USAGE BINARY VALUE 5.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           EVALUATE MATCHING MM
               WHEN CONSTR 0 (MB)
                   MOVE 1 TO K
               WHEN OTHER
                   MOVE 0 TO K
           END-EVALUATE.
           MOVE 5 TO MB.
           MOVE MB TO GD.
           MOVE 7 TO L.
       END CONTRACT Q1MB.
|} in
  let uplc =
    match fork_compile ~label:"r2-q1-match-binary-shared-r2" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q1-match-binary-shared-r2: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q1-match-binary-shared-r2: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q1-match-binary-shared-r2" ~uplc ~arg:(spending_arg d_mm)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r4 (controller ruling, review r3 B3): CALL-written PIC name
   keeps BASE behaviour byte-for-byte. BASE returns (program 1.1.0
   (con integer 7)); HEAD same, byte-identical UPLC (md5 06f82f6e4863093c67d64b1e768467c1, asserted below). *)
let test_r2_q2_call _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE MV TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r2-q2-call" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q2-call: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q2-call: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r2-q2-call" ~uplc ~md5:"06f82f6e4863093c67d64b1e768467c1";
  check_accept_value ~label:"r2-q2-call" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r2/q2-call-into-data-ok: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q2_call_into_data_ok _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CD.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE MV TO WD.
           CALL "data-equals" USING WD WD RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q2CD.
|} in
  let uplc =
    match fork_compile ~label:"r2-q2-call-into-data-ok" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q2-call-into-data-ok: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q2-call-into-data-ok: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q2-call-into-data-ok" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 (controller ruling, review r3 B3): CALL-written PIC name
   keeps BASE behaviour byte-for-byte (shared path, budget 0). BASE
   returns (program 1.1.0 (con integer 7)); HEAD same, byte-identical
   UPLC (md5 7ab2cefb1786e2ac654c9fdb07f21d44, asserted below). *)
let test_r2_q2_call_shared_r2 _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE MV TO GD.
           MOVE 7 TO L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r2-q2-call-shared-r2" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q2-call-shared-r2: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q2-call-shared-r2: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r2-q2-call-shared-r2" ~uplc ~md5:"7ab2cefb1786e2ac654c9fdb07f21d44";
  check_accept_value ~label:"r2-q2-call-shared-r2" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r2/q2-current-policy: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q2_current_policy _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CPI.
       SCRIPT-PURPOSE. MINTING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE CURRENT-POLICY-ID TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q2CPI.
|} in
  let uplc =
    match fork_compile ~label:"r2-q2-current-policy" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q2-current-policy: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q2-current-policy: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q2-current-policy" ~uplc ~arg:minting_arg
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r2/q2-current-utxo: HEAD refuses CBL-85 at 27:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r2_q2_current_utxo _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CSU.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE CURRENT-SPENDING-UTXO TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q2CSU.
|} in
  check_refusal ~label:"r2-q2-current-utxo" ~source:src ~needle:"MOVE CURRENT-SPENDING-UTXO TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r2/q2-current-utxo-shared-r2: HEAD refuses CBL-85 at 31:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r2_q2_current_utxo_shared_r2 _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CSU.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           MOVE CURRENT-SPENDING-UTXO TO GD.
           MOVE 7 TO L.
       END CONTRACT Q2CSU.
|} in
  check_refusal ~label:"r2-q2-current-utxo-shared-r2" ~source:src ~needle:"MOVE CURRENT-SPENDING-UTXO TO GD."
    ~group:"GD" ~budget:(Some 0)

(* Lane 76 r3 probe r2/q2-elem-dyn: HEAD refuses CBL-85 at 28:12; BASE refuses.) *)
let test_r2_q2_elem_dyn _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2ED.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 IX PIC 9(3) VALUE 2.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE DN(IX) TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q2ED.
|} in
  check_refusal ~label:"r2-q2-elem-dyn" ~source:src ~needle:"MOVE DN(IX) TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r2/q2-fn-len: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q2_fn_len _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2FNX.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION LENGTH-BYTESTRING("a") TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q2FNX.
|} in
  let uplc =
    match fork_compile ~label:"r2-q2-fn-len" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q2-fn-len: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q2-fn-len: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q2-fn-len" ~uplc ~arg:(spending_arg d_constr)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r3 probe r2/q2-fn-list: HEAD refuses CBL-85 at 27:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r2_q2_fn_list _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2FNL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION LIST-DATA(DN(1)) TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q2FNL.
|} in
  check_refusal ~label:"r2-q2-fn-list" ~source:src ~needle:"MOVE FUNCTION LIST-DATA(DN(1)) TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r2/q2-fn-tail: HEAD refuses CBL-85 at 27:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r2_q2_fn_tail _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2FNT.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION TAIL-LIST(DN) TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q2FNT.
|} in
  check_refusal ~label:"r2-q2-fn-tail" ~source:src ~needle:"MOVE FUNCTION TAIL-LIST(DN) TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r2/q2-map: HEAD refuses CBL-85 at 26:16; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r2_q2_map _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2MAP.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KD, VD IN MD
               MOVE VD TO GD
           END-PERFORM.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q2MAP.
|} in
  check_refusal ~label:"r2-q2-map" ~source:src ~needle:"MOVE VD TO GD"
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r2/q2-map-shared-r2: HEAD refuses CBL-85 at 30:16; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r2_q2_map_shared_r2 _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2MAP.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           PERFORM VARYING KD, VD IN MD
               MOVE VD TO GD
           END-PERFORM.
           MOVE 7 TO L.
       END CONTRACT Q2MAP.
|} in
  check_refusal ~label:"r2-q2-map-shared-r2" ~source:src ~needle:"MOVE VD TO GD"
    ~group:"GD" ~budget:(Some 0)

(* Lane 76 r7: HEAD refuses CBL-85 — the MATCHING arm binds a raw
   Data field (undeclared binder, no unwrap), so the reaching value
   is Data (ITEM A). Supersedes the r4 flow-insensitive leniency
   (DEBT-CBL85-MARK-FLOW-LENIENCY). Controller ratification
   pending. *)
let test_r2_q2_match _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2MAT.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           EVALUATE MATCHING MM
               WHEN CONSTR 0 (MBIND)
                   MOVE MBIND TO GD
               WHEN OTHER
                   MOVE 0 TO L
           END-EVALUATE.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q2MAT.
|} in
  check_refusal ~label:"r2-q2-match" ~source:src
    ~needle:"MOVE MBIND TO GD" ~group:"GD" ~budget:None

(* Lane 76 r3 probe r2/q2-match-picx: HEAD compiles, pluc gives (program 1.1.0 (con integer 7)); BASE=(program 1.1.0 (con integer 7)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q2_match_picx _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2MATX.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MBX PIC X(3).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           EVALUATE MATCHING MM
               WHEN CONSTR 0 (MBX)
                   MOVE MBX TO GD
               WHEN OTHER
                   MOVE 0 TO L
           END-EVALUATE.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q2MATX.
|} in
  let uplc =
    match fork_compile ~label:"r2-q2-match-picx" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q2-match-picx: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q2-match-picx: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q2-match-picx" ~uplc ~arg:(spending_arg d_bytes_abc)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r7: HEAD refuses CBL-85 (shared path, budget 0) — the
   MATCHING arm binds a raw Data field, so the reaching value is
   Data (ITEM A). Supersedes the r4 flow-insensitive leniency
   (DEBT-CBL85-MARK-FLOW-LENIENCY). Controller ratification
   pending. *)
let test_r2_q2_match_shared_r2 _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2MAT.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           EVALUATE MATCHING MM
               WHEN CONSTR 0 (MBIND)
                   MOVE MBIND TO GD
               WHEN OTHER
                   MOVE 0 TO L
           END-EVALUATE.
           MOVE 7 TO L.
       END CONTRACT Q2MAT.
|} in
  check_refusal ~label:"r2-q2-match-shared-r2" ~source:src
    ~needle:"MOVE MBIND TO GD" ~group:"GD" ~budget:(Some 0)

(* Lane 76 r3 probe r2/q2-sel: HEAD refuses CBL-85 at 30:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r2_q2_sel _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2SEL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-SCRIPT-CONTROL.
       SELECT SLX ASSIGN TO KEY-HASH "4142".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE SLX TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q2SEL.
|} in
  check_refusal ~label:"r2-q2-sel" ~source:src ~needle:"MOVE SLX TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r2/q2-sel-shared: HEAD refuses CBL-85 at 34:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r2_q2_sel_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2SELS.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-SCRIPT-CONTROL.
       SELECT SLX ASSIGN TO KEY-HASH "4142".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           MOVE SLX TO GD.
           MOVE 7 TO L.
       END CONTRACT Q2SELS.
|} in
  check_refusal ~label:"r2-q2-sel-shared" ~source:src ~needle:"MOVE SLX TO GD."
    ~group:"GD" ~budget:(Some 0)

(* Lane 76 r3 probe r2/q2-utxo: HEAD refuses CBL-85 at 30:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r2_q2_utxo _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2UTXO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-INPUT-CONTROL.
       SELECT SLU ASSIGN TO UTXO-REFERENCE "0000000000000000000000000000000000000000000000000000000000000000#2".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE SLU TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q2UTXO.
|} in
  check_refusal ~label:"r2-q2-utxo" ~source:src ~needle:"MOVE SLU TO GD."
    ~group:"GD" ~budget:None

(* Lane 76 r3 probe r2/q2-utxo-isdata: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q2_utxo_isdata _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2UD.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-INPUT-CONTROL.
       SELECT SLU ASSIGN TO UTXO-REFERENCE "0000000000000000000000000000000000000000000000000000000000000000#2".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE SLU TO WD.
           CALL "data-equals" USING WD SLU RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q2UD.
|} in
  let uplc =
    match fork_compile ~label:"r2-q2-utxo-isdata" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q2-utxo-isdata: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q2-utxo-isdata: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q2-utxo-isdata" ~uplc ~arg:(spending_arg d_constr)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q2-utxo-shared-r2: HEAD refuses CBL-85 at 34:12; BASE returns (program 1.1.0 (con integer 7)).) *)
let test_r2_q2_utxo_shared_r2 _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2UTXO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-INPUT-CONTROL.
       SELECT SLU ASSIGN TO UTXO-REFERENCE "0000000000000000000000000000000000000000000000000000000000000000#2".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           MOVE SLU TO GD.
           MOVE 7 TO L.
       END CONTRACT Q2UTXO.
|} in
  check_refusal ~label:"r2-q2-utxo-shared-r2" ~source:src ~needle:"MOVE SLU TO GD."
    ~group:"GD" ~budget:(Some 0)

(* Lane 76 r3 probe r2/q3-bytes-compare: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); faults Type mismatch: Expected integer constant.) *)
let test_r2_q3_bytes_compare _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3BC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE "abc" TO WS-T(2).
           IF WS-T(2) = "abc" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3BC.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-bytes-compare" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-bytes-compare: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-bytes-compare: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-bytes-compare" ~uplc ~arg:(spending_arg d_babc)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q3-bytes-compare-int-twin: both compilers fault (unIData); BASE faults the same.) *)
let test_r2_q3_bytes_compare_int_twin _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3BCI.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE "abc" TO WS-T(2).
           IF WS-T(2) = 5 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3BCI.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-bytes-compare-int-twin" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-bytes-compare-int-twin: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-bytes-compare-int-twin: child failed: " ^ msg)
  in
  check_fault ~label:"r2-q3-bytes-compare-int-twin" ~uplc ~arg:(spending_arg d_babc) ~head:"unIData"

(* Lane 76 r3 probe r2/q3-bytes-compare-neg: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); faults Type mismatch: Expected integer constant.) *)
let test_r2_q3_bytes_compare_neg _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3BCN.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE "abc" TO WS-T(2).
           IF WS-T(2) = "abd" MOVE 0 TO K ELSE MOVE 1 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3BCN.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-bytes-compare-neg" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-bytes-compare-neg: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-bytes-compare-neg: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-bytes-compare-neg" ~uplc ~arg:(spending_arg d_babc)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q3-bytes-dataequals: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); faults Type mismatch: Expected integer constant.) *)
let test_r2_q3_bytes_dataequals _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3BDE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE "abc" TO WS-T(2).
           MOVE WS-T(2) TO WD.
           CALL "data-equals" USING WD EXPECTED RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3BDE.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-bytes-dataequals" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-bytes-dataequals: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-bytes-dataequals: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-bytes-dataequals" ~uplc ~arg:(spending_arg d_babc)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q3-bytes-dataequals-direct: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); faults Type mismatch: Expected integer constant.) *)
let test_r2_q3_bytes_dataequals_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3BDD.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE "abc" TO WS-T(2).
           CALL "data-equals" USING WS-T(2) EXPECTED RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3BDD.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-bytes-dataequals-direct" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-bytes-dataequals-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-bytes-dataequals-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-bytes-dataequals-direct" ~uplc ~arg:(spending_arg d_babc)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 80: r2/q3-bytes-fn-arg. The WS-T(2) element's reaching
   representation is proven Bytes (MOVE "abc" TO WS-T(2)), so the
   typed-FUNCTION unwrap uses unBData instead of unIData: HEAD
   accepts with (con integer 1). MAIN still faults with unIData, as
   pinned by the narrowed DEBT-CBL85-DATA-ELEM-FUNCTION-ARG. *)
let test_r2_q3_bytes_fn_arg _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3BFA.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE "abc" TO WS-T(2).
           MOVE FUNCTION LENGTH-BYTESTRING(WS-T(2)) TO K.
           IF K = 3 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3BFA.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-bytes-fn-arg" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-bytes-fn-arg: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-bytes-fn-arg: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-bytes-fn-arg" ~uplc ~arg:(spending_arg d_babc)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q3-bytes-shared: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); faults Type mismatch: Expected integer constant.) *)
let test_r2_q3_bytes_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3BS.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           MOVE "abc" TO WS-T(2).
           MOVE WS-T(2) TO WD.
           CALL "data-equals" USING WD EXPECTED RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
       END CONTRACT Q3BS.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-bytes-shared" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-bytes-shared: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-bytes-shared: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-bytes-shared" ~uplc ~arg:(spending_arg d_babc)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q3-bytes-shared-readafter: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); faults Type mismatch: Expected integer constant.) *)
let test_r2_q3_bytes_shared_readafter _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3BSR.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           MOVE WS-T(2) TO WD.
           CALL "data-equals" USING WD EXPECTED RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       M.
           MOVE "abc" TO WS-T(2).
       END CONTRACT Q3BSR.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-bytes-shared-readafter" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-bytes-shared-readafter: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-bytes-shared-readafter: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-bytes-shared-readafter" ~uplc ~arg:(spending_arg d_babc)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q3-bytes-to-picx: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); faults Type mismatch: Expected integer constant.) *)
let test_r2_q3_bytes_to_picx _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3BPX.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       01 WO PIC X(3).
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE "abc" TO WS-T(2).
           MOVE WS-T(2) TO WO.
           IF WO = "abc" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3BPX.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-bytes-to-picx" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-bytes-to-picx: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-bytes-to-picx: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-bytes-to-picx" ~uplc ~arg:(spending_arg d_babc)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q3-data-to-pic9: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); faults Type mismatch: Expected integer constant.) *)
let test_r2_q3_data_to_pic9 _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3DP.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       01 WN PIC 9(3).
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE DN(3) TO WS-T(2).
           MOVE WS-T(2) TO WN.
           IF WN = 300 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3DP.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-data-to-pic9" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-data-to-pic9: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-data-to-pic9: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-data-to-pic9" ~uplc ~arg:(spending_arg d_int300)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q3-fn-arg-linkage: both compilers fault (unIData); BASE faults the same.) *)
let test_r2_q3_fn_arg_linkage _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3FAL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION LENGTH-BYTESTRING(DN(1)) TO K.
           IF K = 3 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3FAL.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-fn-arg-linkage" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-fn-arg-linkage: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-fn-arg-linkage: child failed: " ^ msg)
  in
  check_fault ~label:"r2-q3-fn-arg-linkage" ~uplc ~arg:(spending_arg d_fnarg_link) ~head:"unIData"

(* Lane 76 r3 probe r2/q3-fn-arg-wsdata: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q3_fn_arg_wsdata _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3FAW.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE "abc" TO WD.
           MOVE FUNCTION LENGTH-BYTESTRING(WD) TO K.
           IF K = 3 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3FAW.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-fn-arg-wsdata" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-fn-arg-wsdata: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-fn-arg-wsdata: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-fn-arg-wsdata" ~uplc ~arg:(spending_arg d_constr)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q3-fnbytes: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); faults Type mismatch: Expected integer constant.) *)
let test_r2_q3_fnbytes _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3FB.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       01 WO PIC X(6).
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION APPEND-BYTESTRING("ab", "c") TO WS-T(2).
           MOVE WS-T(2) TO WO.
           IF WO = "abc" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3FB.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-fnbytes" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-fnbytes: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-fnbytes: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-fnbytes" ~uplc ~arg:(spending_arg d_babc)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q3-int-compare: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q3_int_compare _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3IC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 300 TO WS-T(2).
           IF WS-T(2) = 300 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3IC.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-int-compare" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-int-compare: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-int-compare: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-int-compare" ~uplc ~arg:(spending_arg d_int300)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q3-int-shared: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q3_int_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3IS.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           MOVE 300 TO WS-T(2).
           MOVE WS-T(2) TO WD.
           CALL "data-equals" USING WD EXPECTED RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
       END CONTRACT Q3IS.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-int-shared" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-int-shared: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-int-shared: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-int-shared" ~uplc ~arg:(spending_arg d_int300)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q3-int-to-pic9: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q3_int_to_pic9 _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3IP.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       01 WN PIC 9(3).
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 300 TO WS-T(2).
           MOVE WS-T(2) TO WN.
           IF WN = 300 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3IP.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-int-to-pic9" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-int-to-pic9: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-int-to-pic9: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-int-to-pic9" ~uplc ~arg:(spending_arg d_int300)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q3-int-to-picx-twin: both compilers fault (unBData); BASE faults the same.) *)
let test_r2_q3_int_to_picx_twin _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3IXT.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       01 WO PIC X(3).
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 300 TO WS-T(2).
           MOVE WS-T(2) TO WO.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3IXT.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-int-to-picx-twin" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-int-to-picx-twin: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-int-to-picx-twin: child failed: " ^ msg)
  in
  check_fault ~label:"r2-q3-int-to-picx-twin" ~uplc ~arg:(spending_arg d_int300) ~head:"unBData"

(* Lane 76 r3 probe r2/q3-loop-dyn: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); faults Type mismatch: Expected integer constant.) *)
let test_r2_q3_loop_dyn _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3LD.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       01 I PIC 9(3) VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
               MOVE "abc" TO WS-T(I)
           END-PERFORM.
           MOVE WS-T(3) TO WD.
           CALL "data-equals" USING WD EXPECTED RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3LD.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-loop-dyn" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-loop-dyn: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-loop-dyn: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-loop-dyn" ~uplc ~arg:(spending_arg d_babc)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q3-mixed: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); faults Type mismatch: Expected integer constant.) *)
let test_r2_q3_mixed _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3MX.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       01 WO PIC X(3).
       01 WN PIC 9(3).
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE "abc" TO WS-T(1).
           MOVE 300 TO WS-T(2).
           MOVE DN(2) TO WS-T(3).
           MOVE WS-T(1) TO WO.
           MOVE WS-T(2) TO WN.
           MOVE WS-T(3) TO WD.
           IF WO = "abc" AND WN = 300 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1
               CALL "data-equals" USING WD EXPECTED RETURNING K
           END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3MX.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-mixed" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-mixed: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-mixed: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-mixed" ~uplc ~arg:(spending_arg d_constr)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q3-picx-compare: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); faults Type mismatch: Expected integer constant.) *)
let test_r2_q3_picx_compare _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q3XC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       01 WA PIC X(3) VALUE "zzz".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE WA TO WS-T(2).
           IF WS-T(2) = "zzz" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q3XC.
|} in
  let uplc =
    match fork_compile ~label:"r2-q3-picx-compare" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q3-picx-compare: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q3-picx-compare: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q3-picx-compare" ~uplc ~arg:(spending_arg d_bzz)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q4-data-int-only: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q4_data_int_only _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q4DI.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WS-T USAGE DATA OCCURS 3 TIMES.
       01 WD USAGE DATA.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 300 TO WS-T(2).
           MOVE WS-T(2) TO WD.
           CALL "data-equals" USING WD EXPECTED RETURNING K.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q4DI.
|} in
  let uplc =
    match fork_compile ~label:"r2-q4-data-int-only" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q4-data-int-only: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q4-data-int-only: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q4-data-int-only" ~uplc ~arg:(spending_arg d_int300)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q4-pic9-table: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q4_pic9_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q4P9.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 TN PIC 9(3) OCCURS 3 TIMES.
       01 IX PIC 9(3) VALUE 2.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 5 TO TN(2).
           MOVE 6 TO TN(IX).
           ADD 1 TO TN(1).
           IF TN(2) = 6 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q4P9.
|} in
  let uplc =
    match fork_compile ~label:"r2-q4-pic9-table" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q4-pic9-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q4-pic9-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q4-pic9-table" ~uplc ~arg:(spending_arg d_constr)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q4-pic9-table-shared: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q4_pic9_table_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q4P9S.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 TN PIC 9(3) OCCURS 3 TIMES.
       01 IX PIC 9(3) VALUE 2.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           MOVE 5 TO TN(2).
           MOVE 6 TO TN(IX).
           IF TN(2) = 6 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
       END CONTRACT Q4P9S.
|} in
  let uplc =
    match fork_compile ~label:"r2-q4-pic9-table-shared" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q4-pic9-table-shared: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q4-pic9-table-shared: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q4-pic9-table-shared" ~uplc ~arg:(spending_arg d_constr)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/q4-picx-table: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_q4_picx_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q4PX.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 TX2 PIC X(3) OCCURS 3 TIMES.
       01 IX PIC 9(3) VALUE 2.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE "abc" TO TX2(2).
           MOVE "def" TO TX2(IX).
           IF TX2(2) = "def" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q4PX.
|} in
  let uplc =
    match fork_compile ~label:"r2-q4-picx-table" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-q4-picx-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-q4-picx-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-q4-picx-table" ~uplc ~arg:(spending_arg d_constr)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/x-call-conditional: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_x_call_conditional _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XCC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3) VALUE "xyz".
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           IF K = 1
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV
           END-IF.
           MOVE MV TO GD.
           IF MV = "xyz" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XCC.
|} in
  let uplc =
    match fork_compile ~label:"r2-x-call-conditional" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-x-call-conditional: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-x-call-conditional: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-x-call-conditional" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/x-call-conditional-holds: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_x_call_conditional_holds _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XCC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3) VALUE "xyz".
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           IF K = 1
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV
           END-IF.
           CONTINUE.
           IF MV = "xyz" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XCC.
|} in
  let uplc =
    match fork_compile ~label:"r2-x-call-conditional-holds" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-x-call-conditional-holds: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-x-call-conditional-holds: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-x-call-conditional-holds" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/x-call-integer-call: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_x_call_integer_call _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XCIC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           CALL "data-equals" USING MD2 MD2 RETURNING MV.
           MOVE MV TO GD.
           IF MV = 1 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XCIC.
|} in
  let uplc =
    match fork_compile ~label:"r2-x-call-integer-call" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-x-call-integer-call: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-x-call-integer-call: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-x-call-integer-call" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/x-call-integer-call-element: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_x_call_integer_call_element _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XCIC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3).
       01 WT USAGE DATA OCCURS 3 TIMES.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           CALL "data-equals" USING MD2 MD2 RETURNING MV.
           MOVE MV TO WT(2).
           IF WT(2) = 1 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XCIC.
|} in
  let uplc =
    match fork_compile ~label:"r2-x-call-integer-call-element" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-x-call-integer-call-element: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-x-call-integer-call-element: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-x-call-integer-call-element" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/x-call-integer-call-holds: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_x_call_integer_call_holds _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XCIC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           CALL "data-equals" USING MD2 MD2 RETURNING MV.
           CONTINUE.
           IF MV = 1 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XCIC.
|} in
  let uplc =
    match fork_compile ~label:"r2-x-call-integer-call-holds" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-x-call-integer-call-holds: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-x-call-integer-call-holds: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-x-call-integer-call-holds" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/x-call-paragraphs: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_x_call_paragraphs _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XCP.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM C.
           PERFORM W.
           PERFORM M.
           PERFORM M.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       C.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
       W.
           MOVE "xyz" TO MV.
       M.
           MOVE MV TO GD.
           IF MV = "xyz" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
       END CONTRACT XCP.
|} in
  let uplc =
    match fork_compile ~label:"r2-x-call-paragraphs" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-x-call-paragraphs: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-x-call-paragraphs: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-x-call-paragraphs" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/x-leniency-call: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_x_leniency_call _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XLC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 WD USAGE DATA.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE MV TO GD.
           MOVE MV TO WD.
           CALL "data-equals" USING WD MV RETURNING K.
           IF K = 1 AND GA = 0 AND GB = "abc"
               MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       NEVER-CALLED.
           MOVE "xyz" TO MV.
       END CONTRACT XLC.
|} in
  let uplc =
    match fork_compile ~label:"r2-x-leniency-call" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-x-leniency-call: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-x-leniency-call: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-x-leniency-call" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r7: HEAD refuses CBL-85 — the MATCHING arm binds its
   field raw (BINARY-declared binder, no PIC unwrap applies), so
   the reaching value is Data (ITEM A). Supersedes the r4
   flow-insensitive leniency for pure MATCHING arm binds
   (DEBT-CBL85-MARK-FLOW-LENIENCY). Controller ratification
   pending. *)
let test_r2_x_leniency_match _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XLM.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MB USAGE BINARY VALUE 5.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           EVALUATE MATCHING MM
               WHEN CONSTR 0 (MB)
                   MOVE MB TO GD
                   CALL "data-equals" USING MB MB RETURNING K
               WHEN OTHER MOVE 0 TO K
           END-EVALUATE.
           IF K = 1 AND GA = 0 AND GB = "abc"
               MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       NEVER-CALLED.
           MOVE 6 TO MB.
       END CONTRACT XLM.
|} in
  check_refusal ~label:"r2-x-leniency-match" ~source:src
    ~needle:"MOVE MB TO GD" ~group:"GD" ~budget:None

(* Lane 76 r3 probe r2/x-match-ws-elsewhere: both compilers fault (Expected integer constant); BASE faults the same.) *)
let test_r2_x_match_ws_elsewhere _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XMW.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MB USAGE BINARY VALUE 5.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM W.
           EVALUATE MATCHING MM
               WHEN CONSTR 0 (MB) MOVE 1 TO K
               WHEN OTHER MOVE 0 TO K
           END-EVALUATE.
           MOVE MB TO GD.
           IF MB = 6 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       W.
           MOVE 6 TO MB.
       END CONTRACT XMW.
|} in
  let uplc =
    match fork_compile ~label:"r2-x-match-ws-elsewhere" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-x-match-ws-elsewhere: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-x-match-ws-elsewhere: child failed: " ^ msg)
  in
  check_fault ~label:"r2-x-match-ws-elsewhere" ~uplc ~arg:(spending_arg d_mm) ~head:"Expected integer constant"

(* Lane 76 r3 probe r2/x-rebind-bytestring: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_x_rebind_bytestring _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XRB.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO BYTESTRING.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KD, V IN MD
               MOVE 1 TO K
           END-PERFORM.
           PERFORM VARYING KI, V IN MI
               MOVE V TO GD
               IF V = "abc" MOVE 1 TO K ELSE MOVE 0 TO K END-IF
           END-PERFORM.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XRB.
|} in
  let uplc =
    match fork_compile ~label:"r2-x-rebind-bytestring" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-x-rebind-bytestring: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-x-rebind-bytestring: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-x-rebind-bytestring" ~uplc ~arg:(spending_arg d_rebind_bytes)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/x-rebind-bytestring-element: both compilers fault (Expected integer constant); BASE faults the same.) *)
let test_r2_x_rebind_bytestring_element _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XRB.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WT USAGE DATA OCCURS 3 TIMES.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO BYTESTRING.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KD, V IN MD
               MOVE 1 TO K
           END-PERFORM.
           PERFORM VARYING KI, V IN MI
               MOVE V TO WT(2)
               IF WT(2) = "abc" MOVE 1 TO K ELSE MOVE 0 TO K END-IF
           END-PERFORM.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XRB.
|} in
  let uplc =
    match fork_compile ~label:"r2-x-rebind-bytestring-element" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-x-rebind-bytestring-element: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-x-rebind-bytestring-element: child failed: " ^ msg)
  in
  check_fault ~label:"r2-x-rebind-bytestring-element" ~uplc ~arg:(spending_arg d_rebind_bytes) ~head:"Expected integer constant"

(* Lane 76 r3 probe r2/x-rebind-bytestring-holds: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_x_rebind_bytestring_holds _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XRB.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO BYTESTRING.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KD, V IN MD
               MOVE 1 TO K
           END-PERFORM.
           PERFORM VARYING KI, V IN MI
               CONTINUE
               IF V = "abc" MOVE 1 TO K ELSE MOVE 0 TO K END-IF
           END-PERFORM.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XRB.
|} in
  let uplc =
    match fork_compile ~label:"r2-x-rebind-bytestring-holds" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-x-rebind-bytestring-holds: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-x-rebind-bytestring-holds: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-x-rebind-bytestring-holds" ~uplc ~arg:(spending_arg d_rebind_bytes)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/x-rebind-bytestring-shared: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_x_rebind_bytestring_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XRB.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO BYTESTRING.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       M.
           PERFORM VARYING KD, V IN MD
               MOVE 1 TO K
           END-PERFORM.
           PERFORM VARYING KI, V IN MI
               MOVE V TO GD
               IF V = "abc" MOVE 1 TO K ELSE MOVE 0 TO K END-IF
           END-PERFORM.
       END CONTRACT XRB.
|} in
  let uplc =
    match fork_compile ~label:"r2-x-rebind-bytestring-shared" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-x-rebind-bytestring-shared: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-x-rebind-bytestring-shared: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-x-rebind-bytestring-shared" ~uplc ~arg:(spending_arg d_rebind_bytes)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/x-rebind-integer: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_x_rebind_integer _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XRB.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KD, V IN MD
               MOVE 1 TO K
           END-PERFORM.
           PERFORM VARYING KI, V IN MI
               MOVE V TO GD
               IF V = 42 MOVE 1 TO K ELSE MOVE 0 TO K END-IF
           END-PERFORM.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XRB.
|} in
  let uplc =
    match fork_compile ~label:"r2-x-rebind-integer" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-x-rebind-integer: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-x-rebind-integer: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-x-rebind-integer" ~uplc ~arg:(spending_arg d_rebind_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/x-rebind-integer-element: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_x_rebind_integer_element _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XRB.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 WT USAGE DATA OCCURS 3 TIMES.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KD, V IN MD
               MOVE 1 TO K
           END-PERFORM.
           PERFORM VARYING KI, V IN MI
               MOVE V TO WT(2)
               IF WT(2) = 42 MOVE 1 TO K ELSE MOVE 0 TO K END-IF
           END-PERFORM.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XRB.
|} in
  let uplc =
    match fork_compile ~label:"r2-x-rebind-integer-element" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-x-rebind-integer-element: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-x-rebind-integer-element: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-x-rebind-integer-element" ~uplc ~arg:(spending_arg d_rebind_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/x-rebind-integer-holds: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_x_rebind_integer_holds _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XRB.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KD, V IN MD
               MOVE 1 TO K
           END-PERFORM.
           PERFORM VARYING KI, V IN MI
               CONTINUE
               IF V = 42 MOVE 1 TO K ELSE MOVE 0 TO K END-IF
           END-PERFORM.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XRB.
|} in
  let uplc =
    match fork_compile ~label:"r2-x-rebind-integer-holds" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-x-rebind-integer-holds: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-x-rebind-integer-holds: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-x-rebind-integer-holds" ~uplc ~arg:(spending_arg d_rebind_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/x-rebind-integer-shared: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_x_rebind_integer_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XRB.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       M.
           PERFORM VARYING KD, V IN MD
               MOVE 1 TO K
           END-PERFORM.
           PERFORM VARYING KI, V IN MI
               MOVE V TO GD
               IF V = 42 MOVE 1 TO K ELSE MOVE 0 TO K END-IF
           END-PERFORM.
       END CONTRACT XRB.
|} in
  let uplc =
    match fork_compile ~label:"r2-x-rebind-integer-shared" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-x-rebind-integer-shared: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-x-rebind-integer-shared: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-x-rebind-integer-shared" ~uplc ~arg:(spending_arg d_rebind_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r3 probe r2/z-match-ws-after-paragraph: HEAD compiles, pluc gives (program 1.1.0 (con integer 1)); BASE=(program 1.1.0 (con integer 1)) (value-only cell; byte identity per matrix_r4). *)
let test_r2_z_match_ws_after_paragraph _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XMW.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MB USAGE BINARY VALUE 5.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           EVALUATE MATCHING MM
               WHEN CONSTR 0 (MB) MOVE 1 TO K
               WHEN OTHER MOVE 0 TO K
           END-EVALUATE.
           PERFORM W.
           MOVE MB TO GD.
           IF MB = 6 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       W.
           MOVE 6 TO MB.
       END CONTRACT XMW.
|} in
  let uplc =
    match fork_compile ~label:"r2-z-match-ws-after-paragraph" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r2-z-match-ws-after-paragraph: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r2-z-match-ws-after-paragraph: child failed: " ^ msg)
  in
  check_accept_value ~label:"r2-z-match-ws-after-paragraph" ~uplc ~arg:(spending_arg d_mm)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4: every review-r3 probe as a BASE-value cell (chunk A). *)
(* Lane 76 r7: HEAD refuses CBL-85 — the nested MATCHING arm binds
   a raw Data field, so the reaching value is Data (ITEM A).
   Supersedes the r4 flow-insensitive leniency
   (DEBT-CBL85-MARK-FLOW-LENIENCY). Controller ratification
   pending. *)
let test_r4_extra_nested_match _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2MAT.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           EVALUATE MATCHING MM
               WHEN CONSTR 0 (MBIND)
                   EVALUATE MATCHING MBIND
                       WHEN CONSTR 0 (MBIND)
                           MOVE MBIND TO GD
                       WHEN OTHER MOVE 9 TO L
                   END-EVALUATE
               WHEN OTHER
                   MOVE 0 TO L
           END-EVALUATE.
           IF GA = 0 AND GB = "abc" MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q2MAT.
|} in
  check_refusal ~label:"r4-extra-nested-match" ~source:src
    ~needle:"MOVE MBIND TO GD" ~group:"GD" ~budget:None

(* Lane 76 r4 probe extra-q2-sel-rewrite: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 efc7600022ef0583c66b55f5bad7bfbe, asserted below). *)
let test_r4_extra_q2_sel_rewrite _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2SEL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-SCRIPT-CONTROL.
       SELECT SLX ASSIGN TO KEY-HASH "4142".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 42 TO SLX.
           MOVE SLX TO GD.
           IF SLX = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q2SEL.
|} in
  let uplc =
    match fork_compile ~label:"r4-extra-q2-sel-rewrite" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-extra-q2-sel-rewrite: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-extra-q2-sel-rewrite: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-extra-q2-sel-rewrite" ~uplc ~md5:"efc7600022ef0583c66b55f5bad7bfbe";
  check_accept_value ~label:"r4-extra-q2-sel-rewrite" ~uplc ~arg:(spending_arg d_constr)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe extra-q2-utxo-rewrite: BASE and HEAD both fault (Expected data constant) with byte-identical UPLC; value-only cell, byte identity per matrix_r4. *)
let test_r4_extra_q2_utxo_rewrite _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2UTXO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-INPUT-CONTROL.
       SELECT SLU ASSIGN TO UTXO-REFERENCE "0000000000000000000000000000000000000000000000000000000000000000#2".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 REC2.
                20 DN USAGE DATA OCCURS 3 TIMES.
             15 EXPECTED USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 42 TO SLU.
           MOVE SLU TO GD.
           IF SLU = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q2UTXO.
|} in
  let uplc =
    match fork_compile ~label:"r4-extra-q2-utxo-rewrite" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-extra-q2-utxo-rewrite: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-extra-q2-utxo-rewrite: child failed: " ^ msg)
  in
  check_fault ~label:"r4-extra-q2-utxo-rewrite" ~uplc ~arg:(spending_arg d_constr) ~head:"Expected data constant"

(* Lane 76 r4 probe new-before-call: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 8b401ec9aff80c946d1c59accf746827, asserted below). *)
let test_r4_new_before_call _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 42.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE MV TO GD.
           IF MV = 42 AND GA = 0 AND GB = "abc"
               MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-before-call" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-before-call: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-before-call: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-before-call" ~uplc ~md5:"8b401ec9aff80c946d1c59accf746827";
  check_accept_value ~label:"r4-new-before-call" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-before-call-element: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 ce5157109d824e26f01fe7e7d2f709ce, asserted below). *)
let test_r4_new_before_call_element _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 42.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       01 WT USAGE DATA OCCURS 3 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE MV TO WT(2).
           IF WT(2) = 42
               MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-before-call-element" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-before-call-element: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-before-call-element: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-before-call-element" ~uplc ~md5:"ce5157109d824e26f01fe7e7d2f709ce";
  check_accept_value ~label:"r4-new-before-call-element" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-call-no-competing: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 eef6a52967d5c455232b25a3dd57c95b, asserted below). *)
let test_r4_new_call_no_competing _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE MV TO GD.
           IF GA = 0 AND GB = "abc"
               MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-call-no-competing" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-call-no-competing: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-call-no-competing: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-call-no-competing" ~uplc ~md5:"eef6a52967d5c455232b25a3dd57c95b";
  check_accept_value ~label:"r4-new-call-no-competing" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-call-shadow-map: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 671b497f575587011dd6f66c9fd226c5, asserted below). *)
let test_r4_new_call_shadow_map _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           PERFORM VARYING KI, MV IN MI
               MOVE MV TO GD
               IF MV = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-call-shadow-map" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-call-shadow-map: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-call-shadow-map: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-call-shadow-map" ~uplc ~md5:"671b497f575587011dd6f66c9fd226c5";
  check_accept_value ~label:"r4-new-call-shadow-map" ~uplc ~arg:(spending_arg d_rebind_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-call-shadow-map-element: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 8e0ad59e604dc4ae078a12c8f4b347c9, asserted below). *)
let test_r4_new_call_shadow_map_element _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       01 WT USAGE DATA OCCURS 3 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           PERFORM VARYING KI, MV IN MI
               MOVE MV TO WT(2)
               IF WT(2) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-call-shadow-map-element" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-call-shadow-map-element: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-call-shadow-map-element: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-call-shadow-map-element" ~uplc ~md5:"8e0ad59e604dc4ae078a12c8f4b347c9";
  check_accept_value ~label:"r4-new-call-shadow-map-element" ~uplc ~arg:(spending_arg d_rebind_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-call-shadow-map-shared: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 e8180030a65985144e96a6e32dc98c53, asserted below). *)
let test_r4_new_call_shadow_map_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           PERFORM VARYING KI, MV IN MI
               MOVE MV TO GD
               IF MV = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-call-shadow-map-shared" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-call-shadow-map-shared: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-call-shadow-map-shared: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-call-shadow-map-shared" ~uplc ~md5:"e8180030a65985144e96a6e32dc98c53";
  check_accept_value ~label:"r4-new-call-shadow-map-shared" ~uplc ~arg:(spending_arg d_rebind_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-call-shadow-match: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 f8d05a374687b3acf851e63f4419ea72, asserted below). *)
let test_r4_new_call_shadow_match _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
             15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           EVALUATE MATCHING MM
               WHEN CONSTR 0 (MV)
                   MOVE MV TO GD
                   IF MV = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
               WHEN OTHER MOVE 9 TO L
           END-EVALUATE.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-call-shadow-match" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-call-shadow-match: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-call-shadow-match: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-call-shadow-match" ~uplc ~md5:"f8d05a374687b3acf851e63f4419ea72";
  check_accept_value ~label:"r4-new-call-shadow-match" ~uplc ~arg:(spending_arg d_mapd_mm)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-callee-constr-data: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 e4738fb21b9b618a28bdf45fa77fd66c, asserted below). *)
let test_r4_new_callee_constr_data _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "data-constr-field-data" USING MM 0 RETURNING MV.
           MOVE MV TO GD.
           IF GA = 0 AND GB = "abc"
               MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-callee-constr-data" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-callee-constr-data: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-callee-constr-data: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-callee-constr-data" ~uplc ~md5:"e4738fb21b9b618a28bdf45fa77fd66c";
  check_accept_value ~label:"r4-new-callee-constr-data" ~uplc ~arg:(spending_arg d_mm)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-callee-map-bytes: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 bf59496dac3a8ab587550a2f7d6934da, asserted below). *)
let test_r4_new_callee_map_bytes _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO BYTESTRING.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE MV TO GD.
           IF MV = "abc" MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-callee-map-bytes" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-callee-map-bytes: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-callee-map-bytes: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-callee-map-bytes" ~uplc ~md5:"bf59496dac3a8ab587550a2f7d6934da";
  check_accept_value ~label:"r4-new-callee-map-bytes" ~uplc ~arg:(spending_arg d_map_bytes)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-callee-map-int: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 504721029cbca89ebaf5f66fea938daa, asserted below). *)
let test_r4_new_callee_map_int _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE MV TO GD.
           IF MV = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-callee-map-int" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-callee-map-int: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-callee-map-int: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-callee-map-int" ~uplc ~md5:"504721029cbca89ebaf5f66fea938daa";
  check_accept_value ~label:"r4-new-callee-map-int" ~uplc ~arg:(spending_arg d_map_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-callee-map-undeclared: BASE (program 1.1.0 (con integer 7)); HEAD same, byte-identical UPLC (md5 06f82f6e4863093c67d64b1e768467c1, asserted below). *)
let test_r4_new_callee_map_undeclared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE MV TO GD.
           MOVE 7 TO L.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-callee-map-undeclared" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-callee-map-undeclared: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-callee-map-undeclared: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-callee-map-undeclared" ~uplc ~md5:"06f82f6e4863093c67d64b1e768467c1";
  check_accept_value ~label:"r4-new-callee-map-undeclared" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r4 probe new-conditional-perform: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 e7cf7351cf5f735f6e3192a064361be8, asserted below). *)
let test_r4_new_conditional_perform _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 42.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           IF K = 1 PERFORM C END-IF.
           MOVE MV TO GD.
           IF MV = 42 AND GA = 0 AND GB = "abc"
               MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       C.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-conditional-perform" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-conditional-perform: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-conditional-perform: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-conditional-perform" ~uplc ~md5:"e7cf7351cf5f735f6e3192a064361be8";
  check_accept_value ~label:"r4-new-conditional-perform" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-conditional-perform-element: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 7d7d0759717f3c486db3270f0d1f3d81, asserted below). *)
let test_r4_new_conditional_perform_element _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 42.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       01 WT USAGE DATA OCCURS 3 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           IF K = 1 PERFORM C END-IF.
           MOVE MV TO WT(2).
           IF WT(2) = 42
               MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       C.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-conditional-perform-element" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-conditional-perform-element: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-conditional-perform-element: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-conditional-perform-element" ~uplc ~md5:"7d7d0759717f3c486db3270f0d1f3d81";
  check_accept_value ~label:"r4-new-conditional-perform-element" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-corresponding-self: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 eef6a52967d5c455232b25a3dd57c95b, asserted below). *)
let test_r4_new_corresponding_self _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 HOLDER.
          05 MV PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE CORRESPONDING HOLDER TO HOLDER.
           MOVE MV TO GD.
           IF GA = 0 AND GB = "abc" MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-corresponding-self" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-corresponding-self: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-corresponding-self: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-corresponding-self" ~uplc ~md5:"eef6a52967d5c455232b25a3dd57c95b";
  check_accept_value ~label:"r4-new-corresponding-self" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-loop-before-call: BASE and HEAD both fault (Expected integer constant) with byte-identical UPLC; value-only cell, byte identity per matrix_r4. *)
let test_r4_new_loop_before_call _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 42.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM 2 TIMES
               PERFORM M
           END-PERFORM.
           GOBACK RETURNING L.
       M.
           MOVE MV TO GD.
           IF MV = 42 AND GA = 0 AND GB = "abc"
               MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-loop-before-call" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-loop-before-call: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-loop-before-call: child failed: " ^ msg)
  in
  check_fault ~label:"r4-new-loop-before-call" ~uplc ~arg:(spending_arg d_mapd) ~head:"Expected integer constant"

(* Lane 76 r4 probe new-loop-skipped-call: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 d993eb94fa1da8f172fc6022fef8826a, asserted below). *)
let test_r4_new_loop_skipped_call _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 42.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM 2 TIMES
               IF K = 0
                   ADD 1 TO K
               ELSE
                   MOVE MV TO GD
                   IF MV = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
               END-IF
               IF K = 99 PERFORM C END-IF
           END-PERFORM.
           GOBACK RETURNING L.
       C.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-loop-skipped-call" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-loop-skipped-call: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-loop-skipped-call: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-loop-skipped-call" ~uplc ~md5:"d993eb94fa1da8f172fc6022fef8826a";
  check_accept_value ~label:"r4-new-loop-skipped-call" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-nested-map: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 e98e385a295d0fdca1535a3eb6ed3535, asserted below). *)
let test_r4_new_nested_map _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KD, MV IN MD2
               PERFORM VARYING KI, MV IN MI
                   MOVE MV TO GD
                   IF MV = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
               END-PERFORM
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-nested-map" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-nested-map: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-nested-map: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-nested-map" ~uplc ~md5:"e98e385a295d0fdca1535a3eb6ed3535";
  check_accept_value ~label:"r4-new-nested-map" ~uplc ~arg:(spending_arg d_rebind_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-nested-map-shared: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 9e090cabce2a82b475bc2be9cc7c86a7, asserted below). *)
let test_r4_new_nested_map_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           PERFORM VARYING KD, MV IN MD2
               PERFORM VARYING KI, MV IN MI
                   MOVE MV TO GD
                   IF MV = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
               END-PERFORM
           END-PERFORM.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-nested-map-shared" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-nested-map-shared: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-nested-map-shared: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-nested-map-shared" ~uplc ~md5:"9e090cabce2a82b475bc2be9cc7c86a7";
  check_accept_value ~label:"r4-new-nested-map-shared" ~uplc ~arg:(spending_arg d_rebind_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-never-called: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 78885448215dae44d1736459a93f030e, asserted below). *)
let test_r4_new_never_called _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 42.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE MV TO GD.
           IF MV = 42 AND GA = 0 AND GB = "abc"
               MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       DEAD-CALL.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-never-called" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-never-called: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-never-called: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-never-called" ~uplc ~md5:"78885448215dae44d1736459a93f030e";
  check_accept_value ~label:"r4-new-never-called" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-never-called-element: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 748e5f02decf52a2874d480df63515a3, asserted below). *)
let test_r4_new_never_called_element _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 42.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       01 WT USAGE DATA OCCURS 3 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE MV TO WT(2).
           IF WT(2) = 42
               MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       DEAD-CALL.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-never-called-element" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-never-called-element: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-never-called-element: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-never-called-element" ~uplc ~md5:"748e5f02decf52a2874d480df63515a3";
  check_accept_value ~label:"r4-new-never-called-element" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-q2-sel-rebound: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 c65dbb04c68f1a9ac26acea64754a0e8, asserted below). *)
let test_r4_new_q2_sel_rebound _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2SEL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-SCRIPT-CONTROL.
       SELECT SLX ASSIGN TO KEY-HASH "4142".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KI, SLX IN MI
               MOVE SLX TO GD
               IF SLX = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT Q2SEL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-q2-sel-rebound" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-q2-sel-rebound: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-q2-sel-rebound: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-q2-sel-rebound" ~uplc ~md5:"c65dbb04c68f1a9ac26acea64754a0e8";
  check_accept_value ~label:"r4-new-q2-sel-rebound" ~uplc ~arg:(spending_arg d_map_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-q2-sel-rebound-shared: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 4a718d232417015e00b002f1c291680c, asserted below). *)
let test_r4_new_q2_sel_rebound_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2SEL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-SCRIPT-CONTROL.
       SELECT SLX ASSIGN TO KEY-HASH "4142".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           PERFORM VARYING KI, SLX IN MI
               MOVE SLX TO GD
               IF SLX = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.

       END CONTRACT Q2SEL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-q2-sel-rebound-shared" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-q2-sel-rebound-shared: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-q2-sel-rebound-shared: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-q2-sel-rebound-shared" ~uplc ~md5:"4a718d232417015e00b002f1c291680c";
  check_accept_value ~label:"r4-new-q2-sel-rebound-shared" ~uplc ~arg:(spending_arg d_map_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-q2-utxo-rebound: BASE and HEAD both fault (Expected data constant) with byte-identical UPLC; value-only cell, byte identity per matrix_r4. *)
let test_r4_new_q2_utxo_rebound _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2UTXO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-INPUT-CONTROL.
       SELECT SLU ASSIGN TO UTXO-REFERENCE "0000000000000000000000000000000000000000000000000000000000000000#2".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KI, SLU IN MI
               MOVE SLU TO GD
               IF SLU = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT Q2UTXO.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-q2-utxo-rebound" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-q2-utxo-rebound: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-q2-utxo-rebound: child failed: " ^ msg)
  in
  check_fault ~label:"r4-new-q2-utxo-rebound" ~uplc ~arg:(spending_arg d_map_int) ~head:"Expected data constant"

(* Lane 76 r4 probe new-q2-utxo-rebound-shared: BASE and HEAD both fault (Expected data constant) with byte-identical UPLC; value-only cell, byte identity per matrix_r4. *)
let test_r4_new_q2_utxo_rebound_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2UTXO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-INPUT-CONTROL.
       SELECT SLU ASSIGN TO UTXO-REFERENCE "0000000000000000000000000000000000000000000000000000000000000000#2".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           PERFORM VARYING KI, SLU IN MI
               MOVE SLU TO GD
               IF SLU = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.

       END CONTRACT Q2UTXO.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-q2-utxo-rebound-shared" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-q2-utxo-rebound-shared: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-q2-utxo-rebound-shared: child failed: " ^ msg)
  in
  check_fault ~label:"r4-new-q2-utxo-rebound-shared" ~uplc ~arg:(spending_arg d_map_int) ~head:"Expected data constant"

(* Lane 76 r4 probe new-set88: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 b9dd74f84b0d6250c9ff4c7bbc09aa6b, asserted below). *)
let test_r4_new_set88 _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 0.
          88 MV-IS-42 VALUE 42.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           SET MV-IS-42 TO TRUE.
           MOVE MV TO GD.
           IF MV = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-set88" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-set88: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-set88: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-set88" ~uplc ~md5:"b9dd74f84b0d6250c9ff4c7bbc09aa6b";
  check_accept_value ~label:"r4-new-set88" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-shared-before-call: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 485ffa05792e325b002c446a3b102fc8, asserted below). *)
let test_r4_new_shared_before_call _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 42.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           GOBACK RETURNING L.
       M.
           MOVE MV TO GD.
           IF MV = 42 AND GA = 0 AND GB = "abc"
               MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-shared-before-call" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-shared-before-call: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-shared-before-call: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-shared-before-call" ~uplc ~md5:"485ffa05792e325b002c446a3b102fc8";
  check_accept_value ~label:"r4-new-shared-before-call" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-shared-before-call-element: BASE (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 5cf5f4f2808e2bc338268cfd0edf082a, asserted below). *)
let test_r4_new_shared_before_call_element _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 42.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       01 WT USAGE DATA OCCURS 3 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           GOBACK RETURNING L.
       M.
           MOVE MV TO WT(2).
           IF WT(2) = 42
               MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r4-new-shared-before-call-element" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r4-new-shared-before-call-element: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r4-new-shared-before-call-element: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r4-new-shared-before-call-element" ~uplc ~md5:"5cf5f4f2808e2bc338268cfd0edf082a";
  check_accept_value ~label:"r4-new-shared-before-call-element" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r4 probe new-corresponding: BASE and HEAD refuse identically (diagnostic-only cell, byte identity n/a). *)
let test_r4_new_corresponding _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 HOLDER.
          05 MV PIC 9(3) VALUE 0.
       01 SRC-G.
          05 MV PIC 9(3) VALUE 42.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE CORRESPONDING SRC-G TO HOLDER.
           MOVE MV TO GD.
           IF MV OF HOLDER = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  check_exact_refusal ~label:"r4-new-corresponding" ~source:src ~budget:None
    ~expected:"r4-new-corresponding.cabol:29:60: error: [CBL-77] MV is ambiguous (MV OF HOLDER, MV OF SRC-G); qualify it"

(* Lane 76 r4 probe new-initialize: INITIALIZE is unimplemented, so
   the parser (not the transform) refuses identically on BASE and
   HEAD — parse-diagnostic cell, byte identity n/a. *)
let test_r4_new_initialize _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           INITIALIZE MV.
           MOVE MV TO GD.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  check_exact_parse_fail ~label:"r4-new-initialize" ~source:src ~budget:None
    ~expected:"r4-new-initialize.cabol:27:25: Syntax error

  27 |            INITIALIZE MV.
     |                         ^
Error: Unknown keyword 'MV'

Did you mean 'MOVE'?

     | Check for missing keywords, operators, or punctuation"

(* Lane 76 r4 probe new-qualified-write: BASE and HEAD refuse identically (diagnostic-only cell, byte identity n/a). *)
let test_r4_new_qualified_write _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 HOLDER.
          05 MV PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE 42 TO MV OF HOLDER.
           MOVE MV TO GD.
           IF MV = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  check_exact_refusal ~label:"r4-new-qualified-write" ~source:src ~budget:None
    ~expected:"Unsupported pattern: Qualified field assignment in MOVE not yet implemented"

(* Lane 76 r4 probe new-subscript-write: BASE and HEAD refuse identically (diagnostic-only cell, byte identity n/a). *)
let test_r4_new_subscript_write _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 HOLDER OCCURS 2 TIMES.
          05 MV PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE 42 TO MV(1).
           MOVE MV TO GD.
           IF MV(1) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  check_exact_refusal ~label:"r4-new-subscript-write" ~source:src ~budget:None
    ~expected:"r4-new-subscript-write.cabol:27:60: error: [CBL-62] MV is a table field (HOLDER OCCURS 2); use MV(n)"

(* ---------- Lane 76 r5: review-r4 extra probes (B1/B2 + pic9 controls) ---------- *)

(* Lane 76 r5 probe minimal-call-int-picx: review r4 B1: CALL data-equals RETURNING a PIC X name holds a native integer at the DATA-table MOVE. BASE returns
   (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 4073691fd60c1906eba020b1a631f3d5, asserted below). *)
let test_r5_minimal_call_int_picx _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XCIC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 MV PIC X(3).
       01 WT USAGE DATA OCCURS 3 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "data-equals" USING MD2 MD2 RETURNING MV.
           MOVE MV TO WT(2).
           IF WT(2) = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XCIC.
|} in
  let uplc =
    match fork_compile ~label:"r5-minimal-call-int-picx" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r5-minimal-call-int-picx: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r5-minimal-call-int-picx: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r5-minimal-call-int-picx" ~uplc ~md5:"4073691fd60c1906eba020b1a631f3d5";
  check_accept_value ~label:"r5-minimal-call-int-picx" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r5 probe minimal-call-int-picx-shared: review r4 B1: as above, through a twice-performed paragraph. BASE returns
   (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 da5921704816d23e35657468f7595284, asserted below). *)
let test_r5_minimal_call_int_picx_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XCIC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 MV PIC X(3).
       01 WT USAGE DATA OCCURS 3 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           CALL "data-equals" USING MD2 MD2 RETURNING MV.
           MOVE MV TO WT(2).
           IF WT(2) = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
       END CONTRACT XCIC.
|} in
  let uplc =
    match fork_compile ~label:"r5-minimal-call-int-picx-shared" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r5-minimal-call-int-picx-shared: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r5-minimal-call-int-picx-shared: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r5-minimal-call-int-picx-shared" ~uplc ~md5:"da5921704816d23e35657468f7595284";
  check_accept_value ~label:"r5-minimal-call-int-picx-shared" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r5 probe minimal-call-int-picx-pic9: review r4 B1 control: PIC 9 spelling of the CALL-written name. BASE returns
   (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 4073691fd60c1906eba020b1a631f3d5, asserted below). *)
let test_r5_minimal_call_int_picx_pic9 _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XCIC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 MV PIC 9(3).
       01 WT USAGE DATA OCCURS 3 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "data-equals" USING MD2 MD2 RETURNING MV.
           MOVE MV TO WT(2).
           IF WT(2) = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XCIC.
|} in
  let uplc =
    match fork_compile ~label:"r5-minimal-call-int-picx-pic9" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r5-minimal-call-int-picx-pic9: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r5-minimal-call-int-picx-pic9: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r5-minimal-call-int-picx-pic9" ~uplc ~md5:"4073691fd60c1906eba020b1a631f3d5";
  check_accept_value ~label:"r5-minimal-call-int-picx-pic9" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r5 probe picx-int-call-element: review r4 B1: CALL-written PIC X name (map-value-of-key then data-equals) at the DATA-table MOVE. BASE returns
   (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 51c4fc3ec60e576037419b04a8060c68, asserted below). *)
let test_r5_picx_int_call_element _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XCIC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 WT USAGE DATA OCCURS 3 TIMES.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           CALL "data-equals" USING MD2 MD2 RETURNING MV.
           MOVE MV TO WT(2).
           IF WT(2) = 1 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XCIC.
|} in
  let uplc =
    match fork_compile ~label:"r5-picx-int-call-element" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r5-picx-int-call-element: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r5-picx-int-call-element: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r5-picx-int-call-element" ~uplc ~md5:"51c4fc3ec60e576037419b04a8060c68";
  check_accept_value ~label:"r5-picx-int-call-element" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r5 probe picx-int-call-only-element: review r4 B1: CALL-written PIC X name at the DATA-table MOVE. BASE returns
   (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 a1942634fc0ae87f5fe210221909c31d, asserted below). *)
let test_r5_picx_int_call_only_element _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XCIC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 WT USAGE DATA OCCURS 3 TIMES.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "data-equals" USING MD2 MD2 RETURNING MV.
           MOVE MV TO WT(2).
           IF WT(2) = 1 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XCIC.
|} in
  let uplc =
    match fork_compile ~label:"r5-picx-int-call-only-element" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r5-picx-int-call-only-element: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r5-picx-int-call-only-element: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r5-picx-int-call-only-element" ~uplc ~md5:"a1942634fc0ae87f5fe210221909c31d";
  check_accept_value ~label:"r5-picx-int-call-only-element" ~uplc ~arg:(spending_arg d_mapd_elem)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r5 probe picx-int-map-element: review r4 B1: INTEGER MAP binder shadowing a PIC X name at the DATA-table MOVE. BASE returns
   (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 8e0ad59e604dc4ae078a12c8f4b347c9, asserted below). *)
let test_r5_picx_int_map_element _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       01 WT USAGE DATA OCCURS 3 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           PERFORM VARYING KI, MV IN MI
               MOVE MV TO WT(2)
               IF WT(2) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r5-picx-int-map-element" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r5-picx-int-map-element: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r5-picx-int-map-element: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r5-picx-int-map-element" ~uplc ~md5:"8e0ad59e604dc4ae078a12c8f4b347c9";
  check_accept_value ~label:"r5-picx-int-map-element" ~uplc ~arg:(spending_arg d_rebind_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r5 probe wsdata-int-map-element: review r4 B2: INTEGER MAP binder shadowing a WS USAGE DATA declaration at the DATA-table MOVE. BASE returns
   (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 49417dec8eeb9f77e767ad63db228dda, asserted below). *)
let test_r5_wsdata_int_map_element _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV USAGE DATA VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       01 WT USAGE DATA OCCURS 3 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KI, MV IN MI
               MOVE MV TO WT(2)
               IF WT(2) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r5-wsdata-int-map-element" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r5-wsdata-int-map-element: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r5-wsdata-int-map-element: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r5-wsdata-int-map-element" ~uplc ~md5:"49417dec8eeb9f77e767ad63db228dda";
  check_accept_value ~label:"r5-wsdata-int-map-element" ~uplc ~arg:(spending_arg d_rebind_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r5 probe minimal-map-int-data: review r4 B2: INTEGER MAP binder shadowing a WS USAGE DATA declaration at the DATA-table MOVE. BASE returns
   (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 ccda78c39ca2fedca0ab8beb5f96e3f5, asserted below). *)
let test_r5_minimal_map_int_data _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 MV USAGE DATA VALUE 0.
       01 WT USAGE DATA OCCURS 3 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KI, MV IN MI
               MOVE MV TO WT(2)
               IF WT(2) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r5-minimal-map-int-data" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r5-minimal-map-int-data: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r5-minimal-map-int-data: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r5-minimal-map-int-data" ~uplc ~md5:"ccda78c39ca2fedca0ab8beb5f96e3f5";
  check_accept_value ~label:"r5-minimal-map-int-data" ~uplc ~arg:(spending_arg d_map_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r5 probe minimal-map-int-data-shared: review r4 B2: as above, through a twice-performed paragraph. BASE returns
   (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 9de1a69d3223cb6c3a29c75b8ed7e434, asserted below). *)
let test_r5_minimal_map_int_data_shared _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 MV USAGE DATA VALUE 0.
       01 WT USAGE DATA OCCURS 3 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM M.
           PERFORM M.
           GOBACK RETURNING L.
       M.
           PERFORM VARYING KI, MV IN MI
               MOVE MV TO WT(2)
               IF WT(2) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r5-minimal-map-int-data-shared" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r5-minimal-map-int-data-shared: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r5-minimal-map-int-data-shared: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r5-minimal-map-int-data-shared" ~uplc ~md5:"9de1a69d3223cb6c3a29c75b8ed7e434";
  check_accept_value ~label:"r5-minimal-map-int-data-shared" ~uplc ~arg:(spending_arg d_map_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r5 probe minimal-map-int-data-pic9: review r4 B2 control: PIC 9 spelling of the shadowed declaration. BASE returns
   (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5 ccda78c39ca2fedca0ab8beb5f96e3f5, asserted below). *)
let test_r5_minimal_map_int_data_pic9 _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 MV PIC 9(3) VALUE 0.
       01 WT USAGE DATA OCCURS 3 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KI, MV IN MI
               MOVE MV TO WT(2)
               IF WT(2) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r5-minimal-map-int-data-pic9" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r5-minimal-map-int-data-pic9: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r5-minimal-map-int-data-pic9: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r5-minimal-map-int-data-pic9" ~uplc ~md5:"ccda78c39ca2fedca0ab8beb5f96e3f5";
  check_accept_value ~label:"r5-minimal-map-int-data-pic9" ~uplc ~arg:(spending_arg d_map_int)
    ~want:"(program 1.1.0 (con integer 1))"

(* ---------- Lane 76 r6: review-r5 B1/B2/B3/N1 as cells ---------- *)

(* Datum with an empty DATUM scalar (minimal binding probes). *)
let d_empty = "Constr 0 []"

(* Datum whose DATUM is an integer map plus a DATA scalar (qualified
   fallback probe: MI MAP-OF BYTESTRING TO INTEGER, MV USAGE DATA). *)
let d_map_int_i0 = "Constr 0 [Map [(B #6b, I 42)], I 0]"

(* Lane 76 r6 probe minimal-accumulator-data-after: review r5 B1: a loop
   accumulator override holding the declared DATA item's storage is Data,
   so the group MOVE keeps the BASE CBL-85 refusal at 18:12. *)
let test_r6_accumulator_data_after _ =
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. MINIMAL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV USAGE DATA VALUE 0.
       01 I PIC 9 VALUE 0.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1
               MOVE FUNCTION I-DATA(42) TO MV
           END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT MINIMAL.
|} in
  check_refusal ~label:"r6-accumulator-data-after" ~source:src
    ~needle:"MOVE MV TO GD" ~group:"GD" ~budget:None

(* Lane 76 r6 probe minimal-counter-data: review r5 B2: a VARYING counter
   shadowing a DATA declaration is a native integer, so the DATA-table
   store takes BASE's wrapper. BASE returns
   (program 1.1.0 (con integer 1)); HEAD same, byte-identical UPLC (md5
   a831cadc870112bfaa6da42b5a4cd53d, BASE-provenanced pin asserted below). *)
let test_r6_counter_data _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. MINIMAL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV USAGE DATA VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING MV FROM 1 BY 1 UNTIL MV > 1
               MOVE MV TO WT(1)
               IF WT(1) = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT MINIMAL.
|} in
  let uplc =
    match fork_compile ~label:"r6-counter-data" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r6-counter-data: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r6-counter-data: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r6-counter-data" ~uplc ~md5:"f3e104d03ec01d6a418dc6809ba6a4df";
  check_accept_value ~label:"r6-counter-data" ~uplc ~arg:(spending_arg d_empty)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r7 probe b1-ws-data-init: review r6 B1: a WS USAGE DATA
   item holding a native integer (VALUE 42) stores with the integer
   wrapper — the reaching write is the VALUE initialisation, Int —
   so this compiles and returns (program 1.1.0 (con integer 1)).
   BASE faults here (mkCons of a raw Data int); this is the B1
   repair. *)
let test_r7_b1_ws_data_init _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV USAGE DATA VALUE 42.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE MV TO WT(1).
           IF WT(1) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT PROBE.
|} in
  let uplc =
    match fork_compile ~label:"r7-b1-ws-data-init" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r7-b1-ws-data-init: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r7-b1-ws-data-init: child failed: " ^ msg)
  in
  check_accept_value ~label:"r7-b1-ws-data-init" ~uplc ~arg:(spending_arg d_empty)
    ~want:one

(* Lane 76 r7 probe b2-counter-written-data-group: review r6 B2: a
   VARYING counter rebound to raw Data inside the body (MOVE
   FUNCTION I-DATA(42) TO MV) is Data at the reaching write, so the
   group MOVE keeps the BASE CBL-85 refusal at 16:16. r6 HEAD lost
   this refusal (counter install Int won); r7 restores it. *)
let test_r7_b2_counter_written_data_group _ =
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. MINIMAL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV USAGE DATA VALUE 0.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING MV FROM 1 BY 1 UNTIL MV > 1
               MOVE FUNCTION I-DATA(42) TO MV
               MOVE MV TO GD
               GOBACK RETURNING GA
           END-PERFORM.
           GOBACK RETURNING GA.
       END CONTRACT MINIMAL.
|} in
  check_refusal ~label:"r7-b2-counter-written-data-group" ~source:src
    ~needle:"MOVE MV TO GD" ~group:"GD" ~budget:None

(* Lane 76 r8 probe r8-b1-if-both-set: review r7 B1: SET invalidates
   its 88 parent in BOTH IF arms, so the reaching fact after the
   join is Unknown (main's behaviour) — the stale pre-IF Data fact
   no longer resurrects. MV still holds I-DATA(42) at the store,
   WT(1) = 1, returns 1. *)
let test_r8_b1_if_both_set _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV USAGE DATA VALUE 0.
          88 FLAG VALUE 1.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(42) TO MV.
           IF 1 = 1 SET FLAG TO TRUE ELSE SET FLAG TO TRUE END-IF.
           MOVE MV TO WT(1).
           IF WT(1) = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r8-b1-if-both-set" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r8-b1-if-both-set: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r8-b1-if-both-set: child failed: " ^ msg)
  in
  check_accept_value ~label:"r8-b1-if-both-set" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:one;
  check_accept_value ~label:"r8-b1-if-both-set-b0"
    ~uplc:(compile (Some 0)) ~arg:(spending_arg d_mm) ~want:one

(* Lane 76 r8 probe r8-b1-if-both-call-group-ok: review r7 B1
   CALL twin (a listed false CBL-85): CALL RETURNING invalidates MV
   in both arms, so MV is Unknown after the join — main's
   behaviour compiles the group MOVE and returns GA = 7, as BASE
   does. *)
let test_r8_b1_if_both_call_group_ok _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(2) VALUE 0.
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(42) TO MV.
           IF 1 = 1
               CALL "data-equals" USING MM MM RETURNING MV
           ELSE
               CALL "data-equals" USING MM MM RETURNING MV
           END-IF.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match
      fork_compile ~label:"r8-b1-if-both-call-group-ok" ~source:src ~budget
    with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r8-b1-if-both-call-group-ok: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r8-b1-if-both-call-group-ok: child failed: " ^ msg)
  in
  check_accept_value ~label:"r8-b1-if-both-call-group-ok"
    ~uplc:(compile None) ~arg:(spending_arg d_mm)
    ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r8-b1-if-both-call-group-ok-b0"
    ~uplc:(compile (Some 0)) ~arg:(spending_arg d_mm)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r8 probe r8-b2-perform: review r7 B2: the performed
   paragraph overwrites MV with native 42, so the caller's stale
   Data fact must not survive the PERFORM — MV is Unknown after
   the call, the store takes main's behaviour and returns 1. *)
let test_r8_b2_perform _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV USAGE DATA VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(42) TO MV.
           PERFORM REWRITE.
           MOVE MV TO WT(1).
           IF WT(1) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       REWRITE.
           MOVE 42 TO MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r8-b2-perform" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r8-b2-perform: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r8-b2-perform: child failed: " ^ msg)
  in
  check_accept_value ~label:"r8-b2-perform" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:one;
  check_accept_value ~label:"r8-b2-perform-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:one

(* Lane 76 r8 probe r8-b2-perform-thru: review r7 B2 THRU twin. *)
let test_r8_b2_perform_thru _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV USAGE DATA VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(42) TO MV.
           PERFORM REWRITE THRU DONE.
           MOVE MV TO WT(1).
           IF WT(1) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       REWRITE.
           MOVE 41 TO MV.
       DONE.
           MOVE 42 TO MV.
       END CONTRACT PROBE.
|} in
  let uplc =
    match fork_compile ~label:"r8-b2-perform-thru" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r8-b2-perform-thru: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r8-b2-perform-thru: child failed: " ^ msg)
  in
  check_accept_value ~label:"r8-b2-perform-thru" ~uplc
    ~arg:(spending_arg d_mm) ~want:one

(* Lane 76 r8 probe r8-b2-perform-nested: review r7 B2 nested
   twin (transitive may-write through OUTER-PARA into REWRITE),
   over the shared (b0) path. *)
let test_r8_b2_perform_nested _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV USAGE DATA VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(42) TO MV.
           PERFORM OUTER-PARA.
           MOVE MV TO WT(1).
           IF WT(1) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       OUTER-PARA.
           PERFORM REWRITE.
       REWRITE.
           MOVE 42 TO MV.
       END CONTRACT PROBE.
|} in
  let uplc =
    match
      fork_compile ~label:"r8-b2-perform-nested" ~source:src
        ~budget:(Some 0)
    with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r8-b2-perform-nested: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r8-b2-perform-nested: child failed: " ^ msg)
  in
  check_accept_value ~label:"r8-b2-perform-nested" ~uplc
    ~arg:(spending_arg d_mm) ~want:one

(* Lane 76 r8 probe r8-b2-perform-group-ok: review r7 B2
   (a listed false CBL-85): MV (PIC 9) is Unknown after the PERFORM,
   so main's behaviour compiles the group MOVE and returns GA = 7,
   as BASE does. *)
let test_r8_b2_perform_group_ok _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(2) VALUE 0.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(42) TO MV.
           PERFORM REWRITE.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       REWRITE.
           MOVE 42 TO MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match
      fork_compile ~label:"r8-b2-perform-group-ok" ~source:src ~budget
    with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r8-b2-perform-group-ok: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r8-b2-perform-group-ok: child failed: " ^ msg)
  in
  check_accept_value ~label:"r8-b2-perform-group-ok" ~uplc:(compile None)
    ~arg:(spending_arg d_mm)
    ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r8-b2-perform-group-ok-b0"
    ~uplc:(compile (Some 0)) ~arg:(spending_arg d_mm)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r8 probe r8-b3-tail-write-times: review r7 B3: the loop
   rest chain (MOVE 42 TO MV) lowers before the body; its Int fact
   must survive the post-body restore, so the store takes main's
   behaviour and WT(1) holds I 42. *)
let test_r8_b3_tail_write_times _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV USAGE DATA VALUE "abc".
       01 WT USAGE DATA OCCURS 1 TIMES.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE "abc" TO MV.
           IF 1 = 1
               PERFORM 1 TIMES
                   CONTINUE
               END-PERFORM
               MOVE 42 TO MV
           END-IF.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match
      fork_compile ~label:"r8-b3-tail-write-times" ~source:src ~budget
    with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r8-b3-tail-write-times: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r8-b3-tail-write-times: child failed: " ^ msg)
  in
  check_accept_value ~label:"r8-b3-tail-write-times" ~uplc:(compile None)
    ~arg:(spending_arg d_empty)
    ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r8-b3-tail-write-times-b0"
    ~uplc:(compile (Some 0)) ~arg:(spending_arg d_empty)
    ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r8 probe r8-b3-tail-write-varying: review r7 B3 VARYING
   twin (the same rest-erasure shape through the VARYING spine). *)
let test_r8_b3_tail_write_varying _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV USAGE DATA VALUE "abc".
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 L PIC 9 VALUE 0.
       01 I PIC 9 VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE "abc" TO MV.
           IF 1 = 1
               PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1
                   MOVE 1 TO L
               END-PERFORM
               MOVE 42 TO MV
           END-IF.
           MOVE MV TO WT(1).
           IF WT(1) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT PROBE.
|} in
  let uplc =
    match
      fork_compile ~label:"r8-b3-tail-write-varying" ~source:src
        ~budget:None
    with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r8-b3-tail-write-varying: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r8-b3-tail-write-varying: child failed: " ^ msg)
  in
  check_accept_value ~label:"r8-b3-tail-write-varying" ~uplc
    ~arg:(spending_arg d_empty) ~want:one

(* Lane 76 r8 probe r8-b3-tail-write-times-group-ok: review r7
   B3 (a listed false CBL-85): MV is Int after the rest write
   (native 42, the reaching proof), so main's behaviour compiles
   the group MOVE and returns GA = 7, as BASE does. *)
let test_r8_b3_tail_write_times_group_ok _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 L PIC 9 VALUE 0.
       01 I PIC 9 VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           IF 1 = 1
               PERFORM 1 TIMES
                   MOVE 1 TO I
               END-PERFORM
               MOVE 42 TO MV
           END-IF.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match
      fork_compile ~label:"r8-b3-tail-write-times-group-ok" ~source:src
        ~budget
    with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure
          ("r8-b3-tail-write-times-group-ok: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure
          ("r8-b3-tail-write-times-group-ok: child failed: " ^ msg)
  in
  check_accept_value ~label:"r8-b3-tail-write-times-group-ok"
    ~uplc:(compile None) ~arg:(spending_arg d_empty)
    ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r8-b3-tail-write-times-group-ok-b0"
    ~uplc:(compile (Some 0)) ~arg:(spending_arg d_empty)
    ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r8 probe r8-b4-counter-from-data: review r7 B4: the body
   overwrites the VARYING counter, so the counter (and the store fed
   by it) is Unknown in later iterations — main's behaviour wraps
   the native 43 and returns Data (I 43), as BASE does. *)
let test_r8_b4_counter_from_data _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV USAGE DATA VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 J PIC 9 VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING MV FROM FUNCTION I-DATA(1) BY 1
               UNTIL J > 1
               IF J = 1 MOVE MV TO WT(1) END-IF
               MOVE 42 TO MV
               ADD 1 TO J
           END-PERFORM.
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match
      fork_compile ~label:"r8-b4-counter-from-data" ~source:src ~budget
    with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r8-b4-counter-from-data: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r8-b4-counter-from-data: child failed: " ^ msg)
  in
  check_accept_value ~label:"r8-b4-counter-from-data" ~uplc:(compile None)
    ~arg:(spending_arg d_empty)
    ~want:"(program 1.1.0 (con data (I 43)))";
  check_accept_value ~label:"r8-b4-counter-from-data-b0"
    ~uplc:(compile (Some 0)) ~arg:(spending_arg d_empty)
    ~want:"(program 1.1.0 (con data (I 43)))"

(* Lane 76 r8 probe r8-b5-alias-whole: review r7 B5: the whole
   REDEFINES window reads the base (native 42), not the alias's own
   PIC X initializer — the store takes the integer wrapper and
   returns 1. *)
let test_r8_b5_alias_whole _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(2) VALUE 42.
       01 AV REDEFINES MV PIC X(2).
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE AV TO WT(1).
           IF WT(1) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r8-b5-alias-whole" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r8-b5-alias-whole: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r8-b5-alias-whole: child failed: " ^ msg)
  in
  check_accept_value ~label:"r8-b5-alias-whole" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:one;
  check_accept_value ~label:"r8-b5-alias-whole-b0"
    ~uplc:(compile (Some 0)) ~arg:(spending_arg d_mm) ~want:one

(* Lane 76 r8 probe r8-b5-alias-partial: review r7 B5 partial
   twin (LO window of a group alias reads the native integer 34). *)
let test_r8_b5_alias_partial _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 1234.
       01 AV REDEFINES MV.
          05 HI PIC X(2).
          05 LO PIC X(2).
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE LO TO WT(1).
           IF WT(1) = 34 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT PROBE.
|} in
  let uplc =
    match
      fork_compile ~label:"r8-b5-alias-partial" ~source:src ~budget:None
    with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r8-b5-alias-partial: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r8-b5-alias-partial: child failed: " ^ msg)
  in
  check_accept_value ~label:"r8-b5-alias-partial" ~uplc
    ~arg:(spending_arg d_mm) ~want:one

(* Lane 76 r8 probe r8-b6-process-isolation: review r7 B6: the
   reaching cell lived in the singleton empty_context, so compiling
   prime (MV PIC X(3)) before target (SELECT MV ...) in one process
   leaked MV=Bytes into the second compilation (bData around Data).
   The cell is now fresh per compilation: the sequential in-process
   compile matches a fresh (forked) compile, and the target returns
   the raw SELECT Data. *)
let test_r8_b6_process_isolation _ =
  require_pluc ();
  let prime = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. MINTING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC X(3) VALUE "abc".
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           GOBACK RETURNING 1.
       END CONTRACT PROBE.
|} in
  let target = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. MINTING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-SCRIPT-CONTROL.
           SELECT MV ASSIGN TO SCRIPT-HASH
             "abababababababababababababababababababababcafe5011550100".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let _prime_uplc = compile_source ~label:"r8-b6-prime" ~source:prime
    Opt.default in
  let seq_uplc =
    compile_source ~label:"r8-b6-target-seq" ~source:target Opt.default
  in
  let fresh_uplc =
    match
      fork_compile ~label:"r8-b6-target-fresh" ~source:target ~budget:None
    with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r8-b6-process-isolation: fresh refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r8-b6-process-isolation: child failed: " ^ msg)
  in
  assert_equal ~msg:"r8-b6-process-isolation: sequential UPLC = fresh UPLC"
    fresh_uplc seq_uplc;
  check_accept_value ~label:"r8-b6-target-value" ~uplc:seq_uplc
    ~arg:minting_arg
    ~want:
      "(program 1.1.0 (con data (B \
       #abababababababababababababababababababababcafe5011550100)))"

(* Lane 76 r6 probe qualified-fallback: review r5 B3: a qualified source
   whose resolution drops the qualifier reads the INTEGER MAP binder, a
   native integer, so the DATA-table store takes BASE's wrapper. BASE
   returns (program 1.1.0 (con integer 1)); HEAD same, byte-identical
   UPLC (md5 ccda78c39ca2fedca0ab8beb5f96e3f5, BASE-provenanced pin
   asserted below). *)
let test_r6_qualified_fallback _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 WT USAGE DATA OCCURS 3 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MI MAP-OF BYTESTRING TO INTEGER.
             15 MV USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KI, MV IN MI
               MOVE MV OF BOGUS TO WT(2)
               IF WT(2) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r6-qualified-fallback" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r6-qualified-fallback: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r6-qualified-fallback: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r6-qualified-fallback" ~uplc ~md5:"ccda78c39ca2fedca0ab8beb5f96e3f5";
  check_accept_value ~label:"r6-qualified-fallback" ~uplc ~arg:(spending_arg d_map_int_i0)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r6 probe occurs-element-bytes: review r5 N1: the stored term
   is the raw array Data read, so HEAD stores it raw. BASE faults
   (Expected integer constant); HEAD returns
   (program 1.1.0 (con integer 1)): an ITEM B repair, HEAD-only pin. *)
let test_r6_occurs_element_bytes _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XCIC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 MV PIC X(3) VALUE "aaa".
       01 WT USAGE DATA OCCURS 3 TIMES.
       01 XT PIC X(3) OCCURS 2 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE "aaa" TO XT(1).
           MOVE XT(1) TO WT(2).
           IF WT(2) = "aaa" MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XCIC.
|} in
  let uplc =
    match fork_compile ~label:"r6-occurs-element-bytes" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r6-occurs-element-bytes: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r6-occurs-element-bytes: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r6-occurs-element-bytes" ~uplc ~md5:"bf8e1b2f7c9efeb0dccb226b9718dbd0";
  check_accept_value ~label:"r6-occurs-element-bytes" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r6 probe occurs-picx-numeric-init: review r5 N1: as above, the
   raw array Data read stores raw. BASE faults (Expected integer
   constant); HEAD returns (program 1.1.0 (con integer 1)): an ITEM B
   repair, HEAD-only pin. *)
let test_r6_occurs_picx_numeric_init _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XCIC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 MV PIC X(3) VALUE "aaa".
       01 WT USAGE DATA OCCURS 3 TIMES.
       01 XT PIC X(3) OCCURS 2 TIMES VALUE 123.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE XT(1) TO WT(2).
           IF WT(2) = 123 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XCIC.
|} in
  let uplc =
    match fork_compile ~label:"r6-occurs-picx-numeric-init" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r6-occurs-picx-numeric-init: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r6-occurs-picx-numeric-init: child failed: " ^ msg)
  in
  check_accept_hash ~label:"r6-occurs-picx-numeric-init" ~uplc ~md5:"af809b3a3b2f28e1af750c61bd2dc9e9";
  check_accept_value ~label:"r6-occurs-picx-numeric-init" ~uplc ~arg:(spending_arg d_mapd)
    ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r6 probe occurs-picx-fn-numeric: review r5 N1: the LENGTH
   write into the PIC X element already faults on both sides; the later
   raw array read into the DATA table keeps the identical fault. Both
   sides fault with Type mismatch: Expected bytestring constant. *)
let test_r6_occurs_picx_fn_numeric _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. XCIC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 MV PIC X(3) VALUE "aaa".
       01 WT USAGE DATA OCCURS 3 TIMES.
       01 XT PIC X(3) OCCURS 2 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION LENGTH-BYTESTRING("aaa") TO XT(1).
           MOVE XT(1) TO WT(2).
           IF WT(2) = 3 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XCIC.
|} in
  let uplc =
    match fork_compile ~label:"r6-occurs-picx-fn-numeric" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r6-occurs-picx-fn-numeric: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r6-occurs-picx-fn-numeric: child failed: " ^ msg)
  in
  check_fault ~label:"r6-occurs-picx-fn-numeric" ~uplc ~arg:(spending_arg d_mapd)
    ~head:"Type mismatch: Expected bytestring constant"

(* Lane 76 r6 probe subscript-map-shadow: the subscripted read through a
   MAP binder shadowing a DATA table faults identically on both sides;
   HEAD stores the faulting array Data read raw, so UPLC bytes differ by
   the unreachable store wrap only. Both sides fault with Type mismatch:
   Expected list constant. *)
let test_r6_subscript_map_shadow _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 WT USAGE DATA OCCURS 3 TIMES.
       01 MV USAGE DATA OCCURS 1 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KI, MV IN MI
               MOVE MV(1) TO WT(2)
               IF WT(2) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
|} in
  let uplc =
    match fork_compile ~label:"r6-subscript-map-shadow" ~source:src ~budget:None with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("r6-subscript-map-shadow: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r6-subscript-map-shadow: child failed: " ^ msg)
  in
  check_fault ~label:"r6-subscript-map-shadow" ~uplc ~arg:(spending_arg d_map_int)
    ~head:"Type mismatch: Expected list constant"
(* Lane 76 r9 probe r9-b1-search-performed-table: review r8 B1 minimal, single performed SEARCH ALL over INDEXED BY IX: the performed paragraph binds the declared index to native 1, so the caller fact is Unknown and the consumer takes main behaviour, exactly as BASE. *)
let test_r9_b1_search_performed_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY IX.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO IX.
           PERFORM P.
           MOVE IX TO WT(1).
           GOBACK RETURNING WT(1).
       P.
           SEARCH ALL TAB WHEN IX = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-performed-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-performed-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-performed-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-performed-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r9-b1-search-performed-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"


(* Lane 76 r9 probe r9-b1-search-performed-group: review r8 B1 minimal, single performed SEARCH ALL over INDEXED BY IX: the performed paragraph binds the declared index to native 1, so the caller fact is Unknown and the consumer takes main behaviour, exactly as BASE. *)
let test_r9_b1_search_performed_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY IX.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO IX.
           PERFORM P.
           MOVE IX TO GD.
           GOBACK RETURNING GA.
       P.
           SEARCH ALL TAB WHEN IX = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-performed-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-performed-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-performed-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-performed-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r9-b1-search-performed-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"


(* Lane 76 r9 probe r9-b1-search-performed-direct: review r8 B1 minimal, single performed SEARCH ALL over INDEXED BY IX: the performed paragraph binds the declared index to native 1, so the caller fact is Unknown and the consumer takes main behaviour, exactly as BASE. *)
let test_r9_b1_search_performed_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY IX.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO IX.
           PERFORM P.
           GOBACK RETURNING IX.
       P.
           SEARCH ALL TAB WHEN IX = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-performed-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-performed-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-performed-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-performed-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r9-b1-search-performed-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"


(* Lane 76 r9 probe r9-b1-search-twice-table: review r8 B1 minimal, two performed SEARCH ALL calls: same native-1 index reaches the consumer on both sides. *)
let test_r9_b1_search_twice_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY IX.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO IX.
           PERFORM P.
           PERFORM P.
           MOVE IX TO WT(1).
           GOBACK RETURNING WT(1).
       P.
           SEARCH ALL TAB WHEN IX = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-twice-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-twice-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-twice-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-twice-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"


(* Lane 76 r9 probe r9-b1-search-twice-group: review r8 B1 minimal, two performed SEARCH ALL calls: same native-1 index reaches the consumer on both sides. *)
let test_r9_b1_search_twice_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY IX.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO IX.
           PERFORM P.
           PERFORM P.
           MOVE IX TO GD.
           GOBACK RETURNING GA.
       P.
           SEARCH ALL TAB WHEN IX = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-twice-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-twice-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-twice-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-twice-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"


(* Lane 76 r9 probe r9-b1-search-twice-direct: review r8 B1 minimal, two performed SEARCH ALL calls: same native-1 index reaches the consumer on both sides. *)
let test_r9_b1_search_twice_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY IX.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO IX.
           PERFORM P.
           PERFORM P.
           GOBACK RETURNING IX.
       P.
           SEARCH ALL TAB WHEN IX = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-twice-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-twice-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-twice-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-twice-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"


(* Lane 76 r9 probe r9-b1-search-ix-para-table: review r8 more para/IX SEARCH ALL (declared INDEXED BY index): performed binds native 1; consumer equals BASE. *)
let test_r9_b1_search_ix_para_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 NEEDLE PIC X VALUE "a".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY IX.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO IX.
           PERFORM P.
           MOVE IX TO MV.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       P.
           SEARCH ALL TAB AT END CONTINUE WHEN IX = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-ix-para-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-ix-para-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-ix-para-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-ix-para-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r9-b1-search-ix-para-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"


(* Lane 76 r9 probe r9-b1-search-ix-para-group: review r8 more para/IX SEARCH ALL (declared INDEXED BY index): performed binds native 1; consumer equals BASE. *)
let test_r9_b1_search_ix_para_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 NEEDLE PIC X VALUE "a".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY IX.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO IX.
           PERFORM P.
           MOVE IX TO MV.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       P.
           SEARCH ALL TAB AT END CONTINUE WHEN IX = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-ix-para-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-ix-para-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-ix-para-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-ix-para-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r9-b1-search-ix-para-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"


(* Lane 76 r9 probe r9-b1-search-ix-para-direct: review r8 more para/IX SEARCH ALL (declared INDEXED BY index): performed binds native 1; consumer equals BASE. *)
let test_r9_b1_search_ix_para_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 NEEDLE PIC X VALUE "a".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY IX.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO IX.
           PERFORM P.
           MOVE IX TO MV.
           GOBACK RETURNING MV.
       P.
           SEARCH ALL TAB AT END CONTINUE WHEN IX = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-ix-para-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-ix-para-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-ix-para-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-ix-para-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r9-b1-search-ix-para-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"


(* Lane 76 r9 probe r9-b1-search-ix-thru-table: review r8 more thru/IX SEARCH ALL (declared INDEXED BY index): performed or THRU-middle binds native 1; consumer equals BASE. *)
let test_r9_b1_search_ix_thru_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 NEEDLE PIC X VALUE "a".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY IX.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO IX.
           PERFORM P THRU Q.
           MOVE IX TO MV.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       P.
           CONTINUE.
       MID.
           SEARCH ALL TAB AT END CONTINUE WHEN IX = 1 CONTINUE END-SEARCH.
       Q.
           CONTINUE.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-ix-thru-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-ix-thru-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-ix-thru-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-ix-thru-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r9-b1-search-ix-thru-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"


(* Lane 76 r9 probe r9-b1-search-ix-thru-group: review r8 more thru/IX SEARCH ALL (declared INDEXED BY index): performed or THRU-middle binds native 1; consumer equals BASE. *)
let test_r9_b1_search_ix_thru_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 NEEDLE PIC X VALUE "a".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY IX.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO IX.
           PERFORM P THRU Q.
           MOVE IX TO MV.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       P.
           CONTINUE.
       MID.
           SEARCH ALL TAB AT END CONTINUE WHEN IX = 1 CONTINUE END-SEARCH.
       Q.
           CONTINUE.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-ix-thru-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-ix-thru-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-ix-thru-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-ix-thru-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r9-b1-search-ix-thru-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"


(* Lane 76 r9 probe r9-b1-search-ix-thru-direct: review r8 more thru/IX SEARCH ALL (declared INDEXED BY index): performed or THRU-middle binds native 1; consumer equals BASE. *)
let test_r9_b1_search_ix_thru_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 NEEDLE PIC X VALUE "a".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY IX.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO IX.
           PERFORM P THRU Q.
           MOVE IX TO MV.
           GOBACK RETURNING MV.
       P.
           CONTINUE.
       MID.
           SEARCH ALL TAB AT END CONTINUE WHEN IX = 1 CONTINUE END-SEARCH.
       Q.
           CONTINUE.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-ix-thru-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-ix-thru-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-ix-thru-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-ix-thru-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r9-b1-search-ix-thru-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"


(* Lane 76 r9 probe r9-b1-search-mv-para-table: review r8 more para/MV SEARCH ALL (PIC-declared index): performed binds native 1; consumer equals BASE. *)
let test_r9_b1_search_mv_para_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 NEEDLE PIC X VALUE "a".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM P.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       P.
           SEARCH ALL TAB AT END CONTINUE WHEN MV = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-mv-para-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-mv-para-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-mv-para-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-mv-para-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r9-b1-search-mv-para-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"


(* Lane 76 r9 probe r9-b1-search-mv-para-group: review r8 more para/MV SEARCH ALL (PIC-declared index): performed binds native 1; consumer equals BASE. *)
let test_r9_b1_search_mv_para_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 NEEDLE PIC X VALUE "a".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM P.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       P.
           SEARCH ALL TAB AT END CONTINUE WHEN MV = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-mv-para-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-mv-para-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-mv-para-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-mv-para-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r9-b1-search-mv-para-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"


(* Lane 76 r9 probe r9-b1-search-mv-para-direct: review r8 more para/MV SEARCH ALL (PIC-declared index): performed binds native 1; consumer equals BASE. *)
let test_r9_b1_search_mv_para_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 NEEDLE PIC X VALUE "a".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM P.
           GOBACK RETURNING MV.
       P.
           SEARCH ALL TAB AT END CONTINUE WHEN MV = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-mv-para-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-mv-para-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-mv-para-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-mv-para-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r9-b1-search-mv-para-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"


(* Lane 76 r9 probe r9-b1-search-mv-thru-table: review r8 more thru/MV SEARCH ALL (PIC-declared index): performed or THRU-middle binds native 1; consumer equals BASE. *)
let test_r9_b1_search_mv_thru_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 NEEDLE PIC X VALUE "a".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM P THRU Q.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       P.
           CONTINUE.
       MID.
           SEARCH ALL TAB AT END CONTINUE WHEN MV = 1 CONTINUE END-SEARCH.
       Q.
           CONTINUE.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-mv-thru-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-mv-thru-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-mv-thru-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-mv-thru-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r9-b1-search-mv-thru-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"


(* Lane 76 r9 probe r9-b1-search-mv-thru-group: review r8 more thru/MV SEARCH ALL (PIC-declared index): performed or THRU-middle binds native 1; consumer equals BASE. *)
let test_r9_b1_search_mv_thru_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 NEEDLE PIC X VALUE "a".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM P THRU Q.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       P.
           CONTINUE.
       MID.
           SEARCH ALL TAB AT END CONTINUE WHEN MV = 1 CONTINUE END-SEARCH.
       Q.
           CONTINUE.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-mv-thru-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-mv-thru-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-mv-thru-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-mv-thru-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r9-b1-search-mv-thru-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"


(* Lane 76 r9 probe r9-b1-search-mv-thru-direct: review r8 more thru/MV SEARCH ALL (PIC-declared index): performed or THRU-middle binds native 1; consumer equals BASE. *)
let test_r9_b1_search_mv_thru_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 NEEDLE PIC X VALUE "a".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM P THRU Q.
           GOBACK RETURNING MV.
       P.
           CONTINUE.
       MID.
           SEARCH ALL TAB AT END CONTINUE WHEN MV = 1 CONTINUE END-SEARCH.
       Q.
           CONTINUE.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-mv-thru-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-mv-thru-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-mv-thru-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-b1-search-mv-thru-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r9-b1-search-mv-thru-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"


(* Lane 76 r9 probe r9-b1-search-basic-para-group-fault: review r8 more BASIC SEARCH with a Data entry index: the entry-index read faults identically on both sides (no stale-fact refusal). *)
let test_r9_b1_search_basic_para_group_fault _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 NEEDLE PIC X VALUE "a".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY IX.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO IX.
           PERFORM P.
           MOVE IX TO MV.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       P.
           SEARCH  TAB AT END CONTINUE WHEN IX = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-b1-search-basic-para-group-fault" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-b1-search-basic-para-group-fault: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-b1-search-basic-para-group-fault: child failed: " ^ msg)
  in
  check_fault ~label:"r9-b1-search-basic-para-group-fault" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Expected integer constant";
  check_fault ~label:"r9-b1-search-basic-para-group-fault-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Expected integer constant"


(* Lane 76 r9 probe r9-aux-strptr-para-group-fault: r9 STRING/UNSTRING auxiliary write through a performed paragraph: the aux name is invalidated at the call, so HEAD compiles and faults exactly as BASE (the aux read of the Data entry faults) instead of refusing CBL-85. *)
let test_r9_aux_strptr_para_group_fault _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM P.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       P.
           STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-aux-strptr-para-group-fault" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-aux-strptr-para-group-fault: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-aux-strptr-para-group-fault: child failed: " ^ msg)
  in
  check_fault ~label:"r9-aux-strptr-para-group-fault" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Expected integer constant";
  check_fault ~label:"r9-aux-strptr-para-group-fault-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Expected integer constant"


(* Lane 76 r9 probe r9-aux-unsptr-para-group-fault: r9 STRING/UNSTRING auxiliary write through a performed paragraph: the aux name is invalidated at the call, so HEAD compiles and faults exactly as BASE (the aux read of the Data entry faults) instead of refusing CBL-85. *)
let test_r9_aux_unsptr_para_group_fault _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM P.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       P.
           UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-aux-unsptr-para-group-fault" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-aux-unsptr-para-group-fault: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-aux-unsptr-para-group-fault: child failed: " ^ msg)
  in
  check_fault ~label:"r9-aux-unsptr-para-group-fault" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Expected integer constant";
  check_fault ~label:"r9-aux-unsptr-para-group-fault-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Expected integer constant"


(* Lane 76 r9 probe r9-aux-unstal-para-group-fault: r9 STRING/UNSTRING auxiliary write through a performed paragraph: the aux name is invalidated at the call, so HEAD compiles and faults exactly as BASE (the aux read of the Data entry faults) instead of refusing CBL-85. *)
let test_r9_aux_unstal_para_group_fault _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM P.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       P.
           UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-aux-unstal-para-group-fault" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-aux-unstal-para-group-fault: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-aux-unstal-para-group-fault: child failed: " ^ msg)
  in
  check_fault ~label:"r9-aux-unstal-para-group-fault" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Expected integer constant";
  check_fault ~label:"r9-aux-unstal-para-group-fault-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Expected integer constant"


(* Lane 76 r11 probe r9-handler-loop-group-refusal: review r10 B1 revert (r11 full-descent union exit, TIMES handler): refusal withdrawn, HEAD accepts BASE value 7; see lane76_loop_exit_writes *)
let test_r9_handler_loop_group_refusal _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 2 TIMES ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r9-handler-loop-group-refusal" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r9-handler-loop-group-refusal: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r9-handler-loop-group-refusal: child failed: " ^ msg)
  in
  check_accept_value ~label:"r9-handler-loop-group-refusal" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r9-handler-loop-group-refusal-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* ==== Lane 76 r10 cells: review-r9 minimal/ and new/ probes ====
   Every cell pins HEAD == BASE (recheck.jsonl, 459 rows: 393 unchanged,
   66 repaired to BASE, 0 other diffs). Direct twins assert their native
   values; table and group consumers assert BASE's value; the authorized
   TEST BEFORE / TIMES / explicit-EXIT handler and nested-MAP group
   refusals assert CBL-85 with the reaching Data value proven by their
   direct twin (comment cites it).
   Lane 76 r11 amends 31 of these cells: the full-descent union-exit
   fix (review r10 B1) withdraws those repairs, so the cells now pin
   HEAD == BASE directly (table faults, group accepts 7, TIMES group
   accepts 7). The r11 witness cells below do the same for the
   review-r10 blocker/loop-agent/extra probes. *)

let d_map_i42 = "Constr 0 [Map [(I 1, I 42)]]"

(* b0-only may-halt paragraph refusal: assert a refusal containing the
   halting diagnostic (exact text differs from BASE's debug lines). *)
let check_refuses_with ~label ~source ~substr ~budget =
  match fork_compile ~label ~source ~budget with
  | `Ok _ ->
      assert_failure (label ^ ": expected refusal, but compiled clean")
  | `Refused text ->
      assert_bool
        (label ^ ": expected refusal containing " ^ substr ^ ", got: " ^ text)
        (count_sub substr text > 0)
  | `Child_failed msg ->
      assert_failure (label ^ ": child failed: " ^ msg)

(* Lane 76 r10 probe r10-handler-strptr-direct: HEAD == BASE (program 1.1.0 (con integer 2)) *)
let test_r10_handler_strptr_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 X PIC X(4) VALUE "aaaa".
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               ADD 1 TO J NOT ON SIZE ERROR MOVE 1 TO MV END-ADD
               STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING
           END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-strptr-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-strptr-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-strptr-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-strptr-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 2))";
  check_accept_value ~label:"r10-handler-strptr-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 2))"

(* Lane 76 r10 probe r10-handler-strptr-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_handler_strptr_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 X PIC X(4) VALUE "aaaa".
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               ADD 1 TO J NOT ON SIZE ERROR MOVE 1 TO MV END-ADD
               STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING
           END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-strptr-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-strptr-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-strptr-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-strptr-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-handler-strptr-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-handler-strptr-table: HEAD == BASE (program 1.1.0 (con data (I 2))) *)
let test_r10_handler_strptr_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 X PIC X(4) VALUE "aaaa".
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               ADD 1 TO J NOT ON SIZE ERROR MOVE 1 TO MV END-ADD
               STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING
           END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-strptr-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-strptr-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-strptr-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-strptr-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 2)))";
  check_accept_value ~label:"r10-handler-strptr-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 2)))"

(* Lane 76 r10 probe r10-handler-unsptr-direct: HEAD == BASE (program 1.1.0 (con integer 3)) *)
let test_r10_handler_unsptr_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 X PIC X(4) VALUE "aaaa".
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               ADD 1 TO J NOT ON SIZE ERROR MOVE 1 TO MV END-ADD
               UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING
           END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-unsptr-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-unsptr-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-unsptr-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-unsptr-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 3))";
  check_accept_value ~label:"r10-handler-unsptr-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 3))"

(* Lane 76 r10 probe r10-handler-unsptr-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_handler_unsptr_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 X PIC X(4) VALUE "aaaa".
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               ADD 1 TO J NOT ON SIZE ERROR MOVE 1 TO MV END-ADD
               UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING
           END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-unsptr-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-unsptr-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-unsptr-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-unsptr-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-handler-unsptr-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-handler-unsptr-table: HEAD == BASE (program 1.1.0 (con data (I 3))) *)
let test_r10_handler_unsptr_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 X PIC X(4) VALUE "aaaa".
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               ADD 1 TO J NOT ON SIZE ERROR MOVE 1 TO MV END-ADD
               UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING
           END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-unsptr-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-unsptr-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-unsptr-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-unsptr-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 3)))";
  check_accept_value ~label:"r10-handler-unsptr-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 3)))"

(* Lane 76 r10 probe r10-handler-unstal-direct: HEAD == BASE (program 1.1.0 (con integer 2)) *)
let test_r10_handler_unstal_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 X PIC X(4) VALUE "aaaa".
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               ADD 1 TO J NOT ON SIZE ERROR MOVE 1 TO MV END-ADD
               UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING
           END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-unstal-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-unstal-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-unstal-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-unstal-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 2))";
  check_accept_value ~label:"r10-handler-unstal-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 2))"

(* Lane 76 r10 probe r10-handler-unstal-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_handler_unstal_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 X PIC X(4) VALUE "aaaa".
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               ADD 1 TO J NOT ON SIZE ERROR MOVE 1 TO MV END-ADD
               UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING
           END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-unstal-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-unstal-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-unstal-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-unstal-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-handler-unstal-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-handler-unstal-table: HEAD == BASE (program 1.1.0 (con data (I 2))) *)
let test_r10_handler_unstal_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 X PIC X(4) VALUE "aaaa".
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               ADD 1 TO J NOT ON SIZE ERROR MOVE 1 TO MV END-ADD
               UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING
           END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-unstal-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-unstal-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-unstal-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-unstal-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 2)))";
  check_accept_value ~label:"r10-handler-unstal-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 2)))"

(* Lane 76 r10 probe r10-map-after-direct: HEAD == BASE (program 1.1.0 (con data (I 7))) *)
let test_r10_map_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MD MAP-OF INTEGER TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM VARYING MV, VD IN MD CONTINUE END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-map-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-map-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-map-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-map-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_map_i42) ~want:"(program 1.1.0 (con data (I 7)))";
  check_accept_value ~label:"r10-map-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_map_i42) ~want:"(program 1.1.0 (con data (I 7)))"

(* Lane 76 r11 probe r10-map-after-group: review r10 B1 revert (r11 full-descent union exit): authorized refusal withdrawn, HEAD accepts BASE value 7; see lane76_loop_exit_writes *)
let test_r10_map_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MD MAP-OF INTEGER TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM VARYING MV, VD IN MD CONTINUE END-PERFORM END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-map-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-map-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-map-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-map-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_map_i42) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-map-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_map_i42) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r10-map-after-table: review r10 B1 revert (r11 full-descent union exit): repair withdrawn, HEAD faults exactly like BASE; see lane76_loop_exit_writes *)
let test_r10_map_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MD MAP-OF INTEGER TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM VARYING MV, VD IN MD CONTINUE END-PERFORM END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-map-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-map-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-map-after-table: child failed: " ^ msg)
  in
  check_fault ~label:"r10-map-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_map_i42) ~head:"Type mismatch: Expected integer constant";
  check_fault ~label:"r10-map-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_map_i42) ~head:"Type mismatch: Expected integer constant"

(* Lane 76 r10 probe r10-map-times-direct: HEAD == BASE (program 1.1.0 (con data (I 7))) *)
let test_r10_map_times_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MD MAP-OF INTEGER TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM VARYING MV, VD IN MD CONTINUE END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-map-times-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-map-times-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-map-times-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-map-times-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_map_i42) ~want:"(program 1.1.0 (con data (I 7)))";
  check_accept_value ~label:"r10-map-times-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_map_i42) ~want:"(program 1.1.0 (con data (I 7)))"

(* Lane 76 r11 probe r10-map-times-group: review r10 B1 revert (r11 full-descent union exit): authorized refusal withdrawn, HEAD accepts BASE value 7; see lane76_loop_exit_writes *)
let test_r10_map_times_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MD MAP-OF INTEGER TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM VARYING MV, VD IN MD CONTINUE END-PERFORM END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-map-times-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-map-times-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-map-times-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-map-times-group" ~uplc:(compile None)
    ~arg:(spending_arg d_map_i42) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-map-times-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_map_i42) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r10-map-times-table: review r10 B1 revert (r11 full-descent union exit): repair withdrawn, HEAD faults exactly like BASE; see lane76_loop_exit_writes *)
let test_r10_map_times_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MD MAP-OF INTEGER TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM VARYING MV, VD IN MD CONTINUE END-PERFORM END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-map-times-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-map-times-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-map-times-table: child failed: " ^ msg)
  in
  check_fault ~label:"r10-map-times-table" ~uplc:(compile None)
    ~arg:(spending_arg d_map_i42) ~head:"Type mismatch: Expected integer constant";
  check_fault ~label:"r10-map-times-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_map_i42) ~head:"Type mismatch: Expected integer constant"

(* Lane 76 r10 probe r10-map-vary-after-direct: HEAD == BASE (program 1.1.0 (con data (I 7))) *)
let test_r10_map_vary_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MD MAP-OF INTEGER TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 PERFORM VARYING MV, VD IN MD CONTINUE END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-map-vary-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-map-vary-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-map-vary-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-map-vary-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_map_i42) ~want:"(program 1.1.0 (con data (I 7)))";
  check_accept_value ~label:"r10-map-vary-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_map_i42) ~want:"(program 1.1.0 (con data (I 7)))"

(* Lane 76 r11 probe r10-map-vary-after-group: review r10 B1 revert (r11 full-descent union exit): authorized refusal withdrawn, HEAD accepts BASE value 7; see lane76_loop_exit_writes *)
let test_r10_map_vary_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MD MAP-OF INTEGER TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 PERFORM VARYING MV, VD IN MD CONTINUE END-PERFORM END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-map-vary-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-map-vary-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-map-vary-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-map-vary-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_map_i42) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-map-vary-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_map_i42) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r10-map-vary-after-table: review r10 B1 revert (r11 full-descent union exit): repair withdrawn, HEAD faults exactly like BASE; see lane76_loop_exit_writes *)
let test_r10_map_vary_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MD MAP-OF INTEGER TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 PERFORM VARYING MV, VD IN MD CONTINUE END-PERFORM END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-map-vary-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-map-vary-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-map-vary-after-table: child failed: " ^ msg)
  in
  check_fault ~label:"r10-map-vary-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_map_i42) ~head:"Type mismatch: Expected integer constant";
  check_fault ~label:"r10-map-vary-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_map_i42) ~head:"Type mismatch: Expected integer constant"

(* Lane 76 r10 probe r10-minimal-direct: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r10_minimal_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD
           END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-minimal-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-minimal-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-minimal-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-minimal-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r10-minimal-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r10 probe r10-minimal-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_minimal_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD
           END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-minimal-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-minimal-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-minimal-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-minimal-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-minimal-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-minimal-table: HEAD == BASE (program 1.1.0 (con data (I 42))) *)
let test_r10_minimal_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD
           END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-minimal-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-minimal-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-minimal-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-minimal-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r10-minimal-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r10 probe r10-comphandler-after-direct: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r10_comphandler_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 COMPUTE J = 1 NOT ON SIZE ERROR MOVE 42 TO MV END-COMPUTE END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-comphandler-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-comphandler-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-comphandler-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-comphandler-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r10-comphandler-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r10 probe r10-comphandler-after-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_comphandler_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 COMPUTE J = 1 NOT ON SIZE ERROR MOVE 42 TO MV END-COMPUTE END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-comphandler-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-comphandler-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-comphandler-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-comphandler-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-comphandler-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-comphandler-after-table: HEAD == BASE (program 1.1.0 (con data (I 42))) *)
let test_r10_comphandler_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 COMPUTE J = 1 NOT ON SIZE ERROR MOVE 42 TO MV END-COMPUTE END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-comphandler-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-comphandler-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-comphandler-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-comphandler-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r10-comphandler-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r10 probe r10-comphandler-before-direct: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r10_comphandler_before_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 2 COMPUTE J = 1 NOT ON SIZE ERROR MOVE 42 TO MV END-COMPUTE MOVE 2 TO J END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-comphandler-before-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-comphandler-before-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-comphandler-before-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-comphandler-before-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r10-comphandler-before-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r10-comphandler-before-group: review r10 B1 revert (r11 full-descent union exit): authorized refusal withdrawn, HEAD accepts BASE value 7; see lane76_loop_exit_writes *)
let test_r10_comphandler_before_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 2 COMPUTE J = 1 NOT ON SIZE ERROR MOVE 42 TO MV END-COMPUTE MOVE 2 TO J END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-comphandler-before-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-comphandler-before-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-comphandler-before-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-comphandler-before-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-comphandler-before-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r10-comphandler-before-table: review r10 B1 revert (r11 full-descent union exit): lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)) (BASE faulted; with-clause, COBOL: NOT body runs, write persists); see lane76_loop_exit_writes *)
let test_r10_comphandler_before_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 2 COMPUTE J = 1 NOT ON SIZE ERROR MOVE 42 TO MV END-COMPUTE MOVE 2 TO J END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-comphandler-before-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-comphandler-before-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-comphandler-before-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-comphandler-before-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r10-comphandler-before-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r10 probe r10-comphandler-exit-direct: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r10_comphandler_exit_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES COMPUTE J = 1 NOT ON SIZE ERROR MOVE 42 TO MV END-COMPUTE EXIT PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-comphandler-exit-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-comphandler-exit-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-comphandler-exit-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-comphandler-exit-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r10-comphandler-exit-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r10-comphandler-exit-group: review r10 B1 revert (r11 full-descent union exit): authorized refusal withdrawn, HEAD accepts BASE value 7; see lane76_loop_exit_writes *)
let test_r10_comphandler_exit_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES COMPUTE J = 1 NOT ON SIZE ERROR MOVE 42 TO MV END-COMPUTE EXIT PERFORM END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-comphandler-exit-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-comphandler-exit-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-comphandler-exit-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-comphandler-exit-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-comphandler-exit-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r10-comphandler-exit-table: review r10 B1 revert (r11 full-descent union exit): lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)) (BASE faulted; with-clause, COBOL: NOT body runs, write persists); see lane76_loop_exit_writes *)
let test_r10_comphandler_exit_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES COMPUTE J = 1 NOT ON SIZE ERROR MOVE 42 TO MV END-COMPUTE EXIT PERFORM END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-comphandler-exit-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-comphandler-exit-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-comphandler-exit-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-comphandler-exit-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r10-comphandler-exit-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r10 probe r10-comphandler-times-direct: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r10_comphandler_times_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES COMPUTE J = 1 NOT ON SIZE ERROR MOVE 42 TO MV END-COMPUTE END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-comphandler-times-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-comphandler-times-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-comphandler-times-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-comphandler-times-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r10-comphandler-times-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r10-comphandler-times-group: review r10 B1 revert (r11 full-descent union exit): authorized refusal withdrawn, HEAD accepts BASE value 7; see lane76_loop_exit_writes *)
let test_r10_comphandler_times_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES COMPUTE J = 1 NOT ON SIZE ERROR MOVE 42 TO MV END-COMPUTE END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-comphandler-times-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-comphandler-times-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-comphandler-times-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-comphandler-times-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-comphandler-times-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r10-comphandler-times-table: review r10 B1 revert (r11 full-descent union exit): lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)) (BASE faulted; with-clause, COBOL: NOT body runs, write persists); see lane76_loop_exit_writes *)
let test_r10_comphandler_times_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES COMPUTE J = 1 NOT ON SIZE ERROR MOVE 42 TO MV END-COMPUTE END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-comphandler-times-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-comphandler-times-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-comphandler-times-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-comphandler-times-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r10-comphandler-times-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. COMPUTE J = 1 succeeds, NOT branch moves 42 to MV, so MV holds 42. The r33 diverge pin stepped before testing. *)
let test_r10_comphandler_vary_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 COMPUTE J = 1 NOT ON SIZE ERROR MOVE 42 TO MV END-COMPUTE END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-comphandler-vary-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-comphandler-vary-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-comphandler-vary-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-comphandler-vary-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r10-comphandler-vary-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. COMPUTE J = 1 succeeds, NOT branch moves 42 to MV, so MV holds 42. The r33 diverge pin stepped before testing. *)
let test_r10_comphandler_vary_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 COMPUTE J = 1 NOT ON SIZE ERROR MOVE 42 TO MV END-COMPUTE END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-comphandler-vary-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-comphandler-vary-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-comphandler-vary-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-comphandler-vary-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-comphandler-vary-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. COMPUTE J = 1 succeeds, NOT branch moves 42 to MV, so MV holds 42. The r33 diverge pin stepped before testing. *)
let test_r10_comphandler_vary_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 COMPUTE J = 1 NOT ON SIZE ERROR MOVE 42 TO MV END-COMPUTE END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-comphandler-vary-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-comphandler-vary-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-comphandler-vary-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-comphandler-vary-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r10-comphandler-vary-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r10 probe r10-handler-after-direct: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r10_handler_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r10-handler-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r10 probe r10-handler-after-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_handler_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-handler-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-handler-after-table: HEAD == BASE (program 1.1.0 (con data (I 42))) *)
let test_r10_handler_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r10-handler-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r10 probe r10-handler-before-direct: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r10_handler_before_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 2 ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 2 TO J END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-before-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-before-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-before-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-before-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r10-handler-before-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r10-handler-before-group: review r10 B1 revert (r11 full-descent union exit): authorized refusal withdrawn, HEAD accepts BASE value 7; see lane76_loop_exit_writes *)
let test_r10_handler_before_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 2 ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 2 TO J END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-before-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-before-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-before-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-before-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-handler-before-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r10-handler-before-table: review r10 B1 revert (r11 full-descent union exit): lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)) (BASE faulted; with-clause, COBOL: NOT body runs, write persists); see lane76_loop_exit_writes *)
let test_r10_handler_before_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 2 ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 2 TO J END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-before-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-before-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-before-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-before-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r10-handler-before-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r10 probe r10-handler-exit-direct: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r10_handler_exit_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD EXIT PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-exit-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-exit-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-exit-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-exit-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r10-handler-exit-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r10-handler-exit-group: review r10 B1 revert (r11 full-descent union exit): authorized refusal withdrawn, HEAD accepts BASE value 7; see lane76_loop_exit_writes *)
let test_r10_handler_exit_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD EXIT PERFORM END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-exit-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-exit-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-exit-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-exit-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-handler-exit-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r10-handler-exit-table: review r10 B1 revert (r11 full-descent union exit): lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)) (BASE faulted; with-clause, COBOL: NOT body runs, write persists); see lane76_loop_exit_writes *)
let test_r10_handler_exit_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD EXIT PERFORM END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-exit-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-exit-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-exit-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-exit-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r10-handler-exit-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r10 probe r10-handler-times-direct: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r10_handler_times_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-times-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-times-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-times-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-times-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r10-handler-times-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r10-handler-times-group: review r10 B1 revert (r11 full-descent union exit): authorized refusal withdrawn, HEAD accepts BASE value 7; see lane76_loop_exit_writes *)
let test_r10_handler_times_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-times-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-times-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-times-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-times-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-handler-times-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r10-handler-times-table: review r10 B1 revert (r11 full-descent union exit): lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)) (BASE faulted; with-clause, COBOL: NOT body runs, write persists); see lane76_loop_exit_writes *)
let test_r10_handler_times_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-times-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-times-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-times-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-handler-times-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r10-handler-times-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 86 r34 (review r33 B1): a TEST AFTER body that writes the loop counter through a checked arm adds 1 to J, stepping past 1, so J never equals 1 again and the loop diverges (evaluation exhausts memory) — the COBOL outcome. The r33 [CBL-86] interim refusal is lifted: the restored body-test-step order threads the counter through the arm exit pack (t06/t12 = 306). *)
let test_r10_handler_vary_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-vary-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-vary-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-vary-after-direct: child failed: " ^ msg)
  in
  check_fault ~label:"r10-handler-vary-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Memory limit exceeded";
  check_fault ~label:"r10-handler-vary-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Memory limit exceeded"

(* Lane 86 r34 (review r33 B1): a TEST AFTER body that writes the loop counter through a checked arm adds 1 to J, stepping past 1, so J never equals 1 again and the loop diverges (evaluation exhausts memory) — the COBOL outcome. The r33 [CBL-86] interim refusal is lifted: the restored body-test-step order threads the counter through the arm exit pack (t06/t12 = 306). *)
let test_r10_handler_vary_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-vary-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-vary-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-vary-after-group: child failed: " ^ msg)
  in
  check_fault ~label:"r10-handler-vary-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Memory limit exceeded";
  check_fault ~label:"r10-handler-vary-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Memory limit exceeded"

(* Lane 86 r34 (review r33 B1): a TEST AFTER body that writes the loop counter through a checked arm adds 1 to J, stepping past 1, so J never equals 1 again and the loop diverges (evaluation exhausts memory) — the COBOL outcome. The r33 [CBL-86] interim refusal is lifted: the restored body-test-step order threads the counter through the arm exit pack (t06/t12 = 306). *)
let test_r10_handler_vary_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-handler-vary-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-handler-vary-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-handler-vary-after-table: child failed: " ^ msg)
  in
  check_fault ~label:"r10-handler-vary-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Memory limit exceeded";
  check_fault ~label:"r10-handler-vary-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Memory limit exceeded"

(* Lane 76 r10 probe r10-matching-after-direct: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r10_matching_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 EVALUATE MATCHING MM WHEN CONSTR 0 (MV) CONTINUE WHEN OTHER CONTINUE END-EVALUATE END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-matching-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-matching-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-matching-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-matching-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r10-matching-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r10 probe r10-matching-after-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_matching_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 EVALUATE MATCHING MM WHEN CONSTR 0 (MV) CONTINUE WHEN OTHER CONTINUE END-EVALUATE END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-matching-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-matching-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-matching-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-matching-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-matching-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-matching-after-table: HEAD == BASE (program 1.1.0 (con data (I 42))) *)
let test_r10_matching_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 EVALUATE MATCHING MM WHEN CONSTR 0 (MV) CONTINUE WHEN OTHER CONTINUE END-EVALUATE END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-matching-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-matching-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-matching-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-matching-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r10-matching-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r10 probe r10-matching-before-direct: HEAD == BASE (program 1.1.0 (con data (I 7))) *)
let test_r10_matching_before_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 2 EVALUATE MATCHING MM WHEN CONSTR 0 (MV) CONTINUE WHEN OTHER CONTINUE END-EVALUATE MOVE 2 TO J END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-matching-before-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-matching-before-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-matching-before-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-matching-before-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 7)))";
  check_accept_value ~label:"r10-matching-before-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 7)))"

(* Lane 76 r11 probe r10-matching-before-group: review r10 B1 revert (r11 full-descent union exit): authorized refusal withdrawn, HEAD accepts BASE value 7; see lane76_loop_exit_writes *)
let test_r10_matching_before_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 2 EVALUATE MATCHING MM WHEN CONSTR 0 (MV) CONTINUE WHEN OTHER CONTINUE END-EVALUATE MOVE 2 TO J END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-matching-before-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-matching-before-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-matching-before-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-matching-before-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-matching-before-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r10-matching-before-table: review r10 B1 revert (r11 full-descent union exit): repair withdrawn, HEAD faults exactly like BASE; see lane76_loop_exit_writes *)
let test_r10_matching_before_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 2 EVALUATE MATCHING MM WHEN CONSTR 0 (MV) CONTINUE WHEN OTHER CONTINUE END-EVALUATE MOVE 2 TO J END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-matching-before-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-matching-before-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-matching-before-table: child failed: " ^ msg)
  in
  check_fault ~label:"r10-matching-before-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: Expected integer constant";
  check_fault ~label:"r10-matching-before-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: Expected integer constant"

(* Lane 76 r10 probe r10-matching-exit-direct: HEAD == BASE (program 1.1.0 (con data (I 7))) *)
let test_r10_matching_exit_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES EVALUATE MATCHING MM WHEN CONSTR 0 (MV) CONTINUE WHEN OTHER CONTINUE END-EVALUATE EXIT PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-matching-exit-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-matching-exit-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-matching-exit-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-matching-exit-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 7)))";
  check_accept_value ~label:"r10-matching-exit-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 7)))"

(* Lane 76 r11 probe r10-matching-exit-group: review r10 B1 revert (r11 full-descent union exit): authorized refusal withdrawn, HEAD accepts BASE value 7; see lane76_loop_exit_writes *)
let test_r10_matching_exit_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES EVALUATE MATCHING MM WHEN CONSTR 0 (MV) CONTINUE WHEN OTHER CONTINUE END-EVALUATE EXIT PERFORM END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-matching-exit-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-matching-exit-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-matching-exit-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-matching-exit-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-matching-exit-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r10-matching-exit-table: review r10 B1 revert (r11 full-descent union exit): repair withdrawn, HEAD faults exactly like BASE; see lane76_loop_exit_writes *)
let test_r10_matching_exit_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES EVALUATE MATCHING MM WHEN CONSTR 0 (MV) CONTINUE WHEN OTHER CONTINUE END-EVALUATE EXIT PERFORM END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-matching-exit-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-matching-exit-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-matching-exit-table: child failed: " ^ msg)
  in
  check_fault ~label:"r10-matching-exit-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: Expected integer constant";
  check_fault ~label:"r10-matching-exit-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: Expected integer constant"

(* Lane 76 r10 probe r10-matching-times-direct: HEAD == BASE (program 1.1.0 (con data (I 7))) *)
let test_r10_matching_times_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES EVALUATE MATCHING MM WHEN CONSTR 0 (MV) CONTINUE WHEN OTHER CONTINUE END-EVALUATE END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-matching-times-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-matching-times-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-matching-times-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-matching-times-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 7)))";
  check_accept_value ~label:"r10-matching-times-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 7)))"

(* Lane 76 r11 probe r10-matching-times-group: review r10 B1 revert (r11 full-descent union exit): authorized refusal withdrawn, HEAD accepts BASE value 7; see lane76_loop_exit_writes *)
let test_r10_matching_times_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES EVALUATE MATCHING MM WHEN CONSTR 0 (MV) CONTINUE WHEN OTHER CONTINUE END-EVALUATE END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-matching-times-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-matching-times-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-matching-times-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-matching-times-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-matching-times-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r10-matching-times-table: review r10 B1 revert (r11 full-descent union exit): repair withdrawn, HEAD faults exactly like BASE; see lane76_loop_exit_writes *)
let test_r10_matching_times_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES EVALUATE MATCHING MM WHEN CONSTR 0 (MV) CONTINUE WHEN OTHER CONTINUE END-EVALUATE END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-matching-times-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-matching-times-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-matching-times-table: child failed: " ^ msg)
  in
  check_fault ~label:"r10-matching-times-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: Expected integer constant";
  check_fault ~label:"r10-matching-times-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: Expected integer constant"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. EVALUATE MATCHING destructures the datum, MV holds 42, so MV holds 42. The r33 diverge pin stepped before testing. *)
let test_r10_matching_vary_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 EVALUATE MATCHING MM WHEN CONSTR 0 (MV) CONTINUE WHEN OTHER CONTINUE END-EVALUATE END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-matching-vary-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-matching-vary-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-matching-vary-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-matching-vary-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r10-matching-vary-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. EVALUATE MATCHING destructures the datum, MV holds 42, so MV holds 42. The r33 diverge pin stepped before testing. *)
let test_r10_matching_vary_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 EVALUATE MATCHING MM WHEN CONSTR 0 (MV) CONTINUE WHEN OTHER CONTINUE END-EVALUATE END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-matching-vary-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-matching-vary-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-matching-vary-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-matching-vary-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-matching-vary-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. EVALUATE MATCHING destructures the datum, MV holds 42, so MV holds 42. The r33 diverge pin stepped before testing. *)
let test_r10_matching_vary_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MM USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 EVALUATE MATCHING MM WHEN CONSTR 0 (MV) CONTINUE WHEN OTHER CONTINUE END-EVALUATE END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-matching-vary-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-matching-vary-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-matching-vary-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-matching-vary-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r10-matching-vary-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r10 probe r10-nested-search-after-1-direct: HEAD == BASE (program 1.1.0 (con integer 1)) *)
let test_r10_nested_search_after_1_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM P END-PERFORM.
           GOBACK RETURNING MV.
       P.
           PERFORM Q.
       Q.
           SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-nested-search-after-1-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-nested-search-after-1-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-nested-search-after-1-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-nested-search-after-1-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r10-nested-search-after-1-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r10 probe r10-nested-search-after-1-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_nested_search_after_1_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM P END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       P.
           PERFORM Q.
       Q.
           SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-nested-search-after-1-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-nested-search-after-1-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-nested-search-after-1-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-nested-search-after-1-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-nested-search-after-1-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-nested-search-after-1-table: HEAD == BASE (program 1.1.0 (con data (I 1))) *)
let test_r10_nested_search_after_1_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM P END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       P.
           PERFORM Q.
       Q.
           SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-nested-search-after-1-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-nested-search-after-1-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-nested-search-after-1-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-nested-search-after-1-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r10-nested-search-after-1-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"

(* Lane 76 r10 probe r10-nested-search-after-2-direct: def/O0 accept like BASE (program 1.1.0 (con integer 1)); b0 refuses on both sides (budget-forced may-halt paragraph) *)
let test_r10_nested_search_after_2_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM P END-PERFORM.
           GOBACK RETURNING MV.
       P.
           PERFORM Q.
           PERFORM Q.
       Q.
           SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-nested-search-after-2-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-nested-search-after-2-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-nested-search-after-2-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-nested-search-after-2-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_refuses_with ~label:"r10-nested-search-after-2-direct-b0" ~source:src ~substr:"may halt"
    ~budget:(Some 0)

(* Lane 76 r10 probe r10-nested-search-after-2-group: def/O0 accept like BASE (program 1.1.0 (con integer 7)); b0 refuses on both sides (budget-forced may-halt paragraph) *)
let test_r10_nested_search_after_2_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM P END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       P.
           PERFORM Q.
           PERFORM Q.
       Q.
           SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-nested-search-after-2-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-nested-search-after-2-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-nested-search-after-2-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-nested-search-after-2-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_refuses_with ~label:"r10-nested-search-after-2-group-b0" ~source:src ~substr:"may halt"
    ~budget:(Some 0)

(* Lane 76 r10 probe r10-nested-search-after-2-table: def/O0 accept like BASE (program 1.1.0 (con data (I 1))); b0 refuses on both sides (budget-forced may-halt paragraph) *)
let test_r10_nested_search_after_2_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM P END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       P.
           PERFORM Q.
           PERFORM Q.
       Q.
           SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-nested-search-after-2-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-nested-search-after-2-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-nested-search-after-2-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-nested-search-after-2-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_refuses_with ~label:"r10-nested-search-after-2-table-b0" ~source:src ~substr:"may halt"
    ~budget:(Some 0)

(* Lane 76 r10 probe r10-nested-search-times-1-direct: HEAD == BASE (program 1.1.0 (con integer 1)) *)
let test_r10_nested_search_times_1_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM P END-PERFORM.
           GOBACK RETURNING MV.
       P.
           PERFORM Q.
       Q.
           SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-nested-search-times-1-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-nested-search-times-1-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-nested-search-times-1-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-nested-search-times-1-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r10-nested-search-times-1-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r10 probe r10-nested-search-times-1-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_nested_search_times_1_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM P END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       P.
           PERFORM Q.
       Q.
           SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-nested-search-times-1-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-nested-search-times-1-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-nested-search-times-1-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-nested-search-times-1-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-nested-search-times-1-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-nested-search-times-1-table: HEAD == BASE (program 1.1.0 (con data (I 1))) *)
let test_r10_nested_search_times_1_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM P END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       P.
           PERFORM Q.
       Q.
           SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-nested-search-times-1-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-nested-search-times-1-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-nested-search-times-1-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-nested-search-times-1-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r10-nested-search-times-1-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"

(* Lane 76 r10 probe r10-nested-search-times-2-direct: def/O0 accept like BASE (program 1.1.0 (con integer 1)); b0 refuses on both sides (budget-forced may-halt paragraph) *)
let test_r10_nested_search_times_2_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM P END-PERFORM.
           GOBACK RETURNING MV.
       P.
           PERFORM Q.
           PERFORM Q.
       Q.
           SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-nested-search-times-2-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-nested-search-times-2-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-nested-search-times-2-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-nested-search-times-2-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_refuses_with ~label:"r10-nested-search-times-2-direct-b0" ~source:src ~substr:"may halt"
    ~budget:(Some 0)

(* Lane 76 r10 probe r10-nested-search-times-2-group: def/O0 accept like BASE (program 1.1.0 (con integer 7)); b0 refuses on both sides (budget-forced may-halt paragraph) *)
let test_r10_nested_search_times_2_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM P END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       P.
           PERFORM Q.
           PERFORM Q.
       Q.
           SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-nested-search-times-2-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-nested-search-times-2-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-nested-search-times-2-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-nested-search-times-2-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_refuses_with ~label:"r10-nested-search-times-2-group-b0" ~source:src ~substr:"may halt"
    ~budget:(Some 0)

(* Lane 76 r10 probe r10-nested-search-times-2-table: def/O0 accept like BASE (program 1.1.0 (con data (I 1))); b0 refuses on both sides (budget-forced may-halt paragraph) *)
let test_r10_nested_search_times_2_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM P END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       P.
           PERFORM Q.
           PERFORM Q.
       Q.
           SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-nested-search-times-2-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-nested-search-times-2-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-nested-search-times-2-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-nested-search-times-2-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_refuses_with ~label:"r10-nested-search-times-2-table-b0" ~source:src ~substr:"may halt"
    ~budget:(Some 0)

(* Lane 76 r10 probe r10-search-after-direct: HEAD == BASE (program 1.1.0 (con integer 1)) *)
let test_r10_search_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-search-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-search-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-search-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-search-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r10-search-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r10 probe r10-search-after-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_search_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-search-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-search-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-search-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-search-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-search-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-search-after-table: HEAD == BASE (program 1.1.0 (con data (I 1))) *)
let test_r10_search_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-search-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-search-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-search-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-search-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r10-search-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"

(* Lane 76 r10 probe r10-search-before-direct: HEAD == BASE (program 1.1.0 (con integer 1)) *)
let test_r10_search_before_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 2 SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH MOVE 2 TO J END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-search-before-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-search-before-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-search-before-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-search-before-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r10-search-before-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r10 probe r10-search-before-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_search_before_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 2 SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH MOVE 2 TO J END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-search-before-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-search-before-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-search-before-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-search-before-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-search-before-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-search-before-table: HEAD == BASE (program 1.1.0 (con data (I 1))) *)
let test_r10_search_before_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 2 SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH MOVE 2 TO J END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-search-before-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-search-before-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-search-before-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-search-before-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r10-search-before-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"

(* Lane 76 r10 probe r10-search-exit-direct: HEAD == BASE (program 1.1.0 (con integer 1)) *)
let test_r10_search_exit_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH EXIT PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-search-exit-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-search-exit-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-search-exit-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-search-exit-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r10-search-exit-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r10 probe r10-search-exit-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_search_exit_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH EXIT PERFORM END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-search-exit-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-search-exit-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-search-exit-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-search-exit-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-search-exit-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-search-exit-table: HEAD == BASE (program 1.1.0 (con data (I 1))) *)
let test_r10_search_exit_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH EXIT PERFORM END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-search-exit-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-search-exit-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-search-exit-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-search-exit-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r10-search-exit-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"

(* Lane 76 r10 probe r10-search-times-direct: HEAD == BASE (program 1.1.0 (con integer 1)) *)
let test_r10_search_times_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-search-times-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-search-times-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-search-times-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-search-times-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r10-search-times-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r10 probe r10-search-times-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_search_times_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-search-times-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-search-times-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-search-times-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-search-times-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-search-times-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-search-times-table: HEAD == BASE (program 1.1.0 (con data (I 1))) *)
let test_r10_search_times_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-search-times-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-search-times-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-search-times-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-search-times-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r10-search-times-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. SEARCH ALL finds index 1, MV holds 1, so MV holds 1. The r33 diverge pin stepped before testing. *)
let test_r10_search_vary_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-search-vary-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-search-vary-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-search-vary-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-search-vary-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r10-search-vary-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. SEARCH ALL finds index 1, MV holds 1, so MV holds 1. The r33 diverge pin stepped before testing. *)
let test_r10_search_vary_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-search-vary-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-search-vary-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-search-vary-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-search-vary-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-search-vary-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. SEARCH ALL finds index 1, MV holds 1, so MV holds 1. The r33 diverge pin stepped before testing. *)
let test_r10_search_vary_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY MV.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 SEARCH ALL TAB WHEN MV = 1 CONTINUE END-SEARCH END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-search-vary-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-search-vary-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-search-vary-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-search-vary-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r10-search-vary-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"

(* Lane 76 r10 probe r10-strptr-after-direct: HEAD == BASE (program 1.1.0 (con integer 2)) *)
let test_r10_strptr_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-strptr-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-strptr-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-strptr-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-strptr-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 2))";
  check_accept_value ~label:"r10-strptr-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 2))"

(* Lane 76 r10 probe r10-strptr-after-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_strptr_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-strptr-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-strptr-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-strptr-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-strptr-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-strptr-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-strptr-after-table: HEAD == BASE (program 1.1.0 (con data (I 2))) *)
let test_r10_strptr_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-strptr-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-strptr-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-strptr-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-strptr-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 2)))";
  check_accept_value ~label:"r10-strptr-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 2)))"

(* Lane 76 r10 probe r10-strptr-before-direct: HEAD == BASE (program 1.1.0 (con integer 1)) *)
let test_r10_strptr_before_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM UNTIL J = 2 STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING MOVE 2 TO J END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-strptr-before-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-strptr-before-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-strptr-before-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-strptr-before-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r10-strptr-before-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r10 probe r10-strptr-before-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_strptr_before_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM UNTIL J = 2 STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING MOVE 2 TO J END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-strptr-before-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-strptr-before-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-strptr-before-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-strptr-before-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-strptr-before-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-strptr-before-table: HEAD == BASE (program 1.1.0 (con data (I 1))) *)
let test_r10_strptr_before_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM UNTIL J = 2 STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING MOVE 2 TO J END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-strptr-before-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-strptr-before-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-strptr-before-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-strptr-before-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r10-strptr-before-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"

(* Lane 76 r10 probe r10-strptr-exit-direct: HEAD == BASE (program 1.1.0 (con integer 1)) *)
let test_r10_strptr_exit_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING EXIT PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-strptr-exit-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-strptr-exit-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-strptr-exit-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-strptr-exit-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r10-strptr-exit-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r10 probe r10-strptr-exit-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_strptr_exit_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING EXIT PERFORM END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-strptr-exit-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-strptr-exit-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-strptr-exit-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-strptr-exit-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-strptr-exit-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-strptr-exit-table: HEAD == BASE (program 1.1.0 (con data (I 1))) *)
let test_r10_strptr_exit_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING EXIT PERFORM END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-strptr-exit-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-strptr-exit-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-strptr-exit-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-strptr-exit-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r10-strptr-exit-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"

(* Lane 76 r10 probe r10-strptr-times-direct: HEAD == BASE (program 1.1.0 (con integer 1)) *)
let test_r10_strptr_times_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-strptr-times-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-strptr-times-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-strptr-times-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-strptr-times-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r10-strptr-times-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r10 probe r10-strptr-times-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_strptr_times_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-strptr-times-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-strptr-times-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-strptr-times-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-strptr-times-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-strptr-times-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-strptr-times-table: HEAD == BASE (program 1.1.0 (con data (I 1))) *)
let test_r10_strptr_times_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-strptr-times-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-strptr-times-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-strptr-times-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-strptr-times-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r10-strptr-times-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. STRING writes one char, pointer MV holds 2, so MV holds 2. The r33 diverge pin stepped before testing. *)
let test_r10_strptr_vary_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-strptr-vary-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-strptr-vary-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-strptr-vary-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-strptr-vary-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 2))";
  check_accept_value ~label:"r10-strptr-vary-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 2))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. STRING writes one char, pointer MV holds 2, so MV holds 2. The r33 diverge pin stepped before testing. *)
let test_r10_strptr_vary_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-strptr-vary-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-strptr-vary-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-strptr-vary-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-strptr-vary-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-strptr-vary-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. STRING writes one char, pointer MV holds 2, so MV holds 2. The r33 diverge pin stepped before testing. *)
let test_r10_strptr_vary_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 STRING "b" DELIMITED BY SIZE INTO X WITH POINTER MV END-STRING END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-strptr-vary-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-strptr-vary-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-strptr-vary-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-strptr-vary-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 2)))";
  check_accept_value ~label:"r10-strptr-vary-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 2)))"

(* Lane 76 r10 probe r10-subhandler-after-direct: BASE (program 1.1.0 (con integer 42)).
   Lane 86: SUBTRACT 1 FROM J with J PIC 9 VALUE 0 is a size error
   (unsigned receiver rejects the negative result), so the NOT ON SIZE
   ERROR body is skipped and MV keeps 7: (program 1.1.0 (con data (I 7))). *)
let test_r10_subhandler_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO MV END-SUBTRACT END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-subhandler-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-subhandler-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-subhandler-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-subhandler-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 7)))";
  check_accept_value ~label:"r10-subhandler-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 7)))"

(* Lane 76 r10 probe r10-subhandler-after-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_subhandler_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO MV END-SUBTRACT END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-subhandler-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-subhandler-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-subhandler-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-subhandler-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-subhandler-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-subhandler-after-table: BASE (program 1.1.0 (con data (I 42))).
   Lane 86: SUBTRACT 1 FROM J with J PIC 9 VALUE 0 is a size error
   (unsigned receiver rejects the negative result), so the NOT ON SIZE
   ERROR body is skipped and MV keeps 7 — but the post-loop
   MOVE MV TO WT(1) faults (pluc status 6, "Type mismatch: Expected
   integer constant"). The fault is a pre-existing lane-76
   representation hole, not lane-86 semantics: the equivalent user-IF
   program (IF C = 0 MOVE 42 TO MV with C = 1, same Data-valued MV
   into the same table move) faults identically on BASE 669fbce92.
   True COBOL value would be ACCEPT (con data (I 7)); pinned to the
   fault until the owning lane fixes Unknown-repr table stores.
   Lane 86 r2 (review r1 B2) fixes it: the loop selects the per-arm
   rest via the arm flag with pre-loop refinement, so the preserved
   Data I7 stores. Updated to the true value. *)
let test_r10_subhandler_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO MV END-SUBTRACT END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-subhandler-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-subhandler-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-subhandler-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-subhandler-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 7)))";
  check_accept_value ~label:"r10-subhandler-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 7)))"

(* Lane 76 r10 probe r10-subhandler-before-direct: HEAD == BASE (program 1.1.0 (con data (I 7))) *)
let test_r10_subhandler_before_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 2 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO MV END-SUBTRACT MOVE 2 TO J END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-subhandler-before-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-subhandler-before-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-subhandler-before-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-subhandler-before-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 7)))";
  check_accept_value ~label:"r10-subhandler-before-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 7)))"

(* Lane 76 r11 probe r10-subhandler-before-group: review r10 B1 revert (r11 full-descent union exit): authorized refusal withdrawn, HEAD accepts BASE value 7; see lane76_loop_exit_writes *)
let test_r10_subhandler_before_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 2 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO MV END-SUBTRACT MOVE 2 TO J END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-subhandler-before-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-subhandler-before-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-subhandler-before-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-subhandler-before-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-subhandler-before-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r10-subhandler-before-table: review r10 B1 revert (r11 full-descent union exit): repair withdrawn, HEAD faults exactly like BASE; see lane76_loop_exit_writes *)
let test_r10_subhandler_before_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 2 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO MV END-SUBTRACT MOVE 2 TO J END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-subhandler-before-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-subhandler-before-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-subhandler-before-table: child failed: " ^ msg)
  in
  check_fault ~label:"r10-subhandler-before-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: Expected integer constant";
  check_fault ~label:"r10-subhandler-before-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: Expected integer constant"

(* Lane 76 r10 probe r10-subhandler-exit-direct: HEAD == BASE (program 1.1.0 (con data (I 7))) *)
let test_r10_subhandler_exit_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO MV END-SUBTRACT EXIT PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-subhandler-exit-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-subhandler-exit-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-subhandler-exit-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-subhandler-exit-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 7)))";
  check_accept_value ~label:"r10-subhandler-exit-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 7)))"

(* Lane 76 r11 probe r10-subhandler-exit-group: review r10 B1 revert (r11 full-descent union exit): authorized refusal withdrawn, HEAD accepts BASE value 7; see lane76_loop_exit_writes *)
let test_r10_subhandler_exit_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO MV END-SUBTRACT EXIT PERFORM END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-subhandler-exit-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-subhandler-exit-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-subhandler-exit-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-subhandler-exit-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-subhandler-exit-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r10-subhandler-exit-table: review r10 B1 revert (r11 full-descent union exit): repair withdrawn, HEAD faults exactly like BASE; see lane76_loop_exit_writes *)
let test_r10_subhandler_exit_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO MV END-SUBTRACT EXIT PERFORM END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-subhandler-exit-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-subhandler-exit-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-subhandler-exit-table: child failed: " ^ msg)
  in
  check_fault ~label:"r10-subhandler-exit-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: Expected integer constant";
  check_fault ~label:"r10-subhandler-exit-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: Expected integer constant"

(* Lane 76 r10 probe r10-subhandler-times-direct: HEAD == BASE (program 1.1.0 (con data (I 7))) *)
let test_r10_subhandler_times_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO MV END-SUBTRACT END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-subhandler-times-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-subhandler-times-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-subhandler-times-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-subhandler-times-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 7)))";
  check_accept_value ~label:"r10-subhandler-times-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 7)))"

(* Lane 76 r11 probe r10-subhandler-times-group: review r10 B1 revert (r11 full-descent union exit): authorized refusal withdrawn, HEAD accepts BASE value 7; see lane76_loop_exit_writes *)
let test_r10_subhandler_times_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO MV END-SUBTRACT END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-subhandler-times-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-subhandler-times-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-subhandler-times-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-subhandler-times-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-subhandler-times-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r10-subhandler-times-table: review r10 B1 revert (r11 full-descent union exit): repair withdrawn, HEAD faults exactly like BASE; see lane76_loop_exit_writes *)
let test_r10_subhandler_times_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO MV END-SUBTRACT END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-subhandler-times-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-subhandler-times-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-subhandler-times-table: child failed: " ^ msg)
  in
  check_fault ~label:"r10-subhandler-times-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: Expected integer constant";
  check_fault ~label:"r10-subhandler-times-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: Expected integer constant"

(* Lane 86 r34 (review r33 B1): a TEST AFTER body that writes the loop counter through a checked arm subtracts 1 from J, oscillating 1 -> 0 -> 1, so J never equals 1 again and the loop diverges (evaluation exhausts memory) — the COBOL outcome. The r33 [CBL-86] interim refusal is lifted: the restored body-test-step order threads the counter through the arm exit pack (t06/t12 = 306). *)
let test_r10_subhandler_vary_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO MV END-SUBTRACT END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-subhandler-vary-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-subhandler-vary-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-subhandler-vary-after-direct: child failed: " ^ msg)
  in
  check_fault ~label:"r10-subhandler-vary-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Memory limit exceeded";
  check_fault ~label:"r10-subhandler-vary-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Memory limit exceeded"

(* Lane 86 r34 (review r33 B1): a TEST AFTER body that writes the loop counter through a checked arm subtracts 1 from J, oscillating 1 -> 0 -> 1, so J never equals 1 again and the loop diverges (evaluation exhausts memory) — the COBOL outcome. The r33 [CBL-86] interim refusal is lifted: the restored body-test-step order threads the counter through the arm exit pack (t06/t12 = 306). *)
let test_r10_subhandler_vary_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO MV END-SUBTRACT END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-subhandler-vary-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-subhandler-vary-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-subhandler-vary-after-group: child failed: " ^ msg)
  in
  check_fault ~label:"r10-subhandler-vary-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Memory limit exceeded";
  check_fault ~label:"r10-subhandler-vary-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Memory limit exceeded"

(* Lane 86 r34 (review r33 B1): a TEST AFTER body that writes the loop counter through a checked arm subtracts 1 from J, oscillating 1 -> 0 -> 1, so J never equals 1 again and the loop diverges (evaluation exhausts memory) — the COBOL outcome. The r33 [CBL-86] interim refusal is lifted: the restored body-test-step order threads the counter through the arm exit pack (t06/t12 = 306). *)
let test_r10_subhandler_vary_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO MV END-SUBTRACT END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-subhandler-vary-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-subhandler-vary-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-subhandler-vary-after-table: child failed: " ^ msg)
  in
  check_fault ~label:"r10-subhandler-vary-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Memory limit exceeded";
  check_fault ~label:"r10-subhandler-vary-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Memory limit exceeded"

(* Lane 76 r10 probe r10-unsptr-after-direct: HEAD == BASE (program 1.1.0 (con integer 3)) *)
let test_r10_unsptr_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unsptr-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unsptr-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unsptr-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unsptr-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 3))";
  check_accept_value ~label:"r10-unsptr-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 3))"

(* Lane 76 r10 probe r10-unsptr-after-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_unsptr_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unsptr-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unsptr-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unsptr-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unsptr-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-unsptr-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-unsptr-after-table: HEAD == BASE (program 1.1.0 (con data (I 3))) *)
let test_r10_unsptr_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unsptr-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unsptr-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unsptr-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unsptr-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 3)))";
  check_accept_value ~label:"r10-unsptr-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 3)))"

(* Lane 76 r10 probe r10-unsptr-before-direct: HEAD == BASE (program 1.1.0 (con integer 1)) *)
let test_r10_unsptr_before_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM UNTIL J = 2 UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING MOVE 2 TO J END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unsptr-before-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unsptr-before-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unsptr-before-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unsptr-before-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r10-unsptr-before-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r10 probe r10-unsptr-before-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_unsptr_before_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM UNTIL J = 2 UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING MOVE 2 TO J END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unsptr-before-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unsptr-before-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unsptr-before-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unsptr-before-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-unsptr-before-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-unsptr-before-table: HEAD == BASE (program 1.1.0 (con data (I 1))) *)
let test_r10_unsptr_before_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM UNTIL J = 2 UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING MOVE 2 TO J END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unsptr-before-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unsptr-before-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unsptr-before-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unsptr-before-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r10-unsptr-before-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"

(* Lane 76 r10 probe r10-unsptr-exit-direct: HEAD == BASE (program 1.1.0 (con integer 1)) *)
let test_r10_unsptr_exit_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING EXIT PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unsptr-exit-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unsptr-exit-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unsptr-exit-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unsptr-exit-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r10-unsptr-exit-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r10 probe r10-unsptr-exit-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_unsptr_exit_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING EXIT PERFORM END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unsptr-exit-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unsptr-exit-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unsptr-exit-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unsptr-exit-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-unsptr-exit-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-unsptr-exit-table: HEAD == BASE (program 1.1.0 (con data (I 1))) *)
let test_r10_unsptr_exit_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING EXIT PERFORM END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unsptr-exit-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unsptr-exit-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unsptr-exit-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unsptr-exit-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r10-unsptr-exit-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"

(* Lane 76 r10 probe r10-unsptr-times-direct: HEAD == BASE (program 1.1.0 (con integer 1)) *)
let test_r10_unsptr_times_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unsptr-times-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unsptr-times-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unsptr-times-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unsptr-times-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r10-unsptr-times-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r10 probe r10-unsptr-times-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_unsptr_times_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unsptr-times-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unsptr-times-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unsptr-times-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unsptr-times-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-unsptr-times-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-unsptr-times-table: HEAD == BASE (program 1.1.0 (con data (I 1))) *)
let test_r10_unsptr_times_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unsptr-times-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unsptr-times-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unsptr-times-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unsptr-times-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r10-unsptr-times-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. UNSTRING delivers X, pointer MV holds 3, so MV holds 3. The r33 diverge pin stepped before testing. *)
let test_r10_unsptr_vary_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unsptr-vary-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unsptr-vary-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unsptr-vary-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unsptr-vary-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 3))";
  check_accept_value ~label:"r10-unsptr-vary-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 3))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. UNSTRING delivers X, pointer MV holds 3, so MV holds 3. The r33 diverge pin stepped before testing. *)
let test_r10_unsptr_vary_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unsptr-vary-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unsptr-vary-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unsptr-vary-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unsptr-vary-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-unsptr-vary-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. UNSTRING delivers X, pointer MV holds 3, so MV holds 3. The r33 diverge pin stepped before testing. *)
let test_r10_unsptr_vary_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 UNSTRING "a,b" DELIMITED BY "," INTO X WITH POINTER MV END-UNSTRING END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unsptr-vary-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unsptr-vary-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unsptr-vary-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unsptr-vary-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 3)))";
  check_accept_value ~label:"r10-unsptr-vary-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 3)))"

(* Lane 76 r10 probe r10-unstal-after-direct: HEAD == BASE (program 1.1.0 (con integer 2)) *)
let test_r10_unstal_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unstal-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unstal-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unstal-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unstal-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 2))";
  check_accept_value ~label:"r10-unstal-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 2))"

(* Lane 76 r10 probe r10-unstal-after-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_unstal_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unstal-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unstal-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unstal-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unstal-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-unstal-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-unstal-after-table: HEAD == BASE (program 1.1.0 (con data (I 2))) *)
let test_r10_unstal_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unstal-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unstal-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unstal-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unstal-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 2)))";
  check_accept_value ~label:"r10-unstal-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 2)))"

(* Lane 76 r10 probe r10-unstal-before-direct: HEAD == BASE (program 1.1.0 (con integer 1)) *)
let test_r10_unstal_before_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM UNTIL J = 2 UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING MOVE 2 TO J END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unstal-before-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unstal-before-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unstal-before-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unstal-before-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r10-unstal-before-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r10 probe r10-unstal-before-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_unstal_before_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM UNTIL J = 2 UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING MOVE 2 TO J END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unstal-before-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unstal-before-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unstal-before-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unstal-before-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-unstal-before-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-unstal-before-table: HEAD == BASE (program 1.1.0 (con data (I 1))) *)
let test_r10_unstal_before_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM UNTIL J = 2 UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING MOVE 2 TO J END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unstal-before-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unstal-before-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unstal-before-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unstal-before-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r10-unstal-before-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"

(* Lane 76 r10 probe r10-unstal-exit-direct: HEAD == BASE (program 1.1.0 (con integer 1)) *)
let test_r10_unstal_exit_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING EXIT PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unstal-exit-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unstal-exit-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unstal-exit-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unstal-exit-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r10-unstal-exit-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r10 probe r10-unstal-exit-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_unstal_exit_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING EXIT PERFORM END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unstal-exit-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unstal-exit-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unstal-exit-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unstal-exit-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-unstal-exit-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-unstal-exit-table: HEAD == BASE (program 1.1.0 (con data (I 1))) *)
let test_r10_unstal_exit_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING EXIT PERFORM END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unstal-exit-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unstal-exit-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unstal-exit-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unstal-exit-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r10-unstal-exit-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"

(* Lane 76 r10 probe r10-unstal-times-direct: HEAD == BASE (program 1.1.0 (con integer 1)) *)
let test_r10_unstal_times_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unstal-times-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unstal-times-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unstal-times-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unstal-times-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))";
  check_accept_value ~label:"r10-unstal-times-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 1))"

(* Lane 76 r10 probe r10-unstal-times-group: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r10_unstal_times_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unstal-times-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unstal-times-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unstal-times-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unstal-times-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-unstal-times-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r10 probe r10-unstal-times-table: HEAD == BASE (program 1.1.0 (con data (I 1))) *)
let test_r10_unstal_times_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM 1 TIMES UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unstal-times-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unstal-times-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unstal-times-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unstal-times-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))";
  check_accept_value ~label:"r10-unstal-times-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 1)))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. UNSTRING tallies two items, MV holds 2, so MV holds 2. The r33 diverge pin stepped before testing. *)
let test_r10_unstal_vary_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unstal-vary-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unstal-vary-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unstal-vary-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unstal-vary-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 2))";
  check_accept_value ~label:"r10-unstal-vary-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 2))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. UNSTRING tallies two items, MV holds 2, so MV holds 2. The r33 diverge pin stepped before testing. *)
let test_r10_unstal_vary_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unstal-vary-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unstal-vary-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unstal-vary-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unstal-vary-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r10-unstal-vary-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 86 r34 (review r33 B1): WITH TEST AFTER VARYING tests the pre-step counter (body, test, step-if-false — GnuCOBOL §7.8.29.3): the J = 1 body runs once, then the test passes and the loop exits. UNSTRING tallies two items, MV holds 2, so MV holds 2. The r33 diverge pin stepped before testing. *)
let test_r10_unstal_vary_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE 1 TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J = 1 UNSTRING "a,b" DELIMITED BY "," INTO X TALLYING IN MV END-UNSTRING END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r10-unstal-vary-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r10-unstal-vary-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r10-unstal-vary-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r10-unstal-vary-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 2)))";
  check_accept_value ~label:"r10-unstal-vary-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 2)))"


(* ==== Lane 76 r11 cells: review-r10 blocker/loop-agent/extra witnesses ====
   121 cells (witness/results.jsonl, 274 probes x def/O0/b0: every
   BASE/HEAD pair equal). Direct cells assert the native values;
   table/group cells assert BASE's value; shared faults, MAP CYCLE
   refusals and b0 may-halt paragraphs are pinned identically on
   both sides. para-after-{direct,group,table} pin per-mode values:
   def/O0 paste P (result-binding quirk, empty bytes), b0 shares the
   2-site P (native 42 / 7 / Data I42). *)

(* Lane 76 r11 probe r11-blocker-direct: review r10 blocker/direct witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_blocker_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               PERFORM 1 TIMES MOVE 42 TO MV END-PERFORM
           END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-blocker-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-blocker-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-blocker-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-blocker-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-blocker-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-blocker-group: review r10 blocker/group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_blocker_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               PERFORM 1 TIMES MOVE 42 TO MV END-PERFORM
           END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-blocker-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-blocker-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-blocker-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-blocker-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-blocker-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-blocker-table: review r10 blocker/table witness: HEAD == BASE (program 1.1.0 (con data (I 42))) *)
let test_r11_blocker_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               PERFORM 1 TIMES MOVE 42 TO MV END-PERFORM
           END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-blocker-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-blocker-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-blocker-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-blocker-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-blocker-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-extra-map-cycle-direct: review r10 extra/map-cycle-direct witness: MAP CYCLE loudly refused identically on both sides *)
let test_r11_extra_map_cycle_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MD MAP-OF INTEGER TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING MK, VD IN MD ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD EXIT PERFORM CYCLE END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  check_refuses_with ~label:"r11-extra-map-cycle-direct" ~source:src ~substr:":26:12: EXIT PERFORM CYCLE is not supported in PERFORM VARYING ... IN ... (MAP) loops: restructure with IF or an UNTIL/VARYING loop"
    ~budget:None;
  check_refuses_with ~label:"r11-extra-map-cycle-direct-b0" ~source:src ~substr:":26:12: EXIT PERFORM CYCLE is not supported in PERFORM VARYING ... IN ... (MAP) loops: restructure with IF or an UNTIL/VARYING loop"
    ~budget:(Some 0)

(* Lane 76 r11 probe r11-extra-map-cycle-group: review r10 extra/map-cycle-group witness: MAP CYCLE loudly refused identically on both sides *)
let test_r11_extra_map_cycle_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MD MAP-OF INTEGER TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING MK, VD IN MD ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD EXIT PERFORM CYCLE END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  check_refuses_with ~label:"r11-extra-map-cycle-group" ~source:src ~substr:":26:12: EXIT PERFORM CYCLE is not supported in PERFORM VARYING ... IN ... (MAP) loops: restructure with IF or an UNTIL/VARYING loop"
    ~budget:None;
  check_refuses_with ~label:"r11-extra-map-cycle-group-b0" ~source:src ~substr:":26:12: EXIT PERFORM CYCLE is not supported in PERFORM VARYING ... IN ... (MAP) loops: restructure with IF or an UNTIL/VARYING loop"
    ~budget:(Some 0)

(* Lane 76 r11 probe r11-extra-map-cycle-table: review r10 extra/map-cycle-table witness: MAP CYCLE loudly refused identically on both sides *)
let test_r11_extra_map_cycle_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MD MAP-OF INTEGER TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING MK, VD IN MD ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD EXIT PERFORM CYCLE END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  check_refuses_with ~label:"r11-extra-map-cycle-table" ~source:src ~substr:":26:12: EXIT PERFORM CYCLE is not supported in PERFORM VARYING ... IN ... (MAP) loops: restructure with IF or an UNTIL/VARYING loop"
    ~budget:None;
  check_refuses_with ~label:"r11-extra-map-cycle-table-b0" ~source:src ~substr:":26:12: EXIT PERFORM CYCLE is not supported in PERFORM VARYING ... IN ... (MAP) loops: restructure with IF or an UNTIL/VARYING loop"
    ~budget:(Some 0)

(* Lane 76 r11 probe r11-extra-map-exit-direct: review r10 extra/map-exit-direct witness: shared fault on both sides: Type mismatch: unMapData((Constr 0 [I 42])) failed: expected Map (major type 5), got major type 6 (tagged - possibly Constr). Hex: d8 79 9f 18 2a ff *)
let test_r11_extra_map_exit_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MD MAP-OF INTEGER TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING MK, VD IN MD ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD EXIT PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-extra-map-exit-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-extra-map-exit-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-extra-map-exit-direct: child failed: " ^ msg)
  in
  check_fault ~label:"r11-extra-map-exit-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: unMapData((Constr 0 [I 42])) failed: expected Map (major type 5), got major type 6 (tagged - possibly Constr). Hex: d8 79 9f 18 2a ff";
  check_fault ~label:"r11-extra-map-exit-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: unMapData((Constr 0 [I 42])) failed: expected Map (major type 5), got major type 6 (tagged - possibly Constr). Hex: d8 79 9f 18 2a ff"

(* Lane 76 r11 probe r11-extra-map-exit-group: review r10 extra/map-exit-group witness: shared fault on both sides: Type mismatch: unMapData((Constr 0 [I 42])) failed: expected Map (major type 5), got major type 6 (tagged - possibly Constr). Hex: d8 79 9f 18 2a ff *)
let test_r11_extra_map_exit_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MD MAP-OF INTEGER TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING MK, VD IN MD ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD EXIT PERFORM END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-extra-map-exit-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-extra-map-exit-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-extra-map-exit-group: child failed: " ^ msg)
  in
  check_fault ~label:"r11-extra-map-exit-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: unMapData((Constr 0 [I 42])) failed: expected Map (major type 5), got major type 6 (tagged - possibly Constr). Hex: d8 79 9f 18 2a ff";
  check_fault ~label:"r11-extra-map-exit-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: unMapData((Constr 0 [I 42])) failed: expected Map (major type 5), got major type 6 (tagged - possibly Constr). Hex: d8 79 9f 18 2a ff"

(* Lane 76 r11 probe r11-extra-map-exit-table: review r10 extra/map-exit-table witness: shared fault on both sides: Type mismatch: unMapData((Constr 0 [I 42])) failed: expected Map (major type 5), got major type 6 (tagged - possibly Constr). Hex: d8 79 9f 18 2a ff *)
let test_r11_extra_map_exit_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 MD MAP-OF INTEGER TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING MK, VD IN MD ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD EXIT PERFORM END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-extra-map-exit-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-extra-map-exit-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-extra-map-exit-table: child failed: " ^ msg)
  in
  check_fault ~label:"r11-extra-map-exit-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: unMapData((Constr 0 [I 42])) failed: expected Map (major type 5), got major type 6 (tagged - possibly Constr). Hex: d8 79 9f 18 2a ff";
  check_fault ~label:"r11-extra-map-exit-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~head:"Type mismatch: unMapData((Constr 0 [I 42])) failed: expected Map (major type 5), got major type 6 (tagged - possibly Constr). Hex: d8 79 9f 18 2a ff"

(* Lane 76 r11 probe r11-extra-para1-after-direct: review r10 extra/para1-after-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con bytestring #)) *)
let test_r11_extra_para1_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 RES USAGE DATA.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM P. GOBACK RETURNING RES.
       P.
           MOVE 0 TO J. MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO RES.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-extra-para1-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-extra-para1-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-extra-para1-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-extra-para1-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-extra-para1-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-extra-para1-after-group: review r10 extra/para1-after-group witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con bytestring #)) *)
let test_r11_extra_para1_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 RES USAGE DATA.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM P. GOBACK RETURNING RES.
       P.
           MOVE 0 TO J. MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO GD. MOVE GA TO RES.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-extra-para1-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-extra-para1-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-extra-para1-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-extra-para1-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-extra-para1-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-extra-para1-after-table: review r10 extra/para1-after-table witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con bytestring #)) *)
let test_r11_extra_para1_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 RES USAGE DATA.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM P. GOBACK RETURNING RES.
       P.
           MOVE 0 TO J. MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). MOVE WT(1) TO RES.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-extra-para1-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-extra-para1-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-extra-para1-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-extra-para1-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-extra-para1-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-extra-para1-before-direct: review r10 extra/para1-before-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_extra_para1_before_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 RES USAGE DATA.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM P. GOBACK RETURNING RES.
       P.
           MOVE 0 TO J. MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM MOVE 1 TO J END-PERFORM.
           MOVE MV TO RES.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-extra-para1-before-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-extra-para1-before-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-extra-para1-before-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-extra-para1-before-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-extra-para1-before-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-extra-para1-before-group: review r10 extra/para1-before-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_extra_para1_before_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 RES USAGE DATA.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM P. GOBACK RETURNING RES.
       P.
           MOVE 0 TO J. MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM MOVE 1 TO J END-PERFORM.
           MOVE MV TO GD. MOVE GA TO RES.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-extra-para1-before-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-extra-para1-before-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-extra-para1-before-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-extra-para1-before-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-extra-para1-before-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-extra-para1-before-table: review r10 extra/para1-before-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_extra_para1_before_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 RES USAGE DATA.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM P. GOBACK RETURNING RES.
       P.
           MOVE 0 TO J. MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM MOVE 1 TO J END-PERFORM.
           MOVE MV TO WT(1). MOVE WT(1) TO RES.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-extra-para1-before-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-extra-para1-before-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-extra-para1-before-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-extra-para1-before-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-extra-para1-before-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-after-cycle-direct: review r10 loop-agent/after-cycle-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_after_cycle_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM CYCLE END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-after-cycle-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-after-cycle-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-after-cycle-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-after-cycle-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-after-cycle-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-after-cycle-group: review r10 loop-agent/after-cycle-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_after_cycle_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM CYCLE END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-after-cycle-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-after-cycle-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-after-cycle-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-after-cycle-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-after-cycle-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-after-cycle-table: review r10 loop-agent/after-cycle-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_after_cycle_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM CYCLE END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-after-cycle-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-after-cycle-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-after-cycle-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-after-cycle-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-after-cycle-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-after-exit-direct: review r10 loop-agent/after-exit-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_after_exit_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-after-exit-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-after-exit-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-after-exit-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-after-exit-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-after-exit-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-after-exit-group: review r10 loop-agent/after-exit-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_after_exit_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-after-exit-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-after-exit-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-after-exit-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-after-exit-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-after-exit-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-after-exit-table: review r10 loop-agent/after-exit-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_after_exit_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-after-exit-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-after-exit-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-after-exit-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-after-exit-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-after-exit-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-after-goback-direct: review r10 loop-agent/after-goback-direct witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_after_goback_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J GOBACK RETURNING MV END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-after-goback-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-after-goback-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-after-goback-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-after-goback-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-after-goback-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-after-goback-group: review r10 loop-agent/after-goback-group witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_after_goback_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J GOBACK RETURNING MV END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-after-goback-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-after-goback-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-after-goback-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-after-goback-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-after-goback-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-after-goback-table: review r10 loop-agent/after-goback-table witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_after_goback_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J GOBACK RETURNING MV END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-after-goback-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-after-goback-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-after-goback-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-after-goback-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-after-goback-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-before-cycle-direct: review r10 loop-agent/before-cycle-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_before_cycle_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM CYCLE MOVE 1 TO J END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-before-cycle-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-before-cycle-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-before-cycle-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-before-cycle-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-before-cycle-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-before-cycle-group: review r10 loop-agent/before-cycle-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_before_cycle_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM CYCLE MOVE 1 TO J END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-before-cycle-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-before-cycle-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-before-cycle-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-before-cycle-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-before-cycle-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-before-cycle-table: review r10 loop-agent/before-cycle-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_before_cycle_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM CYCLE MOVE 1 TO J END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-before-cycle-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-before-cycle-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-before-cycle-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-before-cycle-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-before-cycle-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-before-exit-direct: review r10 loop-agent/before-exit-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_before_exit_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM MOVE 1 TO J END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-before-exit-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-before-exit-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-before-exit-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-before-exit-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-before-exit-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-before-exit-group: review r10 loop-agent/before-exit-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_before_exit_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM MOVE 1 TO J END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-before-exit-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-before-exit-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-before-exit-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-before-exit-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-before-exit-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-before-exit-table: review r10 loop-agent/before-exit-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_before_exit_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM MOVE 1 TO J END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-before-exit-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-before-exit-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-before-exit-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-before-exit-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-before-exit-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-before-goback-direct: review r10 loop-agent/before-goback-direct witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_before_goback_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J GOBACK RETURNING MV MOVE 1 TO J END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-before-goback-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-before-goback-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-before-goback-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-before-goback-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-before-goback-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-before-goback-group: review r10 loop-agent/before-goback-group witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_before_goback_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J GOBACK RETURNING MV MOVE 1 TO J END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-before-goback-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-before-goback-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-before-goback-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-before-goback-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-before-goback-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-before-goback-table: review r10 loop-agent/before-goback-table witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_before_goback_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J GOBACK RETURNING MV MOVE 1 TO J END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-before-goback-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-before-goback-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-before-goback-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-before-goback-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-before-goback-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-nested-after-after-direct: review r10 loop-agent/nested-after-after-direct witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_nested_after_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-after-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-after-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-after-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-after-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-nested-after-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-nested-after-after-group: review r10 loop-agent/nested-after-after-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_nested_after_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-after-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-after-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-after-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-after-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-nested-after-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-nested-after-after-table: review r10 loop-agent/nested-after-after-table witness: HEAD == BASE (program 1.1.0 (con data (I 42))) *)
let test_r11_loop_agent_nested_after_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-after-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-after-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-after-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-after-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-nested-after-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-nested-after-before-direct: review r10 loop-agent/nested-after-before-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_nested_after_before_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM UNTIL K = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO K END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-after-before-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-after-before-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-after-before-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-after-before-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-nested-after-before-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-nested-after-before-group: review r10 loop-agent/nested-after-before-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_nested_after_before_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM UNTIL K = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO K END-PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-after-before-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-after-before-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-after-before-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-after-before-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-nested-after-before-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-nested-after-before-table: review r10 loop-agent/nested-after-before-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_nested_after_before_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM UNTIL K = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO K END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-after-before-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-after-before-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-after-before-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-after-before-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-nested-after-before-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-nested-after-times-direct: review r10 loop-agent/nested-after-times-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_nested_after_times_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-after-times-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-after-times-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-after-times-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-after-times-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-nested-after-times-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-nested-after-times-group: review r10 loop-agent/nested-after-times-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_nested_after_times_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-after-times-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-after-times-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-after-times-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-after-times-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-nested-after-times-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-nested-after-times-table: review r10 loop-agent/nested-after-times-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_nested_after_times_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-after-times-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-after-times-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-after-times-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-after-times-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-nested-after-times-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-nested-before-after-direct: review r10 loop-agent/nested-before-after-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_nested_before_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM MOVE 1 TO J END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-before-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-before-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-before-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-before-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-nested-before-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-nested-before-after-group: review r10 loop-agent/nested-before-after-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_nested_before_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM MOVE 1 TO J END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-before-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-before-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-before-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-before-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-nested-before-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-nested-before-after-table: review r10 loop-agent/nested-before-after-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_nested_before_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM MOVE 1 TO J END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-before-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-before-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-before-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-before-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-nested-before-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-nested-before-before-direct: review r10 loop-agent/nested-before-before-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_nested_before_before_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 PERFORM UNTIL K = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO K END-PERFORM MOVE 1 TO J END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-before-before-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-before-before-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-before-before-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-before-before-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-nested-before-before-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-nested-before-before-group: review r10 loop-agent/nested-before-before-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_nested_before_before_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 PERFORM UNTIL K = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO K END-PERFORM MOVE 1 TO J END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-before-before-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-before-before-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-before-before-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-before-before-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-nested-before-before-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-nested-before-before-table: review r10 loop-agent/nested-before-before-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_nested_before_before_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 PERFORM UNTIL K = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO K END-PERFORM MOVE 1 TO J END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-before-before-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-before-before-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-before-before-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-before-before-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-nested-before-before-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-nested-before-times-direct: review r10 loop-agent/nested-before-times-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_nested_before_times_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM MOVE 1 TO J END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-before-times-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-before-times-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-before-times-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-before-times-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-nested-before-times-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-nested-before-times-group: review r10 loop-agent/nested-before-times-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_nested_before_times_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM MOVE 1 TO J END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-before-times-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-before-times-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-before-times-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-before-times-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-nested-before-times-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-nested-before-times-table: review r10 loop-agent/nested-before-times-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_nested_before_times_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM MOVE 1 TO J END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-before-times-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-before-times-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-before-times-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-before-times-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-nested-before-times-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-nested-table: review r10 loop-agent/nested-table witness: HEAD == BASE (program 1.1.0 (con data (I 42))) *)
let test_r11_loop_agent_nested_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD
           END-PERFORM
           END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-nested-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-nested-times-after-direct: review r10 loop-agent/nested-times-after-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_nested_times_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-times-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-times-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-times-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-times-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-nested-times-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-nested-times-after-group: review r10 loop-agent/nested-times-after-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_nested_times_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-times-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-times-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-times-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-times-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-nested-times-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-nested-times-after-table: review r10 loop-agent/nested-times-after-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_nested_times_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-times-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-times-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-times-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-times-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-nested-times-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-nested-times-before-direct: review r10 loop-agent/nested-times-before-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_nested_times_before_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM UNTIL K = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO K END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-times-before-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-times-before-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-times-before-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-times-before-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-nested-times-before-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-nested-times-before-group: review r10 loop-agent/nested-times-before-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_nested_times_before_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM UNTIL K = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO K END-PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-times-before-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-times-before-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-times-before-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-times-before-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-nested-times-before-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-nested-times-before-table: review r10 loop-agent/nested-times-before-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_nested_times_before_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM UNTIL K = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO K END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-times-before-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-times-before-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-times-before-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-times-before-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-nested-times-before-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-nested-times-times-direct: review r10 loop-agent/nested-times-times-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_nested_times_times_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-times-times-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-times-times-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-times-times-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-times-times-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-nested-times-times-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-nested-times-times-group: review r10 loop-agent/nested-times-times-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_nested_times_times_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-times-times-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-times-times-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-times-times-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-times-times-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-nested-times-times-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-nested-times-times-table: review r10 loop-agent/nested-times-times-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_nested_times_times_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-times-times-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-times-times-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-times-times-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-times-times-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-nested-times-times-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-after-after-direct: review r10 loop-agent/nested-vary-after-after-direct witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_nested_vary_after_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-after-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-after-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-after-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-after-after-group: review r10 loop-agent/nested-vary-after-after-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_nested_vary_after_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-after-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-after-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-after-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-after-after-table: review r10 loop-agent/nested-vary-after-after-table witness: HEAD == BASE (program 1.1.0 (con data (I 42))) *)
let test_r11_loop_agent_nested_vary_after_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-after-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-after-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-after-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-after-before-direct: review r10 loop-agent/nested-vary-after-before-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_nested_vary_after_before_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 PERFORM UNTIL K = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO K END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-after-before-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-after-before-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-after-before-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-before-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-before-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-after-before-group: review r10 loop-agent/nested-vary-after-before-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_nested_vary_after_before_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 PERFORM UNTIL K = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO K END-PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-after-before-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-after-before-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-after-before-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-before-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-before-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-after-before-table: review r10 loop-agent/nested-vary-after-before-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_nested_vary_after_before_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 PERFORM UNTIL K = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO K END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-after-before-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-after-before-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-after-before-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-before-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-before-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-after-times-direct: review r10 loop-agent/nested-vary-after-times-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_nested_vary_after_times_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-after-times-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-after-times-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-after-times-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-times-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-times-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-after-times-group: review r10 loop-agent/nested-vary-after-times-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_nested_vary_after_times_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-after-times-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-after-times-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-after-times-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-times-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-times-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-after-times-table: review r10 loop-agent/nested-vary-after-times-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_nested_vary_after_times_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-after-times-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-after-times-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-after-times-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-times-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-after-times-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-before-after-direct: review r10 loop-agent/nested-vary-before-after-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_nested_vary_before_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-before-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-before-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-before-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-before-after-group: review r10 loop-agent/nested-vary-before-after-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_nested_vary_before_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-before-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-before-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-before-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-before-after-table: review r10 loop-agent/nested-vary-before-after-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_nested_vary_before_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-before-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-before-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-before-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-before-before-direct: review r10 loop-agent/nested-vary-before-before-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_nested_vary_before_before_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 PERFORM UNTIL K = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO K END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-before-before-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-before-before-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-before-before-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-before-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-before-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-before-before-group: review r10 loop-agent/nested-vary-before-before-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_nested_vary_before_before_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 PERFORM UNTIL K = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO K END-PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-before-before-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-before-before-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-before-before-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-before-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-before-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-before-before-table: review r10 loop-agent/nested-vary-before-before-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_nested_vary_before_before_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 PERFORM UNTIL K = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO K END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-before-before-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-before-before-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-before-before-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-before-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-before-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-before-times-direct: review r10 loop-agent/nested-vary-before-times-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_nested_vary_before_times_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-before-times-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-before-times-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-before-times-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-times-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-times-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-before-times-group: review r10 loop-agent/nested-vary-before-times-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_nested_vary_before_times_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-before-times-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-before-times-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-before-times-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-times-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-times-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-nested-vary-before-times-table: review r10 loop-agent/nested-vary-before-times-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_nested_vary_before_times_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-nested-vary-before-times-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-nested-vary-before-times-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-nested-vary-before-times-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-times-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-nested-vary-before-times-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-ordinary-after-after-direct: review r10 loop-agent/ordinary-after-after-direct witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_ordinary_after_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 MOVE 42 TO MV END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-ordinary-after-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-ordinary-after-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-ordinary-after-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-ordinary-after-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-ordinary-after-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-ordinary-after-after-group: review r10 loop-agent/ordinary-after-after-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_ordinary_after_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 MOVE 42 TO MV END-PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-ordinary-after-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-ordinary-after-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-ordinary-after-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-ordinary-after-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-ordinary-after-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-ordinary-after-after-table: review r10 loop-agent/ordinary-after-after-table witness: HEAD == BASE (program 1.1.0 (con data (I 42))) *)
let test_r11_loop_agent_ordinary_after_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 MOVE 42 TO MV END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-ordinary-after-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-ordinary-after-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-ordinary-after-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-ordinary-after-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-ordinary-after-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-ordinary-after-before-direct: review r10 loop-agent/ordinary-after-before-direct witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_ordinary_after_before_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM UNTIL J = 1 MOVE 42 TO MV MOVE 1 TO J END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-ordinary-after-before-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-ordinary-after-before-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-ordinary-after-before-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-ordinary-after-before-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-ordinary-after-before-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-ordinary-after-before-group: review r10 loop-agent/ordinary-after-before-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_ordinary_after_before_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM UNTIL J = 1 MOVE 42 TO MV MOVE 1 TO J END-PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-ordinary-after-before-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-ordinary-after-before-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-ordinary-after-before-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-ordinary-after-before-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-ordinary-after-before-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-ordinary-after-before-table: review r10 loop-agent/ordinary-after-before-table witness: HEAD == BASE (program 1.1.0 (con data (I 42))) *)
let test_r11_loop_agent_ordinary_after_before_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM UNTIL J = 1 MOVE 42 TO MV MOVE 1 TO J END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-ordinary-after-before-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-ordinary-after-before-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-ordinary-after-before-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-ordinary-after-before-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-ordinary-after-before-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-ordinary-after-times-direct: review r10 loop-agent/ordinary-after-times-direct witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_ordinary_after_times_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM 1 TIMES MOVE 42 TO MV END-PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-ordinary-after-times-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-ordinary-after-times-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-ordinary-after-times-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-ordinary-after-times-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-ordinary-after-times-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-ordinary-after-times-group: review r10 loop-agent/ordinary-after-times-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_ordinary_after_times_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM 1 TIMES MOVE 42 TO MV END-PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-ordinary-after-times-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-ordinary-after-times-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-ordinary-after-times-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-ordinary-after-times-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-ordinary-after-times-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-ordinary-after-times-table: review r10 loop-agent/ordinary-after-times-table witness: HEAD == BASE (program 1.1.0 (con data (I 42))) *)
let test_r11_loop_agent_ordinary_after_times_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM 1 TIMES MOVE 42 TO MV END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-ordinary-after-times-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-ordinary-after-times-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-ordinary-after-times-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-ordinary-after-times-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-ordinary-after-times-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-para-after-direct: review r10 loop-agent/para-after-direct witness.
   def/O0 paste P (lane 86 r3 F3: nested handler write loop-carried): HEAD (con integer 42);
   BASE empty bytes (old result-binding quirk). b0 shares the 2-site P:
   the nested handler write reaches, HEAD == BASE native 42. *)
let test_r11_loop_agent_para_after_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 RES USAGE DATA.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM P. PERFORM P. GOBACK RETURNING RES.
       P.
           MOVE 0 TO J. MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO RES.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-para-after-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-para-after-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-para-after-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-para-after-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-para-after-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-para-after-group: review r10 loop-agent/para-after-group witness.
   def/O0 paste P (lane 86 r3 F3): HEAD (con integer 7), GA untouched;
   BASE empty bytes (old result-binding quirk). b0 shares the 2-site P:
   HEAD == BASE silent no-op 7. *)
let test_r11_loop_agent_para_after_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 RES USAGE DATA.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM P. PERFORM P. GOBACK RETURNING RES.
       P.
           MOVE 0 TO J. MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO GD. MOVE GA TO RES.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-para-after-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-para-after-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-para-after-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-para-after-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-para-after-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-para-after-table: review r10 loop-agent/para-after-table witness.
   def/O0 paste P (lane 86 r3 F3: nested handler write loop-carried): HEAD (con data (I 42));
   BASE empty bytes (old result-binding quirk). b0 shares the 2-site P:
   the nested handler write reaches, HEAD == BASE Data I42. *)
let test_r11_loop_agent_para_after_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 RES USAGE DATA.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM P. PERFORM P. GOBACK RETURNING RES.
       P.
           MOVE 0 TO J. MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM END-PERFORM.
           MOVE MV TO WT(1). MOVE WT(1) TO RES.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-para-after-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-para-after-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-para-after-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-para-after-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-para-after-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-para-before-direct: review r10 loop-agent/para-before-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_para_before_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 RES USAGE DATA.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM P. PERFORM P. GOBACK RETURNING RES.
       P.
           MOVE 0 TO J. MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM MOVE 1 TO J END-PERFORM.
           MOVE MV TO RES.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-para-before-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-para-before-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-para-before-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-para-before-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-para-before-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-para-before-group: review r10 loop-agent/para-before-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_para_before_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 RES USAGE DATA.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM P. PERFORM P. GOBACK RETURNING RES.
       P.
           MOVE 0 TO J. MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM MOVE 1 TO J END-PERFORM.
           MOVE MV TO GD. MOVE GA TO RES.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-para-before-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-para-before-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-para-before-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-para-before-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-para-before-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-para-before-table: review r10 loop-agent/para-before-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_para_before_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 RES USAGE DATA.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM P. PERFORM P. GOBACK RETURNING RES.
       P.
           MOVE 0 TO J. MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM UNTIL J = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD END-PERFORM MOVE 1 TO J END-PERFORM.
           MOVE MV TO WT(1). MOVE WT(1) TO RES.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-para-before-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-para-before-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-para-before-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-para-before-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-para-before-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-times-cycle-direct: review r10 loop-agent/times-cycle-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_times_cycle_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM CYCLE END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-times-cycle-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-times-cycle-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-times-cycle-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-times-cycle-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-times-cycle-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-times-cycle-group: review r10 loop-agent/times-cycle-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_times_cycle_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM CYCLE END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-times-cycle-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-times-cycle-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-times-cycle-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-times-cycle-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-times-cycle-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-times-cycle-table: review r10 loop-agent/times-cycle-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_times_cycle_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM CYCLE END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-times-cycle-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-times-cycle-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-times-cycle-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-times-cycle-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-times-cycle-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-times-exit-direct: review r10 loop-agent/times-exit-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_times_exit_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-times-exit-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-times-exit-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-times-exit-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-times-exit-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-times-exit-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-times-exit-group: review r10 loop-agent/times-exit-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_times_exit_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-times-exit-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-times-exit-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-times-exit-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-times-exit-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-times-exit-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-times-exit-table: review r10 loop-agent/times-exit-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_times_exit_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-times-exit-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-times-exit-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-times-exit-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-times-exit-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-times-exit-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-times-goback-direct: review r10 loop-agent/times-goback-direct witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_times_goback_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J GOBACK RETURNING MV END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-times-goback-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-times-goback-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-times-goback-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-times-goback-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-times-goback-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-times-goback-group: review r10 loop-agent/times-goback-group witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_times_goback_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J GOBACK RETURNING MV END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-times-goback-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-times-goback-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-times-goback-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-times-goback-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-times-goback-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-times-goback-table: review r10 loop-agent/times-goback-table witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_times_goback_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J GOBACK RETURNING MV END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-times-goback-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-times-goback-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-times-goback-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-times-goback-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-times-goback-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-vary-after-cycle-direct: review r10 loop-agent/vary-after-cycle-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_vary_after_cycle_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM CYCLE END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-after-cycle-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-after-cycle-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-after-cycle-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-after-cycle-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-vary-after-cycle-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-vary-after-cycle-group: review r10 loop-agent/vary-after-cycle-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_vary_after_cycle_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM CYCLE END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-after-cycle-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-after-cycle-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-after-cycle-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-after-cycle-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-vary-after-cycle-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-vary-after-cycle-table: review r10 loop-agent/vary-after-cycle-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_vary_after_cycle_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM CYCLE END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-after-cycle-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-after-cycle-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-after-cycle-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-after-cycle-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-vary-after-cycle-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-vary-after-exit-direct: review r10 loop-agent/vary-after-exit-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_vary_after_exit_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-after-exit-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-after-exit-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-after-exit-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-after-exit-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-vary-after-exit-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-vary-after-exit-group: review r10 loop-agent/vary-after-exit-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_vary_after_exit_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-after-exit-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-after-exit-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-after-exit-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-after-exit-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-vary-after-exit-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-vary-after-exit-table: review r10 loop-agent/vary-after-exit-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_vary_after_exit_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-after-exit-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-after-exit-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-after-exit-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-after-exit-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-vary-after-exit-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-vary-after-goback-direct: review r10 loop-agent/vary-after-goback-direct witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_vary_after_goback_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J GOBACK RETURNING MV END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-after-goback-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-after-goback-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-after-goback-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-after-goback-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-vary-after-goback-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-vary-after-goback-group: review r10 loop-agent/vary-after-goback-group witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_vary_after_goback_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J GOBACK RETURNING MV END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-after-goback-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-after-goback-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-after-goback-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-after-goback-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-vary-after-goback-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-vary-after-goback-table: review r10 loop-agent/vary-after-goback-table witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_vary_after_goback_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J GOBACK RETURNING MV END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-after-goback-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-after-goback-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-after-goback-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-after-goback-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-vary-after-goback-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-vary-before-cycle-direct: review r10 loop-agent/vary-before-cycle-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_vary_before_cycle_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM CYCLE END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-before-cycle-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-before-cycle-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-before-cycle-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-before-cycle-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-vary-before-cycle-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-vary-before-cycle-group: review r10 loop-agent/vary-before-cycle-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_vary_before_cycle_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM CYCLE END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-before-cycle-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-before-cycle-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-before-cycle-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-before-cycle-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-vary-before-cycle-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-vary-before-cycle-table: review r10 loop-agent/vary-before-cycle-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_vary_before_cycle_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM CYCLE END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-before-cycle-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-before-cycle-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-before-cycle-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-before-cycle-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-vary-before-cycle-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-vary-before-exit-direct: review r10 loop-agent/vary-before-exit-direct witness: lane 86 r3 F3 HEAD (loop-carried handler write) over BASE (program 1.1.0 (con data (I 7))) *)
let test_r11_loop_agent_vary_before_exit_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-before-exit-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-before-exit-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-before-exit-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-before-exit-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-vary-before-exit-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-vary-before-exit-group: review r10 loop-agent/vary-before-exit-group witness: HEAD == BASE (program 1.1.0 (con integer 7)) *)
let test_r11_loop_agent_vary_before_exit_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-before-exit-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-before-exit-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-before-exit-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-before-exit-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))";
  check_accept_value ~label:"r11-loop-agent-vary-before-exit-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 7))"

(* Lane 76 r11 probe r11-loop-agent-vary-before-exit-table: review r10 loop-agent/vary-before-exit-table witness: lane 86 r3 F3 (loop-carried handler write): HEAD accepts (con data (I 42)); BASE faulted Type mismatch: Expected integer constant *)
let test_r11_loop_agent_vary_before_exit_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J EXIT PERFORM END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-before-exit-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-before-exit-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-before-exit-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-before-exit-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))";
  check_accept_value ~label:"r11-loop-agent-vary-before-exit-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con data (I 42)))"

(* Lane 76 r11 probe r11-loop-agent-vary-before-goback-direct: review r10 loop-agent/vary-before-goback-direct witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_vary_before_goback_direct _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J GOBACK RETURNING MV END-PERFORM.
           GOBACK RETURNING MV.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-before-goback-direct" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-before-goback-direct: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-before-goback-direct: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-before-goback-direct" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-vary-before-goback-direct-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-vary-before-goback-group: review r10 loop-agent/vary-before-goback-group witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_vary_before_goback_group _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J GOBACK RETURNING MV END-PERFORM.
           MOVE MV TO GD. GOBACK RETURNING GA.
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-before-goback-group" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-before-goback-group: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-before-goback-group: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-before-goback-group" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-vary-before-goback-group-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"

(* Lane 76 r11 probe r11-loop-agent-vary-before-goback-table: review r10 loop-agent/vary-before-goback-table witness: HEAD == BASE (program 1.1.0 (con integer 42)) *)
let test_r11_loop_agent_vary_before_goback_table _ =
  require_pluc ();
  let src = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 K PIC 9 VALUE 0.
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 ADD 1 TO K NOT ON SIZE ERROR MOVE 42 TO MV END-ADD MOVE 1 TO J GOBACK RETURNING MV END-PERFORM.
           MOVE MV TO WT(1). GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
|} in
  let compile budget =
    match fork_compile ~label:"r11-loop-agent-vary-before-goback-table" ~source:src ~budget with
    | `Ok uplc -> uplc
    | `Refused text ->
        assert_failure ("r11-loop-agent-vary-before-goback-table: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("r11-loop-agent-vary-before-goback-table: child failed: " ^ msg)
  in
  check_accept_value ~label:"r11-loop-agent-vary-before-goback-table" ~uplc:(compile None)
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))";
  check_accept_value ~label:"r11-loop-agent-vary-before-goback-table-b0" ~uplc:(compile (Some 0))
    ~arg:(spending_arg d_mm) ~want:"(program 1.1.0 (con integer 42))"


let suite =
  "reg_CBL85_move_data_to_group"
  >::: [
         (* Kept M2 matrix. *)
         "lk_elem_constr_to_data" >:: test_lk_elem_constr_to_data;
         "lk_elem_qual_constr_to_data"
         >:: test_lk_elem_qual_constr_to_data;
         "lk_elem_int_to_data" >:: test_lk_elem_int_to_data;
         "ws_elem_int_to_data" >:: test_ws_elem_int_to_data;
         "ws_elem_qual_int_to_data" >:: test_ws_elem_qual_int_to_data;
         "lk_elem_constr_negative" >:: test_lk_elem_constr_negative;
         "lk_scalar_to_data" >:: test_lk_scalar_to_data;
         "data_elem_int_to_pic9" >:: test_data_elem_int_to_pic9;
         "malformed_constr_to_pic9" >:: test_malformed_constr_to_pic9;
         "malformed_constr_to_picx" >:: test_malformed_constr_to_picx;
         "malformed_int_to_picx" >:: test_malformed_int_to_picx;
         (* N3 nested-leaf values. *)
         "n3_nested_to_data" >:: test_n3_nested_to_data;
         "n3_nested_shared_b0" >:: test_n3_nested_shared_b0;
         "n3_nested_qualified" >:: test_n3_nested_qualified;
         "n3_nested_ws" >:: test_n3_nested_ws;
         "n3_malformed_to_pic9" >:: test_n3_malformed_to_pic9;
         (* CBL-85 refusals: scalar LINKAGE, pasted and shared. *)
         refusal_case ~tag:"SC-pasted" ~ws:gd_ws ~link:linkage_rec2
           ~move:"           MOVE EXPECTED TO GD.\n" ~budget:None
           ~shared:false;
         refusal_case ~tag:"SC-pasted-b0" ~ws:gd_ws ~link:linkage_rec2
           ~move:"           MOVE EXPECTED TO GD.\n" ~budget:(Some 0)
           ~shared:false;
         refusal_case ~tag:"SC-shared" ~ws:gd_ws ~link:linkage_rec2
           ~move:"           MOVE EXPECTED TO GD.\n" ~budget:None
           ~shared:true;
         refusal_case ~tag:"SC-shared-b0" ~ws:gd_ws ~link:linkage_rec2
           ~move:"           MOVE EXPECTED TO GD.\n" ~budget:(Some 0)
           ~shared:true;
         (* CBL-85 refusals: element LINKAGE, pasted and shared. *)
         refusal_case ~tag:"EL-pasted" ~ws:gd_ws ~link:linkage_rec2
           ~move:"           MOVE DN(2) TO GD.\n" ~budget:None ~shared:false;
         refusal_case ~tag:"EL-pasted-b0" ~ws:gd_ws ~link:linkage_rec2
           ~move:"           MOVE DN(2) TO GD.\n" ~budget:(Some 0)
           ~shared:false;
         refusal_case ~tag:"EL-shared" ~ws:gd_ws ~link:linkage_rec2
           ~move:"           MOVE DN(2) TO GD.\n" ~budget:None ~shared:true;
         refusal_case ~tag:"EL-shared-b0" ~ws:gd_ws ~link:linkage_rec2
           ~move:"           MOVE DN(2) TO GD.\n" ~budget:(Some 0)
           ~shared:true;
         (* CBL-85 refusals: WS scalar, WS element, qualified forms. *)
         refusal_case ~tag:"WSC-pasted" ~ws:("       01 WS-D USAGE DATA.\n" ^ gd_ws)
           ~link:linkage_rec2 ~move:"           MOVE WS-D TO GD.\n"
           ~budget:None ~shared:false;
         refusal_case ~tag:"WSEL-shared-b0"
           ~ws:("       01 WS-T USAGE DATA OCCURS 3 TIMES.\n" ^ gd_ws)
           ~link:linkage_rec2 ~move:"           MOVE WS-T(2) TO GD.\n"
           ~budget:(Some 0) ~shared:true;
         refusal_case ~tag:"QEL-pasted" ~ws:gd_ws ~link:linkage_rec2
           ~move:"           MOVE DN OF REC2 (2) TO GD.\n" ~budget:None
           ~shared:false;
         refusal_case ~tag:"QSC-shared-b0" ~ws:gd_ws ~link:linkage_rec2
           ~move:"           MOVE EXPECTED OF DATUM TO GD.\n"
           ~budget:(Some 0) ~shared:true;
         (* Lane 76 ITEM A: every Data-valued source into a group. *)
         refusal_case_select ~tag:"SEL-pasted" ~ws:gd_ws ~link:linkage_rec2
           ~select:select_keyhash ~move:"           MOVE SLX TO GD.\n"
           ~budget:None ~shared:false;
         refusal_case_select ~tag:"SEL-shared-b0" ~ws:gd_ws
           ~link:linkage_rec2 ~select:select_keyhash
           ~move:"           MOVE SLX TO GD.\n" ~budget:(Some 0)
           ~shared:true;
         "sel_utxo_to_group" >:: test_sel_utxo_to_group;
         "sel_utxo_to_group_shared_b0" >:: test_sel_utxo_to_group_shared_b0;
         "spending_utxo_to_group" >:: test_spending_utxo_to_group;
         "spending_utxo_to_group_shared_b0"
         >:: test_spending_utxo_to_group_shared_b0;
         "policy_id_to_group_ok" >:: test_policy_id_to_group_ok;
         "call_rewritten_to_group_ok" >:: test_call_rewritten_to_group_ok;
         "call_rewritten_to_group_shared_b0"
         >:: test_call_rewritten_to_group_shared_b0;
         "map_homonym_to_group_ok" >:: test_map_homonym_to_group_ok;
         "map_homonym_to_group_shared_b0"
         >:: test_map_homonym_to_group_shared_b0;
         "match_rewritten_to_group_ok" >:: test_match_rewritten_to_group_ok;
         "match_rewritten_to_group_shared_b0"
         >:: test_match_rewritten_to_group_shared_b0;
         "call_rewritten_to_data_elem_ok"
         >:: test_call_rewritten_to_data_elem_ok;
         "map_data_to_group" >:: test_map_data_to_group;
         "map_data_to_group_shared_b0"
         >:: test_map_data_to_group_shared_b0;
         "map_int_to_group_ok" >:: test_map_int_to_group_ok;
         "match_data_to_group_ok" >:: test_match_data_to_group_ok;
         "match_data_to_group_shared_b0"
         >:: test_match_data_to_group_shared_b0;
         "call_data_to_group" >:: test_call_data_to_group;
         "call_data_to_group_shared_b0"
         >:: test_call_data_to_group_shared_b0;
         "fn_bdata_to_group" >:: test_fn_bdata_to_group;
         "fn_bdata_to_group_shared_b0"
         >:: test_fn_bdata_to_group_shared_b0;
         "fn_idata_to_group" >:: test_fn_idata_to_group;
         "fn_constr_to_group" >:: test_fn_constr_to_group;
         "fn_int_to_group_ok" >:: test_fn_int_to_group_ok;
         "sel_data_to_data_ok" >:: test_sel_data_to_data_ok;
         "fn_data_to_data_ok" >:: test_fn_data_to_data_ok;
         "match_data_to_data_ok" >:: test_match_data_to_data_ok;
         "call_data_to_data_ok" >:: test_call_data_to_data_ok;
         (* Lane 76 ITEM B: DATA table element takes its writes' kind. *)
         "wbytes_to_data_elem" >:: test_wbytes_to_data_elem;
         "wbytes_to_data_elem_shared_b0"
         >:: test_wbytes_to_data_elem_shared_b0;
         "wpicx_to_data_elem" >:: test_wpicx_to_data_elem;
         "wdata_to_data_elem" >:: test_wdata_to_data_elem;
         "wdyn_bytes_to_data_elem" >:: test_wdyn_bytes_to_data_elem;
         "wdyn_data_to_data_elem" >:: test_wdyn_data_to_data_elem;
         "wbytes_elem_to_pic9" >:: test_wbytes_elem_to_pic9;
         "wdata_elem_to_pic9" >:: test_wdata_elem_to_pic9;
         "wint_elem_to_picx" >:: test_wint_elem_to_picx;
         (* Lane 76 r3: round-1 and review-r2 probes. *)
         "call-pasted" >:: test_r1_call_pasted;
         "call-shared" >:: test_r1_call_shared;
         "ctrl-grp-pasted" >:: test_r1_ctrl_grp_pasted;
         "ctrl-pic9-pasted" >:: test_r1_ctrl_pic9_pasted;
         "ctrl-pic9-shared" >:: test_r1_ctrl_pic9_shared;
         "ctrl-table-pasted" >:: test_r1_ctrl_table_pasted;
         "ctrl-wsd-pasted" >:: test_r1_ctrl_wsd_pasted;
         "ctrl-wsd-shared" >:: test_r1_ctrl_wsd_shared;
         "ctrl-wsel-pasted" >:: test_r1_ctrl_wsel_pasted;
         "fn-bdata-pasted" >:: test_r1_fn_bdata_pasted;
         "fn-constr-pasted" >:: test_r1_fn_constr_pasted;
         "fn-head-pasted" >:: test_r1_fn_head_pasted;
         "fn-idata-pasted" >:: test_r1_fn_idata_pasted;
         "fn-int-pasted" >:: test_r1_fn_int_pasted;
         "fn-shared" >:: test_r1_fn_shared;
         "map-int-pasted" >:: test_r1_map_int_pasted;
         "map-pasted" >:: test_r1_map_pasted;
         "map-shared" >:: test_r1_map_shared;
         "match-pasted" >:: test_r1_match_pasted;
         "match-shared" >:: test_r1_match_shared;
         "ng-fn-to-data" >:: test_r1_ng_fn_to_data;
         "ng-fn-to-picx" >:: test_r1_ng_fn_to_picx;
         "ng-sel-to-data" >:: test_r1_ng_sel_to_data;
         "scriptparam-pasted" >:: test_r1_scriptparam_pasted;
         "sel-pasted" >:: test_r1_sel_pasted;
         "sel-shared" >:: test_r1_sel_shared;
         "sel-utxo-pasted" >:: test_r1_sel_utxo_pasted;
         "w-bytes-pasted" >:: test_r1_w_bytes_pasted;
         "w-bytes-shared" >:: test_r1_w_bytes_shared;
         "w-data-pasted" >:: test_r1_w_data_pasted;
         "w-int-pasted" >:: test_r1_w_int_pasted;
         "w-pic9-pasted" >:: test_r1_w_pic9_pasted;
         "w-picx-pasted" >:: test_r1_w_picx_pasted;
         "a-ctrl-wsd-pasted" >:: test_r2_a_ctrl_wsd_pasted;
         "a-ctrl-wsel-pasted" >:: test_r2_a_ctrl_wsel_pasted;
         "a-fn-bdata-pasted" >:: test_r2_a_fn_bdata_pasted;
         "a-fn-constr-pasted" >:: test_r2_a_fn_constr_pasted;
         "a-fn-head-pasted" >:: test_r2_a_fn_head_pasted;
         "a-fn-idata-pasted" >:: test_r2_a_fn_idata_pasted;
         "a-scriptparam-pasted" >:: test_r2_a_scriptparam_pasted;
         "q1-call-rewrite" >:: test_r2_q1_call_rewrite;
         "q1-call-rewrite-elem" >:: test_r2_q1_call_rewrite_elem;
         "q1-call-rewrite-holds" >:: test_r2_q1_call_rewrite_holds;
         "q1-call-rewrite-para" >:: test_r2_q1_call_rewrite_para;
         "q1-call-rewrite-shared" >:: test_r2_q1_call_rewrite_shared;
         "q1-map-after" >:: test_r2_q1_map_after;
         "q1-map-homonym" >:: test_r2_q1_map_homonym;
         "q1-map-homonym-holds" >:: test_r2_q1_map_homonym_holds;
         "q1-map-homonym-shared-r2" >:: test_r2_q1_map_homonym_shared_r2;
         "q1-match-binary" >:: test_r2_q1_match_binary;
         "q1-match-binary-holds" >:: test_r2_q1_match_binary_holds;
         "q1-match-binary-shared-r2" >:: test_r2_q1_match_binary_shared_r2;
         "q2-call" >:: test_r2_q2_call;
         "q2-call-into-data-ok" >:: test_r2_q2_call_into_data_ok;
         "q2-call-shared-r2" >:: test_r2_q2_call_shared_r2;
         "q2-current-policy" >:: test_r2_q2_current_policy;
         "q2-current-utxo" >:: test_r2_q2_current_utxo;
         "q2-current-utxo-shared-r2" >:: test_r2_q2_current_utxo_shared_r2;
         "q2-elem-dyn" >:: test_r2_q2_elem_dyn;
         "q2-fn-len" >:: test_r2_q2_fn_len;
         "q2-fn-list" >:: test_r2_q2_fn_list;
         "q2-fn-tail" >:: test_r2_q2_fn_tail;
         "q2-map" >:: test_r2_q2_map;
         "q2-map-shared-r2" >:: test_r2_q2_map_shared_r2;
         "q2-match" >:: test_r2_q2_match;
         "q2-match-picx" >:: test_r2_q2_match_picx;
         "q2-match-shared-r2" >:: test_r2_q2_match_shared_r2;
         "q2-sel" >:: test_r2_q2_sel;
         "q2-sel-shared" >:: test_r2_q2_sel_shared;
         "q2-utxo" >:: test_r2_q2_utxo;
         "q2-utxo-isdata" >:: test_r2_q2_utxo_isdata;
         "q2-utxo-shared-r2" >:: test_r2_q2_utxo_shared_r2;
         "q3-bytes-compare" >:: test_r2_q3_bytes_compare;
         "q3-bytes-compare-int-twin" >:: test_r2_q3_bytes_compare_int_twin;
         "q3-bytes-compare-neg" >:: test_r2_q3_bytes_compare_neg;
         "q3-bytes-dataequals" >:: test_r2_q3_bytes_dataequals;
         "q3-bytes-dataequals-direct" >:: test_r2_q3_bytes_dataequals_direct;
         "q3-bytes-fn-arg" >:: test_r2_q3_bytes_fn_arg;
         "q3-bytes-shared" >:: test_r2_q3_bytes_shared;
         "q3-bytes-shared-readafter" >:: test_r2_q3_bytes_shared_readafter;
         "q3-bytes-to-picx" >:: test_r2_q3_bytes_to_picx;
         "q3-data-to-pic9" >:: test_r2_q3_data_to_pic9;
         "q3-fn-arg-linkage" >:: test_r2_q3_fn_arg_linkage;
         "q3-fn-arg-wsdata" >:: test_r2_q3_fn_arg_wsdata;
         "q3-fnbytes" >:: test_r2_q3_fnbytes;
         "q3-int-compare" >:: test_r2_q3_int_compare;
         "q3-int-shared" >:: test_r2_q3_int_shared;
         "q3-int-to-pic9" >:: test_r2_q3_int_to_pic9;
         "q3-int-to-picx-twin" >:: test_r2_q3_int_to_picx_twin;
         "q3-loop-dyn" >:: test_r2_q3_loop_dyn;
         "q3-mixed" >:: test_r2_q3_mixed;
         "q3-picx-compare" >:: test_r2_q3_picx_compare;
         "q4-data-int-only" >:: test_r2_q4_data_int_only;
         "q4-pic9-table" >:: test_r2_q4_pic9_table;
         "q4-pic9-table-shared" >:: test_r2_q4_pic9_table_shared;
         "q4-picx-table" >:: test_r2_q4_picx_table;
         "x-call-conditional" >:: test_r2_x_call_conditional;
         "x-call-conditional-holds" >:: test_r2_x_call_conditional_holds;
         "x-call-integer-call" >:: test_r2_x_call_integer_call;
         "x-call-integer-call-element" >:: test_r2_x_call_integer_call_element;
         "x-call-integer-call-holds" >:: test_r2_x_call_integer_call_holds;
         "x-call-paragraphs" >:: test_r2_x_call_paragraphs;
         "x-leniency-call" >:: test_r2_x_leniency_call;
         "x-leniency-match" >:: test_r2_x_leniency_match;
         "x-match-ws-elsewhere" >:: test_r2_x_match_ws_elsewhere;
         "x-rebind-bytestring" >:: test_r2_x_rebind_bytestring;
         "x-rebind-bytestring-element" >:: test_r2_x_rebind_bytestring_element;
         "x-rebind-bytestring-holds" >:: test_r2_x_rebind_bytestring_holds;
         "x-rebind-bytestring-shared" >:: test_r2_x_rebind_bytestring_shared;
         "x-rebind-integer" >:: test_r2_x_rebind_integer;
         "x-rebind-integer-element" >:: test_r2_x_rebind_integer_element;
         "x-rebind-integer-holds" >:: test_r2_x_rebind_integer_holds;
         "x-rebind-integer-shared" >:: test_r2_x_rebind_integer_shared;
         "z-match-ws-after-paragraph" >:: test_r2_z_match_ws_after_paragraph;
         (* Lane 76 r4: every review-r3 probe as a BASE-value cell. *)
         "r4-extra-nested-match" >:: test_r4_extra_nested_match;
         "r4-extra-q2-sel-rewrite" >:: test_r4_extra_q2_sel_rewrite;
         "r4-extra-q2-utxo-rewrite" >:: test_r4_extra_q2_utxo_rewrite;
         "r4-new-before-call" >:: test_r4_new_before_call;
         "r4-new-before-call-element" >:: test_r4_new_before_call_element;
         "r4-new-call-no-competing" >:: test_r4_new_call_no_competing;
         "r4-new-call-shadow-map" >:: test_r4_new_call_shadow_map;
         "r4-new-call-shadow-map-element" >:: test_r4_new_call_shadow_map_element;
         "r4-new-call-shadow-map-shared" >:: test_r4_new_call_shadow_map_shared;
         "r4-new-call-shadow-match" >:: test_r4_new_call_shadow_match;
         "r4-new-callee-constr-data" >:: test_r4_new_callee_constr_data;
         "r4-new-callee-map-bytes" >:: test_r4_new_callee_map_bytes;
         "r4-new-callee-map-int" >:: test_r4_new_callee_map_int;
         "r4-new-callee-map-undeclared" >:: test_r4_new_callee_map_undeclared;
         "r4-new-conditional-perform" >:: test_r4_new_conditional_perform;
         "r4-new-conditional-perform-element"
         >:: test_r4_new_conditional_perform_element;
         "r4-new-corresponding-self" >:: test_r4_new_corresponding_self;
         "r4-new-loop-before-call" >:: test_r4_new_loop_before_call;
         "r4-new-loop-skipped-call" >:: test_r4_new_loop_skipped_call;
         "r4-new-nested-map" >:: test_r4_new_nested_map;
         "r4-new-nested-map-shared" >:: test_r4_new_nested_map_shared;
         "r4-new-never-called" >:: test_r4_new_never_called;
         "r4-new-never-called-element" >:: test_r4_new_never_called_element;
         "r4-new-q2-sel-rebound" >:: test_r4_new_q2_sel_rebound;
         "r4-new-q2-sel-rebound-shared" >:: test_r4_new_q2_sel_rebound_shared;
         "r4-new-q2-utxo-rebound" >:: test_r4_new_q2_utxo_rebound;
         "r4-new-q2-utxo-rebound-shared" >:: test_r4_new_q2_utxo_rebound_shared;
         "r4-new-set88" >:: test_r4_new_set88;
         "r4-new-shared-before-call" >:: test_r4_new_shared_before_call;
         "r4-new-shared-before-call-element"
         >:: test_r4_new_shared_before_call_element;
         "r4-new-corresponding" >:: test_r4_new_corresponding;
         "r4-new-initialize" >:: test_r4_new_initialize;
         "r4-new-qualified-write" >:: test_r4_new_qualified_write;
         "r4-new-subscript-write" >:: test_r4_new_subscript_write;
         "r5-minimal-call-int-picx" >:: test_r5_minimal_call_int_picx;
         "r5-minimal-call-int-picx-shared" >:: test_r5_minimal_call_int_picx_shared;
         "r5-minimal-call-int-picx-pic9" >:: test_r5_minimal_call_int_picx_pic9;
         "r5-picx-int-call-element" >:: test_r5_picx_int_call_element;
         "r5-picx-int-call-only-element" >:: test_r5_picx_int_call_only_element;
         "r5-picx-int-map-element" >:: test_r5_picx_int_map_element;
         "r5-wsdata-int-map-element" >:: test_r5_wsdata_int_map_element;
         "r5-minimal-map-int-data" >:: test_r5_minimal_map_int_data;
         "r5-minimal-map-int-data-shared" >:: test_r5_minimal_map_int_data_shared;
         "r5-minimal-map-int-data-pic9" >:: test_r5_minimal_map_int_data_pic9;
         "r6-accumulator-data-after" >:: test_r6_accumulator_data_after;
         "r6-counter-data" >:: test_r6_counter_data;
         "r7-b1-ws-data-init" >:: test_r7_b1_ws_data_init;
         "r7-b2-counter-written-data-group"
         >:: test_r7_b2_counter_written_data_group;
         (* Lane 76 r8: review r7 B1-B6 minimal programs. *)
         "r8-b1-if-both-set" >:: test_r8_b1_if_both_set;
         "r8-b1-if-both-call-group-ok"
         >:: test_r8_b1_if_both_call_group_ok;
         "r8-b2-perform" >:: test_r8_b2_perform;
         "r8-b2-perform-thru" >:: test_r8_b2_perform_thru;
         "r8-b2-perform-nested" >:: test_r8_b2_perform_nested;
         "r8-b2-perform-group-ok" >:: test_r8_b2_perform_group_ok;
         "r8-b3-tail-write-times" >:: test_r8_b3_tail_write_times;
         "r8-b3-tail-write-varying" >:: test_r8_b3_tail_write_varying;
         "r8-b3-tail-write-times-group-ok"
         >:: test_r8_b3_tail_write_times_group_ok;
         "r8-b4-counter-from-data" >:: test_r8_b4_counter_from_data;
         "r8-b5-alias-whole" >:: test_r8_b5_alias_whole;
         "r8-b5-alias-partial" >:: test_r8_b5_alias_partial;
         "r8-b6-process-isolation" >:: test_r8_b6_process_isolation;
         (* Lane 76 r9: review r8 B1 SEARCH/aux probes. *)
         "r9-b1-search-performed-table" >:: test_r9_b1_search_performed_table;
         "r9-b1-search-performed-group" >:: test_r9_b1_search_performed_group;
         "r9-b1-search-performed-direct" >:: test_r9_b1_search_performed_direct;
         "r9-b1-search-twice-table" >:: test_r9_b1_search_twice_table;
         "r9-b1-search-twice-group" >:: test_r9_b1_search_twice_group;
         "r9-b1-search-twice-direct" >:: test_r9_b1_search_twice_direct;
         "r9-b1-search-ix-para-table" >:: test_r9_b1_search_ix_para_table;
         "r9-b1-search-ix-para-group" >:: test_r9_b1_search_ix_para_group;
         "r9-b1-search-ix-para-direct" >:: test_r9_b1_search_ix_para_direct;
         "r9-b1-search-ix-thru-table" >:: test_r9_b1_search_ix_thru_table;
         "r9-b1-search-ix-thru-group" >:: test_r9_b1_search_ix_thru_group;
         "r9-b1-search-ix-thru-direct" >:: test_r9_b1_search_ix_thru_direct;
         "r9-b1-search-mv-para-table" >:: test_r9_b1_search_mv_para_table;
         "r9-b1-search-mv-para-group" >:: test_r9_b1_search_mv_para_group;
         "r9-b1-search-mv-para-direct" >:: test_r9_b1_search_mv_para_direct;
         "r9-b1-search-mv-thru-table" >:: test_r9_b1_search_mv_thru_table;
         "r9-b1-search-mv-thru-group" >:: test_r9_b1_search_mv_thru_group;
         "r9-b1-search-mv-thru-direct" >:: test_r9_b1_search_mv_thru_direct;
         "r9-b1-search-basic-para-group-fault" >:: test_r9_b1_search_basic_para_group_fault;
         "r9-aux-strptr-para-group-fault" >:: test_r9_aux_strptr_para_group_fault;
         "r9-aux-unsptr-para-group-fault" >:: test_r9_aux_unsptr_para_group_fault;
         "r9-aux-unstal-para-group-fault" >:: test_r9_aux_unstal_para_group_fault;
         "r9-handler-loop-group-refusal" >:: test_r9_handler_loop_group_refusal;
         (* Lane 76 r10 review-r9 probes. *)
         "r10-handler-strptr-direct" >:: test_r10_handler_strptr_direct;
         "r10-handler-strptr-group" >:: test_r10_handler_strptr_group;
         "r10-handler-strptr-table" >:: test_r10_handler_strptr_table;
         "r10-handler-unsptr-direct" >:: test_r10_handler_unsptr_direct;
         "r10-handler-unsptr-group" >:: test_r10_handler_unsptr_group;
         "r10-handler-unsptr-table" >:: test_r10_handler_unsptr_table;
         "r10-handler-unstal-direct" >:: test_r10_handler_unstal_direct;
         "r10-handler-unstal-group" >:: test_r10_handler_unstal_group;
         "r10-handler-unstal-table" >:: test_r10_handler_unstal_table;
         "r10-map-after-direct" >:: test_r10_map_after_direct;
         "r10-map-after-group" >:: test_r10_map_after_group;
         "r10-map-after-table" >:: test_r10_map_after_table;
         "r10-map-times-direct" >:: test_r10_map_times_direct;
         "r10-map-times-group" >:: test_r10_map_times_group;
         "r10-map-times-table" >:: test_r10_map_times_table;
         "r10-map-vary-after-direct" >:: test_r10_map_vary_after_direct;
         "r10-map-vary-after-group" >:: test_r10_map_vary_after_group;
         "r10-map-vary-after-table" >:: test_r10_map_vary_after_table;
         "r10-minimal-direct" >:: test_r10_minimal_direct;
         "r10-minimal-group" >:: test_r10_minimal_group;
         "r10-minimal-table" >:: test_r10_minimal_table;
         "r10-comphandler-after-direct" >:: test_r10_comphandler_after_direct;
         "r10-comphandler-after-group" >:: test_r10_comphandler_after_group;
         "r10-comphandler-after-table" >:: test_r10_comphandler_after_table;
         "r10-comphandler-before-direct" >:: test_r10_comphandler_before_direct;
         "r10-comphandler-before-group" >:: test_r10_comphandler_before_group;
         "r10-comphandler-before-table" >:: test_r10_comphandler_before_table;
         "r10-comphandler-exit-direct" >:: test_r10_comphandler_exit_direct;
         "r10-comphandler-exit-group" >:: test_r10_comphandler_exit_group;
         "r10-comphandler-exit-table" >:: test_r10_comphandler_exit_table;
         "r10-comphandler-times-direct" >:: test_r10_comphandler_times_direct;
         "r10-comphandler-times-group" >:: test_r10_comphandler_times_group;
         "r10-comphandler-times-table" >:: test_r10_comphandler_times_table;
         "r10-comphandler-vary-after-direct" >:: test_r10_comphandler_vary_after_direct;
         "r10-comphandler-vary-after-group" >:: test_r10_comphandler_vary_after_group;
         "r10-comphandler-vary-after-table" >:: test_r10_comphandler_vary_after_table;
         "r10-handler-after-direct" >:: test_r10_handler_after_direct;
         "r10-handler-after-group" >:: test_r10_handler_after_group;
         "r10-handler-after-table" >:: test_r10_handler_after_table;
         "r10-handler-before-direct" >:: test_r10_handler_before_direct;
         "r10-handler-before-group" >:: test_r10_handler_before_group;
         "r10-handler-before-table" >:: test_r10_handler_before_table;
         "r10-handler-exit-direct" >:: test_r10_handler_exit_direct;
         "r10-handler-exit-group" >:: test_r10_handler_exit_group;
         "r10-handler-exit-table" >:: test_r10_handler_exit_table;
         "r10-handler-times-direct" >:: test_r10_handler_times_direct;
         "r10-handler-times-group" >:: test_r10_handler_times_group;
         "r10-handler-times-table" >:: test_r10_handler_times_table;
         "r10-handler-vary-after-direct" >:: test_r10_handler_vary_after_direct;
         "r10-handler-vary-after-group" >:: test_r10_handler_vary_after_group;
         "r10-handler-vary-after-table" >:: test_r10_handler_vary_after_table;
         "r10-matching-after-direct" >:: test_r10_matching_after_direct;
         "r10-matching-after-group" >:: test_r10_matching_after_group;
         "r10-matching-after-table" >:: test_r10_matching_after_table;
         "r10-matching-before-direct" >:: test_r10_matching_before_direct;
         "r10-matching-before-group" >:: test_r10_matching_before_group;
         "r10-matching-before-table" >:: test_r10_matching_before_table;
         "r10-matching-exit-direct" >:: test_r10_matching_exit_direct;
         "r10-matching-exit-group" >:: test_r10_matching_exit_group;
         "r10-matching-exit-table" >:: test_r10_matching_exit_table;
         "r10-matching-times-direct" >:: test_r10_matching_times_direct;
         "r10-matching-times-group" >:: test_r10_matching_times_group;
         "r10-matching-times-table" >:: test_r10_matching_times_table;
         "r10-matching-vary-after-direct" >:: test_r10_matching_vary_after_direct;
         "r10-matching-vary-after-group" >:: test_r10_matching_vary_after_group;
         "r10-matching-vary-after-table" >:: test_r10_matching_vary_after_table;
         "r10-nested-search-after-1-direct" >:: test_r10_nested_search_after_1_direct;
         "r10-nested-search-after-1-group" >:: test_r10_nested_search_after_1_group;
         "r10-nested-search-after-1-table" >:: test_r10_nested_search_after_1_table;
         "r10-nested-search-after-2-direct" >:: test_r10_nested_search_after_2_direct;
         "r10-nested-search-after-2-group" >:: test_r10_nested_search_after_2_group;
         "r10-nested-search-after-2-table" >:: test_r10_nested_search_after_2_table;
         "r10-nested-search-times-1-direct" >:: test_r10_nested_search_times_1_direct;
         "r10-nested-search-times-1-group" >:: test_r10_nested_search_times_1_group;
         "r10-nested-search-times-1-table" >:: test_r10_nested_search_times_1_table;
         "r10-nested-search-times-2-direct" >:: test_r10_nested_search_times_2_direct;
         "r10-nested-search-times-2-group" >:: test_r10_nested_search_times_2_group;
         "r10-nested-search-times-2-table" >:: test_r10_nested_search_times_2_table;
         "r10-search-after-direct" >:: test_r10_search_after_direct;
         "r10-search-after-group" >:: test_r10_search_after_group;
         "r10-search-after-table" >:: test_r10_search_after_table;
         "r10-search-before-direct" >:: test_r10_search_before_direct;
         "r10-search-before-group" >:: test_r10_search_before_group;
         "r10-search-before-table" >:: test_r10_search_before_table;
         "r10-search-exit-direct" >:: test_r10_search_exit_direct;
         "r10-search-exit-group" >:: test_r10_search_exit_group;
         "r10-search-exit-table" >:: test_r10_search_exit_table;
         "r10-search-times-direct" >:: test_r10_search_times_direct;
         "r10-search-times-group" >:: test_r10_search_times_group;
         "r10-search-times-table" >:: test_r10_search_times_table;
         "r10-search-vary-after-direct" >:: test_r10_search_vary_after_direct;
         "r10-search-vary-after-group" >:: test_r10_search_vary_after_group;
         "r10-search-vary-after-table" >:: test_r10_search_vary_after_table;
         "r10-strptr-after-direct" >:: test_r10_strptr_after_direct;
         "r10-strptr-after-group" >:: test_r10_strptr_after_group;
         "r10-strptr-after-table" >:: test_r10_strptr_after_table;
         "r10-strptr-before-direct" >:: test_r10_strptr_before_direct;
         "r10-strptr-before-group" >:: test_r10_strptr_before_group;
         "r10-strptr-before-table" >:: test_r10_strptr_before_table;
         "r10-strptr-exit-direct" >:: test_r10_strptr_exit_direct;
         "r10-strptr-exit-group" >:: test_r10_strptr_exit_group;
         "r10-strptr-exit-table" >:: test_r10_strptr_exit_table;
         "r10-strptr-times-direct" >:: test_r10_strptr_times_direct;
         "r10-strptr-times-group" >:: test_r10_strptr_times_group;
         "r10-strptr-times-table" >:: test_r10_strptr_times_table;
         "r10-strptr-vary-after-direct" >:: test_r10_strptr_vary_after_direct;
         "r10-strptr-vary-after-group" >:: test_r10_strptr_vary_after_group;
         "r10-strptr-vary-after-table" >:: test_r10_strptr_vary_after_table;
         "r10-subhandler-after-direct" >:: test_r10_subhandler_after_direct;
         "r10-subhandler-after-group" >:: test_r10_subhandler_after_group;
         "r10-subhandler-after-table" >:: test_r10_subhandler_after_table;
         "r10-subhandler-before-direct" >:: test_r10_subhandler_before_direct;
         "r10-subhandler-before-group" >:: test_r10_subhandler_before_group;
         "r10-subhandler-before-table" >:: test_r10_subhandler_before_table;
         "r10-subhandler-exit-direct" >:: test_r10_subhandler_exit_direct;
         "r10-subhandler-exit-group" >:: test_r10_subhandler_exit_group;
         "r10-subhandler-exit-table" >:: test_r10_subhandler_exit_table;
         "r10-subhandler-times-direct" >:: test_r10_subhandler_times_direct;
         "r10-subhandler-times-group" >:: test_r10_subhandler_times_group;
         "r10-subhandler-times-table" >:: test_r10_subhandler_times_table;
         "r10-subhandler-vary-after-direct" >:: test_r10_subhandler_vary_after_direct;
         "r10-subhandler-vary-after-group" >:: test_r10_subhandler_vary_after_group;
         "r10-subhandler-vary-after-table" >:: test_r10_subhandler_vary_after_table;
         "r10-unsptr-after-direct" >:: test_r10_unsptr_after_direct;
         "r10-unsptr-after-group" >:: test_r10_unsptr_after_group;
         "r10-unsptr-after-table" >:: test_r10_unsptr_after_table;
         "r10-unsptr-before-direct" >:: test_r10_unsptr_before_direct;
         "r10-unsptr-before-group" >:: test_r10_unsptr_before_group;
         "r10-unsptr-before-table" >:: test_r10_unsptr_before_table;
         "r10-unsptr-exit-direct" >:: test_r10_unsptr_exit_direct;
         "r10-unsptr-exit-group" >:: test_r10_unsptr_exit_group;
         "r10-unsptr-exit-table" >:: test_r10_unsptr_exit_table;
         "r10-unsptr-times-direct" >:: test_r10_unsptr_times_direct;
         "r10-unsptr-times-group" >:: test_r10_unsptr_times_group;
         "r10-unsptr-times-table" >:: test_r10_unsptr_times_table;
         "r10-unsptr-vary-after-direct" >:: test_r10_unsptr_vary_after_direct;
         "r10-unsptr-vary-after-group" >:: test_r10_unsptr_vary_after_group;
         "r10-unsptr-vary-after-table" >:: test_r10_unsptr_vary_after_table;
         "r10-unstal-after-direct" >:: test_r10_unstal_after_direct;
         "r10-unstal-after-group" >:: test_r10_unstal_after_group;
         "r10-unstal-after-table" >:: test_r10_unstal_after_table;
         "r10-unstal-before-direct" >:: test_r10_unstal_before_direct;
         "r10-unstal-before-group" >:: test_r10_unstal_before_group;
         "r10-unstal-before-table" >:: test_r10_unstal_before_table;
         "r10-unstal-exit-direct" >:: test_r10_unstal_exit_direct;
         "r10-unstal-exit-group" >:: test_r10_unstal_exit_group;
         "r10-unstal-exit-table" >:: test_r10_unstal_exit_table;
         "r10-unstal-times-direct" >:: test_r10_unstal_times_direct;
         "r10-unstal-times-group" >:: test_r10_unstal_times_group;
         "r10-unstal-times-table" >:: test_r10_unstal_times_table;
         "r10-unstal-vary-after-direct" >:: test_r10_unstal_vary_after_direct;
         "r10-unstal-vary-after-group" >:: test_r10_unstal_vary_after_group;
         "r10-unstal-vary-after-table" >:: test_r10_unstal_vary_after_table;
         "r11-blocker-direct" >:: test_r11_blocker_direct;
         "r11-blocker-group" >:: test_r11_blocker_group;
         "r11-blocker-table" >:: test_r11_blocker_table;
         "r11-extra-map-cycle-direct" >:: test_r11_extra_map_cycle_direct;
         "r11-extra-map-cycle-group" >:: test_r11_extra_map_cycle_group;
         "r11-extra-map-cycle-table" >:: test_r11_extra_map_cycle_table;
         "r11-extra-map-exit-direct" >:: test_r11_extra_map_exit_direct;
         "r11-extra-map-exit-group" >:: test_r11_extra_map_exit_group;
         "r11-extra-map-exit-table" >:: test_r11_extra_map_exit_table;
         "r11-extra-para1-after-direct" >:: test_r11_extra_para1_after_direct;
         "r11-extra-para1-after-group" >:: test_r11_extra_para1_after_group;
         "r11-extra-para1-after-table" >:: test_r11_extra_para1_after_table;
         "r11-extra-para1-before-direct" >:: test_r11_extra_para1_before_direct;
         "r11-extra-para1-before-group" >:: test_r11_extra_para1_before_group;
         "r11-extra-para1-before-table" >:: test_r11_extra_para1_before_table;
         "r11-loop-agent-after-cycle-direct" >:: test_r11_loop_agent_after_cycle_direct;
         "r11-loop-agent-after-cycle-group" >:: test_r11_loop_agent_after_cycle_group;
         "r11-loop-agent-after-cycle-table" >:: test_r11_loop_agent_after_cycle_table;
         "r11-loop-agent-after-exit-direct" >:: test_r11_loop_agent_after_exit_direct;
         "r11-loop-agent-after-exit-group" >:: test_r11_loop_agent_after_exit_group;
         "r11-loop-agent-after-exit-table" >:: test_r11_loop_agent_after_exit_table;
         "r11-loop-agent-after-goback-direct" >:: test_r11_loop_agent_after_goback_direct;
         "r11-loop-agent-after-goback-group" >:: test_r11_loop_agent_after_goback_group;
         "r11-loop-agent-after-goback-table" >:: test_r11_loop_agent_after_goback_table;
         "r11-loop-agent-before-cycle-direct" >:: test_r11_loop_agent_before_cycle_direct;
         "r11-loop-agent-before-cycle-group" >:: test_r11_loop_agent_before_cycle_group;
         "r11-loop-agent-before-cycle-table" >:: test_r11_loop_agent_before_cycle_table;
         "r11-loop-agent-before-exit-direct" >:: test_r11_loop_agent_before_exit_direct;
         "r11-loop-agent-before-exit-group" >:: test_r11_loop_agent_before_exit_group;
         "r11-loop-agent-before-exit-table" >:: test_r11_loop_agent_before_exit_table;
         "r11-loop-agent-before-goback-direct" >:: test_r11_loop_agent_before_goback_direct;
         "r11-loop-agent-before-goback-group" >:: test_r11_loop_agent_before_goback_group;
         "r11-loop-agent-before-goback-table" >:: test_r11_loop_agent_before_goback_table;
         "r11-loop-agent-nested-after-after-direct" >:: test_r11_loop_agent_nested_after_after_direct;
         "r11-loop-agent-nested-after-after-group" >:: test_r11_loop_agent_nested_after_after_group;
         "r11-loop-agent-nested-after-after-table" >:: test_r11_loop_agent_nested_after_after_table;
         "r11-loop-agent-nested-after-before-direct" >:: test_r11_loop_agent_nested_after_before_direct;
         "r11-loop-agent-nested-after-before-group" >:: test_r11_loop_agent_nested_after_before_group;
         "r11-loop-agent-nested-after-before-table" >:: test_r11_loop_agent_nested_after_before_table;
         "r11-loop-agent-nested-after-times-direct" >:: test_r11_loop_agent_nested_after_times_direct;
         "r11-loop-agent-nested-after-times-group" >:: test_r11_loop_agent_nested_after_times_group;
         "r11-loop-agent-nested-after-times-table" >:: test_r11_loop_agent_nested_after_times_table;
         "r11-loop-agent-nested-before-after-direct" >:: test_r11_loop_agent_nested_before_after_direct;
         "r11-loop-agent-nested-before-after-group" >:: test_r11_loop_agent_nested_before_after_group;
         "r11-loop-agent-nested-before-after-table" >:: test_r11_loop_agent_nested_before_after_table;
         "r11-loop-agent-nested-before-before-direct" >:: test_r11_loop_agent_nested_before_before_direct;
         "r11-loop-agent-nested-before-before-group" >:: test_r11_loop_agent_nested_before_before_group;
         "r11-loop-agent-nested-before-before-table" >:: test_r11_loop_agent_nested_before_before_table;
         "r11-loop-agent-nested-before-times-direct" >:: test_r11_loop_agent_nested_before_times_direct;
         "r11-loop-agent-nested-before-times-group" >:: test_r11_loop_agent_nested_before_times_group;
         "r11-loop-agent-nested-before-times-table" >:: test_r11_loop_agent_nested_before_times_table;
         "r11-loop-agent-nested-table" >:: test_r11_loop_agent_nested_table;
         "r11-loop-agent-nested-times-after-direct" >:: test_r11_loop_agent_nested_times_after_direct;
         "r11-loop-agent-nested-times-after-group" >:: test_r11_loop_agent_nested_times_after_group;
         "r11-loop-agent-nested-times-after-table" >:: test_r11_loop_agent_nested_times_after_table;
         "r11-loop-agent-nested-times-before-direct" >:: test_r11_loop_agent_nested_times_before_direct;
         "r11-loop-agent-nested-times-before-group" >:: test_r11_loop_agent_nested_times_before_group;
         "r11-loop-agent-nested-times-before-table" >:: test_r11_loop_agent_nested_times_before_table;
         "r11-loop-agent-nested-times-times-direct" >:: test_r11_loop_agent_nested_times_times_direct;
         "r11-loop-agent-nested-times-times-group" >:: test_r11_loop_agent_nested_times_times_group;
         "r11-loop-agent-nested-times-times-table" >:: test_r11_loop_agent_nested_times_times_table;
         "r11-loop-agent-nested-vary-after-after-direct" >:: test_r11_loop_agent_nested_vary_after_after_direct;
         "r11-loop-agent-nested-vary-after-after-group" >:: test_r11_loop_agent_nested_vary_after_after_group;
         "r11-loop-agent-nested-vary-after-after-table" >:: test_r11_loop_agent_nested_vary_after_after_table;
         "r11-loop-agent-nested-vary-after-before-direct" >:: test_r11_loop_agent_nested_vary_after_before_direct;
         "r11-loop-agent-nested-vary-after-before-group" >:: test_r11_loop_agent_nested_vary_after_before_group;
         "r11-loop-agent-nested-vary-after-before-table" >:: test_r11_loop_agent_nested_vary_after_before_table;
         "r11-loop-agent-nested-vary-after-times-direct" >:: test_r11_loop_agent_nested_vary_after_times_direct;
         "r11-loop-agent-nested-vary-after-times-group" >:: test_r11_loop_agent_nested_vary_after_times_group;
         "r11-loop-agent-nested-vary-after-times-table" >:: test_r11_loop_agent_nested_vary_after_times_table;
         "r11-loop-agent-nested-vary-before-after-direct" >:: test_r11_loop_agent_nested_vary_before_after_direct;
         "r11-loop-agent-nested-vary-before-after-group" >:: test_r11_loop_agent_nested_vary_before_after_group;
         "r11-loop-agent-nested-vary-before-after-table" >:: test_r11_loop_agent_nested_vary_before_after_table;
         "r11-loop-agent-nested-vary-before-before-direct" >:: test_r11_loop_agent_nested_vary_before_before_direct;
         "r11-loop-agent-nested-vary-before-before-group" >:: test_r11_loop_agent_nested_vary_before_before_group;
         "r11-loop-agent-nested-vary-before-before-table" >:: test_r11_loop_agent_nested_vary_before_before_table;
         "r11-loop-agent-nested-vary-before-times-direct" >:: test_r11_loop_agent_nested_vary_before_times_direct;
         "r11-loop-agent-nested-vary-before-times-group" >:: test_r11_loop_agent_nested_vary_before_times_group;
         "r11-loop-agent-nested-vary-before-times-table" >:: test_r11_loop_agent_nested_vary_before_times_table;
         "r11-loop-agent-ordinary-after-after-direct" >:: test_r11_loop_agent_ordinary_after_after_direct;
         "r11-loop-agent-ordinary-after-after-group" >:: test_r11_loop_agent_ordinary_after_after_group;
         "r11-loop-agent-ordinary-after-after-table" >:: test_r11_loop_agent_ordinary_after_after_table;
         "r11-loop-agent-ordinary-after-before-direct" >:: test_r11_loop_agent_ordinary_after_before_direct;
         "r11-loop-agent-ordinary-after-before-group" >:: test_r11_loop_agent_ordinary_after_before_group;
         "r11-loop-agent-ordinary-after-before-table" >:: test_r11_loop_agent_ordinary_after_before_table;
         "r11-loop-agent-ordinary-after-times-direct" >:: test_r11_loop_agent_ordinary_after_times_direct;
         "r11-loop-agent-ordinary-after-times-group" >:: test_r11_loop_agent_ordinary_after_times_group;
         "r11-loop-agent-ordinary-after-times-table" >:: test_r11_loop_agent_ordinary_after_times_table;
         "r11-loop-agent-para-after-direct" >:: test_r11_loop_agent_para_after_direct;
         "r11-loop-agent-para-after-group" >:: test_r11_loop_agent_para_after_group;
         "r11-loop-agent-para-after-table" >:: test_r11_loop_agent_para_after_table;
         "r11-loop-agent-para-before-direct" >:: test_r11_loop_agent_para_before_direct;
         "r11-loop-agent-para-before-group" >:: test_r11_loop_agent_para_before_group;
         "r11-loop-agent-para-before-table" >:: test_r11_loop_agent_para_before_table;
         "r11-loop-agent-times-cycle-direct" >:: test_r11_loop_agent_times_cycle_direct;
         "r11-loop-agent-times-cycle-group" >:: test_r11_loop_agent_times_cycle_group;
         "r11-loop-agent-times-cycle-table" >:: test_r11_loop_agent_times_cycle_table;
         "r11-loop-agent-times-exit-direct" >:: test_r11_loop_agent_times_exit_direct;
         "r11-loop-agent-times-exit-group" >:: test_r11_loop_agent_times_exit_group;
         "r11-loop-agent-times-exit-table" >:: test_r11_loop_agent_times_exit_table;
         "r11-loop-agent-times-goback-direct" >:: test_r11_loop_agent_times_goback_direct;
         "r11-loop-agent-times-goback-group" >:: test_r11_loop_agent_times_goback_group;
         "r11-loop-agent-times-goback-table" >:: test_r11_loop_agent_times_goback_table;
         "r11-loop-agent-vary-after-cycle-direct" >:: test_r11_loop_agent_vary_after_cycle_direct;
         "r11-loop-agent-vary-after-cycle-group" >:: test_r11_loop_agent_vary_after_cycle_group;
         "r11-loop-agent-vary-after-cycle-table" >:: test_r11_loop_agent_vary_after_cycle_table;
         "r11-loop-agent-vary-after-exit-direct" >:: test_r11_loop_agent_vary_after_exit_direct;
         "r11-loop-agent-vary-after-exit-group" >:: test_r11_loop_agent_vary_after_exit_group;
         "r11-loop-agent-vary-after-exit-table" >:: test_r11_loop_agent_vary_after_exit_table;
         "r11-loop-agent-vary-after-goback-direct" >:: test_r11_loop_agent_vary_after_goback_direct;
         "r11-loop-agent-vary-after-goback-group" >:: test_r11_loop_agent_vary_after_goback_group;
         "r11-loop-agent-vary-after-goback-table" >:: test_r11_loop_agent_vary_after_goback_table;
         "r11-loop-agent-vary-before-cycle-direct" >:: test_r11_loop_agent_vary_before_cycle_direct;
         "r11-loop-agent-vary-before-cycle-group" >:: test_r11_loop_agent_vary_before_cycle_group;
         "r11-loop-agent-vary-before-cycle-table" >:: test_r11_loop_agent_vary_before_cycle_table;
         "r11-loop-agent-vary-before-exit-direct" >:: test_r11_loop_agent_vary_before_exit_direct;
         "r11-loop-agent-vary-before-exit-group" >:: test_r11_loop_agent_vary_before_exit_group;
         "r11-loop-agent-vary-before-exit-table" >:: test_r11_loop_agent_vary_before_exit_table;
         "r11-loop-agent-vary-before-goback-direct" >:: test_r11_loop_agent_vary_before_goback_direct;
         "r11-loop-agent-vary-before-goback-group" >:: test_r11_loop_agent_vary_before_goback_group;
         "r11-loop-agent-vary-before-goback-table" >:: test_r11_loop_agent_vary_before_goback_table;
         "r6-qualified-fallback" >:: test_r6_qualified_fallback;
         "r6-occurs-element-bytes" >:: test_r6_occurs_element_bytes;
         "r6-occurs-picx-numeric-init" >:: test_r6_occurs_picx_numeric_init;
         "r6-occurs-picx-fn-numeric" >:: test_r6_occurs_picx_fn_numeric;
         "r6-subscript-map-shadow" >:: test_r6_subscript_map_shadow;
       ]

let () = run_test_tt_main suite



