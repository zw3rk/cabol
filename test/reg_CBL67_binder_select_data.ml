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
       let _ = Cir_fixture.lower program in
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
       let _ = Cir_fixture.lower program in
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
  "\nhint: compare a PIC 9 or PIC X item, or use FUNCTION EQ-DATA"

(* Round-5 T3 flip 1: MAP key binder (BYTESTRING) against 1. The WS
   homonym declares the opposite kind (PIC S9); the binder wins. *)
let t_map_key _ =
  assert_cbl67_refused_at ~label:"c67-map-key" ~needle:"K = 1"
    ~message:("cannot compare K (alphanumeric) with numeric literal 1" ^ hint_generic)
    (map_program ~contract:"C67-MAP-KEY" ~ws:ws_bytes_homonyms
       ~map_line:"M MAP-OF BYTESTRING TO BYTESTRING" ~key_var:"K"
       ~value_var:"V" ~map_name:"M" "K = 1")

(* Round-5 T3 flip 2: MAP value binder (BYTESTRING) against 1. *)
let t_map_value _ =
  assert_cbl67_refused_at ~label:"c67-map-value" ~needle:"V = 1"
    ~message:("cannot compare V (alphanumeric) with numeric literal 1" ^ hint_generic)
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

(* Round-5 T3 flip 5: unwritten scalar WS USAGE DATA item against 1
   (round 9, N2: the native empty-bytestring initial reads Bytes). *)
let t_ws_usage_data _ =
  assert_cbl67_refused_at ~label:"c67-wsdata" ~needle:"WS-DATA = 1"
    ~message:
      ("cannot compare WS-DATA (alphanumeric) with numeric literal 1"
      ^ hint_generic)
    (ws_program ~contract:"C67-WSDATA" ~ws:ws_usage_data
       ~linkage:linkage_block "WS-DATA = 1")

(* MAP-OF INTEGER TO INTEGER binders: the value binder is numeric. *)
let t_mapint_value_alpha _ =
  assert_cbl67_refused_at ~label:"c67-mapint-value" ~needle:"= \"a\""
    ~needle_offset:4
    ~message:
      ("cannot compare VI (numeric) with alphanumeric literal \"a\""
      ^ hint_generic)
    (map_program ~contract:"C67-MAPINT" ~ws:ws_int_homonyms
       ~map_line:"MI MAP-OF INTEGER TO INTEGER" ~key_var:"KI"
       ~value_var:"VI" ~map_name:"MI" "VI = \"a\"")

(* MAP-OF INTEGER TO INTEGER binders: the key binder is numeric. *)
let t_mapint_key_alpha _ =
  assert_cbl67_refused_at ~label:"c67-mapint-key" ~needle:"= \"a\""
    ~needle_offset:4
    ~message:
      ("cannot compare KI (numeric) with alphanumeric literal \"a\""
      ^ hint_generic)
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
   the binder's kind (Bytes) wins over the item's initial Bytes. *)
let t_binder_shadows_ws_data _ =
  assert_cbl67_refused_at ~label:"c67-shadow" ~needle:"WS-DATA = 1"
    ~message:
      ("cannot compare WS-DATA (alphanumeric) with numeric literal 1"
      ^ hint_generic)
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
         ("       SELECT SLX ASSIGN TO KEY-HASH \"" ^ String.make 56 '4'
         ^ "\".\n       SELECT SLX2 ASSIGN TO KEY-HASH \"" ^ String.make 56 '3'
         ^ "\".\n")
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
      ("cannot compare K (alphanumeric) with numeric literal 1" ^ hint_generic)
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
    ~hook_name:"WS-DATA" ~hook_kind:"Bytes" ~needle:"WS-DATA = 1"
    ~message:
      ("cannot compare WS-DATA (alphanumeric) with numeric literal 1"
      ^ hint_generic)
    (ws_program ~contract:"C67-CLI-WD" ~ws:ws_usage_data
       ~linkage:linkage_block "WS-DATA = 1")

let t_cli_mapint _ =
  assert_cli_refused_every_level ~label:"c67-cli-mapint" ~hook_name:"KI"
    ~hook_kind:"Int" ~needle:"= \"a\"" ~needle_offset:4
    ~message:
      ("cannot compare KI (numeric) with alphanumeric literal \"a\""
      ^ hint_generic)
    (map_program ~contract:"C67-CLI-MI" ~ws:ws_int_homonyms
       ~map_line:"MI MAP-OF INTEGER TO INTEGER" ~key_var:"KI"
       ~value_var:"VI" ~map_name:"MI" "KI = \"a\"")

(* ---------- Lane 34 round 9 (N1/N2/N4 shapes): CLI compile cells ---------- *)

(* CLI route, success direction: the real executable compiles at every
   level O0..O3 (exit 0), with optional hook-kind presence/absence
   assertions on the use-site prints. *)
let compile_via_cli ~label ?(hook_names = []) source level =
  let path = Filename.temp_file "c67-bsr9" ".cabol" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let uplc_path = path ^ ".uplc" in
  let err_path = Filename.temp_file "c67-bsr9" ".err" in
  let pid =
    Unix.create_process_env cabol_exe
      (Array.of_list
         [ cabol_exe; "compile"; path; "-o"; uplc_path; "-O";
           string_of_int level ])
      (Array.append
         [| "CABOL_DEBUG_OPERAND_KIND=" ^ String.concat "," hook_names |]
         (Unix.environment ()))
      Unix.stdin Unix.stdout
      (Unix.openfile err_path [ Unix.O_WRONLY ] 0o600)
  in
  let status =
    match snd (Unix.waitpid [] pid) with
    | Unix.WEXITED code -> code
    | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
  in
  assert_bool
    (Printf.sprintf "%s O%d: CLI must exit 0, stderr %s" label level
       (In_channel.with_open_bin err_path In_channel.input_all))
    (status = 0);
  (uplc_path, err_path)

let assert_cli_compiles_every_level ~label ?(hook_present = [])
    ?(hook_absent = []) source =
  let hook_names =
    List.sort_uniq String.compare
      (List.map fst (hook_present @ hook_absent))
  in
  List.iter
    (fun level ->
      let _uplc, err_path =
        compile_via_cli ~label ~hook_names source level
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
      List.iter
        (fun (name, kind) ->
          assert_bool
            (Printf.sprintf "%s O%d: expected hook line %s: %s in stderr:\n%s"
               label level name kind err)
            (contains err (name ^ ": " ^ kind)))
        hook_present;
      List.iter
        (fun (name, kind) ->
          assert_bool
            (Printf.sprintf
               "%s O%d: unexpected hook line %s: %s in stderr:\n%s" label
               level name kind err)
            (not (contains err (name ^ ": " ^ kind))))
        hook_absent)
    [ 0; 1; 2; 3 ]

(* ---------- Lane 34 round 9 (N3 values): pluc evaluation cells ---------- *)

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    assert_failure
      "reg_CBL67_binder_select_data requires pluc on PATH; refusing to \
       silently skip"

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

let eval_uplc uplc_path arg =
  let stdout_path = Filename.temp_file "c67-bsr9" ".out" in
  let stderr_path = Filename.temp_file "c67-bsr9" ".err" in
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
      (status, read_file stdout_path ^ "\n[stderr]\n" ^ read_file stderr_path))

let txinfo_r9 =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

(* Spending context whose datum is [datum_data] (UPLC Data text). *)
let spending_arg_r9 datum_data =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [%s]]]))"
    txinfo_r9 datum_data

(* Datum for programs that never read LINKAGE. *)
let unused_datum_arg_r9 = spending_arg_r9 "Constr 0 [Constr 0 [I 0]]"

let map_bytes_datum_r9 = function
  | `True -> spending_arg_r9 "Constr 0 [Map [(B #41, B #41)]]"
  | `False -> spending_arg_r9 "Constr 0 [Map [(B #414243, B #56)]]"

let map_data_datum_r9 = function
  | `True -> spending_arg_r9 "Constr 0 [Map [(I 1, I 1)]]"
  | `False -> spending_arg_r9 "Constr 0 [Map [(I 1, I 2)]]"

let map_int_datum_r9 = spending_arg_r9 "Constr 0 [Map [(I 1, I 2)]]"

(* The comparison must evaluate to true (ACCEPT branch, exit 0). *)
let assert_pluc_accepts ~label uplc_path arg =
  let status, out = eval_uplc uplc_path arg in
  assert_bool
    (Printf.sprintf "%s: expected ACCEPT (status 0), got %d out %s" label
       status
       (String.sub out 0 (min 200 (String.length out))))
    (status = 0)

(* The comparison must evaluate to false (REJECT error term): a
   non-zero exit whose stderr names the error term — not a builtin
   type mismatch, which would hide the wrong builtin. *)
let assert_pluc_rejects ~label uplc_path arg =
  let status, out = eval_uplc uplc_path arg in
  assert_bool
    (Printf.sprintf "%s: expected REJECT (non-zero status), got %d out %s"
       label status
       (String.sub out 0 (min 200 (String.length out))))
    (status <> 0);
  assert_bool
    (Printf.sprintf "%s: expected the REJECT error term, got %s" label
       (String.sub out 0 (min 200 (String.length out))))
    (contains out "Encountered error term")

let assert_value_at_levels ~label ~expect ~arg source =
  require_pluc ();
  List.iter
    (fun level ->
      let uplc_path, _ = compile_via_cli ~label source level in
      match expect with
      | `Accept -> assert_pluc_accepts ~label uplc_path arg
      | `Reject -> assert_pluc_rejects ~label uplc_path arg)
    [ 0; 1; 2; 3 ]

(* ---------- Lane 34 round 9: reviewer's three N4 inputs + N1/N2 shapes ---------- *)

let ws_w_only = "       01 W USAGE DATA.\n"

(* Statements before the final IF, for write-then-read shapes. *)
let ws_write_program ~contract ~ws ~linkage ~selects ~stmts =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. " ^ contract
  ^ ".\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ selects
  ^ "       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ linkage
  ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n" ^ stmts
  ^ "\n           ACCEPT.\n       END CONTRACT " ^ contract ^ ".\n"

let select_keyhash_slx =
  "       ON-CHAIN-IO SECTION.\n       REFERENCE-SCRIPT-CONTROL.\n       SELECT SLX ASSIGN TO KEY-HASH \"4142\".\n"

(* A MAP loop with explicit body statements (MOVE before the IF,
   SEARCH inside the loop), for the round-9 write/shadow shapes. *)
let map_stmts_program ~contract ~ws ~linkage ~key_var ~value_var ~map_name
    ~stmts =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. " ^ contract
  ^ ".\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ linkage
  ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING "
  ^ key_var ^ ", " ^ value_var ^ " IN " ^ map_name ^ "\n" ^ stmts
  ^ "\n           END-PERFORM.\n           ACCEPT.\n       END CONTRACT "
  ^ contract ^ ".\n"

let ws_map_search =
  "       01 K PIC 9.\n       01 V PIC X.\n       01 T PIC 9 OCCURS 1 \
   TIMES VALUE 7.\n"

(* The reviewer's exact map-write homonyms: K numeric, V alphanumeric. *)
let ws_reviewer_mapkv = "       01 K PIC 9.\n       01 V PIC X.\n"

(* Reviewer probe map-write (round-9 N4 input 1): the MOVE rebinds the
   binder, so the MAP fact ends and the read compiles. STAGE (L39):
   rc=0 at every level, hook K:Unknown, evaluates Unit. *)
let t_r9_map_write_compiles _ =
  assert_cli_compiles_every_level ~label:"c67-r9-map-write"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    (map_stmts_program ~contract:"C67-R9-MAP-WRITE" ~ws:ws_reviewer_mapkv
       ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
       ~key_var:"K" ~value_var:"V" ~map_name:"M"
       ~stmts:
         "           MOVE 1 TO K\n\
         \           IF K = 1 ACCEPT ELSE ACCEPT END-IF")

(* A write to a binder spelling never declared in WS still rebinds
   the binder's TLet in the lowering, so the MAP fact ends here too
   (the write is recorded under the empty key, never vanishing).
   STAGE (L39): rc=0 at every level, hook K:Unknown. *)
let t_r9_undeclared_binder_write_compiles _ =
  assert_cli_compiles_every_level ~label:"c67-r9-undeclared-write"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    (map_stmts_program ~contract:"C67-R9-UNDECLARED-WRITE" ~ws:""
       ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
       ~key_var:"K" ~value_var:"V" ~map_name:"M"
       ~stmts:
         "           MOVE 1 TO K\n\
         \           IF K = 1 ACCEPT ELSE ACCEPT END-IF")

(* Round-10 U1 re-pin (was round-9 N4 input 2): SEARCH VARYING K
   re-binds the MAP binder inside its scope, so the MAP Bytes fact is
   Unknown at every read in the whole scope — including the WHEN-body
   read, which observes the index at run time but is no longer proven.
   The comparison compiles (Unknown is assumed well-typed) with
   STAGE's value; the hook's remaining Int lines are the pre-pass and
   non-Compare reads of the WS homonym, not the Compare decision. *)
let t_r9_map_search_int _ =
  assert_cli_compiles_every_level ~label:"c67-r9-map-search"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    (map_stmts_program ~contract:"C67-R9-MAP-SEARCH" ~ws:ws_map_search
       ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
       ~key_var:"K" ~value_var:"V" ~map_name:"M"
       ~stmts:
         "           SEARCH T VARYING K\n\
         \           WHEN 1 = 1\n\
         \           IF K = 1 ACCEPT ELSE ACCEPT END-IF\n\
         \           END-SEARCH")

(* Reviewer probe select-write (round-9 N4 input 3): MOVE 1 TO SLX
   writes the WS homonym while the read resolves to the SELECT
   binding — the SELECT fact ends and the read compiles with STAGE's
   value. STAGE (L39): rc=0 at every level, hook SLX:Unknown,
   evaluates Unit. *)
let t_r9_select_write_compiles _ =
  assert_cli_compiles_every_level ~label:"c67-r9-select-write"
    ~hook_present:[ ("SLX", "Unknown") ]
    ~hook_absent:[ ("SLX", "Data") ]
    (ws_write_program ~contract:"C67-R9-SELECT-WRITE" ~ws:ws_select_homonym
       ~linkage:linkage_block ~selects:select_keyhash_slx
       ~stmts:
         "           MOVE 1 TO SLX.\n\
         \           IF SLX = 1 ACCEPT ELSE ACCEPT END-IF")

(* Nested PERFORM VARYING counter shadows an outer MAP binder of the
   same spelling: the fix-combinator parameter, not the MAP TLet, is
   read, so the MAP fact ends and the read compiles. STAGE (L39):
   rc=0 at every level, hook K:Unknown. *)
let t_r9_nested_counter_compiles _ =
  assert_cli_compiles_every_level ~label:"c67-r9-nested-counter"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    (map_stmts_program ~contract:"C67-R9-NESTED-COUNTER"
       ~ws:ws_int_homonyms
       ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
       ~key_var:"K" ~value_var:"V" ~map_name:"M"
       ~stmts:
         "           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 1\n\
         \           IF K = 1 ACCEPT ELSE ACCEPT END-IF\n\
         \           END-PERFORM")

(* Round-9 N1: `MOVE "a" TO W` proves Bytes, so `IF W = 1` refuses at
   every level with the proven-kind wording. STAGE (L39): rc=0 at
   every level (hook W:Unknown) — the divergence this cell pins. *)
let t_r9_written_bytes_refuses _ =
  assert_cli_refused_every_level ~label:"c67-r9-written-bytes"
    ~hook_name:"W" ~hook_kind:"Bytes" ~needle:"W = 1"
    ~message:
      ("cannot compare W (alphanumeric) with numeric literal 1"
      ^ hint_generic)
    (ws_write_program ~contract:"C67-R9-WRITTEN-BYTES" ~selects:"" ~ws:ws_w_only
       ~linkage:linkage_block
       ~stmts:
         "           MOVE \"a\" TO W.\n\
         \           IF W = 1 ACCEPT ELSE ACCEPT END-IF.")

(* Round-9 N1: `MOVE "a" TO W` then `IF W = "a"` compiles at every
   level (Bytes = Bytes) with the right value. STAGE (L39): rc=0 at
   every level, hook W:Unknown, evaluates Unit as well. *)
let t_r9_written_bytes_value _ =
  let source =
    ws_write_program ~contract:"C67-R9-WRITTEN-VALUE" ~selects:"" ~ws:ws_w_only
      ~linkage:linkage_block
      ~stmts:
        "           MOVE \"a\" TO W.\n\
        \           IF W = \"a\" ACCEPT ELSE REJECT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r9-written-value"
    ~hook_present:[ ("W", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r9-written-value" ~expect:`Accept
    ~arg:unused_datum_arg_r9 source

(* Round-9 N1: `MOVE 1 TO W` joins Int with the native Bytes initial,
   so W stays Unknown and compiles at every level. STAGE (L39): rc=0
   at every level, hook W:Unknown. *)
let t_r9_written_int_compiles _ =
  assert_cli_compiles_every_level ~label:"c67-r9-written-int"
    ~hook_present:[ ("W", "Unknown") ]
    ~hook_absent:[ ("W", "Bytes"); ("W", "Int") ]
    (ws_write_program ~contract:"C67-R9-WRITTEN-INT" ~selects:"" ~ws:ws_w_only
       ~linkage:linkage_block
       ~stmts:
         "           MOVE 1 TO W.\n\
         \           IF W = 1 ACCEPT ELSE ACCEPT END-IF.")

(* Round-9 N1 accepted gap: a datum-field write plus an alphanumeric
   write join to Unknown and compile at every level (O0 fails at run
   time, O1/O3/default succeed — DEBT-CBL67-UNKNOWN-MIXED-USAGE-DATA).
   STAGE (L39): rc=0 at every level, hook W:Unknown. *)
let linkage_datafields =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n          05 TX.\n             10 FILLER PIC X.\n          05 SCRIPT-INFO.\n             10 LK-DATUM.\n                15 LK-FIELDS USAGE DATA.\n                15 LK-EXPECTED USAGE DATA.\n"

let t_r9_mixed_writes_compiles _ =
  assert_cli_compiles_every_level ~label:"c67-r9-mixed-writes"
    ~hook_present:[ ("W", "Unknown") ]
    ~hook_absent:[ ("W", "Bytes") ]
    (ws_write_program ~contract:"C67-R9-MIXED-WRITES" ~selects:"" ~ws:ws_w_only
       ~linkage:linkage_datafields
       ~stmts:
         "           MOVE LK-FIELDS TO W.\n\
         \           MOVE \"a\" TO W.\n\
         \           IF W = 1 ACCEPT ELSE ACCEPT END-IF.")

(* Round-9 N2: an unwritten item compared with "" compiles at every
   level (Bytes = Bytes) with the right value. STAGE (L39): rc=0 at
   every level, hook W:Unknown, evaluates Unit as well. *)
let t_r9_unwritten_empty_value _ =
  let source =
    ws_write_program ~contract:"C67-R9-EMPTY-VALUE" ~selects:"" ~ws:ws_w_only
      ~linkage:linkage_block ~stmts:"           IF W = \"\" ACCEPT ELSE REJECT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r9-empty-value"
    ~hook_present:[ ("W", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r9-empty-value" ~expect:`Accept
    ~arg:unused_datum_arg_r9 source

(* Round-9 N3: binder-vs-binder on MAP-OF BYTESTRING TO BYTESTRING.
   STAGE (L39): rc=0, evaluates exit 6 (Type mismatch: Expected
   integer constant) at every level — the wrong builtin this cell
   pins fixed. *)
let t_r9_bb_true _ =
  assert_value_at_levels ~label:"c67-r9-bb-true" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True)
    (map_stmts_program ~contract:"C67-R9-BB-TRUE" ~ws:"" ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
       ~key_var:"K" ~value_var:"V" ~map_name:"M"
       ~stmts:"           IF K = V ACCEPT ELSE REJECT END-IF")

let t_r9_bb_false _ =
  assert_value_at_levels ~label:"c67-r9-bb-false" ~expect:`Reject
    ~arg:(map_bytes_datum_r9 `False)
    (map_stmts_program ~contract:"C67-R9-BB-FALSE" ~ws:"" ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
       ~key_var:"K" ~value_var:"V" ~map_name:"M"
       ~stmts:"           IF K = V ACCEPT ELSE REJECT END-IF")

(* Round-9 N3: binder vs alphanumeric literal. STAGE (L39): agrees
   (the literal already selected the bytestring builtin); exit 0 for
   the true case at every level. *)
let t_r9_bb_lit_true _ =
  assert_value_at_levels ~label:"c67-r9-bb-lit-true" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True)
    (map_stmts_program ~contract:"C67-R9-BB-LIT" ~ws:"" ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
       ~key_var:"K" ~value_var:"V" ~map_name:"M"
       ~stmts:"           IF K = \"A\" ACCEPT ELSE REJECT END-IF")

(* Round-9 N3: binder vs WS alphanumeric item. STAGE (L39): agrees;
   exit 0 for the true case at every level. *)
let t_r9_bb_ws_true _ =
  assert_value_at_levels ~label:"c67-r9-bb-ws-true" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True)
    (map_stmts_program ~contract:"C67-R9-BB-WS"
       ~ws:"       01 W PIC X(1) VALUE \"A\".\n" ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
       ~key_var:"K" ~value_var:"V" ~map_name:"M"
       ~stmts:"           IF K = W ACCEPT ELSE REJECT END-IF")

(* Round-9 N3: binder-vs-binder on MAP-OF INTEGER TO INTEGER.
   STAGE (L39): agrees; exit 0 at every level. *)
let t_r9_ii_true _ =
  assert_value_at_levels ~label:"c67-r9-ii-true" ~expect:`Accept
    ~arg:map_int_datum_r9
    (map_stmts_program ~contract:"C67-R9-II-TRUE" ~ws:ws_int_homonyms
       ~linkage:(linkage_map_block "MI MAP-OF INTEGER TO INTEGER") ~key_var:"KI" ~value_var:"VI"
       ~map_name:"MI" ~stmts:"           IF KI = 1 ACCEPT ELSE REJECT END-IF")

(* Round-9 N3: binder-vs-binder on MAP-OF DATA TO DATA. STAGE (L39):
   rc=0, evaluates exit 6 (Type mismatch: Expected integer
   constant) at every level — the wrong builtin this cell pins
   fixed. *)
let t_r9_dd_true _ =
  assert_value_at_levels ~label:"c67-r9-dd-true" ~expect:`Accept
    ~arg:(map_data_datum_r9 `True)
    (map_stmts_program ~contract:"C67-R9-DD-TRUE" ~ws:""
       ~linkage:(linkage_map_block "MD MAP-OF DATA TO DATA") ~key_var:"KD" ~value_var:"VD"
       ~map_name:"MD" ~stmts:"           IF KD = VD ACCEPT ELSE REJECT END-IF")

let t_r9_dd_false _ =
  assert_value_at_levels ~label:"c67-r9-dd-false" ~expect:`Reject
    ~arg:(map_data_datum_r9 `False)
    (map_stmts_program ~contract:"C67-R9-DD-FALSE" ~ws:""
       ~linkage:(linkage_map_block "MD MAP-OF DATA TO DATA") ~key_var:"KD" ~value_var:"VD"
       ~map_name:"MD" ~stmts:"           IF KD = VD ACCEPT ELSE REJECT END-IF")

(* Round-9 N3: Data ordering has no builtin — refused at every level
   with the equality-only hint. STAGE (L39): rc=0 at every level,
   then exit 6 at run time — the guaranteed fault this cell pins
   refused. *)
let t_r9_data_ordering_refuses _ =
  assert_cli_refused_every_level ~label:"c67-r9-dd-order"
    ~hook_name:"KD" ~hook_kind:"Data" ~needle:"KD < VD"
    ~message:
      ("cannot compare Data item KD with Data item VD\n\
        hint: Data supports only equality comparisons; use FUNCTION \
        EQ-DATA")
    (map_program ~contract:"C67-R9-DD-ORDER" ~ws:ws_bytes_homonyms
       ~map_line:"MD MAP-OF DATA TO DATA" ~key_var:"KD" ~value_var:"VD"
       ~map_name:"MD" "KD < VD")

(* ---------- Lane 34 round 10: review-R4 U1/U2 cells ---------- *)

(* Evaluate [uplc_path] with [arg]: the pluc exit code and full
   output (stdout plus stderr, where faults are reported). *)
let pluc_exit_first uplc_path arg = eval_uplc uplc_path arg

(* Compile [source] at O0 and O3, evaluate both with [arg], and pin
   the two pluc exit codes (with the O0 fault text when [needle0] is
   given): the documented-gap shape — one cell per U3 Unknown class
   pins its O0/O3 outcomes so a future change is visible. *)
let assert_o0_o3_outcomes ~label ~arg ~o0 ~o3 ?(needle0 = "") ?needle3 source =
  require_pluc ();
  let uplc0, _ = compile_via_cli ~label source 0 in
  let s0, out0 = pluc_exit_first uplc0 arg in
  assert_equal ~msg:(label ^ ": O0 exit") ~printer:string_of_int o0 s0;
  (if needle0 <> "" then
     assert_bool
       (Printf.sprintf "%s: O0 fault must name %s, got %s" label needle0
          (String.sub out0 0 (min 400 (String.length out0))))
       (contains out0 needle0));
  let uplc3, _ = compile_via_cli ~label source 3 in
  let s3, out3 = pluc_exit_first uplc3 arg in
  assert_equal ~msg:(label ^ ": O3 exit: " ^ out3) ~printer:string_of_int o3 s3;
  let needle3 = Option.value needle3 ~default:needle0 in
  if needle3 <> "" && o3 = 6 then
    assert_bool (label ^ ": O3 fault must name " ^ needle3 ^ ", got " ^ out3)
      (contains out3 needle3)

(* Compile [source] at 0, 1, 2, 3 and pin the same pluc fault
   ([needle] in the first output line) at every level: the
   historical-dispatch outcome when Unknown hides an ill-typed
   comparison the optimizer does not erase. *)
let assert_faults_at_all_levels ~label ~arg ~needle source =
  require_pluc ();
  List.iter
    (fun level ->
      let uplc, _ = compile_via_cli ~label source level in
      let status, out = eval_uplc uplc arg in
      assert_bool
        (Printf.sprintf "%s O%d: expected a fault, got exit %d" label
           level status)
        (status <> 0);
      assert_bool
        (Printf.sprintf "%s O%d: fault must name %s, got %s" label level
           needle
           (String.sub out 0 (min 400 (String.length out))))
        (contains out needle))
    [ 0; 1; 2; 3 ]

(* The reviewer's exact B1 WS: the searched table only (K/V undeclared,
   like the battery inputs). *)
let ws_search_table_only =
  "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"

(* Reviewer B1 (round-10 U1): SEARCH T VARYING K inside the MAP scope
   re-binds K, so the MAP Bytes fact is Unknown at every read — the
   read after END-SEARCH observes the integer index and the program
   compiles at every level with STAGE's ACCEPT value. *)
let t_r10_search_after_int_value _ =
  let source =
    map_stmts_program ~contract:"C67-R10-SEARCH-AFTER"
      ~ws:ws_search_table_only
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           SEARCH T VARYING K\n\
         \           AT END CONTINUE\n\
         \           WHEN T(K) = 7 CONTINUE\n\
         \           END-SEARCH\n\
         \           IF K = 1 ACCEPT ELSE REJECT END-IF"
  in
  assert_cli_compiles_every_level ~label:"c67-r10-search-after"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r10-search-after" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* Reviewer B1 dead twin (n4x-search-after-int-d): both branches
   ACCEPT, so the value is Unit either way; the compile is what the
   cell pins. *)
let t_r10_search_after_int_dead _ =
  let source =
    map_stmts_program ~contract:"C67-R10-SEARCH-AFTER-D"
      ~ws:ws_search_table_only
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           SEARCH T VARYING K\n\
         \           AT END CONTINUE\n\
         \           WHEN T(K) = 7 CONTINUE\n\
         \           END-SEARCH\n\
         \           IF K = 1 ACCEPT ELSE ACCEPT END-IF"
  in
  assert_cli_compiles_every_level ~label:"c67-r10-search-after-d"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r10-search-after-d" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* Reviewer B1 nested-IF twin (n4x-search-after-nested-int-v): the
   re-bound read sits inside a following IF, still in the MAP scope. *)
let t_r10_search_after_nested_value _ =
  let source =
    map_stmts_program ~contract:"C67-R10-SEARCH-NESTED"
      ~ws:ws_search_table_only
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           SEARCH T VARYING K\n\
         \           AT END CONTINUE\n\
         \           WHEN T(K) = 7 CONTINUE\n\
         \           END-SEARCH\n\
         \           IF 1 = 1\n\
         \           IF K = 1 ACCEPT ELSE REJECT END-IF\n\
         \           END-IF"
  in
  assert_cli_compiles_every_level ~label:"c67-r10-search-nested"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r10-search-nested" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* Reviewer B1 WS-homonym twin (n4x-search-after-ws9-int-v): a WS K
   does not save the MAP fact — the SEARCH re-bind ends it anyway. *)
let t_r10_search_after_ws9_value _ =
  let source =
    map_stmts_program ~contract:"C67-R10-SEARCH-WS9"
      ~ws:
        "       01 K PIC 9 VALUE 5.\n       01 T PIC 9 OCCURS 2 TIMES \
         VALUE 7.\n"
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           SEARCH T VARYING K\n\
         \           AT END CONTINUE\n\
         \           WHEN T(K) = 7 CONTINUE\n\
         \           END-SEARCH\n\
         \           IF K = 1 ACCEPT ELSE REJECT END-IF"
  in
  assert_cli_compiles_every_level ~label:"c67-r10-search-ws9"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r10-search-ws9" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* Reviewer B1 AT-END twin (n4x-search-atend-after-int-v): the not-found
   SEARCH still binds the index (K = 2), observed after END-SEARCH. *)
let t_r10_search_atend_after_value _ =
  let source =
    map_stmts_program ~contract:"C67-R10-SEARCH-ATEND"
      ~ws:ws_search_table_only
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           SEARCH T VARYING K\n\
         \           AT END CONTINUE\n\
         \           WHEN T(K) = 8 CONTINUE\n\
         \           END-SEARCH\n\
         \           IF K = 2 ACCEPT ELSE REJECT END-IF"
  in
  assert_cli_compiles_every_level ~label:"c67-r10-search-atend"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r10-search-atend" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

let select_keyhash_k =
  "       ON-CHAIN-IO SECTION.\n       REFERENCE-SCRIPT-CONTROL.\n       SELECT K ASSIGN TO KEY-HASH \"4142\".\n"

(* Reviewer B1 SELECT twin (n4x-search-after-sel-int-v): a SEARCH
   VARYING re-bind of a SELECT name ends the SELECT Data fact — a
   SELECT's scope is the whole program. *)
let t_r10_search_after_sel_value _ =
  let source =
    ws_write_program ~contract:"C67-R10-SEARCH-SEL" ~ws:ws_search_table_only
      ~linkage:linkage_block ~selects:select_keyhash_k
      ~stmts:
        "           SEARCH T VARYING K\n\
         \           AT END CONTINUE\n\
         \           WHEN T(K) = 7 CONTINUE\n\
         \           END-SEARCH.\n\
         \           IF K = 1 ACCEPT ELSE REJECT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r10-search-sel"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Data") ]
    source;
  assert_value_at_levels ~label:"c67-r10-search-sel" ~expect:`Accept
    ~arg:unused_datum_arg_r9 source

(* LINKAGE with the MATCHING scrutinee plus both maps (reviewer B2/B3
   layout: LD, the bytes map M and the integer map M2). *)
let linkage_ld_maps =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 LD USAGE DATA.\n             15 M MAP-OF BYTESTRING TO BYTESTRING.\n             15 M2 MAP-OF INTEGER TO INTEGER.\n"

let linkage_two_maps =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 M MAP-OF BYTESTRING TO BYTESTRING.\n             15 M2 MAP-OF INTEGER TO INTEGER.\n"

(* Datum for the LD+M+M2 layout: LD is Constr 0 [I 5], M holds one
   bytes entry, M2 one integer entry. *)
let datum_ld_maps =
  spending_arg_r9
    "Constr 0 [Constr 0 [I 5], Map [(B #41, B #41)], Map [(I 1, I 1)]]"

let datum_two_maps =
  spending_arg_r9 "Constr 0 [Map [(B #41, B #41)], Map [(I 1, I 1)]]"

(* Reviewer B2 (round-10 U1): the MATCHING arm bind of K re-binds the
   MAP binder inside its scope, so the MAP Bytes fact is Unknown at
   every read — the arm-body read unwraps to the integer 5 and the
   program compiles at every level with STAGE's ACCEPT value. *)
let t_r10_match_bind_ws9_value _ =
  let source =
    map_stmts_program ~contract:"C67-R10-MATCH-BIND"
      ~ws:"       01 K PIC 9 VALUE 0.\n" ~linkage:linkage_ld_maps
      ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           EVALUATE MATCHING LD\n\
         \           WHEN CONSTR 0 (K)\n\
         \           IF K = 5 ACCEPT ELSE REJECT END-IF\n\
         \           WHEN OTHER CONTINUE\n\
         \           END-EVALUATE"
  in
  assert_cli_compiles_every_level ~label:"c67-r10-match-bind"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r10-match-bind" ~expect:`Accept
    ~arg:datum_ld_maps source

(* Reviewer B3 (round-10 U1): the nested MAP loop re-binds K, so the
   outer MAP Bytes fact is Unknown at every read after the inner
   loop — the read observes the outer bytes key "A" and the program
   compiles at every level with STAGE's ACCEPT value. *)
let t_r10_nested_map_after_bytes_value _ =
  let source =
    map_stmts_program ~contract:"C67-R10-NESTED-MAP" ~ws:""
      ~linkage:linkage_two_maps ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           PERFORM VARYING K, V IN M2\n\
         \           CONTINUE\n\
         \           END-PERFORM\n\
         \           IF K = \"A\" ACCEPT ELSE REJECT END-IF"
  in
  assert_cli_compiles_every_level ~label:"c67-r10-nested-map"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Int"); ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r10-nested-map" ~expect:`Accept
    ~arg:datum_two_maps source

(* Wrong-builtin dual 1 (review B1): `IF K = "A"` after the SEARCH
   re-bind is Unknown, so the historical picture dispatch (not a
   proven-kind builtin) lowers it — the integer index faults with an
   expected-bytestring mismatch at every level, exactly like STAGE.
   The proven fact never reaches the wrong builtin (U1). *)
let t_r10_search_after_bytes_faults _ =
  let source =
    map_stmts_program ~contract:"C67-R10-SEARCH-BYTES"
      ~ws:ws_search_table_only
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           SEARCH T VARYING K\n\
         \           AT END CONTINUE\n\
         \           WHEN T(K) = 7 CONTINUE\n\
         \           END-SEARCH\n\
         \           IF K = \"A\" ACCEPT ELSE REJECT END-IF"
  in
  assert_cli_compiles_every_level ~label:"c67-r10-search-bytes"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_faults_at_all_levels ~label:"c67-r10-search-bytes"
    ~arg:(map_bytes_datum_r9 `True)
    ~needle:"Type mismatch: unBData((I 1)) failed: expected B (bytestring), got major type 0 (integer)" source

(* Wrong-builtin dual 2 (review B3): `IF K = 1` after the nested MAP
   re-bind is Unknown, so the historical dispatch lowers it — the
   bytes key faults with an expected-integer mismatch at every level,
   exactly like STAGE. *)
let t_r10_nested_map_after_int_faults _ =
  let source =
    map_stmts_program ~contract:"C67-R10-NESTED-INT" ~ws:""
      ~linkage:linkage_two_maps ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           PERFORM VARYING K, V IN M2\n\
         \           CONTINUE\n\
         \           END-PERFORM\n\
         \           IF K = 1 ACCEPT ELSE REJECT END-IF"
  in
  assert_cli_compiles_every_level ~label:"c67-r10-nested-int"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Int") ]
    source;
  assert_faults_at_all_levels ~label:"c67-r10-nested-int"
    ~arg:datum_two_maps ~needle:"Type mismatch: unIData((B #41)) failed: expected I (integer), got major type 2 (bytestring)" source

let select_utxo_u1 =
  "       ON-CHAIN-IO SECTION.\n       REFERENCE-INPUT-CONTROL.\n       SELECT U1 ASSIGN TO UTXO-REFERENCE \"0000000000000000000000000000000000000000000000000000000000000000#0\".\n"

(* Reviewer B4b fixed (round-10 U2): a SELECT name assigned TO
   UTXO-REFERENCE binds a TxOutRef Data term on every path, so it
   proves Utxo at Compare sites — `IF U1 = 1` refuses with lane 38's
   CBL-67 UTXO form at every level (was: Unknown, compiled, faulted
   at run time). *)
let t_r10_sel_utxo_vs_int_refuses _ =
  assert_cli_refused_every_level ~label:"c67-r10-sel-utxo"
    ~hook_name:"U1" ~hook_kind:"Utxo" ~needle:"U1 = 1"
    ~message:
      ("cannot compare a UTXO reference U1 with numeric 1\n\
        hint: compare two UTXO references or two non-UTXO values")
    (ws_write_program ~contract:"C67-R10-SEL-UTXO" ~ws:""
       ~linkage:linkage_block ~selects:select_utxo_u1
       ~stmts:"           IF U1 = 1 ACCEPT ELSE ACCEPT END-IF.")

(* ---------- Lane 34 round 10: U3 documented-gap cells ---------- *)
(* One cell per Unknown class pins its O0/O3 outcomes, so a future
   change is visible. The accepted gap ("Unknown is assumed
   well-typed", user decision 2026-11-01) was exactly the Unknown
   operand classes that fail at O0 and succeed at O1-O3; lane 41 r10,
   K6 (REVIEW-R3 B7) re-pinned the seven all-ACCEPT IF dead-compare
   cells to O3 6 (level-consistent with O0), since the O3 erasure
   depended on the deleted halt-erasing wrap. Remaining gap cells
   (arithmetic, funcarg) still succeed at O3; the rest pin
   level-consistent outcomes. *)

(* Mixed-kind WS USAGE DATA (DEBT-CBL67-UNKNOWN-MIXED-USAGE-DATA): a
   datum-field write plus an alphanumeric write join to Unknown; the
   ill-typed integer builtin faults at O0 and O3 (level-consistent 6/6).
   Lane 41 r10, K6 (REVIEW-R3 B7): re-pinned O3 0 -> 6; the O3 erasure
   depended on the halt-erasing wrap, which is deleted. The linkage
   layout is the DEBT entry's own, so the recorded datum decodes
   LK-FIELDS. *)
let linkage_gap_mixed =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n          05 FILLER PIC X(1).\n          05 FILLER PIC X(1).\n          05 SCRIPT-INFO.\n             10 LK-DATUM.\n                15 LK-FIELDS USAGE DATA.\n                15 LK-EXPECTED USAGE DATA.\n"

let t_r10_gap_mixed_data_outcomes _ =
  let source =
    ws_write_program ~contract:"C67-R10-GAP-MIXED" ~selects:""
      ~ws:"       01 W USAGE DATA.\n" ~linkage:linkage_gap_mixed
      ~stmts:
        "           MOVE LK-FIELDS TO W.\n\
        \           MOVE \"a\" TO W.\n\
        \           IF W = 1 ACCEPT ELSE ACCEPT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r10-gap-mixed"
    ~hook_present:[ ("W", "Unknown") ]
    ~hook_absent:[ ("W", "Bytes") ]
    source;
  (* Lane 41 r10, K6 (REVIEW-R3 B7): re-pinned O3 0 -> 6, level-consistent
     with O0 (same needle). The all-ACCEPT IF dead compare faults at O0;
     the O3 erasure depended on the halt-erasing wrap, which is deleted. *)
  assert_o0_o3_outcomes ~label:"c67-r10-gap-mixed"
    ~arg:(spending_arg_r9 "Constr 0 [List [], Constr 3 []]")
    ~o0:6 ~o3:6 ~needle0:"Type mismatch: unIData((B #61)) failed: expected I (integer), got major type 2 (bytestring)" source

(* Binder written anywhere in its scope (flow-insensitive — the write
   sits after the read): review B4a. O0 faults, O3 faults (level-consistent
   6/6). Lane 41 r10, K6 (REVIEW-R3 B7): re-pinned O3 0 -> 6; the O3 erasure
   depended on the halt-erasing wrap, which is deleted. *)
let t_r10_gap_write_anywhere_outcomes _ =
  let source =
    map_stmts_program ~contract:"C67-R10-GAP-WRITE" ~ws:""
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           IF K = 1 ACCEPT ELSE ACCEPT END-IF\n\
         \           MOVE 1 TO K"
  in
  assert_cli_compiles_every_level ~label:"c67-r10-gap-write"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  (* Lane 41 r10, K6 (REVIEW-R3 B7): re-pinned O3 0 -> 6, level-consistent
     with O0 (same needle). See c67-r10-gap-mixed. *)
  assert_o0_o3_outcomes ~label:"c67-r10-gap-write"
    ~arg:(map_bytes_datum_r9 `True)
    ~o0:6 ~o3:6 ~needle0:"Type mismatch: unIData((B #41)) failed: expected I (integer), got major type 2 (bytestring)" source

(* Re-bound binder (U1): the nested MAP re-bind leaves K Unknown; the
   dead IF on the bytes key faults at O0 and is NOT erased at O3
   (the rest term sits inside the fix-combinator) — level-consistent
   6/6, exactly like STAGE. *)
let t_r10_gap_rebound_outcomes _ =
  let source =
    map_stmts_program ~contract:"C67-R10-GAP-REBIND" ~ws:""
      ~linkage:linkage_two_maps ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           PERFORM VARYING K, V IN M2\n\
         \           CONTINUE\n\
         \           END-PERFORM\n\
         \           IF K = 1 ACCEPT ELSE ACCEPT END-IF"
  in
  assert_cli_compiles_every_level ~label:"c67-r10-gap-rebind"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Int") ]
    source;
  assert_o0_o3_outcomes ~label:"c67-r10-gap-rebind" ~arg:datum_two_maps
    ~o0:6 ~o3:6 ~needle0:"Type mismatch: unIData((B #41)) failed: expected I (integer), got major type 2 (bytestring)" source

(* The source hook stays Unknown. The numeric overlay now reads the
   byte value of "a" and can evaluate the comparison at every level. *)
let t_r10_gap_redefines_outcomes _ =
  let source =
    ws_write_program ~contract:"C67-R10-GAP-REDEF" ~selects:""
      ~ws:"       01 B PIC X VALUE \"a\".\n       01 R REDEFINES B PIC 9.\n"
      ~linkage:linkage_block
      ~stmts:"           IF R = 1 ACCEPT ELSE ACCEPT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r10-gap-redef"
    ~hook_present:[ ("R", "Unknown") ]
    source;
  assert_value_at_levels ~label:"c67-r10-gap-redef" ~expect:`Accept
    ~arg:unused_datum_arg_r9 source

(* LINKAGE USAGE DATA: unwrapped by the other operand's kind, so it
   stays Unknown; the dead numeric IF faults at O0 and O3 alike. *)
let t_r10_gap_linkage_data_outcomes _ =
  let source =
    ws_write_program ~contract:"C67-R10-GAP-LKUD" ~selects:"" ~ws:""
      ~linkage:linkage_usage_data
      ~stmts:"           IF LKUD = 1 ACCEPT ELSE ACCEPT END-IF."
  in
  assert_o0_o3_outcomes ~label:"c67-r10-gap-lkud"
    ~arg:(spending_arg_r9 "Constr 0 [List [], Constr 3 []]")
    ~o0:6 ~o3:6 ~needle0:"unIData" source

(* LINKAGE item without a proven PIC rule: Unknown; the dead numeric
   IF faults at O0 and O3 alike. *)
let t_r10_gap_linkage_nopic_outcomes _ =
  let source =
    ws_write_program ~contract:"C67-R10-GAP-LKNOPIC" ~selects:"" ~ws:""
      ~linkage:
        "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n          05 FILLER PIC X(1).\n          05 LINK-U.\n             10 FILLER PIC X.\n"
      ~stmts:"           IF LINK-U = 1 ACCEPT ELSE ACCEPT END-IF."
  in
  assert_o0_o3_outcomes ~label:"c67-r10-gap-lknopic"
    ~needle3:"Evaluation error: tailList: empty list"
    ~arg:unused_datum_arg_r9 ~o0:6 ~o3:6 ~needle0:"Evaluation error: Encountered error term" source

(* SCRIPT-PARAMETERS read: Unknown; the dead IF compiles and evaluates
   the same at O0 and O3 (params arrive as leading lambdas, so pluc
   exits 0 without reducing the compare). *)
let t_r10_gap_scriptparam_outcomes _ =
  let source =
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. C67-R10-GAP-SP.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       SCRIPT-PARAMETERS SECTION.\n       05 K USAGE DATA.\n       WORKING-STORAGE SECTION.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           IF K = 1 ACCEPT ELSE ACCEPT END-IF.\n           ACCEPT.\n       END CONTRACT C67-R10-GAP-SP.\n"
  in
  assert_cli_compiles_every_level ~label:"c67-r10-gap-sp"
    ~hook_present:[ ("K", "Unknown") ]
    source;
  assert_o0_o3_outcomes ~label:"c67-r10-gap-sp" ~arg:unused_datum_arg_r9
    ~o0:0 ~o3:0 source

(* Unproven FUNCTION result: the classifier answers Unknown for
   non-Bool FUNCTION calls (the hook), while the CBL-67 check decides
   from the table — SHA-256 proves Bytes, so `= "a"` compiles and
   evaluates the same at O0 and O3. *)
let t_r10_gap_func_unknown_outcomes _ =
  let source =
    ws_write_program ~contract:"C67-R10-GAP-FUNC" ~selects:""
      ~ws:"       01 P PIC X VALUE \"a\".\n" ~linkage:linkage_block
      ~stmts:"           IF FUNCTION SHA-256(P) = \"a\" ACCEPT ELSE ACCEPT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r10-gap-func"
    ~hook_present:[ ("FUNCTION SHA-256(P)", "Unknown") ]
    source;
  assert_o0_o3_outcomes ~label:"c67-r10-gap-func" ~arg:unused_datum_arg_r9
    ~o0:0 ~o3:0 source

(* Undeclared name: Unknown to the classifier, but the lowering has no
   binding for it — refused at every level. Lane 44 r5 (F2/N1): the
   refusal is the located undeclared-identifier refusal ("Undefined
   condition name"), not the former BE-CPS-WF free-variable
   compiler-bug text. *)
let t_r10_gap_undeclared_refuses _ =
  let source =
    ws_write_program ~contract:"C67-R10-GAP-UNDECL" ~selects:"" ~ws:""
      ~linkage:linkage_block
      ~stmts:"           IF Q = 1 ACCEPT ELSE ACCEPT END-IF."
  in
  let path = Filename.temp_file "c67-r10-gap" ".cabol" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  List.iter
    (fun level ->
      let err_path = Filename.temp_file "c67-r10-gap" ".err" in
      let pid =
        Unix.create_process_env cabol_exe
          (Array.of_list
             [ cabol_exe; "compile"; path; "-o"; path ^ ".uplc"; "-O";
               string_of_int level ])
          (Unix.environment ()) Unix.stdin Unix.stdout
          (Unix.openfile err_path [ Unix.O_WRONLY ] 0o600)
      in
      let status =
        match snd (Unix.waitpid [] pid) with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      assert_bool
        (Printf.sprintf "c67-r10-gap-undecl O%d: CLI must exit non-zero"
           level)
        (status <> 0);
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
        (Printf.sprintf
           "c67-r10-gap-undecl O%d: expected located undeclared-name \
            refusal, got:\n%s"
           level err)
        (contains err "Undefined condition name 'Q'");
      assert_bool
        (Printf.sprintf
           "c67-r10-gap-undecl O%d: must not report a compiler-bug \
            free variable, got:\n%s"
           level err)
        (not (contains err "Free variable in CPS")))
    [ 0; 1; 2; 3 ]

(* Unproven table element: the owning table proves no List, so the
   element is Unknown; the dead IF evaluates the same at O0 and O3. *)
let t_r10_gap_table_elem_outcomes _ =
  let source =
    ws_write_program ~contract:"C67-R10-GAP-ELEM" ~selects:""
      ~ws:"       01 T PIC 9 OCCURS 3 TIMES.\n" ~linkage:linkage_block
      ~stmts:"           IF T(2) = 1 ACCEPT ELSE ACCEPT END-IF."
  in
  assert_o0_o3_outcomes ~label:"c67-r10-gap-elem" ~arg:unused_datum_arg_r9
    ~o0:0 ~o3:0 source

(* Site gating (lane-38 leniency kept): a MAP binder at an arithmetic
   position stays Unknown and compiles — the unused COMPUTE over the
   bytes key faults at O0 (integer add over bytestring) and is erased
   at O3. *)
let t_r10_gap_arith_binder_outcomes _ =
  let source =
    map_stmts_program ~contract:"C67-R10-GAP-ARITH"
      ~ws:"       01 N PIC 9.\n"
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:"           COMPUTE N = K + 0"
  in
  assert_o0_o3_outcomes ~label:"c67-r10-gap-arith"
    ~arg:(map_bytes_datum_r9 `True)
    ~o0:6 ~o3:6 ~needle0:"Type mismatch: unIData((B #41)) failed: expected I (integer), got major type 2 (bytestring)" source

(* Site gating for UTXO-REFERENCE at a FUNCTION-argument position: the
   U2 proof fires only at Compare sites, so LENGTH-BYTESTRING(SLX)
   stays Unknown and compiles — faulting at O0, erased at O3. *)
let t_r10_gap_utxo_funcarg_outcomes _ =
  let source =
    ws_write_program ~contract:"C67-R10-GAP-UFUNC" ~ws:""
      ~linkage:linkage_block
      ~selects:
        "       ON-CHAIN-IO SECTION.\n       REFERENCE-INPUT-CONTROL.\n       SELECT SLX ASSIGN TO UTXO-REFERENCE \"0000000000000000000000000000000000000000000000000000000000000000#2\".\n"
      ~stmts:"           DISPLAY FUNCTION LENGTH-BYTESTRING(SLX)."
  in
  assert_cli_compiles_every_level ~label:"c67-r10-gap-ufunc"
    ~hook_present:[ ("SLX", "Unknown") ]
    source;
  assert_o0_o3_outcomes ~label:"c67-r10-gap-ufunc" ~arg:unused_datum_arg_r9
    ~o0:6 ~o3:6 ~needle0:"Type mismatch: unBData((Constr 0 [B #0000000000000000000000000000000000000000000000000000000000000000, I 2])) failed: expected B (bytestring), got major type 6 (tagged)" source

(* ---------- Lane 34 round 11: review-R5 Z1/Z2 cells ---------- *)

(* A MAP loop whose body PERFORMs a paragraph, then reads the binder:
   the reviewer's B1 layout (the paragraph is pasted at the PERFORM
   site by the lowering). *)
let para_map_program ~contract ~ws ~linkage ~key_var ~value_var ~map_name
    ~stmts ~paras =
  cardano_prefix ~contract
  ^ "       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ linkage
  ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING "
  ^ key_var ^ ", " ^ value_var ^ " IN " ^ map_name ^ "\n" ^ stmts
  ^ "\n           END-PERFORM.\n           ACCEPT.\n" ^ paras
  ^ "       END CONTRACT " ^ contract ^ ".\n"

(* Round-11 Z1 (review R5 B1): a SEARCH T VARYING K inside the
   performed PARA-B re-binds the MAP binder program-wide (the
   lowering pastes the paragraph at the PERFORM site, so the
   caller's rest statements read the index TLet). K is Unknown, the
   read after PARA-B observes the integer index, and the program
   compiles at every level with STAGE's ACCEPT value (L34R10
   refused it with the stale Bytes fact). *)
let t_r11_para_search_after_value _ =
  let source =
    para_map_program ~contract:"C67-R11-PARA-SEARCH"
      ~ws:ws_search_table_only
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           PERFORM PARA-B\n\
        \           IF K = 1 ACCEPT ELSE REJECT END-IF"
      ~paras:
        "       PARA-B.\n\
        \           SEARCH T VARYING K\n\
        \           AT END CONTINUE\n\
        \           WHEN T(K) = 7 CONTINUE\n\
        \           END-SEARCH.\n"
  in
  assert_cli_compiles_every_level ~label:"c67-r11-para-search"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r11-para-search" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* B1 with a WS K homonym (reviewer's para-search-ws9-int-v): the WS
   item does not save the MAP fact — the paragraph SEARCH re-binds
   it program-wide. The hook's Int lines are the pre-pass and
   non-Compare WS-homonym reads, not the Compare decision (round-10
   U1 note). *)
let t_r11_para_search_ws9_value _ =
  let source =
    para_map_program ~contract:"C67-R11-PARA-WS9"
      ~ws:
        "       01 K PIC 9 VALUE 5.\n       01 T PIC 9 OCCURS 2 TIMES \
         VALUE 7.\n"
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           PERFORM PARA-B\n\
        \           IF K = 1 ACCEPT ELSE REJECT END-IF"
      ~paras:
        "       PARA-B.\n\
        \           SEARCH T VARYING K\n\
        \           AT END CONTINUE\n\
        \           WHEN T(K) = 7 CONTINUE\n\
        \           END-SEARCH.\n"
  in
  assert_cli_compiles_every_level ~label:"c67-r11-para-ws9"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r11-para-ws9" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* B1 not-found twin (reviewer's para-search-atend-int-v): the
   AT-END SEARCH still binds the index (K = 2), observed after the
   pasted paragraph. *)
let t_r11_para_search_atend_value _ =
  let source =
    para_map_program ~contract:"C67-R11-PARA-ATEND"
      ~ws:ws_search_table_only
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           PERFORM PARA-B\n\
        \           IF K = 2 ACCEPT ELSE REJECT END-IF"
      ~paras:
        "       PARA-B.\n\
        \           SEARCH T VARYING K\n\
        \           AT END CONTINUE\n\
        \           WHEN T(K) = 8 CONTINUE\n\
        \           END-SEARCH.\n"
  in
  assert_cli_compiles_every_level ~label:"c67-r11-para-atend"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r11-para-atend" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* B1 THRU twin (reviewer's thru-search-int-v): the SEARCH sits in
   PARA-C of a PERFORM ... THRU range — a performed range body
   counts like any paragraph. *)
let t_r11_para_search_thru_value _ =
  let source =
    para_map_program ~contract:"C67-R11-PARA-THRU"
      ~ws:ws_search_table_only
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           PERFORM PARA-B THRU PARA-C\n\
        \           IF K = 1 ACCEPT ELSE REJECT END-IF"
      ~paras:
        "       PARA-B.\n\
        \           CONTINUE.\n\
        \       PARA-C.\n\
        \           SEARCH T VARYING K\n\
        \           AT END CONTINUE\n\
        \           WHEN T(K) = 7 CONTINUE\n\
        \           END-SEARCH.\n"
  in
  assert_cli_compiles_every_level ~label:"c67-r11-para-thru"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r11-para-thru" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* Lane 69 r2 (user decision 2026-11-11, controller ruling): a
   case-variant use of a SELECT binder or flow-local binder is a
   located CBL-84 naming the binding's spelling and location,
   refused in the reference pre-pass at every level O0..O3. Unlike
   the CBL-67 cells above, no use-site hook line prints (the
   pre-pass raises before lowering), so this helper asserts only
   the exact CLI refusal line. *)
let assert_cli_c84_refused_every_level ~label ~needle
    ?(needle_offset = 0) ~message source =
  let path = Filename.temp_file "c67-c84" ".cabol" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let idx = index_after source 0 needle + needle_offset in
  let line, col = line_col_of source idx in
  (* D4: the CLI prints 1-based columns. *)
  let expected =
    Printf.sprintf "%s:%d:%d: error: [CBL-84] %s" path line (col + 1)
      message
  in
  List.iter
    (fun level ->
      let err_path = Filename.temp_file "c67-c84" ".err" in
      let pid =
        Unix.create_process cabol_exe
          (Array.of_list
             [ cabol_exe; "compile"; path; "-o"; path ^ ".uplc"; "-O";
               string_of_int level ])
          Unix.stdin Unix.stdout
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
        (contains err expected))
    [ 0; 1; 2; 3 ]

(* Round-11 Z1 (review R5 B2), lane 69 r2 (controller ruling B2): a
   SEARCH VARYING name spelled case-differently than its SELECT
   binding is a located CBL-84 at the VARYING operand at every level
   — the old case-insensitive re-bind rule is replaced by the
   user-requested refusal. This is a requested behaviour change, not
   a weakened assertion. *)
(* Lane 69 r9 FIX-3: the `VARYING slx` introduction shadows the
   SELECT name with a flow-local, so the VARYING position itself is
   no longer refused; the trailing `IF slx` reads past the stepped
   scope and still denotes the SELECT declaration, which refuses at
   the genuine reference (same message, new pin). *)
let t_r11_case_sel_search_lower_refuses _ =
  assert_cli_c84_refused_every_level ~label:"c67-r11-case-sel"
    ~needle:"IF slx" ~needle_offset:3
    ~message:
      ("slx is not declared; did you mean SLX (declared at 4:8)? Names \
        are case-sensitive.")
    (ws_write_program ~contract:"C67-R11-CASE-SEL" ~ws:ws_search_table_only
       ~linkage:linkage_block ~selects:select_keyhash_slx
       ~stmts:
        "           SEARCH T VARYING slx\n\
        \           AT END CONTINUE\n\
        \           WHEN T(slx) = 7 CONTINUE\n\
        \           END-SEARCH.\n\
        \           IF slx = 1 ACCEPT ELSE REJECT END-IF.")

(* Round-11 Z1 (review R5 N1), lane 69 r2: a lower-case read of a
   UTXO-REFERENCE SELECT name is a located CBL-84 naming the SELECT
   binding — the old CBL-67 UTXO comparison refusal is subsumed (the
   pre-pass refuses before lowering). Requested behaviour change. *)
let t_r11_utxo_lower_refuses _ =
  assert_cli_c84_refused_every_level ~label:"c67-r11-utxo-lower"
    ~needle:"u1 = 1"
    ~message:
      ("u1 is not declared; did you mean U1 (declared at 4:8)? Names \
        are case-sensitive.")
    (ws_write_program ~contract:"C67-R11-UTXO-LOWER" ~ws:""
       ~linkage:linkage_block ~selects:select_utxo_u1
       ~stmts:"           IF u1 = 1 ACCEPT ELSE ACCEPT END-IF.")

(* Z1 void-set case variant, lane 69 r2: a different-case write
   (`MOVE 1 TO k`) to a MAP binder is a located CBL-84 at the MOVE
   operand naming the binder — the old case-insensitive void rule is
   replaced by the user-requested refusal. Requested behaviour
   change. *)
let t_r11_case_void_lower_refuses _ =
  assert_cli_c84_refused_every_level ~label:"c67-r11-case-void"
    ~needle:"TO k" ~needle_offset:3
    ~message:
      ("k is not declared; did you mean K (declared at 20:28)? Names \
        are case-sensitive.")
    (map_stmts_program ~contract:"C67-R11-CASE-VOID" ~ws:""
       ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
       ~key_var:"K" ~value_var:"V" ~map_name:"M"
       ~stmts:
        "           MOVE 1 TO k\n\
        \           IF K = 1 ACCEPT ELSE ACCEPT END-IF")

(* Z1 re-bind-set case variant, lane 69 r2: a different-case SEARCH
   index (`SEARCH T VARYING k`) over a MAP binder is a located CBL-84
   at the VARYING operand — the old case-insensitive re-bind rule is
   replaced by the user-requested refusal. Requested behaviour
   change. *)
let t_r11_case_rebind_lower_refuses _ =
  assert_cli_c84_refused_every_level ~label:"c67-r11-case-rebind"
    ~needle:"VARYING k" ~needle_offset:8
    ~message:
      ("k is not declared; did you mean K (declared at 21:28)? Names \
        are case-sensitive.")
    (map_stmts_program ~contract:"C67-R11-CASE-REBIND"
       ~ws:ws_search_table_only
       ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
       ~key_var:"K" ~value_var:"V" ~map_name:"M"
       ~stmts:
        "           SEARCH T VARYING k\n\
        \           AT END CONTINUE\n\
        \           WHEN T(k) = 7 CONTINUE\n\
        \           END-SEARCH\n\
        \           IF K = 1 ACCEPT ELSE ACCEPT END-IF")

let select_scripthash_sh zeros =
  "       ON-CHAIN-IO SECTION.\n       REFERENCE-SCRIPT-CONTROL.\n       SELECT SH ASSIGN TO SCRIPT-HASH \""
  ^ zeros ^ "\".\n"

let select_refinput_ri zeros =
  "       ON-CHAIN-IO SECTION.\n       REFERENCE-INPUT-CONTROL.\n       SELECT RI ASSIGN TO REFERENCE-INPUT AT SCRIPT-HASH \""
  ^ zeros ^ "\".\n"

(* Z1 select_script_names case variant, lane 69 r2: a lower-case
   read of a SCRIPT-HASH SELECT name is a located CBL-84 naming the
   SELECT binding — the old CBL-67 Data comparison refusal is
   subsumed (the pre-pass refuses before lowering). Requested
   behaviour change. *)
let t_r11_case_script_lower_refuses _ =
  assert_cli_c84_refused_every_level ~label:"c67-r11-case-script"
    ~needle:"sh = 1"
    ~message:
      ("sh is not declared; did you mean SH (declared at 4:8)? Names \
        are case-sensitive.")
    (ws_write_program ~contract:"C67-R11-CASE-SH" ~ws:""
       ~linkage:linkage_block
       ~selects:(select_scripthash_sh (String.make 56 '0'))
       ~stmts:"           IF sh = 1 ACCEPT ELSE ACCEPT END-IF.")

(* Z1 reference_input_names case variant, lane 69 r2: a lower-case
   read of a REFERENCE-INPUT SELECT name is a located CBL-84 naming
   the SELECT binding — the old CBL-67 Data comparison refusal is
   subsumed. Requested behaviour change. *)
let t_r11_case_refinput_lower_refuses _ =
  assert_cli_c84_refused_every_level ~label:"c67-r11-case-refinput"
    ~needle:"ri = 1"
    ~message:
      ("ri is not declared; did you mean RI (declared at 4:8)? Names \
        are case-sensitive.")
    (ws_write_program ~contract:"C67-R11-CASE-RI" ~ws:""
       ~linkage:linkage_block
       ~selects:(select_refinput_ri (String.make 56 '0'))
       ~stmts:"           IF ri = 1 ACCEPT ELSE ACCEPT END-IF.")

(* Z1 paragraph re-bind per binder form: an EVALUATE MATCHING arm
   bind of K inside the performed paragraph re-binds the MAP
   binder program-wide. The MAIN read observes the outer bytes key
   through the historical dispatch and faults exactly like STAGE at
   every level (level-consistent). *)
let t_r11_para_match_dead_faults _ =
  let source =
    para_map_program ~contract:"C67-R11-PARA-MATCH" ~ws:""
      ~linkage:linkage_ld_maps ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           PERFORM PARA-B\n\
        \           IF K = 1 ACCEPT ELSE ACCEPT END-IF"
      ~paras:
        "       PARA-B.\n\
        \           EVALUATE MATCHING LD\n\
        \           WHEN CONSTR 0 (K)\n\
        \           CONTINUE\n\
        \           WHEN OTHER CONTINUE\n\
        \           END-EVALUATE.\n"
  in
  assert_cli_compiles_every_level ~label:"c67-r11-para-match"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_faults_at_all_levels ~label:"c67-r11-para-match" ~arg:datum_ld_maps
    ~needle:"Type mismatch: unIData((B #41)) failed: expected I (integer), got major type 2 (bytestring)" source

(* Z1 paragraph re-bind per binder form: a nested PERFORM VARYING
   ... IN with the same key/value inside the performed paragraph
   re-binds the MAP binder in the caller. The counter exits at 2. *)
let t_r11_para_nested_map_dead_faults _ =
  let source =
    para_map_program ~contract:"C67-R11-PARA-NESTED" ~ws:""
      ~linkage:linkage_two_maps ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           PERFORM PARA-B\n\
        \           IF K = 1 ACCEPT ELSE ACCEPT END-IF"
      ~paras:
        "       PARA-B.\n\
        \           PERFORM VARYING K, V IN M2\n\
        \           CONTINUE\n\
        \           END-PERFORM.\n"
  in
  assert_cli_compiles_every_level ~label:"c67-r11-para-nested"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_faults_at_all_levels ~label:"c67-r11-para-nested"
    ~arg:datum_two_maps ~needle:"Type mismatch: unIData((B #41)) failed: expected I (integer), got major type 2 (bytestring)" source

(* Z1 paragraph re-bind per binder form: a PERFORM VARYING counter
   with the same spelling inside the performed paragraph re-binds
   the MAP binder in the caller. The counter exits at 2. *)
let t_r11_para_counter_value _ =
  let source =
    para_map_program ~contract:"C67-R11-PARA-COUNTER" ~ws:""
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:
        "           PERFORM PARA-B\n\
        \           IF K = 2 ACCEPT ELSE REJECT END-IF"
      ~paras:
        "       PARA-B.\n\
        \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 1\n\
        \           CONTINUE\n\
        \           END-PERFORM.\n"
  in
  assert_cli_compiles_every_level ~label:"c67-r11-para-counter"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r11-para-counter"
    ~arg:(map_bytes_datum_r9 `True) ~expect:`Accept
    source

(* Z1 kept fact (the "front end proves these" common case, as
   decided): a binder bound by exactly one binder occurrence and
   never written keeps its MAP-OF fact — `IF K = 1` on a bytes map
   refuses with the proven-kind wording at every level. *)
let t_r11_single_binder_keeps_fact _ =
  assert_cli_refused_every_level ~label:"c67-r11-single"
    ~hook_name:"K" ~hook_kind:"Bytes" ~needle:"K = 1"
    ~message:
      ("cannot compare K (alphanumeric) with numeric literal 1" ^ hint_generic)
    (map_program ~contract:"C67-R11-SINGLE" ~ws:ws_bytes_homonyms
       ~map_line:"M MAP-OF BYTESTRING TO BYTESTRING" ~key_var:"K"
       ~value_var:"V" ~map_name:"M" "K = 1")

(* Round-11 Z2a gap cell (review R5 B3): a WS group item compared
   as a whole answers Unknown (groups bind no scalar); the dead IF
   faults at O0 and O3 (level-consistent 6/6). Lane 41 r10, K6
   (REVIEW-R3 B7): re-pinned O3 0 -> 6; the O3 erasure depended on the
   halt-erasing wrap, which is deleted. *)
let t_r11_gap_group_outcomes _ =
  let source =
    ws_write_program ~contract:"C67-R11-GAP-GROUP" ~selects:""
      ~ws:"       01 G.\n          05 GA PIC X VALUE \"a\".\n"
      ~linkage:linkage_block
      ~stmts:"           IF G = 1 ACCEPT ELSE ACCEPT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r11-gap-group"
    ~hook_present:[ ("G", "Unknown") ]
    source;
  (* Lane 41 r10, K6 (REVIEW-R3 B7): re-pinned O3 0 -> 6, level-consistent
     with O0 (same needle). See c67-r10-gap-mixed. *)
  assert_o0_o3_outcomes ~label:"c67-r11-gap-group" ~arg:unused_datum_arg_r9
    ~o0:6 ~o3:6 ~needle0:"Type mismatch: unIData((B #61)) failed: expected I (integer), got major type 2 (bytestring)" source

(* Round-11 Z2b gap cell (review R5 B3): a MAP binder read inside a
   performed paragraph answers Unknown (the classifier walks each
   paragraph from no binder; the pasted paragraph captures the loop
   binding at lowering time). The dead IF faults at O0 and O3
   (level-consistent 6/6). Lane 41 r10, K6 (REVIEW-R3 B7): re-pinned O3
   0 -> 6. Unlike an undeclared name (t_r10_gap_undeclared_refuses),
   this compiles. *)
let t_r11_gap_mapK_in_para_outcomes _ =
  let source =
    para_map_program ~contract:"C67-R11-GAP-PARA" ~ws:""
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M"
      ~stmts:"           PERFORM PARA-B"
      ~paras:
        "       PARA-B.\n\
        \           IF K = 1 ACCEPT ELSE ACCEPT END-IF.\n"
  in
  assert_cli_compiles_every_level ~label:"c67-r11-gap-para"
    ~hook_present:[ ("K", "Unknown") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  (* Lane 41 r10, K6 (REVIEW-R3 B7): re-pinned O3 0 -> 6, level-consistent
     with O0 (same needle). See c67-r10-gap-mixed. *)
  assert_o0_o3_outcomes ~label:"c67-r11-gap-para"
    ~arg:(map_bytes_datum_r9 `True)
    ~o0:6 ~o3:6 ~needle0:"Type mismatch: unIData((B #41)) failed: expected I (integer), got major type 2 (bytestring)" source

(* ---------- Lane 34 round 12: review-R6 F1/F2 cells ---------- *)

(* Round-12 F1 (review R6 B1): a MAP loop followed by reads after
   END-PERFORM. The rest lowers with the outer binder scope (the rest
   sits in the empty-list exit outside the per-iteration TLets), so a
   WS homonym classifies by the WS item — HEAD == STAGE at value
   level. *)
let map_after_program ~contract ~ws ~linkage ~key_var ~value_var ~map_name
    ~body ~rest =
  cardano_prefix ~contract
  ^ "       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ linkage
  ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING "
  ^ key_var ^ ", " ^ value_var ^ " IN " ^ map_name ^ "\n" ^ body
  ^ "\n           END-PERFORM.\n" ^ rest
  ^ "\n           ACCEPT.\n       END CONTRACT " ^ contract ^ ".\n"

(* Round-12 F1 in-paragraph shape (review R6 B1 z1e
   ws-k-map-after-in-para-int-v): the loop and the read both sit
   inside PARA-B, performed from MAIN. *)
let para_loop_after_program ~contract ~ws ~linkage ~key_var ~value_var
    ~map_name ~body ~rest =
  cardano_prefix ~contract
  ^ "       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ linkage
  ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM PARA-B.\n           ACCEPT.\n       PARA-B.\n           PERFORM VARYING "
  ^ key_var ^ ", " ^ value_var ^ " IN " ^ map_name ^ "\n" ^ body
  ^ "\n           END-PERFORM.\n" ^ rest ^ "\n       END CONTRACT " ^ contract
  ^ ".\n"

(* Round-12 F1 (review R6 B1 z1d ws-k-map-after-int-v): `01 K PIC 9`
   read after END-PERFORM classifies by the WS item (Int); the
   `IF K = 5` value program evaluates like STAGE at every level. *)
let t_r12_k_map_after_int_value _ =
  let source =
    map_after_program ~contract:"C67-R12-K-AFTER" ~ws:"       01 K PIC 9 VALUE 5.\n"
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M" ~body:"           CONTINUE"
      ~rest:"           IF K = 5 ACCEPT ELSE REJECT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r12-k-after"
    ~hook_present:[ ("K", "Int") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r12-k-after" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* Round-12 F1 (review R6 B1 z1d ws-x-map2-after-bytes-v): `01 K PIC X`
   over the integer map, read after END-PERFORM, classifies Bytes;
   `IF K = "a"` evaluates like STAGE at every level. *)
let t_r12_x_map2_after_bytes_value _ =
  let source =
    map_after_program ~contract:"C67-R12-X-MAP2-AFTER"
      ~ws:"       01 K PIC X VALUE \"a\".\n" ~linkage:linkage_two_maps
      ~key_var:"K" ~value_var:"V" ~map_name:"M2" ~body:"           CONTINUE"
      ~rest:"           IF K = \"a\" ACCEPT ELSE REJECT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r12-x-map2-after"
    ~hook_present:[ ("K", "Bytes") ]
    ~hook_absent:[ ("K", "Int") ]
    source;
  assert_value_at_levels ~label:"c67-r12-x-map2-after" ~expect:`Accept
    ~arg:datum_two_maps source

(* Round-12 F1 PIC X twin of the headline shape: `01 K PIC X` over the
   bytes map, read after END-PERFORM, classifies Bytes by the WS item. *)
let t_r12_x_map_after_bytes_value _ =
  let source =
    map_after_program ~contract:"C67-R12-X-AFTER"
      ~ws:"       01 K PIC X VALUE \"a\".\n"
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M" ~body:"           CONTINUE"
      ~rest:"           IF K = \"a\" ACCEPT ELSE REJECT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r12-x-after"
    ~hook_present:[ ("K", "Bytes") ]
    ~hook_absent:[ ("K", "Int") ]
    source;
  assert_value_at_levels ~label:"c67-r12-x-after" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* Round-12 F1 stale-proof record (review R6 B1 z1d
   ws-x-map2-after-int-v): `01 K PIC X` over the integer map, read
   after END-PERFORM, proves Bytes by the WS item — so `IF K = 1` is
   refused at every level instead of lowering a stale Int proof
   through the integer builtin. *)
let t_r12_x_map2_after_int_refuses _ =
  assert_cli_refused_every_level ~label:"c67-r12-x-map2-after-int"
    ~hook_name:"K" ~hook_kind:"Bytes" ~needle:"K = 1"
    ~message:
      ("cannot compare alphanumeric K (PIC X) with numeric literal 1"
      ^ hint_generic)
    (map_after_program ~contract:"C67-R12-X-MAP2-AFTER-INT"
       ~ws:"       01 K PIC X VALUE \"a\".\n" ~linkage:linkage_two_maps
       ~key_var:"K" ~value_var:"V" ~map_name:"M2" ~body:"           CONTINUE"
       ~rest:"           IF K = 1 ACCEPT ELSE REJECT END-IF.")

(* Round-12 F1 (review R6 B1 z1e ws-v-map-after-int-v): the value
   binder `01 V PIC 9` read after END-PERFORM classifies Int. *)
let t_r12_v_map_after_int_value _ =
  let source =
    map_after_program ~contract:"C67-R12-V-AFTER" ~ws:"       01 V PIC 9 VALUE 5.\n"
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M" ~body:"           CONTINUE"
      ~rest:"           IF V = 5 ACCEPT ELSE REJECT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r12-v-after"
    ~hook_present:[ ("V", "Int") ]
    ~hook_absent:[ ("V", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r12-v-after" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* Round-12 F1 (review R6 B1 z1e ws-k-map-after-gap-int-v): a MOVE
   between END-PERFORM and the read changes nothing — K still
   classifies by the WS item. *)
let t_r12_k_map_after_gap_int_value _ =
  let source =
    map_after_program ~contract:"C67-R12-K-GAP"
      ~ws:"       01 K PIC 9 VALUE 5.\n       01 W PIC 9 VALUE 0.\n"
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M" ~body:"           CONTINUE"
      ~rest:
        "           MOVE 1 TO W.\n           IF K = 5 ACCEPT ELSE REJECT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r12-k-gap"
    ~hook_present:[ ("K", "Int") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r12-k-gap" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* Round-12 F1 (review R6 B1 z1e ws-k-map-after-body-int-v): a
   non-empty loop body changes nothing for the rest scope. *)
let t_r12_k_map_after_body_int_value _ =
  let source =
    map_after_program ~contract:"C67-R12-K-BODY" ~ws:"       01 K PIC 9 VALUE 5.\n"
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M" ~body:"           DISPLAY V"
      ~rest:"           IF K = 5 ACCEPT ELSE REJECT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r12-k-body"
    ~hook_present:[ ("K", "Int") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r12-k-body" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* Round-12 F1 (review R6 B1 z1e ws-k-map-after-eval-int-v): an
   EVALUATE on the post-loop WS read evaluates like STAGE. *)
let t_r12_k_map_after_eval_int_value _ =
  let source =
    map_after_program ~contract:"C67-R12-K-EVAL" ~ws:"       01 K PIC 9 VALUE 5.\n"
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M" ~body:"           CONTINUE"
      ~rest:
        "           EVALUATE K\n           WHEN 5 ACCEPT\n           WHEN OTHER REJECT\n           END-EVALUATE."
  in
  assert_cli_compiles_every_level ~label:"c67-r12-k-eval"
    ~hook_present:[ ("K", "Int") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r12-k-eval" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* Round-12 F1 (review R6 B1 z1e ws-k-map-after-until-int-v): a
   PERFORM UNTIL on the post-loop WS read evaluates like STAGE. *)
let t_r12_k_map_after_until_int_value _ =
  let source =
    map_after_program ~contract:"C67-R12-K-UNTIL"
      ~ws:"       01 K PIC 9 VALUE 5.\n       01 W PIC 9 VALUE 0.\n"
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M" ~body:"           CONTINUE"
      ~rest:
        "           PERFORM UNTIL K = 5 MOVE 5 TO W END-PERFORM.\n           IF W = 0 ACCEPT ELSE REJECT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r12-k-until"
    ~hook_present:[ ("K", "Int"); ("W", "Int") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r12-k-until" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* Round-12 F1 (review R6 B1 z1e ws-k-map-after-in-para-int-v): the
   loop and the read both sit inside PARA-B — the read still
   classifies by the WS item. *)
let t_r12_k_map_after_in_para_int_value _ =
  let source =
    para_loop_after_program ~contract:"C67-R12-K-IN-PARA"
      ~ws:"       01 K PIC 9 VALUE 5.\n"
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M" ~body:"           CONTINUE"
      ~rest:"           IF K = 5 ACCEPT ELSE REJECT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r12-k-in-para"
    ~hook_present:[ ("K", "Int") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r12-k-in-para" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* Round-12 F1 (review R6 B1 z1f ws-k-map-after-vs-table-v): a
   post-loop WS read against a table element evaluates like STAGE. *)
let t_r12_k_map_after_vs_table_value _ =
  let source =
    map_after_program ~contract:"C67-R12-K-VS-TABLE"
      ~ws:"       01 K PIC 9 VALUE 7.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M" ~body:"           CONTINUE"
      ~rest:"           IF K = T(1) ACCEPT ELSE REJECT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r12-k-vs-table"
    ~hook_present:[ ("K", "Int") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r12-k-vs-table" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* Round-12 F1 (review R6 B1 z1f ws-k-map-after-table-vs-k-v): the
   mirrored operand order evaluates like STAGE. *)
let t_r12_k_map_after_table_vs_k_value _ =
  let source =
    map_after_program ~contract:"C67-R12-K-TABLE-VS"
      ~ws:"       01 K PIC 9 VALUE 7.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
      ~linkage:(linkage_map_block "M MAP-OF BYTESTRING TO BYTESTRING")
      ~key_var:"K" ~value_var:"V" ~map_name:"M" ~body:"           CONTINUE"
      ~rest:"           IF T(1) = K ACCEPT ELSE REJECT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r12-k-table-vs"
    ~hook_present:[ ("K", "Int") ]
    ~hook_absent:[ ("K", "Bytes") ]
    source;
  assert_value_at_levels ~label:"c67-r12-k-table-vs" ~expect:`Accept
    ~arg:(map_bytes_datum_r9 `True) source

(* Round-12 F2 gap cell (review R6 B2): a WS PIC X item used as a
   SEARCH VARYING index, read after END-SEARCH. The index bind ends
   the PIC fact (Unknown at every read) while the comparison lowering
   keeps the historical picture dispatch — the dead IF faults at O0
   and O3 (level-consistent 6/6). Lane 41 r10, K6 (REVIEW-R3 B7):
   re-pinned O3 0 -> 6. *)
let t_r12_gap_search_varying_outcomes _ =
  let source =
    ws_write_program ~contract:"C67-R12-GAP-SEARCH" ~selects:""
      ~ws:"       01 K PIC X VALUE \"a\".\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
      ~linkage:linkage_block
      ~stmts:
        "           SEARCH T VARYING K\n           AT END CONTINUE\n           WHEN T(K) = 7 CONTINUE\n           END-SEARCH.\n           IF K = \"a\" ACCEPT ELSE ACCEPT END-IF."
  in
  assert_cli_compiles_every_level ~label:"c67-r12-gap-search"
    ~hook_present:[ ("K", "Unknown") ]
    source;
  (* Lane 41 r10, K6 (REVIEW-R3 B7): re-pinned O3 0 -> 6, level-consistent
     with O0 (same needle). See c67-r10-gap-mixed. *)
  assert_o0_o3_outcomes ~label:"c67-r12-gap-search" ~arg:unused_datum_arg_r9
    ~o0:6 ~o3:6 ~needle0:"Type mismatch: unBData((I 1)) failed: expected B (bytestring), got major type 0 (integer)" source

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
    "r9 N4 MAP write ends fact, compiles" >:: t_r9_map_write_compiles;
    "r9 N4 undeclared binder write ends fact" >:: t_r9_undeclared_binder_write_compiles;
    "r9 N4 SEARCH re-bind voids MAP binder (Unknown)" >:: t_r9_map_search_int;
    "r9 N4 SELECT write ends fact, compiles" >:: t_r9_select_write_compiles;
    "r9 N4 nested counter shadows MAP binder" >:: t_r9_nested_counter_compiles;
    "r9 N1 written all-Bytes refuses" >:: t_r9_written_bytes_refuses;
    "r9 N1 written all-Bytes compiles with value" >:: t_r9_written_bytes_value;
    "r9 N1 Int write stays Unknown, compiles" >:: t_r9_written_int_compiles;
    "r9 N1 mixed writes stay Unknown, compile" >:: t_r9_mixed_writes_compiles;
    "r9 N2 unwritten empty compiles with value" >:: t_r9_unwritten_empty_value;
    "r9 N3 binder-vs-binder true (bytes)" >:: t_r9_bb_true;
    "r9 N3 binder-vs-binder false (bytes)" >:: t_r9_bb_false;
    "r9 N3 binder vs literal true" >:: t_r9_bb_lit_true;
    "r9 N3 binder vs WS item true" >:: t_r9_bb_ws_true;
    "r9 N3 binder-vs-key true (integers)" >:: t_r9_ii_true;
    "r9 N3 binder-vs-binder true (data)" >:: t_r9_dd_true;
    "r9 N3 binder-vs-binder false (data)" >:: t_r9_dd_false;
    "r9 N3 Data ordering refused" >:: t_r9_data_ordering_refuses;
    "r10 U1 SEARCH-after rebind compiles with value" >:: t_r10_search_after_int_value;
    "r10 U1 SEARCH-after rebind dead compiles" >:: t_r10_search_after_int_dead;
    "r10 U1 SEARCH-after nested rebind compiles" >:: t_r10_search_after_nested_value;
    "r10 U1 SEARCH-after WS homonym compiles" >:: t_r10_search_after_ws9_value;
    "r10 U1 SEARCH AT-END after rebind compiles" >:: t_r10_search_atend_after_value;
    "r10 U1 SEARCH rebind of SELECT compiles" >:: t_r10_search_after_sel_value;
    "r10 U1 MATCHING arm rebind compiles" >:: t_r10_match_bind_ws9_value;
    "r10 U1 nested MAP rebind compiles" >:: t_r10_nested_map_after_bytes_value;
    "r10 U1 SEARCH-after bytes dual faults" >:: t_r10_search_after_bytes_faults;
    "r10 U1 nested MAP int dual faults" >:: t_r10_nested_map_after_int_faults;
    "r10 U2 UTXO-REFERENCE SELECT vs int refuses" >:: t_r10_sel_utxo_vs_int_refuses;
    "r10 U3 gap mixed DATA outcomes" >:: t_r10_gap_mixed_data_outcomes;
    "r10 U3 gap write-anywhere outcomes" >:: t_r10_gap_write_anywhere_outcomes;
    "r10 U3 gap rebound outcomes" >:: t_r10_gap_rebound_outcomes;
    "r10 U3 gap REDEFINES outcomes" >:: t_r10_gap_redefines_outcomes;
    "r10 U3 gap LINKAGE DATA outcomes" >:: t_r10_gap_linkage_data_outcomes;
    "r10 U3 gap LINKAGE no-PIC outcomes" >:: t_r10_gap_linkage_nopic_outcomes;
    "r10 U3 gap SCRIPT-PARAMETERS outcomes" >:: t_r10_gap_scriptparam_outcomes;
    "r10 U3 gap FUNCTION Unknown outcomes" >:: t_r10_gap_func_unknown_outcomes;
    "r10 U3 gap undeclared refuses" >:: t_r10_gap_undeclared_refuses;
    "r10 U3 gap table element outcomes" >:: t_r10_gap_table_elem_outcomes;
    "r10 U3 gap arithmetic binder outcomes" >:: t_r10_gap_arith_binder_outcomes;
    "r10 U3 gap UTXO funcarg outcomes" >:: t_r10_gap_utxo_funcarg_outcomes;
    "r11 Z1 paragraph SEARCH rebind compiles with value"
      >:: t_r11_para_search_after_value;
    "r11 Z1 paragraph SEARCH WS homonym compiles with value"
      >:: t_r11_para_search_ws9_value;
    "r11 Z1 paragraph AT-END SEARCH compiles with value"
      >:: t_r11_para_search_atend_value;
    "r11 Z1 THRU paragraph SEARCH compiles with value"
      >:: t_r11_para_search_thru_value;
    "r11 Z1 case-variant SELECT SEARCH VARYING refuses CBL-84"
      >:: t_r11_case_sel_search_lower_refuses;
    "r11 Z1 lowercase UTXO-REFERENCE SELECT vs int refuses"
      >:: t_r11_utxo_lower_refuses;
    "r11 Z1 case-variant MAP-binder write refuses CBL-84"
      >:: t_r11_case_void_lower_refuses;
    "r11 Z1 case-variant SEARCH rebind refuses CBL-84"
      >:: t_r11_case_rebind_lower_refuses;
    "r11 Z1 lowercase SCRIPT-HASH SELECT vs int refuses"
      >:: t_r11_case_script_lower_refuses;
    "r11 Z1 lowercase REFERENCE-INPUT SELECT vs int refuses"
      >:: t_r11_case_refinput_lower_refuses;
    "r11 Z1 paragraph MATCHING rebind faults like STAGE"
      >:: t_r11_para_match_dead_faults;
    "r11 Z1 paragraph nested MAP rebind faults like STAGE"
      >:: t_r11_para_nested_map_dead_faults;
    "r11 Z1 paragraph counter rebind faults like STAGE"
      >:: t_r11_para_counter_value;
    "r11 Z1 singly-bound binder keeps MAP-OF fact"
      >:: t_r11_single_binder_keeps_fact;
    "r11 Z2a gap WS group item outcomes" >:: t_r11_gap_group_outcomes;
    "r11 Z2b gap paragraph binder-read outcomes"
      >:: t_r11_gap_mapK_in_para_outcomes;
    "r12 F1 WS key read after END-PERFORM evaluates" >:: t_r12_k_map_after_int_value;
    "r12 F1 WS key over int map after END-PERFORM evaluates"
      >:: t_r12_x_map2_after_bytes_value;
    "r12 F1 PIC X twin over bytes map evaluates" >:: t_r12_x_map_after_bytes_value;
    "r12 F1 stale-proof read refused (Bytes, not Int)" >:: t_r12_x_map2_after_int_refuses;
    "r12 F1 WS value read after END-PERFORM evaluates" >:: t_r12_v_map_after_int_value;
    "r12 F1 gap MOVE before read evaluates" >:: t_r12_k_map_after_gap_int_value;
    "r12 F1 non-empty loop body read evaluates" >:: t_r12_k_map_after_body_int_value;
    "r12 F1 EVALUATE on post-loop read evaluates" >:: t_r12_k_map_after_eval_int_value;
    "r12 F1 PERFORM UNTIL on post-loop read evaluates" >:: t_r12_k_map_after_until_int_value;
    "r12 F1 loop and read inside paragraph evaluates"
      >:: t_r12_k_map_after_in_para_int_value;
    "r12 F1 WS read vs table element evaluates" >:: t_r12_k_map_after_vs_table_value;
    "r12 F1 table element vs WS read evaluates" >:: t_r12_k_map_after_table_vs_k_value;
    "r12 F2 gap SEARCH-VARYING index outcomes" >:: t_r12_gap_search_varying_outcomes;
  ]

let () = run_test_tt_main suite
