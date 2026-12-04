(** Lane 45 base suite: WORKING-STORAGE VALUE initialization without D1.

    D1 ([VALUE SPACES]/[SPACE] binds n spaces) is parked for a user
    decision and NOT covered here (see the D1 follow-up). D2: a present
    VALUE on USAGE BYTE-STRING (= Data usage) / DATA / BINARY is
    honored (was dropped to empty; CU-210's hex treasury key bound
    empty). D3: a value-less [PIC X(n)] whose repetition count contains
    a 9 (X(9), X(19)) binds empty bytes (was integer 0). Plus the
    A-width fix: exact-width VALUEs on PIC A(n) no longer refuse with
    "(1 bytes)". G3: a numeric/boolean VALUE on USAGE BYTE-STRING is
    a located CBL-78 refusal (a byte string cannot hold a number);
    numeric USAGE BINARY / DATA keep the integer.

    Each cell compiles with HEAD (CABOL_REVIEW_CLI) at -O 1 and default
    and evaluates with pluc under a spending context; MAIN
    (CABOL_CBL45_MAIN, the pre-fix exe) outcomes are recorded alongside
    and never gate HEAD. Repaired cells pin the COBOL value on HEAD and
    the old behavior on MAIN; control cells pin identical behavior.
    MAIN resolves via test/ref_exe.ml ($CABOL_CBL45_MAIN override, else
    the `make reference-exes` cache); a missing MAIN FAILS the cell.
    Run with CABOL_REVIEW_CLI and pluc on PATH. *)

open OUnit2

let head_exe = Sys.getenv_opt "CABOL_REVIEW_CLI"

(** MAIN exe: the pre-fix compiler at the pinned commit, via
    test/ref_exe.ml ($CABOL_CBL45_MAIN override, else the `make
    reference-exes` cache). Resolved per cell so HEAD assertions run
    first; a missing MAIN FAILS the cell (never silently passes). *)
let main_exe () = Ref_exe.resolve Ref_exe.Cbl45_main

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith "reg_CBL45_ws_value_init requires pluc on PATH"

let require_head () =
  match head_exe with
  | None ->
      failwith "reg_CBL45_ws_value_init requires CABOL_REVIEW_CLI (HEAD exe)"
  | Some exe -> exe

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 \
   [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 \
   []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 \
   [], I 0]"

(** Datum mirroring the lane-44 spaces probes: INPUT-N = 0, INPUT-M = 0
    (any well-formed datum works; no cell reads the datum). *)
let datum0 =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I 0], \
     Constr 0 [Constr 0 [I 0, I 0]]]]))"
    txinfo

let accept_unit = "(program 1.1.0 (con unit"

let int0 = "(program 1.1.0 (con integer 0"
let int5 = "(program 1.1.0 (con integer 5"
let int12 = "(program 1.1.0 (con integer 12"
let bs_empty = "(program 1.1.0 (con bytestring #"

let ws_linkage =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 FILLER PIC \
   X(1).\n       05 FILLER PIC X(1).\n       05 SCRIPT-INFO.\n       10 \
   INPUT-DATA.\n       15 INPUT-N PIC 9(5).\n       15 INPUT-M PIC 9(5).\n"

let prog ~id ~ws ~stmts =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       \
     AUTHOR. \"LANE45-R1\".\n       DATE-WRITTEN. \"2026-11-03\".\n       \
     SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       \
     CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       \
     DATA DIVISION.\n       WORKING-STORAGE SECTION.\n%s%s       PROCEDURE \
     DIVISION.\n       MAIN-LOGIC.\n%s       END CONTRACT %s.\n"
    id ws ws_linkage stmts id

(** Replace every occurrence of [sub] in [s] with [rep]: temp paths
    differ per compile, so refusal lines are compared with the source
    path normalised away. *)
let replace_all s ~sub ~rep =
  let ls = String.length s and lsub = String.length sub in
  if lsub = 0 then s
  else (
    let buf = Buffer.create (String.length s) in
    let rec go i =
      if i + lsub > ls then Buffer.add_substring buf s i (ls - i)
      else if String.sub s i lsub = sub then (
        Buffer.add_string buf rep;
        go (i + lsub))
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
    in
    go 0;
    Buffer.contents buf)

let first_line s =
  match String.split_on_char '\n' s with h :: _ -> String.trim h | [] -> ""

(** Compile [path] with [exe] at [level]; [None] uplc on failure. *)
let compile_path exe path level =
  let out = path ^ ".uplc" in
  let cmd =
    Printf.sprintf "%s compile %s -o %s%s" (Filename.quote exe)
      (Filename.quote path) (Filename.quote out)
      (match level with `O1 -> " -O 1" | `Default -> "")
  in
  let ic = Unix.open_process_in (cmd ^ " 2>&1") in
  let buf = Buffer.create 256 in
  (try
     while true do
       Buffer.add_string buf (input_line ic);
       Buffer.add_char buf '\n'
     done
   with End_of_file -> ());
  let status = Unix.close_process_in ic in
  let rc = match status with Unix.WEXITED n -> n | _ -> 127 in
  let uplc =
    if rc = 0 then (
      let ic = open_in_bin out in
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () ->
          let n = in_channel_length ic in
          let b = Bytes.create n in
          really_input ic b 0 n;
          Some (Bytes.to_string b)))
    else None
  in
  (try Sys.remove out with Sys_error _ -> ());
  (rc, Buffer.contents buf, uplc)

let eval_uplc uplc_text datum =
  let uplc_path = Filename.temp_file "cbl45_eval_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc_text);
      let cmd =
        Printf.sprintf "pluc --timeout 60 %s --arg '%s' 2>&1"
          (Filename.quote uplc_path) datum
      in
      let ic = Unix.open_process_in cmd in
      let buf = Buffer.create 256 in
      (try
         while true do
           Buffer.add_string buf (input_line ic);
           Buffer.add_char buf '\n'
         done
       with End_of_file -> ());
      let status = Unix.close_process_in ic in
      let rc = match status with Unix.WEXITED n -> n | _ -> 127 in
      (rc, Buffer.contents buf))

(** Run one exe: compile [source] at [level], evaluate on success. *)
let run_exe exe ~label source level datum =
  let path = Filename.temp_file ("cbl45_" ^ label) ".cabol" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc source);
      let rc, out, uplc = compile_path exe path level in
      let norm = replace_all (first_line out) ~sub:path ~rep:"SRC" in
      match (rc, uplc) with
      | 0, Some u -> (
          let erc, eout = eval_uplc u datum in
          match (erc, first_line eout) with
          | 0, "" -> `Eval "<empty stdout>"
          | _, line -> `Eval line)
      | _ -> `Refuse norm)

let levels = [ (`Default, "default"); (`O1, "o1") ]

let starts_with s ~prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains s ~sub =
  let ls = String.length s and lsub = String.length sub in
  if lsub = 0 then true
  else (
    let rec go i =
      if i + lsub > ls then false
      else if String.sub s i lsub = sub then true
      else go (i + 1)
    in
    go 0)

(** Outcome descriptor: [`Value prefix] pins the eval first line
    (prefix match), [`Refuse sub] pins a compile refusal (substring of
    the normalised first line), [`EvalReject] pins evaluation to an
    error term, [`Compiled] pins compile success. *)
type outcome =
  | Value of string
  | Refuse of string
  | EvalReject

let check_outcome tag (desc, result) =
  match (desc, result) with
  | Value prefix, `Eval line ->
      assert_bool
        (Printf.sprintf "%s: value %S lacks prefix %S" tag line prefix)
        (starts_with line ~prefix)
  | Value prefix, `Refuse line ->
      assert_failure
        (Printf.sprintf "%s: refused (%s), want value prefix %S" tag line
           prefix)
  | Refuse sub, `Refuse line ->
      assert_bool
        (Printf.sprintf "%s: refusal %S lacks %S" tag line sub)
        (contains line ~sub)
  | Refuse sub, `Eval line ->
      assert_failure
        (Printf.sprintf "%s: evaluated (%s), want refusal with %S" tag line
           sub)
  | EvalReject, `Eval line ->
      assert_bool
        (Printf.sprintf "%s: eval %S is not a rejection" tag line)
        (contains line ~sub:"Encountered error term")
  | EvalReject, `Refuse line ->
      assert_failure
        (Printf.sprintf "%s: refused at compile (%s), want eval rejection"
           tag line)

(** Value cell: HEAD outcome [head] at both levels; MAIN outcome [main]
    recorded alongside (SKIP without CABOL_CBL45_MAIN), never gating. *)
let check_cell name ~source ~datum ~head ~main _ =
  require_pluc ();
  let _head = require_head () in
  List.iter
    (fun (level, lname) ->
      let tag = name ^ "-" ^ lname in
      let h = run_exe _head ~label:(name ^ "-h") source level datum in
      check_outcome ("HEAD " ^ tag) (head, h);
      let exe = main_exe () in
      let m = run_exe exe ~label:(name ^ "-m") source level datum in
      check_outcome ("MAIN " ^ tag) (main, m))
    levels

(** [IF item IS EQUAL TO lit ACCEPT ELSE REJECT] cell body. *)
let if_eq_body ~item ~lit ~tag =
  Printf.sprintf
    "           IF %s IS EQUAL TO %s\n              ACCEPT\n           ELSE\n  \
     \             REJECT BECAUSE \"%s\"\n           END-IF.\n"
    item lit tag

let hex28 = "acae15d3719c18dc69683f3b4ffe7d83df06303a30ea3ebfaca434f5"

let src_c45_bs_hex =
  prog ~id:"C45-BS-HEX"
    ~ws:
      ("       01 WS-TREASURY.\n          05 WS-TREASURY-PKH   PIC X(28) \
        USAGE BYTE-STRING\n              VALUE x\"" ^ hex28 ^ "\".\n")
    ~stmts:
      (if_eq_body ~item:"WS-TREASURY-PKH" ~lit:("x\"" ^ hex28 ^ "\"")
         ~tag:"treasury-key-mismatch")

(** Observe the initial value directly: comparisons between a
    byte-backed item and a numeric literal (or an integer-bound item
    and an alphanumeric literal) fault at run time on the pre-fix exe,
    so these cells GOBACK RETURNING the item instead. *)
let ret_body = "           GOBACK RETURNING WS-S.\n"

let src_c45_bin_int =
  prog ~id:"C45-BIN-INT"
    ~ws:"       01 WS-S PIC 9(5) USAGE BINARY VALUE 5.\n"
    ~stmts:ret_body

let src_c45_data_int =
  prog ~id:"C45-DATA-INT"
    ~ws:"       01 WS-S USAGE DATA VALUE 5.\n"
    ~stmts:ret_body

let src_c45_x9_noval =
  prog ~id:"C45-X9-NOVAL" ~ws:"       01 WS-S PIC X(9).\n" ~stmts:ret_body

let src_c45_x19_noval =
  prog ~id:"C45-X19-NOVAL" ~ws:"       01 WS-S PIC X(19).\n" ~stmts:ret_body

let src_c45_aexact =
  prog ~id:"C45-A-EXACT"
    ~ws:"       01 WS-S PIC A(3) VALUE \"ABC\".\n"
    ~stmts:(if_eq_body ~item:"WS-S" ~lit:"\"ABC\"" ~tag:"not-abc")

let src_c45_lows_picless =
  prog ~id:"C45-LOWS-PICLESS"
    ~ws:
      "       01 WS-L USAGE DATA VALUE LOW-VALUES.\n       01 WS-N PIC S9(18) \
       USAGE COMP-5.\n"
    ~stmts:
      ("           MOVE FUNCTION LENGTH-BYTESTRING(WS-L) TO WS-N.\n"
      ^ if_eq_body ~item:"WS-N" ~lit:"0" ~tag:"low-length-nonzero")

let src_c45_bin_noval =
  prog ~id:"C45-BIN-NOVAL"
    ~ws:
      "       01 WS-B PIC 9(5) USAGE BINARY.\n       01 WS-N PIC S9(18) USAGE \
       COMP-5.\n"
    ~stmts:
      ("           MOVE FUNCTION LENGTH-BYTESTRING(WS-B) TO WS-N.\n"
      ^ if_eq_body ~item:"WS-N" ~lit:"0" ~tag:"bin-length-nonzero")

let src_c45_exact_x3 =
  prog ~id:"C45-EXACT-X3"
    ~ws:"       01 WS-S PIC X(3) VALUE \"ABC\".\n"
    ~stmts:(if_eq_body ~item:"WS-S" ~lit:"\"ABC\"" ~tag:"not-abc")

let src_c45_empty_defer =
  prog ~id:"C45-EMPTY-DEFER"
    ~ws:"       01 WS-S PIC X(3) VALUE \"\".\n"
    ~stmts:(if_eq_body ~item:"WS-S" ~lit:"\"\"" ~tag:"not-empty")

let src_c45_n9_noval =
  prog ~id:"C45-N9-NOVAL"
    ~ws:"       01 WS-S PIC 9(3).\n"
    ~stmts:(if_eq_body ~item:"WS-S" ~lit:"0" ~tag:"not-zero")

let src_c45_c5_zero =
  prog ~id:"C45-C5-ZERO"
    ~ws:"       01 WS-S PIC S9(18) USAGE COMP-5 VALUE 0.\n"
    ~stmts:(if_eq_body ~item:"WS-S" ~lit:"0" ~tag:"not-zero")

let src_c45_width_short =
  prog ~id:"C45-WIDTH-SHORT"
    ~ws:"       01 WS-S PIC X(3) VALUE \"AB\".\n"
    ~stmts:"           ACCEPT.\n"

let src_c45_c76_spaces =
  prog ~id:"C45-C76-SPACES"
    ~ws:"       01 WS-S PIC 9(3) VALUE SPACES.\n"
    ~stmts:"           ACCEPT.\n"

let src_c45_bs_int =
  prog ~id:"C45-BS-INT"
    ~ws:"       01 WS-S PIC X(3) USAGE BYTE-STRING VALUE 42.\n"
    ~stmts:ret_body

let src_c45_bs_bool =
  prog ~id:"C45-BS-BOOL"
    ~ws:"       01 WS-S PIC X(3) USAGE BYTE-STRING VALUE TRUE.\n"
    ~stmts:ret_body

let src_c45_num_x =
  prog ~id:"C45-NUM-X"
    ~ws:"       01 WS-S PIC X(3) VALUE 12.\n"
    ~stmts:ret_body

let src_c45_syntax_high =
  prog ~id:"C45-SYNTAX-HIGH"
    ~ws:"       01 WS-S PIC X(3) VALUE HIGH-VALUES.\n"
    ~stmts:"           ACCEPT.\n"

let suite =
  "cbl45"
  >::: [
         (* D2 repairs: VALUE honored on Data/Binary usage. *)
         "bs-hex"
         >:: check_cell "c45-bs-hex" ~source:src_c45_bs_hex ~datum:datum0
               ~head:(Value accept_unit) ~main:EvalReject;
         "bin-int"
         >:: check_cell "c45-bin-int" ~source:src_c45_bin_int ~datum:datum0
               ~head:(Value int5) ~main:(Value bs_empty);
         "data-int"
         >:: check_cell "c45-data-int" ~source:src_c45_data_int ~datum:datum0
               ~head:(Value int5) ~main:(Value bs_empty);
         (* D3 repairs: value-less X(9)/X(19) bind empty bytes on HEAD,
            integer 0 on MAIN. *)
         "x9-noval"
         >:: check_cell "c45-x9-noval" ~source:src_c45_x9_noval ~datum:datum0
               ~head:(Value bs_empty) ~main:(Value int0);
         "x19-noval"
         >:: check_cell "c45-x19-noval" ~source:src_c45_x19_noval ~datum:datum0
               ~head:(Value bs_empty) ~main:(Value int0);
         (* A-width repair: exact-width VALUE on PIC A lowers on HEAD,
            refused with "(1 bytes)" on MAIN. *)
         "aexact"
         >:: check_cell "c45-aexact" ~source:src_c45_aexact ~datum:datum0
               ~head:(Value accept_unit) ~main:(Refuse "(1 bytes)");
         (* Controls: identical on both exes. *)
         "exact-x3"
         >:: check_cell "c45-exact-x3" ~source:src_c45_exact_x3 ~datum:datum0
               ~head:(Value accept_unit) ~main:(Value accept_unit);
         "empty-defer"
         >:: check_cell "c45-empty-defer" ~source:src_c45_empty_defer
               ~datum:datum0 ~head:(Value accept_unit)
               ~main:(Value accept_unit);
         "n9-noval"
         >:: check_cell "c45-n9-noval" ~source:src_c45_n9_noval ~datum:datum0
               ~head:(Value accept_unit) ~main:(Value accept_unit);
         "c5-zero"
         >:: check_cell "c45-c5-zero" ~source:src_c45_c5_zero ~datum:datum0
               ~head:(Value accept_unit) ~main:(Value accept_unit);
         "num-x"
         >:: check_cell "c45-num-x" ~source:src_c45_num_x ~datum:datum0
               ~head:(Value int12) ~main:(Value int12);
         "lows-picless"
         >:: check_cell "c45-lows-picless" ~source:src_c45_lows_picless
               ~datum:datum0 ~head:(Value accept_unit)
               ~main:(Value accept_unit);
         "bin-noval"
         >:: check_cell "c45-bin-noval" ~source:src_c45_bin_noval ~datum:datum0
               ~head:(Value accept_unit) ~main:(Value accept_unit);
         "width-short"
         >:: check_cell "c45-width-short" ~source:src_c45_width_short
               ~datum:datum0
               ~head:(Refuse "VALUE SPACES / VALUE \"\"")
               ~main:(Refuse "VALUE SPACES / VALUE \"\"");
         "c76-spaces"
         >:: check_cell "c45-c76-spaces" ~source:src_c45_c76_spaces
               ~datum:datum0
               ~head:(Refuse "cannot have the alphanumeric VALUE SPACES")
               ~main:(Refuse "cannot have the alphanumeric VALUE SPACES");
         (* G3: a BYTE-STRING item cannot hold a number (CBL-78);
            MAIN silently binds the dropped VALUE (empty bytes). *)
         "bs-int"
         >:: check_cell "c45-bs-int" ~source:src_c45_bs_int ~datum:datum0
               ~head:(Refuse "cannot have the numeric VALUE 42")
               ~main:(Value bs_empty);
         "bs-bool"
         >:: check_cell "c45-bs-bool" ~source:src_c45_bs_bool ~datum:datum0
               ~head:(Refuse "cannot have the boolean VALUE TRUE")
               ~main:(Value bs_empty);
         "syntax-high"
         >:: check_cell "c45-syntax-high" ~source:src_c45_syntax_high
               ~datum:datum0
               ~head:(Refuse "CABOL-SYNTAX-ERROR")
               ~main:(Refuse "CABOL-SYNTAX-ERROR");
       ]

let () = run_test_tt_main suite
