(** reg_CBL72_move_data_element — lane 72: MOVE of a USAGE DATA table
    element.

    Defect (pre-existing, found by the lane 70 reviewer): a MOVE of a
    USAGE DATA table element into a USAGE DATA item applied [unIData]
    to the element, treating it as an integer. A Data element that is
    not an integer faulted; an integer element bound a native integer
    where Data belongs (the downstream [data-equals] then faulted
    with "Expected data constant"). The fix routes leaf USAGE DATA
    array sources (LINKAGE and WS, qualified and unqualified) through
    the M2 raw-Data arm in [Transform.transform_stmt_body]: bind raw
    when the destination keeps Data, unwrap by the destination's PIC
    otherwise — the same rule scalar USAGE DATA sources already
    followed.

    Every accept cell below faults with pluc exit 6 on the BASE
    compiler (recorded in T/movedata/r1/results-part1.txt: ELU/ELQ
    [unIData], ELU-INT/WST-EL/WST-ELQ [Expected data constant]) and
    evaluates on HEAD; every control accepts on both; every malformed
    twin still rejects on both (the integer-kind twin with the same
    [unIData] head as BASE, the bytes-kind twins with the
    destination-PIC [unBData] head the scalar path already used).

    Evaluated with the real [pluc] on PATH (fail closed when absent),
    like the sibling remainder suite. *)

open OUnit2
open Cabol_parser
open Cabol_cps

module Backend = Cabol_backend
module Opt = Cabol_common.Optimization_level

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    assert_failure
      "reg_CBL72_move_data_element requires pluc on PATH; refusing \
       to silently skip"

let compile_source ~label ~source level =
  match Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: parse error: %s" label
           (Parse.format_error err))
  | Ok program -> (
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
      | Some arts -> arts.Backend.Backend_artifacts.uplc_text
      | None ->
          assert_failure
            (Printf.sprintf "%s: compile failed: %s" label
               (String.concat "; "
                  (List.map Backend.Diagnostic.to_string
                     outcome.diagnostics))))

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

let eval_uplc uplc_text arg =
  let uplc_path = Filename.temp_file "reg_data72_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_data72_" ".out" in
      let stderr_path = Filename.temp_file "reg_data72_" ".err" in
      Fun.protect
        ~finally:(fun () ->
          (try Sys.remove stdout_path with Sys_error _ -> ());
          (try Sys.remove stderr_path with Sys_error _ -> ()))
        (fun () ->
          let status =
            Sys.command
              (Printf.sprintf "pluc --timeout 60 %s --arg %s > %s 2>%s"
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

let prog ~id ~ws body =
  Printf.sprintf
    {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. %s.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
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
    id ws linkage_rec2 body id

let ret1 =
  "           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.\n\
  \           GOBACK RETURNING L."

(* Datum elements: [I 100, Constr 3 [I 200], I 300]. *)
let d_constr =
  "Constr 0 [Constr 0 [List [I 100, Constr 3 [I 200], I 300]], Constr \
   3 [I 200]]"

let d_int300 =
  "Constr 0 [Constr 0 [List [I 100, Constr 3 [I 200], I 300]], I 300]"

let d_neg999 =
  "Constr 0 [Constr 0 [List [I 100, Constr 3 [I 200], I 300]], I 999]"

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
   pinned fault head — the same rejection the BASE compiler gives
   (integer-kind twin), or the destination-PIC head the scalar M2 path
   already used (bytes-kind twins). *)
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

(* Group-target parity: a DATA element into a group binds raw, exactly
   like the scalar M2 path (D-TO-GRP is silent L = 0 on BASE). *)
let test_data_elem_to_group _ =
  require_pluc ();
  let src =
    prog ~id:"REG-D72-GRP"
      ~ws:
        "       01 GD.\n          05 GA PIC 9(5) VALUE 0.\n          05 GB PIC X(3) VALUE \"abc\".\n"
      "           MOVE DN(2) TO GD.\n           GOBACK RETURNING L."
  in
  let uplc = compile_source ~label:"d72-grp" ~source:src Opt.default in
  check_accept_value ~label:"d72-grp" ~uplc
    ~arg:(spending_arg d_constr)
    ~want:"(program 1.1.0 (con integer 0))"

let suite =
  "reg_CBL72_move_data_element"
  >::: [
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
         "data_elem_to_group" >:: test_data_elem_to_group;
       ]

let () = run_test_tt_main suite
