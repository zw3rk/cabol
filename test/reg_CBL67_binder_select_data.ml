(** reg_CBL67_binder_select_data — lane 34 round 6 (controller
    decision 2026-10-29, "Front end proves these"): the shared
    classifier proves the kinds of MAP iteration binders, SELECT-bound
    names and scalar WS USAGE DATA items, and lane 36's existing
    CBL-67 site refuses their mismatched comparisons at compile time.

    - MAP binders take the map's declared MAP-OF key/value kind
      (BYTESTRING -> Bytes, INTEGER -> Int, DATA -> Data), even when
      a WS homonym declares the opposite kind (the lowering reads
      the binder, so the binder's answer wins);
    - every SELECT form binds a Data term (KEY-HASH/SCRIPT-HASH via
      PBData, UTXO references and addresses via PConstrData,
      reference inputs via the inline datum), so a SELECT-bound name
      is Data even when a WS homonym declares a PIC;
    - a scalar WS USAGE DATA item reads raw Data (no unwrap), so it
      is Data;
    - a LINKAGE USAGE DATA item stays Unknown (the comparison
      lowering unwraps it by the other operand's kind), so it still
      compiles;
    - Data = Data comparisons keep compiling (byte-identical UPLC);
    - the hook (CABOL_DEBUG_OPERAND_KIND) and the check agree at the
      use site: both read [operand_runtime_kind].

    All five round-5 T3 flip programs are refused here at every
    level O0..O3 with the exact message and 1-based span. *)

open OUnit2

(* 1-based line, 0-based column of [needle] at/after [start]. *)
let index_after source start needle =
  let n = String.length needle in
  let rec find i =
    if i + n > String.length source then invalid_arg ("not found: " ^ needle)
    else if String.sub source i n = needle then i
    else find (i + 1)
  in
  find start

let line_col_of source idx =
  let before = String.sub source 0 idx in
  let line = 1 + (List.length (String.split_on_char '\n' before) - 1) in
  let bol =
    match String.rindex_opt before '\n' with Some i -> i + 1 | None -> 0
  in
  (line, idx - bol)

let linkage_block = "       01 SCRIPT-CONTEXT.\n05 FILLER PIC X.\n"

(* LINKAGE block carrying one MAP-OF declaration, round-5 T3 shape. *)
let linkage_map_block map_line =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 " ^ map_line ^ ".\n"

let cardano_prefix ~contract =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. " ^ contract
  ^ ".\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n"

let procedure_suffix ~contract stmts =
  "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n" ^ stmts
  ^ "           ACCEPT.\n       END CONTRACT " ^ contract ^ ".\n"

let if_accept_else body =
  "           IF " ^ body ^ "\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n"

(* Same, without the closing period: for an IF nested in a PERFORM
   body (round-5 T3 probe shape). *)
let if_accept_else_nested body =
  "           IF " ^ body ^ "\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF\n"

(* PERFORM VARYING K,V IN M program. [ws] holds the WS homonyms
   (round-5 T3 shape: the opposite kind of the binder). *)
let map_program ~contract ~ws ~map_line ~key_var ~value_var ~map_name cond =
  cardano_prefix ~contract
  ^ "       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ linkage_map_block map_line
  ^ procedure_suffix ~contract
      ("           PERFORM VARYING " ^ key_var ^ ", " ^ value_var ^ " IN "
     ^ map_name ^ "\n" ^ if_accept_else_nested cond
     ^ "           END-PERFORM.\n")

(* SELECT program (round-5 T3 shape: WS homonym declares a PIC). *)
let select_program ~contract ~ws ~selects cond =
  cardano_prefix ~contract
  ^ "       ON-CHAIN-IO SECTION.\n       REFERENCE-SCRIPT-CONTROL.\n"
  ^ selects
  ^ "       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n"
  ^ if_accept_else cond
  ^ "           ACCEPT.\n       END CONTRACT " ^ contract ^ ".\n"

(* Plain WS program (round-5 T3 shape). *)
let ws_program ~contract ~ws ~linkage cond =
  cardano_prefix ~contract
  ^ "       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ linkage ^ procedure_suffix ~contract (if_accept_else cond)

let ws_bytes_homonyms =
  "       01 K PIC S9(3) VALUE -5.\n       01 V PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 WS-N PIC 9 VALUE 0.\n"

let ws_int_homonyms =
  "       01 KI PIC X(4) VALUE \"aaaa\".\n       01 VI PIC X(4) VALUE \"bbbb\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 WS-N PIC 9 VALUE 0.\n"

let ws_select_homonym =
  "       01 SLX PIC S9(3) VALUE -5.\n       01 SLX2 PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 WS-N PIC 9 VALUE 0.\n"

let ws_usage_data =
  "       01 WS-DATA USAGE DATA.\n       01 WS-DATA2 USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 WS-N PIC 9 VALUE 0.\n"

let ws_shadow_data_binder =
  "       01 WS-DATA USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 WS-N PIC 9 VALUE 0.\n"

let linkage_usage_data =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n          05 LKUD USAGE DATA.\n"

let parse_source ~filename source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Ok program -> program
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: test program must parse: %s" filename
           (Cabol_parser.Parse.format_error err))

let assert_valid ~label program =
  match Cabol_validation.Validator.validate_program program with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "%s: expected clean validation, got: %s" label
           (String.concat "; "
              (List.map Cabol_validation.Validator.format_validation_error
                 errors)))

(* Lower [program] and return the single CBL-67 refusal. *)
let lower_cbl67_refusal ~label program =
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None -> assert_failure (label ^ ": expected CBL-67 refusal, lowered")
  | Some (Cabol_cps.Transform_error.StringRule (loc, code, msg)) ->
      assert_equal ~msg:(label ^ ": diagnostic code") "CBL-67" code;
      (loc, msg)
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-67 refusal, got: %s" label
           (Cabol_cps.Transform_error.to_string err))

(* Lower [program] and expect success (no refusal of any kind). *)
let assert_lowers ~label program =
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err ->
       Some (Cabol_cps.Transform_error.to_string err))
  with
  | None -> ()
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected no refusal, got: %s" label err)

(* The program is refused with the exact CBL-67 [message], located at
   [needle] (the offending operand's span; identifiers start at their
   first character, string literals at the closing quote). *)
let assert_cbl67_refused_at ~label ~needle ?(needle_offset = 0) ~message
    source =
  let program = parse_source ~filename:(label ^ ".cabol") source in
  assert_valid ~label program;
  let idx = index_after source 0 needle + needle_offset in
  let expected_line, expected_col = line_col_of source idx in
  let loc, actual_message = lower_cbl67_refusal ~label program in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start ~msg:(label ^ ": error line");
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start ~msg:(label ^ ": error column");
  assert_equal message actual_message ~msg:(label ^ ": error message")

let hint_generic = "\nhint: compare two numerics or two alphanumerics"

let hint_data =
  "\nhint: compare a PIC 9 or PIC X item, or use FUNCTION EQUALS-DATA"

(* Round-5 T3 flip 1: MAP key binder (BYTESTRING) against 1. The WS
   homonym declares the opposite kind (PIC S9); the binder wins. *)
let t_map_key _ =
  assert_cbl67_refused_at ~label:"c67-map-key" ~needle:"K = 1"
    ~message:("cannot compare alphanumeric K with numeric literal 1" ^ hint_generic)
    (map_program ~contract:"C67-MAP-KEY" ~ws:ws_bytes_homonyms
       ~map_line:"M MAP-OF BYTESTRING TO BYTESTRING" ~key_var:"K"
       ~value_var:"V" ~map_name:"M" "K = 1")

(* Round-5 T3 flip 2: MAP value binder (BYTESTRING) against 1. *)
let t_map_value _ =
  assert_cbl67_refused_at ~label:"c67-map-value" ~needle:"V = 1"
    ~message:("cannot compare alphanumeric V with numeric literal 1" ^ hint_generic)
    (map_program ~contract:"C67-MAP-VALUE" ~ws:ws_bytes_homonyms
       ~map_line:"M MAP-OF BYTESTRING TO BYTESTRING" ~key_var:"K"
       ~value_var:"V" ~map_name:"M" "V = 1")

(* Round-5 T3 flip 3: SELECT KEY-HASH name (Data) against 1. *)
let t_select_keyhash _ =
  assert_cbl67_refused_at ~label:"c67-select" ~needle:"SLX = 1"
    ~message:("cannot compare Data item SLX with numeric literal 1" ^ hint_data)
    (select_program ~contract:"C67-SELECT" ~ws:ws_select_homonym
       ~selects:"       SELECT SLX ASSIGN TO KEY-HASH \"4142\".\n"
       "SLX = 1")

(* Round-5 T3 flip 4: SELECT KEY-HASH name (Data) against "a". *)
let t_select_keyhash_alpha _ =
  assert_cbl67_refused_at ~label:"c67-select-alpha" ~needle:"SLX = "
    ~message:
      ("cannot compare Data item SLX with alphanumeric literal \"a\"" ^ hint_data)
    (select_program ~contract:"C67-SELECT-A" ~ws:ws_select_homonym
       ~selects:"       SELECT SLX ASSIGN TO KEY-HASH \"4142\".\n"
       "SLX = \"a\"")

(* Round-5 T3 flip 5: scalar WS USAGE DATA item against 1. *)
let t_ws_usage_data _ =
  assert_cbl67_refused_at ~label:"c67-wsdata" ~needle:"WS-DATA = 1"
    ~message:
      ("cannot compare Data item WS-DATA with numeric literal 1" ^ hint_data)
    (ws_program ~contract:"C67-WSDATA" ~ws:ws_usage_data
       ~linkage:linkage_block "WS-DATA = 1")

(* MAP-OF INTEGER TO INTEGER binders: the value binder is numeric. *)
let t_mapint_value_alpha _ =
  assert_cbl67_refused_at ~label:"c67-mapint-value" ~needle:"= \"a\""
    ~needle_offset:4
    ~message:
      ("cannot compare numeric VI with alphanumeric literal \"a\"" ^ hint_generic)
    (map_program ~contract:"C67-MAPINT" ~ws:ws_int_homonyms
       ~map_line:"MI MAP-OF INTEGER TO INTEGER" ~key_var:"KI"
       ~value_var:"VI" ~map_name:"MI" "VI = \"a\"")

(* MAP-OF INTEGER TO INTEGER binders: the key binder is numeric. *)
let t_mapint_key_alpha _ =
  assert_cbl67_refused_at ~label:"c67-mapint-key" ~needle:"= \"a\""
    ~needle_offset:4
    ~message:
      ("cannot compare numeric KI with alphanumeric literal \"a\"" ^ hint_generic)
    (map_program ~contract:"C67-MAPINT-K" ~ws:ws_int_homonyms
       ~map_line:"MI MAP-OF INTEGER TO INTEGER" ~key_var:"KI"
       ~value_var:"VI" ~map_name:"MI" "KI = \"a\"")

(* MAP-OF BYTESTRING TO DATA binders: the value binder is raw Data. *)
let t_mapdata_value _ =
  assert_cbl67_refused_at ~label:"c67-mapdata-value" ~needle:"VD = 1"
    ~message:("cannot compare Data item VD with numeric literal 1" ^ hint_data)
    (map_program ~contract:"C67-MAPDATA" ~ws:ws_bytes_homonyms
       ~map_line:"MD MAP-OF BYTESTRING TO DATA" ~key_var:"KD"
       ~value_var:"VD" ~map_name:"MD" "VD = 1")

(* A MAP binder shadows a WS USAGE DATA item of the same spelling:
   the binder's kind (Bytes) wins over the item's Data. *)
let t_binder_shadows_ws_data _ =
  assert_cbl67_refused_at ~label:"c67-shadow" ~needle:"WS-DATA = 1"
    ~message:
      ("cannot compare alphanumeric WS-DATA with numeric literal 1" ^ hint_generic)
    (map_program ~contract:"C67-SHADOW" ~ws:ws_shadow_data_binder
       ~map_line:"M MAP-OF BYTESTRING TO BYTESTRING" ~key_var:"WS-DATA"
       ~value_var:"V" ~map_name:"M" "WS-DATA = 1")

(* Exact-kind controls: these compile (same-kind comparisons). *)
let t_exact_kind_controls _ =
  let lowers ~label source =
    let program = parse_source ~filename:(label ^ ".cabol") source in
    assert_valid ~label program;
    assert_lowers ~label program
  in
  lowers ~label:"c67-ctl-key-bytes"
    (map_program ~contract:"C67-CTL-KB" ~ws:ws_bytes_homonyms
       ~map_line:"M MAP-OF BYTESTRING TO BYTESTRING" ~key_var:"K"
       ~value_var:"V" ~map_name:"M" "K = \"AB\"");
  lowers ~label:"c67-ctl-value-bytes"
    (map_program ~contract:"C67-CTL-VB" ~ws:ws_bytes_homonyms
       ~map_line:"M MAP-OF BYTESTRING TO BYTESTRING" ~key_var:"K"
       ~value_var:"V" ~map_name:"M" "V = \"V\"");
  lowers ~label:"c67-ctl-key-int"
    (map_program ~contract:"C67-CTL-KI" ~ws:ws_int_homonyms
       ~map_line:"MI MAP-OF INTEGER TO INTEGER" ~key_var:"KI"
       ~value_var:"VI" ~map_name:"MI" "KI = 1");
  lowers ~label:"c67-ctl-value-int"
    (map_program ~contract:"C67-CTL-VI" ~ws:ws_int_homonyms
       ~map_line:"MI MAP-OF INTEGER TO INTEGER" ~key_var:"KI"
       ~value_var:"VI" ~map_name:"MI" "VI = 1");
  lowers ~label:"c67-ctl-select-data"
    (select_program ~contract:"C67-CTL-SLX" ~ws:ws_select_homonym
       ~selects:
         "       SELECT SLX ASSIGN TO KEY-HASH \"4142\".\n       SELECT SLX2 ASSIGN TO KEY-HASH \"4344\".\n"
       "SLX = SLX2");
  lowers ~label:"c67-ctl-wsdata-data"
    (ws_program ~contract:"C67-CTL-WD" ~ws:ws_usage_data
       ~linkage:linkage_block "WS-DATA = WS-DATA2");
  lowers ~label:"c67-ctl-mapdata-data"
    (map_program ~contract:"C67-CTL-MD" ~ws:ws_bytes_homonyms
       ~map_line:"MD MAP-OF DATA TO DATA" ~key_var:"KD" ~value_var:"VD"
       ~map_name:"MD" "KD = VD")

(* LINKAGE USAGE DATA stays Unknown: the comparison lowering unwraps
   it by the other operand's kind, so it still compiles here. *)
let t_linkage_usage_data_unknown _ =
  let source =
    ws_program ~contract:"C67-LKUD"
      ~ws:
        "       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 WS-N PIC 9 VALUE 0.\n"
      ~linkage:linkage_usage_data "LKUD = 1"
  in
  let program = parse_source ~filename:"c67-lkud.cabol" source in
  assert_valid ~label:"c67-lkud" program;
  assert_lowers ~label:"c67-lkud" program

(* CLI route: the real executable refuses at every level O0..O3 with
   the exact file:line:col line (D4: 1-based columns), and the hook
   prints the use-site kind the check decided on. *)
let cabol_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some path -> path
  | None -> failwith "CABOL_REVIEW_CLI is not set"

let contains haystack needle =
  let hn = String.length haystack and nn = String.length needle in
  let rec go i =
    if i + nn > hn then false
    else if String.sub haystack i nn = needle then true
    else go (i + 1)
  in
  go 0

let assert_cli_refused_every_level ~label ~hook_name ~hook_kind ~needle
    ?(needle_offset = 0) ~message source =
  let path = Filename.temp_file "c67-bsd" ".cabol" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let idx = index_after source 0 needle + needle_offset in
  let line, col = line_col_of source idx in
  (* D4: the CLI prints 1-based columns. *)
  let expected =
    Printf.sprintf "%s:%d:%d: error: [CBL-67] %s" path line (col + 1)
      message
  in
  List.iter
    (fun level ->
      let err_path = Filename.temp_file "c67-bsd" ".err" in
      let env =
        Array.append
          [| "CABOL_DEBUG_OPERAND_KIND=" ^ hook_name |]
          (Unix.environment ())
      in
      let pid =
        Unix.create_process_env cabol_exe
          (Array.of_list
             [ cabol_exe; "compile"; path; "-o"; path ^ ".uplc"; "-O";
               string_of_int level ])
          env Unix.stdin Unix.stdout
          (Unix.openfile err_path [ Unix.O_WRONLY ] 0o600)
      in
      let status =
        match snd (Unix.waitpid [] pid) with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      let ic = open_in err_path in
      let err =
        Fun.protect
          ~finally:(fun () -> close_in_noerr ic)
          (fun () ->
            let n = in_channel_length ic in
            let buf = Bytes.create n in
            really_input ic buf 0 n;
            Bytes.to_string buf)
      in
      assert_bool
        (Printf.sprintf "%s O%d: CLI must exit non-zero" label level)
        (status <> 0);
      assert_bool
        (Printf.sprintf "%s O%d: expected exact CLI line %S in stderr:\n%s"
           label level expected err)
        (contains err expected);
      assert_bool
        (Printf.sprintf "%s O%d: expected hook line %s: %s in stderr:\n%s"
           label level hook_name hook_kind err)
        (contains err (hook_name ^ ": " ^ hook_kind)))
    [ 0; 1; 2; 3 ]

let t_cli_map _ =
  assert_cli_refused_every_level ~label:"c67-cli-map" ~hook_name:"K"
    ~hook_kind:"Bytes" ~needle:"K = 1"
    ~message:
      ("cannot compare alphanumeric K with numeric literal 1" ^ hint_generic)
    (map_program ~contract:"C67-CLI-MAP" ~ws:ws_bytes_homonyms
       ~map_line:"M MAP-OF BYTESTRING TO BYTESTRING" ~key_var:"K"
       ~value_var:"V" ~map_name:"M" "K = 1")

let t_cli_select _ =
  assert_cli_refused_every_level ~label:"c67-cli-select" ~hook_name:"SLX"
    ~hook_kind:"Data" ~needle:"SLX = 1"
    ~message:("cannot compare Data item SLX with numeric literal 1" ^ hint_data)
    (select_program ~contract:"C67-CLI-SLX" ~ws:ws_select_homonym
       ~selects:"       SELECT SLX ASSIGN TO KEY-HASH \"4142\".\n"
       "SLX = 1")

let t_cli_wsdata _ =
  assert_cli_refused_every_level ~label:"c67-cli-wsdata"
    ~hook_name:"WS-DATA" ~hook_kind:"Data" ~needle:"WS-DATA = 1"
    ~message:
      ("cannot compare Data item WS-DATA with numeric literal 1" ^ hint_data)
    (ws_program ~contract:"C67-CLI-WD" ~ws:ws_usage_data
       ~linkage:linkage_block "WS-DATA = 1")

let t_cli_mapint _ =
  assert_cli_refused_every_level ~label:"c67-cli-mapint" ~hook_name:"KI"
    ~hook_kind:"Int" ~needle:"= \"a\"" ~needle_offset:4
    ~message:
      ("cannot compare numeric KI with alphanumeric literal \"a\"" ^ hint_generic)
    (map_program ~contract:"C67-CLI-MI" ~ws:ws_int_homonyms
       ~map_line:"MI MAP-OF INTEGER TO INTEGER" ~key_var:"KI"
       ~value_var:"VI" ~map_name:"MI" "KI = \"a\"")

let suite =
  "cbl67_binder_select_data" >::: [
    "MAP key binder refused" >:: t_map_key;
    "MAP value binder refused" >:: t_map_value;
    "SELECT KEY-HASH name refused" >:: t_select_keyhash;
    "SELECT KEY-HASH name vs alphanumeric refused" >:: t_select_keyhash_alpha;
    "WS USAGE DATA item refused" >:: t_ws_usage_data;
    "MAP-OF INTEGER value binder refused" >:: t_mapint_value_alpha;
    "MAP-OF INTEGER key binder refused" >:: t_mapint_key_alpha;
    "MAP-OF DATA value binder refused" >:: t_mapdata_value;
    "binder shadows WS USAGE DATA homonym" >:: t_binder_shadows_ws_data;
    "exact-kind controls still lower" >:: t_exact_kind_controls;
    "LINKAGE USAGE DATA stays Unknown" >:: t_linkage_usage_data_unknown;
    "CLI refuses MAP binder at O0..O3 with hook" >:: t_cli_map;
    "CLI refuses SELECT name at O0..O3 with hook" >:: t_cli_select;
    "CLI refuses WS USAGE DATA at O0..O3 with hook" >:: t_cli_wsdata;
    "CLI refuses MAP-OF INTEGER binder at O0..O3 with hook" >:: t_cli_mapint;
  ]

let () = run_test_tt_main suite
