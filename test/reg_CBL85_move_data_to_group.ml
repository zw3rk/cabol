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
   BASE; they must stay byte-identical in behavior. *)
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

let seven = "(program 1.1.0 (con integer 7))"

let zero = "(program 1.1.0 (con integer 0))"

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

(* Lane 76 r3: a raw EVALUATE MATCHING arm bind (no-PIC) into a
   group stays lenient — [lane34_binder_kind] proves nothing for a
   pure arm bind, so this compiles on HEAD and BASE with the same
   silent no-op behaviour (L keeps 0). Dropped refusal, review r2
   q2-match shape. *)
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
  let uplc = compile_source ~label:"d76-matp" ~source:src Opt.default in
  check_accept_value ~label:"d76-matp" ~uplc ~arg:(spending_arg d_mm)
    ~want:zero

(* Shared twin at budget 0. *)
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
  let uplc =
    match fork_compile ~label:"d76-mats-b0" ~source:src ~budget:(Some 0) with
    | `Ok uplc -> uplc
    | `Refused text -> assert_failure ("d76-mats-b0: refused: " ^ text)
    | `Child_failed msg ->
        assert_failure ("d76-mats-b0: child failed: " ^ msg)
  in
  check_accept_value ~label:"d76-mats-b0" ~uplc ~arg:(spending_arg d_mm)
    ~want:zero

(* CALL ... RETURNING a Data-marked name (declared PIC X) into a group. *)
let test_call_data_to_group _ =
  let src =
    prog ~id:"REG-D76-CALLP"
      ~ws:("       01 MV PIC X(10).\n" ^ gd_ws)
      ~link:linkage_mapd
      ("           CALL \"map-value-of-key\" USING MD2 \"k\" RETURNING MV.\n\
       \           MOVE MV TO GD.\n"
      ^ goback)
  in
  check_refusal ~label:"d76-callp" ~source:src ~needle:"MOVE MV TO GD"
    ~group:"GD" ~budget:None

(* Shared twin at budget 0. *)
let test_call_data_to_group_shared_b0 _ =
  let src =
    shared_prog ~id:"REG-D76-CALLS"
      ~ws:("       01 MV2 PIC X(10).\n" ^ gd_ws)
      ~link:linkage_mapd
      ("           CALL \"map-value-of-key\" USING MD2 \"k\" RETURNING MV2.\n\
       \           MOVE MV2 TO GD.\n")
      goback
  in
  check_refusal ~label:"d76-calls-b0" ~source:src ~needle:"MOVE MV2 TO GD"
    ~group:"GD" ~budget:(Some 0)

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

(* SELECT-bound Data name into a USAGE DATA item: byte-identical to
   BASE, value round-trips. *)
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

(* A rewritten CALL ... RETURNING name moved into a DATA table
   element stores the rewrite's kind (bytes): the element reads
   back "xyz" (review r1 q1-call-rewrite-elem, nonblocking). *)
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
       ]

let () = run_test_tt_main suite



