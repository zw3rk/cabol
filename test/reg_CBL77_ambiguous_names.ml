(** Lane 39 (user decision 2026-10-30): CBL-77 ambiguous data-name
    references — dedicated evidence suite.

    A bare (unqualified) reference to a data name with more than one
    DATA DIVISION declaration it could denote is a located [CBL-77]
    refusal, at every read and write position (decision A1). A
    qualified reference still matching more than one declaration also
    refuses, listing each candidate in declaration order as the
    shortest unique OF-suffix ([N is ambiguous (N OF H, N OF G);
    qualify it]). Single declarations, flow-local binders that
    shadow WS names (MAP/loop/SEARCH index binders, MATCHING arm
    shadows, SELECT-bound names, SCRIPT-PARAMETERS, single-decl
    function value parameters), built-ins with exactly one WS
    homonym, FILLER, and paragraph/section names are not ambiguous
    (decision A2). Qualified references route every consumer — the
    read term, the comparison/arithmetic operator dispatch, lane 29's
    CBL-62..65 checks, lane 37's checks and classifier, lane 36's
    CBL-66/67/68 — through the shared resolution (decision A3).
    CBL-77 is a resolution error: it comes before every other check
    on the same reference (decision A4).

    The re-pinned matrix/table/CBL57/homonym suites carry the
    bulk-shape evidence; this suite pins the positions and
    distinctions only it covers:

    - R: one refusal cell per A1 position with the exact message and
      the reference location (0-based stored span).
    - A: one compile cell per A2 non-ambiguous shape (CLI -O1 and
      default; pluc ACCEPT/REJECT where the program decides).
    - Q: qualified reads route everything through the shared
      resolution (value level: compile + pluc equals the qualified
      declaration's semantics, including a negative control).
    - P: precedence pairs — the same reference reports CBL-77, never
      CBL-61/CBL-57/CBL-62/lane-29 on HEAD.
    - B: every cell's source also runs against the pre-lane-39 BASE
      compiler ([CABOL_MATRIX_BASE]); the pinned vector shows the
      refusal is new (BASE compiles or reports the older check).

    BASE and mutation runs need the read-only compilers and pluc;
    review runs set CABOL_MATRIX_BASE and run everything. *)

open OUnit2
open Cabol_parser
open Cabol_cps

(* ---------- harness (mirrors reg_CBL62_operand_matrix.ml) ---------- *)

let require_cli () =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some exe when exe <> "" -> exe
  | _ ->
      assert_failure
        "reg_CBL77_ambiguous_names CLI tests require CABOL_REVIEW_CLI; \
         refusing to silently skip"

(* The base compiler is the pinned pre-lane-39 exe (lane-36 final
   88ab611f4), via test/ref_exe.ml ($CABOL_MATRIX_BASE override,
   else the `make reference-exes` cache). Without either, the
   base-vector test FAILs naming `make reference-exes`. *)
let require_base () = Ref_exe.resolve Ref_exe.Cbl77_base

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    assert_failure
      "reg_CBL77_ambiguous_names requires pluc on PATH; refusing to \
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

let str_contains s sub =
  let ns = String.length s and nsub = String.length sub in
  let rec go i =
    i + nsub <= ns && (String.sub s i nsub = sub || go (i + 1))
  in
  go 0

(* ---------- builders ---------- *)

(* Body lines are indented 7 spaces; body index [i] lives on
   [body_start + i] (1-based). Stored spans are 0-based. *)
let lku =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 WS-LIMIT PIC 9(5)." ]

let build ~id ~ws ~linkage ~body =
  let header =
    [ "IDENTIFICATION DIVISION.";
      "CONTRACT-ID. " ^ id ^ ".";
      "SCRIPT-PURPOSE. SPENDING.";
      "ENVIRONMENT DIVISION.";
      "CONFIGURATION SECTION.";
      "COMPILER-TARGET. CARDANO-UPLC-V3.";
      "DATA DIVISION.";
      "WORKING-STORAGE SECTION." ]
  in
  let middle = [ "PROCEDURE DIVISION."; "MAIN-LOGIC." ] in
  let trailer = [ "END CONTRACT " ^ id ^ "." ] in
  let lines =
    header @ ws @ linkage @ middle
    @ List.map (fun s -> "       " ^ s) body
    @ trailer
  in
  let body_start =
    List.length header + List.length ws + List.length linkage
    + List.length middle + 1
  in
  (String.concat "\n" lines ^ "\n", body_start)

(* The standard duplicate pair: G.N and H.N (PIC 9(4), 1 vs 2). *)
let ws_dup =
  [ "01 G.";
    "05 N PIC 9(4) VALUE 1.";
    "01 H.";
    "05 N PIC 9(4) VALUE 2.";
    "01 M PIC 9(4) VALUE 0.";
    "01 I PIC 9(4) VALUE 1." ]

let msg_dup_n = "N is ambiguous (N OF G, N OF H); qualify it"

(* ---------- B: BASE vector (the refusal is new) ---------- *)

(* Every cell source is registered as it runs, so the BASE vector
   covers exactly the suite's programs with no parallel list to rot. *)
let registry : (string * string) list ref = ref []

let register ~label source =
  registry := (label, source) :: !registry

type base_outcome =
  | BCompiles
  | BRefuses of string (* required substring of the BASE stderr *)


(* ---------- refusal assertions (in-process, HEAD) ---------- *)

let refuse_source ~label ~source =
  match Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: parse error: %s" label
           (Parse.format_error err))
  | Ok program -> (
      match
        (try
           let _ = Cir_fixture.lower_with_locations program in
           None
         with Transform_error.Error err -> Some err)
      with
      | None -> assert_failure (label ^ ": expected refusal, but compiled clean")
      | Some err -> err)

(* Column of the [occ]-th (0-based) occurrence of [name] in [stmt];
   body statements are indented 7 spaces. *)
let col_of_occ stmt ~occ name =
  let nlen = String.length name and slen = String.length stmt in
  let rec go i found =
    if i + nlen > slen then
      assert_failure
        (Printf.sprintf "col_of_occ: %s occurrence %d not found in %s" name
           occ stmt)
    else if String.sub stmt i nlen = name then
      if found = occ then 7 + i else go (i + 1) (found + 1)
    else go (i + 1) found
  in
  go 0 0

(* Pin a CBL-77 refusal: exact message, file, 0-based line and column
   of the [occ]-th occurrence of the reference in body statement
   [bi]. *)
let check_cbl77 ~label ~message ~bi ~occ ~refname ~ws ~linkage ~body =
  let source, body_start = build ~id:label ~ws ~linkage ~body in
  register ~label source;
  (* Stored spans are 1-based lines (like the CLI prints) and 0-based
     columns: [body_start] is the 1-based first body line. *)
  let line = body_start + bi in
  let col = col_of_occ (List.nth body bi) ~occ refname in
  match refuse_source ~label ~source with
  | Transform_error.AmbiguousName (loc, msg) ->
      assert_equal ~msg:(label ^ " message") message msg;
      assert_equal ~msg:(label ^ " file") (label ^ ".cabol") loc.filename;
      assert_equal ~msg:(label ^ " line") line loc.line_start;
      assert_equal ~msg:(label ^ " col") col loc.col_start
  | err ->
      assert_failure
        (label ^ ": wrong error kind: " ^ Transform_error.to_string err)

(* Pin a G1 declaration refusal (user decision 2026-10-30b "Restrict
   WS duplicates"): exact message, file, and the SECOND declaration's
   1-based line [dline] and 0-based column [dcol]. The body is
   irrelevant (the declaration rule precedes every reference check)
   but kept for provenance. *)
let check_cbl77_decl ~label ~message ~ws ~linkage ~body ~dline ~dcol =
  let source, _ = build ~id:label ~ws ~linkage ~body in
  register ~label source;
  match refuse_source ~label ~source with
  | Transform_error.AmbiguousName (loc, msg) ->
      assert_equal ~msg:(label ^ " message") message msg;
      assert_equal ~msg:(label ^ " file") (label ^ ".cabol") loc.filename;
      assert_equal ~msg:(label ^ " line") dline loc.line_start;
      assert_equal ~msg:(label ^ " col") dcol loc.col_start
  | err ->
      assert_failure
        (label ^ ": wrong error kind: " ^ Transform_error.to_string err)

(* ---------- R: one refusal cell per A1 position ---------- *)

(* Flagship: the user-approved worked example (H declared first, so
   candidates list H before G). *)
let test_r_cond_classic _ =
  check_cbl77 ~label:"c77-r-cond-classic"
    ~message:"N is ambiguous (N OF H, N OF G); qualify it"
    ~ws:
      [ "01 H.";
        "05 N PIC X(3) VALUE \"ABC\".";
        "01 G.";
        "05 N PIC S9(3) VALUE -5.";
        "01 M PIC 9(4) VALUE 0." ]
    ~linkage:lku
    ~body:[ "IF N = 5 ACCEPT ELSE REJECT END-IF." ]
    ~bi:0 ~occ:0 ~refname:"N"

let test_r_cond _ =
  check_cbl77 ~label:"c77-r-cond" ~message:msg_dup_n ~ws:ws_dup
    ~linkage:lku
    ~body:[ "IF N = 1 ACCEPT ELSE REJECT END-IF." ]
    ~bi:0 ~occ:0 ~refname:"N"

let test_r_move_src _ =
  check_cbl77 ~label:"c77-r-move-src" ~message:msg_dup_n ~ws:ws_dup
    ~linkage:lku
    ~body:[ "MOVE N TO M."; "IF M = 1 ACCEPT ELSE REJECT END-IF." ]
    ~bi:0 ~occ:0 ~refname:"N"

let test_r_move_dst _ =
  check_cbl77 ~label:"c77-r-move-dst" ~message:msg_dup_n ~ws:ws_dup
    ~linkage:lku
    ~body:[ "MOVE 1 TO N."; "ACCEPT." ]
    ~bi:0 ~occ:0 ~refname:"N"

let test_r_arith _ =
  check_cbl77 ~label:"c77-r-arith" ~message:msg_dup_n ~ws:ws_dup
    ~linkage:lku
    ~body:[ "ADD 1 TO N."; "ACCEPT." ]
    ~bi:0 ~occ:0 ~refname:"N"

let test_r_compute _ =
  check_cbl77 ~label:"c77-r-compute" ~message:msg_dup_n ~ws:ws_dup
    ~linkage:lku
    ~body:[ "COMPUTE M = N + 1."; "ACCEPT." ]
    ~bi:0 ~occ:0 ~refname:"N"

let test_r_func_arg _ =
  check_cbl77 ~label:"c77-r-func-arg" ~message:msg_dup_n ~ws:ws_dup
    ~linkage:lku
    ~body:[ "IF FUNCTION ADD-INTEGER(N, 1) = 2 ACCEPT ELSE REJECT END-IF." ]
    ~bi:0 ~occ:0 ~refname:"N,"

let ws_string =
  ws_dup
  @ [ "01 SRC-X PIC X(4) VALUE \"ABCD\".";
      "01 OUT-X PIC X(8) VALUE SPACES.";
      "01 PTR-V PIC 9(4) VALUE 1." ]

let test_r_string _ =
  check_cbl77 ~label:"c77-r-string" ~message:msg_dup_n ~ws:ws_string
    ~linkage:lku
    ~body:[ "STRING N DELIMITED BY SIZE INTO OUT-X END-STRING."; "ACCEPT." ]
    ~bi:0 ~occ:0 ~refname:"N DELIMITED"

let test_r_unstring _ =
  check_cbl77 ~label:"c77-r-unstring" ~message:msg_dup_n ~ws:ws_string
    ~linkage:lku
    ~body:
      [ "UNSTRING SRC-X DELIMITED BY \" \" INTO M N TALLYING IN PTR-V \
         END-UNSTRING.";
        "ACCEPT." ]
    ~bi:0 ~occ:0 ~refname:"N TALLYING"

let ws_88 =
  [ "01 G.";
    "05 FLAG-A PIC 9 VALUE 0.";
    "88 FLAG-ON VALUE 1.";
    "01 H.";
    "05 FLAG-B PIC 9 VALUE 0.";
    "88 FLAG-ON VALUE 1.";
    "01 M PIC 9(4) VALUE 0." ]

let msg_88 = "FLAG-ON is ambiguous (FLAG-ON OF FLAG-A, FLAG-ON OF FLAG-B); qualify it"

let test_r_set88 _ =
  check_cbl77 ~label:"c77-r-set88" ~message:msg_88 ~ws:ws_88
    ~linkage:lku
    ~body:[ "SET FLAG-ON TO TRUE."; "ACCEPT." ]
    ~bi:0 ~occ:0 ~refname:"FLAG-ON"

let test_r_cond88 _ =
  check_cbl77 ~label:"c77-r-cond88" ~message:msg_88 ~ws:ws_88
    ~linkage:lku
    ~body:[ "IF FLAG-ON ACCEPT ELSE REJECT END-IF." ]
    ~bi:0 ~occ:0 ~refname:"FLAG-ON"

let ws_search =
  [ "01 T-N OCCURS 3 TIMES.";
    "05 N PIC 9(4) VALUE 1.";
    "01 H.";
    "05 N PIC 9(4) VALUE 2.";
    "01 M PIC 9(4) VALUE 0.";
    "01 I PIC 9(4) VALUE 1." ]

let test_r_search_when _ =
  check_cbl77 ~label:"c77-r-search-when"
    ~message:"N is ambiguous (N OF T-N, N OF H); qualify it"
    ~ws:ws_search ~linkage:lku
    ~body:[ "SEARCH T-N AT END ACCEPT WHEN N = 1 CONTINUE END-SEARCH." ]
    ~bi:0 ~occ:0 ~refname:"N = 1"

let test_r_varying _ =
  check_cbl77 ~label:"c77-r-varying" ~message:msg_dup_n ~ws:ws_dup
    ~linkage:lku
    ~body:
      [ "PERFORM VARYING N FROM 1 BY 1 UNTIL N > 3 CONTINUE END-PERFORM.";
        "ACCEPT." ]
    ~bi:0 ~occ:0 ~refname:"N FROM"

let test_r_call_using _ =
  check_cbl77 ~label:"c77-r-call-using" ~message:msg_dup_n ~ws:ws_dup
    ~linkage:lku
    ~body:[ "CALL \"sha256\" USING N RETURNING M."; "ACCEPT." ]
    ~bi:0 ~occ:1 ~refname:"N"

let test_r_goback _ =
  check_cbl77 ~label:"c77-r-goback" ~message:msg_dup_n ~ws:ws_dup
    ~linkage:lku
    ~body:[ "GOBACK RETURNING N." ]
    ~bi:0 ~occ:2 ~refname:"N"

(* Lane 69 r9 FIX-5: the ambiguous identifier (not the LENGTH
   keyword) carries the span, so the CBL-77 refusal points at the
   operand N (second N occurrence: the first sits inside LENGTH). *)
let test_r_length _ =
  check_cbl77 ~label:"c77-r-length" ~message:msg_dup_n ~ws:ws_dup
    ~linkage:lku
    ~body:[ "COMPUTE M = LENGTH OF N."; "ACCEPT." ]
    ~bi:0 ~occ:1 ~refname:"N"

let ws_sub =
  [ "01 G OCCURS 3 TIMES.";
    "05 N PIC 9(4) VALUE 1.";
    "01 H.";
    "05 N PIC 9(4) VALUE 2.";
    "01 M PIC 9(4) VALUE 0.";
    "01 I PIC 9(4) VALUE 1." ]

let test_r_subscript _ =
  check_cbl77 ~label:"c77-r-subscript" ~message:msg_dup_n ~ws:ws_sub
    ~linkage:lku
    ~body:[ "MOVE N(I) TO M."; "ACCEPT." ]
    ~bi:0 ~occ:0 ~refname:"N("

let ws_redefines =
  [ "01 BASE-N PIC 9 VALUE 8.";
    "01 X REDEFINES BASE-N PIC 9.";
    "01 G OCCURS 3 TIMES.";
    "05 X PIC 9 VALUE 7.";
    "01 M PIC 9 VALUE 0." ]

(* User decision 2026-10-30b: the 01 X alias and the plain X under G
   are the same duplicated WS name with an alias declaration — G1(b)
   refuses at the second declaration (was: bare-X reference
   refusal). *)
let test_r_redefines _ =
  check_cbl77_decl ~label:"c77-r-redefines"
    ~message:"X is also declared as a REDEFINES item (X); rename one"
    ~ws:ws_redefines ~linkage:lku
    ~body:[ "MOVE X TO M."; "IF M = 8 ACCEPT ELSE REJECT END-IF." ]
    ~dline:12 ~dcol:3

let ws_grpleaf =
  [ "01 BASE-N PIC 9 VALUE 8.";
    "01 REC REDEFINES BASE-N.";
    "05 X PIC 9.";
    "01 G OCCURS 3 TIMES.";
    "05 X PIC 9 VALUE 7.";
    "01 M PIC 9 VALUE 0." ]

(* User decision 2026-10-30b: the group leaf X and the plain X are
   the same duplicated WS name — G1 refuses at the second
   declaration (was: bare-X reference refusal). *)
let test_r_group_leaf _ =
  check_cbl77_decl ~label:"c77-r-group-leaf"
    ~message:"X is also declared as a group-REDEFINES item (X OF REC); rename one"
    ~ws:ws_grpleaf ~linkage:lku
    ~body:[ "IF X = 8 ACCEPT ELSE REJECT END-IF." ]
    ~dline:13 ~dcol:3

let ws_wsn = [ "01 N PIC 9(4) VALUE 1."; "01 M PIC 9(4) VALUE 0." ]

let lk_n =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 N PIC 9(4).";
    "15 WS-LIMIT PIC 9(5)." ]

let msg_wslink = "N is ambiguous (N, N OF INPUT-DATA); qualify it"

let test_r_wslink_read _ =
  check_cbl77 ~label:"c77-r-wslink-read" ~message:msg_wslink ~ws:ws_wsn
    ~linkage:lk_n
    ~body:[ "IF N = 1 ACCEPT ELSE REJECT END-IF." ]
    ~bi:0 ~occ:0 ~refname:"N"

let test_r_wslink_write _ =
  check_cbl77 ~label:"c77-r-wslink-write" ~message:msg_wslink ~ws:ws_wsn
    ~linkage:lk_n
    ~body:[ "MOVE 1 TO N."; "ACCEPT." ]
    ~bi:0 ~occ:0 ~refname:"N"

let ws_qamb =
  [ "01 G."; "05 T."; "10 N PIC 9 VALUE 1."; "05 U."; "10 N PIC 9 VALUE 2.";
    "01 M PIC 9 VALUE 0." ]

(* User decision 2026-10-30b: group G holds two N at different
   depths — G1(a) refuses at the second declaration (was:
   qualified-still-ambiguous reference refusal). *)
let test_r_qual_still_ambiguous _ =
  check_cbl77_decl ~label:"c77-r-qual-still"
    ~message:"N is declared twice in record G (N OF T, N OF U); rename one"
    ~ws:ws_qamb ~linkage:lku
    ~body:[ "IF N OF G = 1 ACCEPT ELSE REJECT END-IF." ]
    ~dline:13 ~dcol:3

let ws_table =
  [ "01 G.";
    "05 T PIC 9 OCCURS 3 TIMES VALUE 4.";
    "01 H.";
    "05 T PIC 9 OCCURS 3 TIMES VALUE 5.";
    "01 M PIC 9 VALUE 0." ]

let test_r_table_dup _ =
  check_cbl77 ~label:"c77-r-table-dup"
    ~message:"T is ambiguous (T OF G, T OF H); qualify it"
    ~ws:ws_table ~linkage:lku
    ~body:[ "MOVE T TO M."; "ACCEPT." ]
    ~bi:0 ~occ:0 ~refname:"T"

let ws_case =
  [ "01 G.";
    "05 N PIC 9(4) VALUE 1.";
    "01 H.";
    "05 n PIC 9(4) VALUE 2.";
    "01 M PIC 9(4) VALUE 0.";
    "01 I PIC 9(4) VALUE 1." ]

let test_r_case_dup _ =
  check_cbl77 ~label:"c77-r-case-dup"
    ~message:"n is ambiguous (N OF G, n OF H); qualify it"
    ~ws:ws_case ~linkage:lku
    ~body:[ "IF n = 1 ACCEPT ELSE REJECT END-IF." ]
    ~bi:0 ~occ:0 ~refname:"n"

(* ---------- CLI + pluc (accept and qualified cells) ---------- *)

let write_temp_cabol ~label source =
  let path = Filename.temp_file label ".cabol" in
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc source);
  path

let run_cli ?(cont_move_disable = false) exe args =
  let out_path = Filename.temp_file "cbl77_" ".out" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove out_path with Sys_error _ -> ())
    (fun () ->
      let cmd =
        (if cont_move_disable then "CABOL_DEBUG_CONT_MOVE_DISABLE=1 " else "")
        ^ String.concat " "
            (Filename.quote exe :: List.map Filename.quote args
           @ [ ">"; Filename.quote out_path; "2>&1" ])
      in
      let status = Sys.command cmd in
      (status, read_file out_path))

let cli_compile ?cont_move_disable exe opt source =
  let path = write_temp_cabol ~label:"cbl77" source in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      let uplc_path = Filename.temp_file "cbl77_" ".uplc" in
      Fun.protect
        ~finally:(fun () ->
          try Sys.remove uplc_path with Sys_error _ -> ())
        (fun () ->
          let args =
            match opt with
            | None -> [ "compile"; path; "-o"; uplc_path ]
            | Some o -> [ "compile"; path; "-O"; o; "-o"; uplc_path ]
          in
          let status, out = run_cli ?cont_move_disable exe args in
          if status = 0 then (status, read_file uplc_path)
          else (status, out)))

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

let spending_arg_tx tx datum_data =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [%s]]]))"
    tx datum_data

let arg_of_datum ?(tx = txinfo) d =
  let path = Filename.temp_file "cbl77arg_" ".txt" in
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc (spending_arg_tx tx d));
  path

let pluc_eval_file uplc_path arg_path =
  let stdout_path = Filename.temp_file "cbl77_" ".out" in
  Fun.protect
    ~finally:(fun () ->
      try Sys.remove stdout_path with Sys_error _ -> ())
    (fun () ->
      let cmd =
        Printf.sprintf "pluc --timeout 60 %s --arg \"$(cat %s)\" > %s 2>&1"
          (Filename.quote uplc_path) (Filename.quote arg_path)
          (Filename.quote stdout_path)
      in
      let status = Sys.command cmd in
      (status, read_file stdout_path))

(* Compile at -O1 and default; both must succeed. Returns the -O1
   UPLC for evaluation. *)
let compile_both ~label source =
  register ~label source;
  let exe = require_cli () in
  let st1, out1 = cli_compile exe (Some "1") source in
  assert_equal
    ~msg:
      (Printf.sprintf "%s -O1 status (expected 0, got %d): %s" label st1 out1)
    0 st1;
  if st1 <> 0 then
    assert_failure (label ^ " -O1 failed: " ^ out1)
  else
    let std, outd = cli_compile exe None source in
    assert_equal
      ~msg:
        (Printf.sprintf "%s default status (expected 0, got %d): %s" label std
           outd)
      0 std;
    if std <> 0 then assert_failure (label ^ " default failed: " ^ outd)
    else out1

let check_accept_cli ~label uplc =
  require_pluc ();
  let arg_path = arg_of_datum "Constr 0 [Constr 0 [I 0]]" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove arg_path with Sys_error _ -> ())
    (fun () ->
      let uplc_path = Filename.temp_file "cbl77_" ".uplc" in
      Fun.protect
        ~finally:(fun () ->
          try Sys.remove uplc_path with Sys_error _ -> ())
        (fun () ->
          let oc = open_out_bin uplc_path in
          Fun.protect
            ~finally:(fun () -> close_out_noerr oc)
            (fun () -> output_string oc uplc);
          let status, out = pluc_eval_file uplc_path arg_path in
          assert_equal ~msg:(label ^ " pluc ACCEPT out=" ^ out) 0 status))

let check_reject_cli ~label uplc =
  require_pluc ();
  let arg_path = arg_of_datum "Constr 0 [Constr 0 [I 0]]" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove arg_path with Sys_error _ -> ())
    (fun () ->
      let uplc_path = Filename.temp_file "cbl77_" ".uplc" in
      Fun.protect
        ~finally:(fun () ->
          try Sys.remove uplc_path with Sys_error _ -> ())
        (fun () ->
          let oc = open_out_bin uplc_path in
          Fun.protect
            ~finally:(fun () -> close_out_noerr oc)
            (fun () -> output_string oc uplc);
          let status, out = pluc_eval_file uplc_path arg_path in
          assert_bool
            (Printf.sprintf "%s: expected REJECT (nonzero), got %d out %s"
               label status out)
            (status <> 0)))

(* Round-3 DATUM arguments for the LINKAGE qualified-read value cells:
   DATUM's Constr-0 fields decode positionally into DATUM's
   subordinates, so G3.N = 7 and H3.N = 8 (two levels), and
   G3.A.N = 7 and H3.A.N = 8 (three levels). *)
let datum78 = "Constr 0 [Constr 0 [I 7], Constr 0 [I 8]]"

let datum3lvl = "Constr 0 [Constr 0 [Constr 0 [I 7]], Constr 0 [Constr 0 [I 8]]]"

let check_accept_datum ~label ~datum uplc =
  require_pluc ();
  let arg_path = arg_of_datum datum in
  Fun.protect
    ~finally:(fun () -> try Sys.remove arg_path with Sys_error _ -> ())
    (fun () ->
      let uplc_path = Filename.temp_file "cbl77_" ".uplc" in
      Fun.protect
        ~finally:(fun () ->
          try Sys.remove uplc_path with Sys_error _ -> ())
        (fun () ->
          let oc = open_out_bin uplc_path in
          Fun.protect
            ~finally:(fun () -> close_out_noerr oc)
            (fun () -> output_string oc uplc);
          let status, out = pluc_eval_file uplc_path arg_path in
          assert_equal ~msg:(label ^ " pluc ACCEPT out=" ^ out) 0 status))

(* ---------- A: A2 non-ambiguous shapes compile ---------- *)

let test_a_single _ =
  let source, _ =
    build ~id:"c77-a-single"
      ~ws:[ "01 N PIC 9(4) VALUE 1."; "01 M PIC 9(4) VALUE 0." ]
      ~linkage:lku
      ~body:[ "IF N = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-a-single" source in
  check_accept_cli ~label:"c77-a-single" uplc

(* MAP key/value binders shadow two WS homonyms: the binder wins,
   no CBL-77 (H_other iteration binders). *)
let test_a_map_binder _ =
  let source, _ =
    build ~id:"c77-a-mapbind"
      ~ws:
        [ "01 A-GRP.";
          "05 K-DUP PIC X(28) VALUE \"K---------------------------\".";
          "01 B-GRP.";
          "05 K-DUP PIC X(28) VALUE \"Q---------------------------\".";
          "01 M-MAP MAP-OF BYTESTRING TO INTEGER.";
          "01 V-VAL PIC 9(4) VALUE 0." ]
      ~linkage:lku
      ~body:[ "PERFORM VARYING K-DUP, V-VAL IN M-MAP CONTINUE END-PERFORM.";
               "ACCEPT." ]
  in
  (* Compile-only: the point is the binder exemption (no CBL-77);
     map iteration needs script-context datum the harness does not
     supply. *)
  let _ = compile_both ~label:"c77-a-mapbind" source in
  ()

(* SEARCH index binder shadows two WS homonyms: WHEN/AT END observe
   the binder (inner_ctx), no CBL-77. *)
let test_a_search_idx _ =
  let source, _ =
    build ~id:"c77-a-searchidx"
      ~ws:
        [ "01 T-SRCH OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 1.";
          "01 G.";
          "05 K-IDX PIC 9 VALUE 0.";
          "01 H.";
          "05 K-IDX PIC 9 VALUE 0." ]
      ~linkage:lku
      ~body:
        [ "SEARCH T-SRCH VARYING K-IDX AT END ACCEPT WHEN K-IDX = 99 \
           CONTINUE END-SEARCH." ]
  in
  let uplc = compile_both ~label:"c77-a-searchidx" source in
  check_accept_cli ~label:"c77-a-searchidx" uplc

(* MATCHING arm binds shadow the WS homonym inside the arm. *)
let test_a_pattern_bind _ =
  let source, _ =
    build ~id:"c77-a-patbind"
      ~ws:
        [ "01 G.";
          "05 X PIC 9 VALUE 7.";
          "01 X PIC 9.";
          "01 D PIC 9." ]
      ~linkage:lku
      ~body:
        [ "EVALUATE MATCHING D";
          "WHEN CONSTR 0 (X)";
          "IF X = 8 CONTINUE ELSE REJECT END-IF";
          "WHEN OTHER REJECT END-EVALUATE.";
          "ACCEPT." ]
  in
  let _ = compile_both ~label:"c77-a-patbind" source in
  ()

(* SELECT-bound name shadows two WS homonyms. SELECT programs need
   on-chain IO context for pluc, so compile-only. *)
let test_a_select _ =
  let header =
    [ "IDENTIFICATION DIVISION.";
      "CONTRACT-ID. c77-a-select.";
      "SCRIPT-PURPOSE. SPENDING.";
      "ENVIRONMENT DIVISION.";
      "CONFIGURATION SECTION.";
      "COMPILER-TARGET. CARDANO-UPLC-V3.";
      "ON-CHAIN-IO SECTION.";
      "REFERENCE-SCRIPT-CONTROL.";
      ("SELECT SLX ASSIGN TO KEY-HASH \"" ^ String.make 56 '4' ^ "\".");
      "DATA DIVISION.";
      "WORKING-STORAGE SECTION." ]
  in
  let lines =
    header
    @ [ "01 G."; "05 SLX PIC X(3) VALUE \"ABC\"."; "01 H.";
        "05 SLX PIC X(3) VALUE \"DEF\"."; "01 N PIC 9(4) VALUE 0." ]
    @ lku
    @ [ "PROCEDURE DIVISION."; "MAIN-LOGIC."; "       IF SLX = SLX ACCEPT ELSE REJECT END-IF.";
        "END CONTRACT c77-a-select." ]
  in
  let source = String.concat "\n" lines ^ "\n" in
  let _ = compile_both ~label:"c77-a-select" source in
  ()

(* SCRIPT-PARAMETERS binder: PARSE-044 forbids same-spelling WS
   homonyms, so the reference binds the parameter. *)
let test_a_script_param _ =
  let source =
    String.concat "\n"
      ([ "IDENTIFICATION DIVISION.";
         "CONTRACT-ID. c77-a-scparam.";
         "SCRIPT-PURPOSE. SPENDING.";
         "ENVIRONMENT DIVISION.";
         "CONFIGURATION SECTION.";
         "COMPILER-TARGET. CARDANO-UPLC-V3.";
         "DATA DIVISION.";
         "SCRIPT-PARAMETERS SECTION.";
         "05 K-PARAM USAGE DATA.";
         "WORKING-STORAGE SECTION.";
         "01 N-AMBDUP PIC 9(4) VALUE 2." ]
     @ lku
     @ [ "PROCEDURE DIVISION.";
         "MAIN-LOGIC.";
         "       IF K-PARAM = K-PARAM ACCEPT ELSE REJECT END-IF.";
         "END CONTRACT c77-a-scparam." ])
    ^ "\n"
  in
  let _ = compile_both ~label:"c77-a-scparam" source in
  ()

(* Built-in with exactly one WS homonym compiles (unchanged).
   CURRENT-POLICY-ID exists only in MINTING ScriptInfo, so this cell
   is a MINTING program, compile-only (minting pluc args differ from
   the spending harness). *)
let test_a_builtin_homonym _ =
  let source =
    String.concat "\n"
      ([ "IDENTIFICATION DIVISION.";
         "CONTRACT-ID. c77-a-builtin.";
         "SCRIPT-PURPOSE. MINTING.";
         "ENVIRONMENT DIVISION.";
         "CONFIGURATION SECTION.";
         "COMPILER-TARGET. CARDANO-UPLC-V3.";
         "DATA DIVISION.";
         "WORKING-STORAGE SECTION.";
         "01 CURRENT-POLICY-ID PIC X(28) VALUE \
          \"ab00000000000000000000000000\".";
         "01 N PIC 9." ]
     @ lku
     @ [ "PROCEDURE DIVISION.";
         "MAIN-LOGIC.";
         "       IF CURRENT-POLICY-ID = CURRENT-POLICY-ID ACCEPT ELSE REJECT END-IF.";
         "END CONTRACT c77-a-builtin." ])
    ^ "\n"
  in
  let _ = compile_both ~label:"c77-a-builtin" source in
  ()

(* Duplicate FILLERs never denote: ACCEPT. *)
let test_a_filler _ =
  let source, _ =
    build ~id:"c77-a-filler"
      ~ws:[ "01 N PIC 9(4) VALUE 1." ]
      ~linkage:lku
      ~body:[ "IF N = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-a-filler" source in
  check_accept_cli ~label:"c77-a-filler" uplc

(* A paragraph name shadowing a WS item: PERFORM binds the paragraph,
   MOVE binds the item. *)
let test_a_para _ =
  let full =
    String.concat "\n"
      [ "IDENTIFICATION DIVISION.";
        "CONTRACT-ID. c77-a-para.";
        "SCRIPT-PURPOSE. SPENDING.";
        "ENVIRONMENT DIVISION.";
        "CONFIGURATION SECTION.";
        "COMPILER-TARGET. CARDANO-UPLC-V3.";
        "DATA DIVISION.";
        "WORKING-STORAGE SECTION.";
        "01 HELPER PIC 9 VALUE 1.";
        "01 N PIC 9." ]
    ^ "\n"
    ^ String.concat "\n" lku ^ "\n"
    ^ String.concat "\n"
        [ "PROCEDURE DIVISION.";
          "MAIN-LOGIC.";
          "       MOVE 1 TO HELPER.";
          "       PERFORM HELPER.";
          "       IF HELPER = 1 ACCEPT ELSE REJECT END-IF.";
          "HELPER.";
          "       CONTINUE.";
          "END CONTRACT c77-a-para." ]
    ^ "\n"
  in
  let uplc = compile_both ~label:"c77-a-para" full in
  check_accept_cli ~label:"c77-a-para" uplc

(* A single lowercase declaration with a lowercase reference. *)
let test_a_case_single _ =
  let source, _ =
    build ~id:"c77-a-casesingle"
      ~ws:[ "01 n PIC 9(4) VALUE 1."; "01 M PIC 9(4) VALUE 0." ]
      ~linkage:lku
      ~body:[ "IF n = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-a-casesingle" source in
  check_accept_cli ~label:"c77-a-casesingle" uplc

(* 88 condition names are case-SENSITIVE: FOO vs foo are two distinct
   conditions, no CBL-77. Parent F VALUE 1, so FOO (VALUE 1) holds. *)
let test_a_88_case _ =
  let source, _ =
    build ~id:"c77-a-88case"
      ~ws:
        [ "01 G."; "05 F PIC 9 VALUE 1."; "88 FOO VALUE 1."; "88 foo VALUE 2.";
          "01 N PIC 9." ]
      ~linkage:lku
      ~body:[ "IF FOO ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-a-88case" source in
  check_accept_cli ~label:"c77-a-88case" uplc

(* A function value parameter over a single WS declaration: force the
   hybrid shared-function path (BUDGET=0: the twice-performed
   paragraph becomes a function) in a forked child — OUnit2 fails
   tests that mutate their own environment. The reference binds the
   parameter; no CBL-77. *)
let src_funcparam ~dup =
  let ws =
    if dup then ws_dup
    else [ "01 N PIC 9(4) VALUE 1."; "01 M PIC 9(4) VALUE 0." ]
  in
  String.concat "\n"
    ([ "IDENTIFICATION DIVISION.";
       "CONTRACT-ID. c77-a-funcparam.";
       "SCRIPT-PURPOSE. SPENDING.";
       "ENVIRONMENT DIVISION.";
       "CONFIGURATION SECTION.";
       "COMPILER-TARGET. CARDANO-UPLC-V3.";
       "DATA DIVISION.";
       "WORKING-STORAGE SECTION." ]
   @ ws @ lku
   @ [ "PROCEDURE DIVISION.";
       "MAIN-LOGIC.";
       "       PERFORM WORK-PARA.";
       "       PERFORM WORK-PARA.";
       "       ACCEPT.";
       "WORK-PARA.";
       "       IF N = 1 ACCEPT ELSE REJECT END-IF.";
       "END CONTRACT c77-a-funcparam." ])
  ^ "\n"

let compile_forked ~label ~budget source =
  let exe = require_cli () in
  let path = write_temp_cabol ~label source in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      let uplc_path = Filename.temp_file "cbl77_" ".uplc" in
      Fun.protect
        ~finally:(fun () ->
          try Sys.remove uplc_path with Sys_error _ -> ())
        (fun () ->
          match Unix.fork () with
          | 0 ->
              (match budget with
              | Some n ->
                  Unix.putenv "CABOL_DEBUG_PERFORM_CALL_BUDGET"
                    (string_of_int n)
              | None -> ());
              Unix.execv exe
                [| exe; "compile"; path; "-o"; uplc_path |]
          | pid -> (
              match Unix.waitpid [] pid with
              | _, Unix.WEXITED 0 -> `Compiled
              | _, st ->
                  let code =
                    match st with
                    | Unix.WEXITED n -> Printf.sprintf "exit %d" n
                    | Unix.WSIGNALED n -> Printf.sprintf "signal %d" n
                    | Unix.WSTOPPED n -> Printf.sprintf "stopped %d" n
                  in
                  `Failed code)))

let test_a_funcparam _ =
  register ~label:"c77-a-funcparam" (src_funcparam ~dup:false);
  match compile_forked ~label:"c77-a-funcparam" ~budget:(Some 0)
          (src_funcparam ~dup:false) with
  | `Compiled -> ()
  | `Failed code ->
      assert_failure
        ("c77-a-funcparam: forced-function compile failed: " ^ code)

(* The same forced-function program with a duplicated WS name: the
   parameter would carry the first-match value, so the reference
   inside the body still refuses CBL-77 (pre-pass, outer context). *)
let test_r_funcparam_dup _ =
  let exe = require_cli () in
  register ~label:"c77-r-funcparam-dup" (src_funcparam ~dup:true);
  let path = write_temp_cabol ~label:"c77-r-funcparam-dup"
      (src_funcparam ~dup:true) in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      let uplc_path = Filename.temp_file "cbl77_" ".uplc" in
      Fun.protect
        ~finally:(fun () ->
          try Sys.remove uplc_path with Sys_error _ -> ())
        (fun () ->
          let status, out =
            run_cli exe
              [ "compile"; path; "-o"; uplc_path ]
          in
          assert_bool
            ("c77-r-funcparam-dup: expected refusal, got status 0: " ^ out)
            (status <> 0);
          assert_bool
            ("c77-r-funcparam-dup: expected CBL-77, got: " ^ out)
            (str_contains out "[CBL-77]")))

(* A bare condition competition the BASE compiler reads first-match:
   BASE compiles it (no CBL-67: lane 36's check does not fire on this
   shape); HEAD refuses CBL-77. *)
let test_r_cond67 _ =
  check_cbl77 ~label:"c77-r-cond67"
    ~message:"N is ambiguous (N OF G, N OF H); qualify it"
    ~ws:
      [ "01 G.";
        "05 N PIC X(3) VALUE \"ABC\".";
        "01 H.";
        "05 N PIC S9(3) VALUE -5.";
        "01 M PIC 9(4) VALUE 0." ]
    ~linkage:lku
    ~body:[ "IF N = -5 ACCEPT ELSE REJECT END-IF." ]
    ~bi:0 ~occ:0 ~refname:"N"

(* Crossed homonyms (numeric G1.N, alphanumeric G2.N) for the
   lane-38 precedence pairs: a bare reference still denotes two
   declarations, so the resolution error (CBL-77) fires before every
   lane-38 lowering check — the lane-38 compiler (BASE2) reports
   CBL-74/CBL-75/CBL-67 on the same sources instead (see report). *)
let ws_crossed =
  [ "01 G1.";
    "05 N PIC 9(4) VALUE 0.";
    "01 G2.";
    "05 N PIC X(4) VALUE \"abcd\".";
    "01 M PIC 9(4) VALUE 0." ]

let msg_crossed = "N is ambiguous (N OF G1, N OF G2); qualify it"

(* Bare ambiguous FUNCTION argument: CBL-77, not CBL-74 (BASE2
   reports `[CBL-74] ADD-INTEGER expects an integer; N is
   alphanumeric (PIC X(4))` — the last-match read). *)
let test_r_l38_funcarg _ =
  check_cbl77 ~label:"c77-r-l38-funcarg" ~message:msg_crossed
    ~ws:ws_crossed ~linkage:lku
    ~body:[ "DISPLAY FUNCTION ADD-INTEGER(N, 1)." ]
    ~bi:0 ~occ:0 ~refname:"N,"

(* Bare ambiguous arithmetic operand in a validator-unwalked position:
   CBL-77, not CBL-75 (BASE2 reports `[CBL-75] arithmetic operand is
   a bytestring (N (PIC X(4)))`). *)
let test_r_l38_arith _ =
  check_cbl77 ~label:"c77-r-l38-arith" ~message:msg_crossed
    ~ws:ws_crossed ~linkage:lku
    ~body:[ "IF N + 1 = 2 ACCEPT ELSE REJECT END-IF." ]
    ~bi:0 ~occ:0 ~refname:"N + 1"

(* Bare ambiguous UTXO comparison operand: CBL-77, not the CBL-67
   extension (BASE2 reports `cannot compare alphanumeric N (PIC X(4))
   with a UTXO reference`). *)
let test_r_l38_utxo _ =
  check_cbl77 ~label:"c77-r-l38-utxo" ~message:msg_crossed
    ~ws:ws_crossed ~linkage:lku
    ~body:[ "IF N = CURRENT-SPENDING-UTXO ACCEPT ELSE REJECT END-IF." ]
    ~bi:0 ~occ:0 ~refname:"N ="

(* LINKAGE-duplicate write: HEAD reports CBL-77 (resolution first);
   BASE reports CBL-57. The precedence pair for decision A4. *)
let test_r_linklink_write _ =
  check_cbl77 ~label:"c77-r-linklink"
    ~message:"N is ambiguous (N OF G2, N OF H2); qualify it"
    ~ws:[ "01 M PIC 9(4) VALUE 0." ]
    ~linkage:
      [ "LINKAGE SECTION.";
        "01 SCRIPT-CONTEXT.";
        "05 FILLER PIC X(1).";
        "05 FILLER PIC X(1).";
        "05 SCRIPT-INFO.";
        "10 INPUT-DATA.";
        "15 G2.";
        "20 N PIC 9(4).";
        "15 H2.";
        "20 N PIC 9(4).";
        "15 WS-LIMIT PIC 9(5)." ]
    ~body:[ "MOVE 1 TO N."; "ACCEPT." ]
    ~bi:0 ~occ:0 ~refname:"N"

(* ---------- Q: qualified reads route everything (decision A3) ---------- *)

let ws_pair =
  [ "01 G.";
    "05 N PIC X(3) VALUE \"ABC\".";
    "01 H.";
    "05 N PIC S9(3) VALUE -5.";
    "01 M PIC S9(4) VALUE 0." ]

let test_q_g _ =
  let source, _ =
    build ~id:"c77-q-g" ~ws:ws_pair ~linkage:lku
      ~body:[ "IF N OF G = \"ABC\" ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-q-g" source in
  check_accept_cli ~label:"c77-q-g" uplc

let test_q_h _ =
  let source, _ =
    build ~id:"c77-q-h" ~ws:ws_pair ~linkage:lku
      ~body:[ "IF N OF H = -5 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-q-h" source in
  check_accept_cli ~label:"c77-q-h" uplc

let ws_pair_int =
  [ "01 G.";
    "05 N PIC 9 VALUE 7.";
    "01 H.";
    "05 N PIC 9 VALUE 8.";
    "01 M PIC 9 VALUE 0." ]

(* Negative control: G holds 7, so N OF G = 8 is false — the program
   REJECTs, proving the comparison reads G (not first-match, not
   vacuous). *)
let test_q_gneg _ =
  let source, _ =
    build ~id:"c77-q-gneg" ~ws:ws_pair_int ~linkage:lku
      ~body:[ "IF N OF G = 8 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-q-gneg" source in
  check_reject_cli ~label:"c77-q-gneg" uplc

(* Pinned pre-lane-39 behavior per cell: HEAD reports CBL-77 where
   BASE compiles or reports the older check (CBL-61 declaration
   clash, CBL-57 linkage write). This is the A4 precedence evidence:
   the same reference, two compilers. The dup-table cell compiles on
   BASE by lane 29's multiply-bound exemption (no CBL-62 fires for
   multiply-bound names) — the exact rule CBL-77 supersedes. *)
let base_expected : (string * base_outcome) list =
  [ ("c77-r-cond-classic", BCompiles);
    ("c77-r-cond", BCompiles);
    ("c77-r-move-src", BCompiles);
    ("c77-r-move-dst", BCompiles);
    ("c77-r-arith", BCompiles);
    ("c77-r-compute", BCompiles);
    ("c77-r-func-arg", BCompiles);
    ("c77-r-string", BCompiles);
    (* BASE reports CBL-63 (numeric UNSTRING receiver): CBL-77
       precedes lane 31's shape checks too. *)
    ("c77-r-unstring", BRefuses "[CBL-63]");
    ("c77-r-set88", BCompiles);
    ("c77-r-cond88", BCompiles);
    ("c77-r-search-when", BCompiles);
    ("c77-r-varying", BCompiles);
    ("c77-r-call-using", BCompiles);
    ("c77-r-goback", BCompiles);
    ("c77-r-length", BCompiles);
    ("c77-r-subscript", BCompiles);
    ("c77-r-redefines", BCompiles);
    ("c77-r-group-leaf", BCompiles);
    ("c77-r-wslink-read", BRefuses "[CBL-61]");
    ("c77-r-wslink-write", BRefuses "[CBL-61]");
    ("c77-r-qual-still", BCompiles);
    (* BASE compiles: lane 29's "multiply-bound compiles as before"
       rule exempts it (no CBL-62) — the exact rule CBL-77 supersedes
       for bare data-name references. *)
    ("c77-r-table-dup", BCompiles);
    ("c77-r-case-dup", BCompiles);
    ("c77-r-cond67", BCompiles);
    ("c77-r-l38-funcarg", BCompiles);
    ("c77-r-l38-arith", BCompiles);
    ("c77-r-l38-utxo", BCompiles);
    ("c77-r-linklink", BRefuses "[CBL-57]");
    ("c77-r-funcparam-dup", BCompiles);
    ("c77-a-single", BCompiles);
    ("c77-a-mapbind", BCompiles);
    ("c77-a-searchidx", BCompiles);
    ("c77-a-patbind", BCompiles);
    ("c77-a-select", BCompiles);
    ("c77-a-scparam", BCompiles);
    ("c77-a-builtin", BCompiles);
    ("c77-a-filler", BCompiles);
    ("c77-a-para", BCompiles);
    ("c77-a-casesingle", BCompiles);
    ("c77-a-88case", BCompiles);
    ("c77-a-funcparam", BCompiles);
    ("c77-q-g", BCompiles);
    ("c77-q-h", BCompiles);
    ("c77-q-gneg", BCompiles);
    ("c77-q-arith", BCompiles);
    ("c77-q-move", BCompiles);
    ("c77-q6-loop", BCompiles);
    ("c77-q6-string-g", BCompiles);
    ("c77-q6-string-h", BCompiles);
    ("c77-q6-movecorr", BCompiles);
    ("c77-q6-movecorr-neg", BCompiles);
    ("c77-q6-class-g", BCompiles);
    ("c77-q6-class-h", BCompiles);
    ("c77-q6-nested", BCompiles);
    ("c77-r3-reviewer-qual", BCompiles);
    ("c77-r3-ws-ambig-b", BCompiles);
    ("c77-r3-ws-ambig-a", BCompiles);
    ("c77-r3-c3-short", BCompiles);
    ("c77-r3-link-ambig", BCompiles);
    ("c77-r3-redefines-gap", BCompiles);
    (* Lane 70: HEAD refuses CBL-77 here (see test_r3_subscript_gap);
       the pinned pre-lane-39 BASE still reports the old BE-CODEGEN. *)
    ("c77-r3-subscript-gap", BRefuses "[BE-CODEGEN]");
    ("c77-r3-reviewer-88", BCompiles);
    ("c77-r3-88first", BCompiles);
    ("c77-r3-88not", BCompiles);
    ("c77-r3-88not-reject", BCompiles);
    ("c77-r3-88and", BCompiles);
    ("c77-r3-88or", BCompiles);
    ("c77-r3-88eval1", BCompiles);
    ("c77-r3-88eval2", BCompiles);
    ("c77-r3-88until-first", BCompiles);
    ("c77-r3-88until-second", BCompiles);
    ("c77-r3-88toplevel", BCompiles);
    ("c77-r4-singleparent", BCompiles);
    ("c77-r3-88set-first", BCompiles);
    ("c77-r3-88set-second", BCompiles);
    ("c77-r3-q3-nofaofg", BCompiles);
    ("c77-r3-q3-nofg", BCompiles);
    ("c77-r3-qual-still-twin", BCompiles);
    ("c77-r3-q3-link2g", BCompiles);
    ("c77-r3-q3-link2h", BCompiles);
    ("c77-r3-q3-link3", BCompiles);
    (* Round 5: every new cell compiles on BASE2 (the refusal/value
       change is new) except sametop-mixed, where BASE2 reports the
       older CBL-67 on the twin it resolves. *)
    ("c77-r5-alias-qual", BCompiles);
    ("c77-r5-alias-qual-neg", BCompiles);
    ("c77-r5-alias-88", BCompiles);
    ("c77-r5-alias-set-first", BCompiles);
    ("c77-r5-alias-set-second", BCompiles);
    ("c77-r5-sametop-88", BCompiles);
    ("c77-r5-sametop-qual", BCompiles);
    ("c77-r5-sametop-neg", BCompiles);
    ("c77-r5-sametop-qmulti-neg", BCompiles);
    ("c77-r5-sametop-88not", BCompiles);
    ("c77-r5-sametop-88and", BCompiles);
    ("c77-r5-sametop-88or", BCompiles);
    ("c77-r5-sametop-88eval", BCompiles);
    ("c77-r5-sametop-88until", BCompiles);
    ("c77-r5-sametop-88set", BCompiles);
    ("c77-r5-sametop-set-first", BCompiles);
    ("c77-r5-sametop-set-second", BCompiles);
    ("c77-r5-top-88", BCompiles);
    ("c77-r5-deep-alias", BCompiles);
    ("c77-r5-deep-alias-set", BCompiles);
    ("c77-r5-groupredef-leaf", BCompiles);
    ("c77-r5-groupredef-zero", BCompiles);
    ("c77-r5-sametop-mixed", BRefuses "[CBL-67]");
    ("c77-r5-3lvl-set", BCompiles);
    ("c77-r5-map-binder", BCompiles);
    ("c77-r5-ambig-base", BCompiles);
    ("c77-r5-link-move", BCompiles);
    ("c77-r5-link-call", BCompiles);
    ("c77-r5-link-func", BCompiles);
    ("c77-q6-link3-move", BCompiles);
    ("c77-q6-link3-call", BCompiles);
    ("c77-r5-repl-selector", BCompiles);
    ("c77-r5-repl-selector-neg", BCompiles);
    ("c77-r5-ambig-suggest", BCompiles);
    ("c77-r5-ambig-suggest-aofg", BCompiles);
    ("c77-r5-ambig-suggest-bofg", BCompiles);
    (* Round 7: H1 refusals, H2/H4 value moves and the H3 ACCEPT/SET
       cells compile on BASE (the G1 rule and the H2-H4 value changes
       are new), except the two H3 twins BASE's own CBL-67 already
       refuses on the last-match twin. The H3 SET twin compiles on
       BASE too (BASE resolves the parent WS-first to the scalar). *)
    ("c77-r7-h1-third", BCompiles);
    ("c77-r7-h1-first", BCompiles);
    ("c77-r7-h1-middle", BCompiles);
    ("c77-r7-h1-depth3", BCompiles);
    ("c77-r7-h1-depth4", BCompiles);
    ("c77-r7-h2-corr-class", BCompiles);
    ("c77-r7-h2-corr-class-neg", BCompiles);
    ("c77-r7-h3-own88", BRefuses "[CBL-67]");
    ("c77-r7-h3-own88-explicit", BCompiles);
    ("c77-r7-h3-own88-renamed", BCompiles);
    ("c77-r7-h3-own88-mirror", BRefuses "[CBL-67]");
    ("c77-r7-h3-own88-order", BCompiles);
    ("c77-r7-h3-own88-set", BCompiles);
    ("c77-r7-h4-nested", BCompiles);
    ("c77-r7-h4-depth3", BCompiles);
    ("c77-r7-h4-mixed", BCompiles);
    ("c77-r7-h4-top", BCompiles) ]

let test_base_vector _ =
  let base = require_base () in
  let cells = List.sort (fun (a, _) (b, _) -> String.compare a b) !registry in
  List.iter
    (fun (label, source) ->
      match List.assoc_opt label base_expected with
      | None ->
          assert_failure ("c77-base-vector: no BASE pin for " ^ label)
      | Some expected -> (
          let path = write_temp_cabol ~label:("c77base-" ^ label) source in
          Fun.protect
            ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
            (fun () ->
              let uplc_path = Filename.temp_file "cbl77base_" ".uplc" in
              Fun.protect
                ~finally:(fun () ->
                  try Sys.remove uplc_path with Sys_error _ -> ())
                (fun () ->
                  let status, out =
                    run_cli base [ "compile"; path; "-o"; uplc_path ]
                  in
                  match expected with
                  | BCompiles ->
                      assert_equal
                        ~msg:(label ^ " BASE compiles, out: " ^ out)
                        0 status
                  | BRefuses sub ->
                      assert_bool
                        (Printf.sprintf
                           "%s BASE refuses %s, got status %d: %s" label sub
                           status out)
                        (status <> 0);
                      assert_bool
                        (label ^ " BASE reports " ^ sub ^ ", got: " ^ out)
                        (str_contains out sub)))))
    cells

(* ---------- suite ---------- *)

(* Arithmetic dispatch reads the qualified declaration: H holds -5. *)
let test_q_arith _ =
  let source, _ =
    build ~id:"c77-q-arith" ~ws:ws_pair ~linkage:lku
      ~body:
        [ "ADD N OF H TO M."; "IF M = -5 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-q-arith" source in
  check_accept_cli ~label:"c77-q-arith" uplc

(* MOVE dispatch reads the qualified declaration. *)
let test_q_move _ =
  let source, _ =
    build ~id:"c77-q-move" ~ws:ws_pair ~linkage:lku
      ~body:
        [ "MOVE N OF H TO M."; "IF M = -5 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-q-move" source in
  check_accept_cli ~label:"c77-q-move" uplc

(* ---------- R6: cross-record duplicate value cells (user decision 2026-10-30b) ---------- *)

(* G and H hold plain cross-record duplicates (G1-allowed: different
   01 records, plain items). Every qualified use below dispatches to
   the named record at value level; the bare form stays CBL-77 (R
   section). Qualified *writes* (MOVE/ADD TO N OF G) stay
   unimplemented on both compilers, so value-level writes go through
   88 SET (C2) and MOVE CORRESPONDING (G3.2). *)

let ws_q6_loop =
  [ "01 G."; "05 A."; "10 N PIC 9 VALUE 0."; "88 FIRST-READY VALUE 1.";
    "01 H."; "05 B."; "10 N PIC 9 VALUE 2."; "01 I PIC 9 VALUE 1." ]

(* G3.3: SET of the 88 under the duplicated N inside PERFORM UNTIL
   writes N OF A OF G (= 1); the read proves the accumulator threads
   the parent binding, matching the direct (non-loop) SET result. *)
let test_q6_loop _ =
  let source, _ =
    build ~id:"c77-q6-loop" ~ws:ws_q6_loop ~linkage:lku
      ~body:
        [ "PERFORM UNTIL I > 1 SET FIRST-READY TO TRUE ADD 1 TO I END-PERFORM.";
          "IF N OF A OF G = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-q6-loop" source in
  check_accept_cli ~label:"c77-q6-loop" uplc

let ws_q6_str =
  [ "01 G."; "05 N PIC X(3) VALUE \"ABC\".";
    "01 H."; "05 N PIC 9(3) VALUE 5.";
    "01 OUT PIC X(3) VALUE \"   \"." ]

(* STRING of the qualified duplicate reads that record's item. *)
let test_q6_string_g _ =
  let source, _ =
    build ~id:"c77-q6-string-g" ~ws:ws_q6_str ~linkage:lku
      ~body:
        [ "STRING N OF G DELIMITED BY SIZE INTO OUT END-STRING.";
          "IF OUT = \"ABC\" ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-q6-string-g" source in
  check_accept_cli ~label:"c77-q6-string-g" uplc

let test_q6_string_h _ =
  let source, _ =
    build ~id:"c77-q6-string-h" ~ws:ws_q6_str ~linkage:lku
      ~body:
        [ "STRING N OF H DELIMITED BY SIZE INTO OUT END-STRING.";
          "IF OUT = \"005\" ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-q6-string-h" source in
  check_accept_cli ~label:"c77-q6-string-h" uplc

let ws_q6_corr =
  [ "01 G."; "05 A."; "10 N PIC 9 VALUE 1.";
    "01 H."; "05 A."; "10 N PIC 9 VALUE 2." ]

(* G3.2: corresponding items (same name AND same relative path to the
   two groups) copy, COBOL/BASE2 behavior. *)
let test_q6_movecorr _ =
  let source, _ =
    build ~id:"c77-q6-movecorr" ~ws:ws_q6_corr ~linkage:lku
      ~body:
        [ "MOVE CORRESPONDING G TO H.";
          "IF N OF A OF H = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-q6-movecorr" source in
  check_accept_cli ~label:"c77-q6-movecorr" uplc

let ws_q6_corr_neg =
  [ "01 G."; "05 A."; "10 N PIC 9 VALUE 1.";
    "01 H."; "05 B."; "10 N PIC 9 VALUE 2." ]

(* G3.2 negative control: G.A.N and H.B.N differ in relative path, so
   they are not corresponding and nothing copies. *)
let test_q6_movecorr_neg _ =
  let source, _ =
    build ~id:"c77-q6-movecorr-neg" ~ws:ws_q6_corr_neg ~linkage:lku
      ~body:
        [ "MOVE CORRESPONDING G TO H.";
          "IF N OF B OF H = 2 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-q6-movecorr-neg" source in
  check_accept_cli ~label:"c77-q6-movecorr-neg" uplc

let ws_q6_class =
  [ "01 G."; "05 A."; "10 N PIC 9(3) VALUE 42.";
    "01 H."; "05 A."; "10 N PIC X(3) VALUE \"ABC\".";
    "01 OUT PIC X(3) VALUE \"   \"." ]

(* G3.4: storage facts are keyed by 01 record + path, so the
   qualified read hooks Int and formats the digits "042" (not the
   H twin's bytes). *)
let test_q6_class_g _ =
  let source, _ =
    build ~id:"c77-q6-class-g" ~ws:ws_q6_class ~linkage:lku
      ~body:
        [ "STRING N OF A OF G DELIMITED BY SIZE INTO OUT END-STRING.";
          "IF OUT = \"042\" ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-q6-class-g" source in
  check_accept_cli ~label:"c77-q6-class-g" uplc

let test_q6_class_h _ =
  let source, _ =
    build ~id:"c77-q6-class-h" ~ws:ws_q6_class ~linkage:lku
      ~body:
        [ "STRING N OF A OF H DELIMITED BY SIZE INTO OUT END-STRING.";
          "IF OUT = \"ABC\" ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-q6-class-h" source in
  check_accept_cli ~label:"c77-q6-class-h" uplc

let lk_q6_nested =
  [ "LINKAGE SECTION."; "01 SCRIPT-CONTEXT."; "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1)."; "05 SCRIPT-INFO."; "10 NESTED-DATUM.";
    "15 PRIMARY."; "20 AMOUNT PIC 9(4)."; "15 BACKUP.";
    "20 AMOUNT PIC 9(4)." ]

let ws_q6_nested = [ "01 WS-RESULT PIC 9(4) VALUE 0." ]

let datum_q6_nested = "Constr 0 [Constr 0 [I 7], Constr 0 [I 3]]"

(* LINKAGE duplicates stay fully supported (user decision
   2026-10-30b): the nested_fields shape (PRIMARY/BACKUP AMOUNT
   under NESTED-DATUM) dispatches per qualifier at value level. *)
let test_q6_nested _ =
  let source, _ =
    build ~id:"c77-q6-nested" ~ws:ws_q6_nested ~linkage:lk_q6_nested
      ~body:
        [ "IF AMOUNT OF PRIMARY = 7 CONTINUE ELSE REJECT END-IF.";
          "IF AMOUNT OF BACKUP = 3 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-q6-nested" source in
  check_accept_datum ~label:"c77-q6-nested" ~datum:datum_q6_nested uplc

(* ---------- R3: round-3 review cells (C1, C2, C3) ---------- *)

(* Three-level WS fixture: G.A.B.N = 1, H.A.B.N = 2. *)
let ws_3lvl =
  [ "01 G.";
    "05 A.";
    "10 B.";
    "15 N PIC 9 VALUE 1.";
    "01 H.";
    "05 A.";
    "10 B.";
    "15 N PIC 9 VALUE 2.";
    "01 M PIC 9 VALUE 0." ]

(* Reviewer probe shape: LINKAGE G.A.N / H.A.N, unique at two levels
   only with both qualifiers. On the frozen round-2 compiler this
   compiled reading G's N silently. *)
let lk_reviewer =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 G.";
    "20 A.";
    "25 N PIC 9(3).";
    "15 H.";
    "20 A.";
    "25 N PIC 9(3)." ]

let test_r3_reviewer_qual _ =
  check_cbl77 ~label:"c77-r3-reviewer-qual"
    ~message:"N OF A is ambiguous (N OF G, N OF H); qualify it"
    ~ws:[ "01 M PIC 9(4) VALUE 0." ]
    ~linkage:lk_reviewer
    ~body:[ "IF N OF A = 7 ACCEPT ELSE REJECT END-IF." ]
    ~bi:0 ~occ:0 ~refname:"N OF A"

(* C1: non-adjacent ancestors count — B's parent chain holds A and G. *)
let test_r3_ws_ambig_b _ =
  check_cbl77 ~label:"c77-r3-ws-ambig-b"
    ~message:"N OF B is ambiguous (N OF G, N OF H); qualify it"
    ~ws:ws_3lvl ~linkage:lku
    ~body:[ "IF N OF B = 1 ACCEPT ELSE REJECT END-IF." ]
    ~bi:0 ~occ:0 ~refname:"N OF B"

let test_r3_ws_ambig_a _ =
  check_cbl77 ~label:"c77-r3-ws-ambig-a"
    ~message:"N OF A is ambiguous (N OF G, N OF H); qualify it"
    ~ws:ws_3lvl ~linkage:lku
    ~body:[ "IF N OF A = 1 ACCEPT ELSE REJECT END-IF." ]
    ~bi:0 ~occ:0 ~refname:"N OF A"

(* C3: candidates are the SHORTEST unique qualifications — the bare N
   over G.A.N/H.A.N lists N OF G and N OF H, never N OF A OF G. *)
let test_r3_c3_short _ =
  check_cbl77 ~label:"c77-r3-c3-short"
    ~message:"N is ambiguous (N OF G, N OF H); qualify it"
    ~ws:
      [ "01 G.";
        "05 A.";
        "10 N PIC 9 VALUE 1.";
        "01 H.";
        "05 A.";
        "10 N PIC 9 VALUE 2.";
        "01 M PIC 9 VALUE 0." ]
    ~linkage:lku
    ~body:[ "IF N = 1 ACCEPT ELSE REJECT END-IF." ]
    ~bi:0 ~occ:0 ~refname:"N"

(* LINKAGE bare refusal over DATUM groups. *)
let lk_datum_2lvl =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 TX.";
    "10 FILLER PIC X.";
    "05 RDM.";
    "10 FILLER PIC X.";
    "05 SCRIPT-INFO.";
    "10 DATUM.";
    "15 G3.";
    "20 N PIC 9.";
    "15 H3.";
    "20 N PIC 9." ]

let lk_datum_3lvl =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 TX.";
    "10 FILLER PIC X.";
    "05 RDM.";
    "10 FILLER PIC X.";
    "05 SCRIPT-INFO.";
    "10 DATUM.";
    "15 G3.";
    "20 A.";
    "25 N PIC 9.";
    "15 H3.";
    "20 A.";
    "25 N PIC 9." ]

let test_r3_link_ambig _ =
  check_cbl77 ~label:"c77-r3-link-ambig"
    ~message:"N is ambiguous (N OF G3, N OF H3); qualify it"
    ~ws:[ "01 M PIC 9(4) VALUE 0." ]
    ~linkage:lk_datum_2lvl
    ~body:[ "IF N = 7 ACCEPT ELSE REJECT END-IF." ]
    ~bi:0 ~occ:0 ~refname:"N"

(* C2 gap pin (controller note): a top-level REDEFINES alias over a
   duplicated base. The generated base read has no binding for the
   shadowed 01 (only subordinates get <top>_q_ bindings), so the
   reference stays refused — fail-closed at the source statement —
   instead of compiling reading the wrong base. The frozen round-2
   compiler compiles this reading the last base. *)
let test_r3_redefines_gap _ =
  (* The generated base read carries no source span of its own, so the
     fail-closed refusal sits at the enclosing statement's first
     column — pinned here via the statement keyword as the reference
     (col 7), since no source reference is reported. *)
  check_cbl77 ~label:"c77-r3-redefines-gap"
    ~message:"N-BASE is ambiguous (N-BASE, N-BASE OF H); qualify it"
    ~ws:
      [ "01 N-BASE PIC 9 VALUE 5.";
        "01 M-ALIAS REDEFINES N-BASE PIC 9.";
        "01 H.";
        "05 N-BASE PIC 9 VALUE 7." ]
    ~linkage:lku
    ~body:[ "IF M-ALIAS = 5 ACCEPT ELSE REJECT END-IF." ]
    ~bi:0 ~occ:0 ~refname:"IF"

(* Qualified-plus-subscripted on a multiply-declared WS subordinate:
   lane 70 lowers the read over the same bare binding the (bare)
   writes update, so the qualifier selects G.T but the bare name T
   stays ambiguous and the read refuses CBL-77 instead of the old
   BE-CODEGEN. Pinned via the CLI since the refusal surfaces after
   the transform. *)
let test_r3_subscript_gap _ =
  let source, _ =
    build ~id:"c77-r3-subscript-gap"
      ~ws:
        [ "01 G.";
          "05 T PIC 9 OCCURS 3 TIMES VALUE 4.";
          "01 H.";
          "05 T PIC 9 OCCURS 3 TIMES VALUE 5.";
          "01 M PIC 9 VALUE 0.";
          "01 I PIC 9 VALUE 2." ]
      ~linkage:lku
      ~body:[ "IF T OF G (2) = 4 ACCEPT ELSE REJECT END-IF." ]
  in
  register ~label:"c77-r3-subscript-gap" source;
  let exe = require_cli () in
  let status, out = cli_compile exe (Some "1") source in
  assert_bool
    (Printf.sprintf "c77-r3-subscript-gap: expected refusal, got status %d: %s"
       status out)
    (status <> 0);
  assert_bool
    ("c77-r3-subscript-gap: expected CBL-77, got: " ^ out)
    (str_contains out "[CBL-77]")

(* Reviewer 88 probe: SECOND-READY reads the SECOND homonym parent
   (H.N = 2). On the frozen round-2 compiler this refused CBL-77. *)
let ws_88hom =
  [ "01 G.";
    "05 N PIC 9 VALUE 1.";
    "88 FIRST-READY VALUE 1.";
    "01 H.";
    "05 N PIC 9 VALUE 2.";
    "88 SECOND-READY VALUE 2.";
    "01 M PIC 9 VALUE 0.";
    "01 I PIC 9 VALUE 1." ]

let test_r3_reviewer_88 _ =
  let source, _ =
    build ~id:"c77-r3-reviewer-88" ~ws:ws_88hom ~linkage:lku
      ~body:[ "IF SECOND-READY ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r3-reviewer-88" source in
  check_accept_cli ~label:"c77-r3-reviewer-88" uplc

(* C2: the 88 under the FIRST parent in every condition position. *)
let test_r3_88first _ =
  let source, _ =
    build ~id:"c77-r3-88first" ~ws:ws_88hom ~linkage:lku
      ~body:[ "IF FIRST-READY ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r3-88first" source in
  check_accept_cli ~label:"c77-r3-88first" uplc

let test_r3_88not _ =
  let source, _ =
    build ~id:"c77-r3-88not" ~ws:ws_88hom ~linkage:lku
      ~body:[ "IF NOT FIRST-READY REJECT ELSE ACCEPT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r3-88not" source in
  check_accept_cli ~label:"c77-r3-88not" uplc

let test_r3_88not_reject _ =
  let source, _ =
    build ~id:"c77-r3-88not-reject" ~ws:ws_88hom ~linkage:lku
      ~body:[ "IF NOT SECOND-READY ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r3-88not-reject" source in
  check_reject_cli ~label:"c77-r3-88not-reject" uplc

let test_r3_88and _ =
  let source, _ =
    build ~id:"c77-r3-88and" ~ws:ws_88hom ~linkage:lku
      ~body:[ "IF FIRST-READY AND N OF H = 2 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r3-88and" source in
  check_accept_cli ~label:"c77-r3-88and" uplc

let test_r3_88or _ =
  let source, _ =
    build ~id:"c77-r3-88or" ~ws:ws_88hom ~linkage:lku
      ~body:[ "IF NOT FIRST-READY OR SECOND-READY ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r3-88or" source in
  check_accept_cli ~label:"c77-r3-88or" uplc

let test_r3_88eval1 _ =
  let source, _ =
    build ~id:"c77-r3-88eval1" ~ws:ws_88hom ~linkage:lku
      ~body:[ "EVALUATE TRUE WHEN FIRST-READY ACCEPT WHEN OTHER REJECT END-EVALUATE." ]
  in
  let uplc = compile_both ~label:"c77-r3-88eval1" source in
  check_accept_cli ~label:"c77-r3-88eval1" uplc

let test_r3_88eval2 _ =
  let source, _ =
    build ~id:"c77-r3-88eval2" ~ws:ws_88hom ~linkage:lku
      ~body:[ "EVALUATE TRUE WHEN SECOND-READY ACCEPT WHEN OTHER REJECT END-EVALUATE." ]
  in
  let uplc = compile_both ~label:"c77-r3-88eval2" source in
  check_accept_cli ~label:"c77-r3-88eval2" uplc

(* C2 PERFORM UNTIL: the loop exits without iterating exactly when the
   UNTIL 88 reads its own parent — a misread loops (and fails), so a
   passing run proves the identity read at this position. *)
let test_r3_88until_first _ =
  let source, _ =
    build ~id:"c77-r3-88until-first" ~ws:ws_88hom ~linkage:lku
      ~body:
        [ "PERFORM UNTIL FIRST-READY";
          "ADD 1 TO I";
          "END-PERFORM.";
          "IF I = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r3-88until-first" source in
  check_accept_cli ~label:"c77-r3-88until-first" uplc

let test_r3_88until_second _ =
  let source, _ =
    build ~id:"c77-r3-88until-second" ~ws:ws_88hom ~linkage:lku
      ~body:
        [ "PERFORM UNTIL SECOND-READY";
          "ADD 1 TO I";
          "END-PERFORM.";
          "IF I = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r3-88until-second" source in
  check_accept_cli ~label:"c77-r3-88until-second" uplc

(* C2 top-level parent: a 01 item has no <top>_q_ binding, so the
   identity read falls back to the bare path (same term as before
   C2) instead of referencing a free variable. Guards the
   r7-m1-unknown regression (BE-CPS-WF free N_q_N). *)
let test_r3_88toplevel _ =
  let source, _ =
    build ~id:"c77-r3-88toplevel"
      ~ws:[ "01 N VALUE 1."; "88 MATCHED VALUE \"a\"."; "01 M PIC 9 VALUE 0." ]
      ~linkage:lku
      ~body:[ "IF MATCHED ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r3-88toplevel" source in
  check_reject_cli ~label:"c77-r3-88toplevel" uplc

(* D1 regression pin (lane 39 round 4): a singly-declared 88 parent
   (FLAG is the only such declaration) keeps the pre-round-3 term —
   the SET writes the same binding the IF reads, so -O1 constant
   propagation folds the SET value into the comparison (the -O1 UPLC
   is byte-identical to the round-3 base output, pinned by digest).
   Reintroducing the round-3 identity read for a single-declaration
   parent breaks the pin (the SET lands in a dead FLAG_q_FLAG binding
   and the IF compares the empty initial value) and flips the value
   check to REJECT. *)
(* Lane 48 re-pin: the Spending preamble's TxOutRef payload check
   (Constr 0 [txid bytes; index], exact) adds gate terms around the
   unchanged CBL-77 single-parent body. The comparison stays: the same
   source pins the exact -O1 term and the same datum accepts.
   Lane 57 re-pin: the Constr-kind probe dominated by the outer
   require_ledger_kind is removed (-5 flat bytes, measured); the same
   datum still accepts (check_accept_cli below). *)
(* Lane 95 r2 N2: datum-ignoring spending programs carry the
   list-case-first Maybe dispatch (was the tag-first dispatch);
   the program is unchanged and still ACCEPTs (checked below).
   Lane 95 r3 B1: the dispatch is the TLet-unit shape (was the
   join-continuation shape); the program is unchanged and still
   ACCEPTs (checked below). *)
let r4_singleparent_golden = "b78506a9aed7f0981c34d5518b84f9a1"

let test_r4_singleparent_term _ =
  let source, _ =
    build ~id:"c77-r4-singleparent"
      ~ws:[ "01 FLAG PIC X."; "88 IS-Y VALUE \"Y\"." ]
      ~linkage:lku
      ~body:
        [ "SET IS-Y TO TRUE."; "IF IS-Y ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r4-singleparent" source in
  (* Historical byte-pin replay only: the single-use continuation
     move (lane 86) changed -O1 bytes after the golden above was
     recorded, so the digest comparison replays through the CLI with
     that move disabled (scoped to this child process). The normal
     unswitched compile above/below stays the production check. *)
  let exe = require_cli () in
  let st_hist, hist_uplc =
    cli_compile ~cont_move_disable:true exe (Some "1") source
  in
  assert_equal
    ~msg:
      (Printf.sprintf
         "c77-r4-singleparent historical replay status (expected 0, got %d): %s"
         st_hist hist_uplc)
    0 st_hist;
  Ref_exe.check_replay_flat uplc hist_uplc;
  assert_equal ~msg:"c77-r4-singleparent -O1 term pin"
    ~printer:(fun x -> x)
    r4_singleparent_golden
    (Digest.to_hex (Digest.string hist_uplc));
  check_accept_cli ~label:"c77-r4-singleparent" uplc

(* C2 SET: with G.N = 0, SET FIRST-READY writes the FIRST parent
   (observable 0 -> 1) and leaves the second parent alone. *)
let ws_88set0 =
  [ "01 G.";
    "05 N PIC 9 VALUE 0.";
    "88 FIRST-READY VALUE 1.";
    "01 H.";
    "05 N PIC 9 VALUE 2.";
    "88 SECOND-READY VALUE 2.";
    "01 M PIC 9 VALUE 0." ]

let test_r3_88set_first _ =
  let source, _ =
    build ~id:"c77-r3-88set-first" ~ws:ws_88set0 ~linkage:lku
      ~body:
        [ "SET FIRST-READY TO TRUE.";
          "IF N OF G = 1 IF N OF H = 2 ACCEPT ELSE REJECT END-IF ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r3-88set-first" source in
  check_accept_cli ~label:"c77-r3-88set-first" uplc

(* SET SECOND-READY writes the second parent (already 2: the fix is
   the compilation itself — the round-2 compiler refused CBL-77) and
   disturbs nothing. *)
let test_r3_88set_second _ =
  let source, _ =
    build ~id:"c77-r3-88set-second" ~ws:ws_88hom ~linkage:lku
      ~body:
        [ "SET SECOND-READY TO TRUE.";
          "IF N OF H = 2 IF N OF G = 1 ACCEPT ELSE REJECT END-IF ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r3-88set-second" source in
  check_accept_cli ~label:"c77-r3-88set-second" uplc

(* C1 WS value cells: N OF A OF G is unique at three levels; N OF G
   skips the middle level (non-adjacent ancestors). *)
let test_r3_q3_nofaofg _ =
  let source, _ =
    build ~id:"c77-r3-q3-nofaofg" ~ws:ws_3lvl ~linkage:lku
      ~body:[ "IF N OF A OF G = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r3-q3-nofaofg" source in
  check_accept_cli ~label:"c77-r3-q3-nofaofg" uplc

let test_r3_q3_nofg _ =
  let source, _ =
    build ~id:"c77-r3-q3-nofg" ~ws:ws_3lvl ~linkage:lku
      ~body:[ "IF N OF G = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r3-q3-nofg" source in
  check_accept_cli ~label:"c77-r3-q3-nofg" uplc

(* C4 twin for the round-3 r-qual-still re-pin: the fully qualified
   reference is unique (no CBL-77). Round 4 pinned fault parity here:
   the lowering's top-binding narrowing could not select the middle
   level when the top held several N's, faulting exactly like BASE.
   Round-5 E1 per-declaration resolution closes the gap — HEAD reads
   G.T.N (= 1) and ACCEPTs while BASE still faults. The cell now pins
   the value (stronger than the old fault parity); the base pin stays
   BCompiles. *)
(* User decision 2026-10-30b: the twin program declares N twice
   in G — G1(a) refuses at the declaration (was: value cell
   accepting 1). *)
let test_r3_qual_still_twin _ =
  check_cbl77_decl ~label:"c77-r3-qual-still-twin"
    ~message:"N is declared twice in record G (N OF T, N OF U); rename one"
    ~ws:ws_qamb ~linkage:lku
    ~body:[ "IF N OF T OF G = 1 ACCEPT ELSE REJECT END-IF." ]
    ~dline:13 ~dcol:3

(* ---------- R5: round-5 E1-E5 + reviewer (r2) inputs ---------- *)

(* E1 alias fixture: G.N REDEFINES B (VALUE 1), H.N = 2. *)
let ws_alias =
  [ "01 G.";
    "05 B PIC 9 VALUE 1.";
    "05 N REDEFINES B PIC 9.";
    "88 FIRST-READY VALUE 1.";
    "01 H.";
    "05 N PIC 9 VALUE 2.";
    "01 M PIC 9 VALUE 0." ]

let ws_alias2 =
  [ "01 G.";
    "05 B PIC 9 VALUE 1.";
    "05 N REDEFINES B PIC 9.";
    "88 FIRST-READY VALUE 1.";
    "01 H.";
    "05 N PIC 9 VALUE 2.";
    "88 SECOND-READY VALUE 2.";
    "01 M PIC 9 VALUE 0." ]

(* E1 same-top fixture: G.A.N = 1, G.B.N = 2 (reviewer critical.py). *)
let ws_st =
  [ "01 G.";
    "05 A.";
    "10 N PIC 9 VALUE 1.";
    "88 FIRST-READY VALUE 1.";
    "05 B.";
    "10 N PIC 9 VALUE 2.";
    "88 SECOND-READY VALUE 2.";
    "01 M PIC 9 VALUE 0.";
    "01 I PIC 9 VALUE 1." ]

let ws_stn =
  [ "01 G.";
    "05 A.";
    "10 N PIC 9 VALUE 1.";
    "88 FIRST-READY VALUE 1.";
    "05 B.";
    "10 N PIC 9 VALUE 2.";
    "88 SECOND-READY VALUE 2.";
    "01 M PIC 9 VALUE 0." ]

(* Reviewer critical.py top-88: duplicate top-level 01s with 88s. *)
let ws_top88 =
  [ "01 N PIC 9 VALUE 1.";
    "88 FIRST-READY VALUE 1.";
    "01 N PIC 9 VALUE 2.";
    "88 SECOND-READY VALUE 2.";
    "01 M PIC 9 VALUE 0." ]

(* E1 nested direct alias: G.MID.N REDEFINES G.MID.B, H.N = 2. *)
let ws_deep =
  [ "01 G.";
    "05 MID.";
    "10 B PIC 9 VALUE 1.";
    "10 N REDEFINES B PIC 9.";
    "01 H.";
    "05 N PIC 9 VALUE 2.";
    "01 M PIC 9 VALUE 0." ]

let ws_deepset =
  [ "01 G.";
    "05 MID.";
    "10 B PIC 9 VALUE 0.";
    "10 N REDEFINES B PIC 9.";
    "88 N-IS-ONE VALUE 1.";
    "01 M PIC 9 VALUE 0." ]

(* E1 group-REDEFINES fixture (reviewer final_probes.py). *)
let ws_gr =
  [ "01 RAW PIC 9(2) VALUE 12.";
    "01 G REDEFINES RAW.";
    "05 A.";
    "10 N PIC 9.";
    "01 H.";
    "05 A.";
    "10 N PIC 9 VALUE 2.";
    "01 M PIC 9 VALUE 0." ]

(* E1 mixed kinds (reviewer expanded.py same-top-mixed). *)
let ws_mix =
  [ "01 G.";
    "05 A.";
    "10 N PIC S9(3) VALUE -5.";
    "05 B.";
    "10 N PIC X(3) VALUE \"ABC\".";
    "01 M PIC 9(4) VALUE 0." ]

(* E1 three levels with 88s under each leaf. *)
let ws_3lvl =
  [ "01 G.";
    "05 A.";
    "10 B.";
    "15 N PIC 9 VALUE 0.";
    "88 RDY VALUE 1.";
    "01 H.";
    "05 A.";
    "10 B.";
    "15 N PIC 9 VALUE 2.";
    "88 RDY2 VALUE 2.";
    "01 M PIC 9 VALUE 0." ]

(* E4 fixture (reviewer expanded.py message cells). *)
let ws_e4 =
  [ "01 G.";
    "05 A.";
    "10 N PIC 9 VALUE 1.";
    "05 B.";
    "10 N PIC 9 VALUE 2.";
    "01 H.";
    "05 A.";
    "10 N PIC 9 VALUE 3.";
    "01 M PIC 9 VALUE 0." ]

(* E1 ambiguous base: twin B declarations under one parent. *)
let ws_ambb =
  [ "01 G.";
    "05 A.";
    "10 B PIC 9 VALUE 1.";
    "10 B PIC 9 VALUE 2.";
    "10 N REDEFINES B PIC 9.";
    "01 H.";
    "05 N PIC 9 VALUE 9.";
    "01 M PIC 9 VALUE 0." ]

(* Reviewer edge_more.py map-binder-value. *)
let ws_map =
  [ "01 G.";
    "05 K PIC 9 VALUE 1.";
    "05 V PIC 9 VALUE 1.";
    "01 H.";
    "05 K PIC 9 VALUE 2.";
    "05 V PIC 9 VALUE 2.";
    "01 TOTAL PIC 9(4) VALUE 0." ]

let lk_map =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 M MAP-OF INTEGER TO INTEGER." ]

let datum_map = "Constr 0 [Map [(I 7, I 9)]]"

(* E2 LINKAGE fixtures: H.N PIC X(3), G.N PIC S9(3). *)
let lk_link =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 H.";
    "20 N PIC X(3).";
    "15 G.";
    "20 N PIC S9(3)." ]

let datum_link = "Constr 0 [Constr 0 [B #414243], Constr 0 [I -5]]"

(* E2 CALL fixture: G2.N (S9) first so the bare lookup finds the
   integer twin; the qualified X twin must still unwrap bytestring. *)
let ws_linkm2 = [ "01 DIGEST PIC X(64) VALUE 0." ]

let lk_link2 =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 G2.";
    "20 N PIC S9(3).";
    "15 H2.";
    "20 N PIC X(3)." ]

let datum_link2 = "Constr 0 [Constr 0 [I -5], Constr 0 [B #414243]]"

let ws_linkm = [ "01 M PIC S9(4) VALUE 0." ]

(* E3 fixture (reviewer expanded.py replacement-selector). *)
let ws_repl =
  [ "01 G."; "05 N PIC 9 VALUE 1."; "01 H."; "05 N PIC 9 VALUE 2." ]

(* Reviewer edge_more.py replacement-selector-value: the outputs list
   carries the post-replacement datum, so the ASSERT evaluates. *)
let tx_repl =
  "Constr 0 [List [], List [], List [Constr 0 [Constr 0 [], Map [], \
   Constr 2 [Constr 0 [I 7]], Constr 1 []]], I 0, Map [], List [], \
   Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 \
   [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B \
   #00], Map [], List [], Constr 1 [], I 0]"

let check_accept_txinfo ~label ~tx ~datum uplc =
  require_pluc ();
  let arg_path = arg_of_datum ~tx datum in
  Fun.protect
    ~finally:(fun () -> try Sys.remove arg_path with Sys_error _ -> ())
    (fun () ->
      let uplc_path = Filename.temp_file "cbl77_" ".uplc" in
      Fun.protect
        ~finally:(fun () ->
          try Sys.remove uplc_path with Sys_error _ -> ())
        (fun () ->
          let oc = open_out_bin uplc_path in
          Fun.protect
            ~finally:(fun () -> close_out_noerr oc)
            (fun () -> output_string oc uplc);
          let status, out = pluc_eval_file uplc_path arg_path in
          assert_equal ~msg:(label ^ " pluc ACCEPT out=" ^ out) 0 status))

let check_reject_txinfo ~label ~tx ~datum uplc =
  require_pluc ();
  let arg_path = arg_of_datum ~tx datum in
  Fun.protect
    ~finally:(fun () -> try Sys.remove arg_path with Sys_error _ -> ())
    (fun () ->
      let uplc_path = Filename.temp_file "cbl77_" ".uplc" in
      Fun.protect
        ~finally:(fun () ->
          try Sys.remove uplc_path with Sys_error _ -> ())
        (fun () ->
          let oc = open_out_bin uplc_path in
          Fun.protect
            ~finally:(fun () -> close_out_noerr oc)
            (fun () -> output_string oc uplc);
          let status, out = pluc_eval_file uplc_path arg_path in
          assert_bool
            (Printf.sprintf "%s: expected REJECT (nonzero), got %d out %s"
               label status out)
            (status <> 0)))

(* C1 LINKAGE value cells at two and three levels (DATUM decode:
   G3.N = 7, H3.N = 8; G3.A.N = 7, H3.A.N = 8). *)
let test_r3_q3_link2g _ =
  let source, _ =
    build ~id:"c77-r3-q3-link2g" ~ws:[ "01 M PIC 9(4) VALUE 0." ]
      ~linkage:lk_datum_2lvl
      ~body:[ "IF N OF G3 = 7 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r3-q3-link2g" source in
  check_accept_datum ~label:"c77-r3-q3-link2g" ~datum:datum78 uplc

let test_r3_q3_link2h _ =
  let source, _ =
    build ~id:"c77-r3-q3-link2h" ~ws:[ "01 M PIC 9(4) VALUE 0." ]
      ~linkage:lk_datum_2lvl
      ~body:[ "IF N OF H3 = 8 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r3-q3-link2h" source in
  check_accept_datum ~label:"c77-r3-q3-link2h" ~datum:datum78 uplc

let test_r3_q3_link3 _ =
  let source, _ =
    build ~id:"c77-r3-q3-link3" ~ws:[ "01 M PIC 9(4) VALUE 0." ]
      ~linkage:lk_datum_3lvl
      ~body:[ "IF N OF A OF G3 = 7 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r3-q3-link3" source in
  check_accept_datum ~label:"c77-r3-q3-link3" ~datum:datum3lvl uplc

(* ---------- R5 cells ---------- *)

(* E1: a qualified REDEFINES-alias read denotes the base (G.B = 1). *)
(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: value cell reading the base (1)). *)
let test_r5_alias_qual _ =
  check_cbl77_decl ~label:"c77-r5-alias-qual"
    ~message:"N is also declared as a REDEFINES item (N OF G); rename one"
    ~ws:ws_alias ~linkage:lku
      ~body:[ "IF N OF G = 1 ACCEPT ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

(* Negative control: G holds 1, so N OF G = 2 is false. *)
(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: negative control (was: value REJECT)). *)
let test_r5_alias_qual_neg _ =
  check_cbl77_decl ~label:"c77-r5-alias-qual-neg"
    ~message:"N is also declared as a REDEFINES item (N OF G); rename one"
    ~ws:ws_alias ~linkage:lku
      ~body:[ "IF N OF G = 2 ACCEPT ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

(* E1: the 88 over the alias observes the base (B = 1). *)
(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: value cell observing the base (1)). *)
let test_r5_alias_88 _ =
  check_cbl77_decl ~label:"c77-r5-alias-88"
    ~message:"N is also declared as a REDEFINES item (N OF G); rename one"
    ~ws:ws_alias ~linkage:lku
      ~body:[ "IF FIRST-READY ACCEPT ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

(* E1 C2 write half over an alias: SET FIRST-READY writes G's base,
   and H's plain twin is undisturbed. *)
(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: value cell SET over the alias). *)
let test_r5_alias_set_first _ =
  check_cbl77_decl ~label:"c77-r5-alias-set-first"
    ~message:"N is also declared as a REDEFINES item (N OF G); rename one"
    ~ws:ws_alias ~linkage:lku
      ~body:
        [ "SET FIRST-READY TO TRUE.";
          "IF N OF G = 1 IF N OF H = 2 ACCEPT ELSE REJECT END-IF ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: value cell SET over the alias). *)
let test_r5_alias_set_second _ =
  check_cbl77_decl ~label:"c77-r5-alias-set-second"
    ~message:"N is also declared as a REDEFINES item (N OF G); rename one"
    ~ws:ws_alias2 ~linkage:lku
      ~body:
        [ "SET SECOND-READY TO TRUE.";
          "IF N OF H = 2 IF N OF G = 1 ACCEPT ELSE REJECT END-IF ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

(* E1 same-top twins: reviewer critical.py flagship (88 over G.A.N). *)
(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: value cell over same-top 88s). *)
let test_r5_sametop_88 _ =
  check_cbl77_decl ~label:"c77-r5-sametop-88"
    ~message:"N is declared twice in record G (N OF A, N OF B); rename one"
    ~ws:ws_st ~linkage:lku
      ~body:[ "IF FIRST-READY ACCEPT ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

(* E1 same-top qualified read (reviewer same-top-qualified). *)
(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: value cell reading N OF A (1)). *)
let test_r5_sametop_qual _ =
  check_cbl77_decl ~label:"c77-r5-sametop-qual"
    ~message:"N is declared twice in record G (N OF A, N OF B); rename one"
    ~ws:ws_stn ~linkage:lku
      ~body:[ "IF N OF A = 1 ACCEPT ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

(* Negative controls (reviewer qual-wrong, qmulti-wrong). *)
(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: negative control (was: value REJECT)). *)
let test_r5_sametop_neg _ =
  check_cbl77_decl ~label:"c77-r5-sametop-neg"
    ~message:"N is declared twice in record G (N OF A, N OF B); rename one"
    ~ws:ws_stn ~linkage:lku
      ~body:[ "IF N OF A = 2 ACCEPT ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: negative control (was: value REJECT)). *)
let test_r5_sametop_qmulti_neg _ =
  check_cbl77_decl ~label:"c77-r5-sametop-qmulti-neg"
    ~message:"N is declared twice in record G (N OF A, N OF B); rename one"
    ~ws:ws_stn ~linkage:lku
      ~body:[ "IF N OF A OF G = 2 ACCEPT ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

(* Reviewer expanded.py boolean shapes over same-top 88s. *)
(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: boolean-shape value cell). *)
let test_r5_sametop_88not _ =
  check_cbl77_decl ~label:"c77-r5-sametop-88not"
    ~message:"N is declared twice in record G (N OF A, N OF B); rename one"
    ~ws:ws_st ~linkage:lku
      ~body:[ "IF NOT FIRST-READY REJECT ELSE ACCEPT END-IF." ]
    ~dline:14 ~dcol:3

(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: boolean-shape value cell). *)
let test_r5_sametop_88and _ =
  check_cbl77_decl ~label:"c77-r5-sametop-88and"
    ~message:"N is declared twice in record G (N OF A, N OF B); rename one"
    ~ws:ws_st ~linkage:lku
      ~body:[ "IF FIRST-READY AND SECOND-READY ACCEPT ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: boolean-shape value cell). *)
let test_r5_sametop_88or _ =
  check_cbl77_decl ~label:"c77-r5-sametop-88or"
    ~message:"N is declared twice in record G (N OF A, N OF B); rename one"
    ~ws:ws_st ~linkage:lku
      ~body:[ "IF FIRST-READY OR FALSE ACCEPT ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: boolean-shape value cell). *)
let test_r5_sametop_88eval _ =
  check_cbl77_decl ~label:"c77-r5-sametop-88eval"
    ~message:"N is declared twice in record G (N OF A, N OF B); rename one"
    ~ws:ws_st ~linkage:lku
      ~body:
        [ "EVALUATE TRUE WHEN FIRST-READY ACCEPT WHEN OTHER REJECT END-EVALUATE." ]
    ~dline:14 ~dcol:3

(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: boolean-shape value cell). *)
let test_r5_sametop_88until _ =
  check_cbl77_decl ~label:"c77-r5-sametop-88until"
    ~message:"N is declared twice in record G (N OF A, N OF B); rename one"
    ~ws:ws_st ~linkage:lku
      ~body:
        [ "PERFORM UNTIL FIRST-READY REJECT END-PERFORM."; "ACCEPT." ]
    ~dline:14 ~dcol:3

(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: boolean-shape value cell). *)
let test_r5_sametop_88set _ =
  check_cbl77_decl ~label:"c77-r5-sametop-88set"
    ~message:"N is declared twice in record G (N OF A, N OF B); rename one"
    ~ws:ws_st ~linkage:lku
      ~body:
        [ "SET FIRST-READY TO TRUE.";
          "IF SECOND-READY ACCEPT ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

(* E1 same-top SET twins (P-SET1/P-SET2 shapes). *)
(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: value cell SET over same-top twins). *)
let test_r5_sametop_set_first _ =
  check_cbl77_decl ~label:"c77-r5-sametop-set-first"
    ~message:"N is declared twice in record G (N OF A, N OF B); rename one"
    ~ws:ws_stn ~linkage:lku
      ~body:
        [ "SET FIRST-READY TO TRUE.";
          "IF N OF A = 1 IF N OF B = 2 ACCEPT ELSE REJECT END-IF ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: value cell SET over same-top twins). *)
let test_r5_sametop_set_second _ =
  check_cbl77_decl ~label:"c77-r5-sametop-set-second"
    ~message:"N is declared twice in record G (N OF A, N OF B); rename one"
    ~ws:ws_stn ~linkage:lku
      ~body:
        [ "SET SECOND-READY TO TRUE.";
          "IF N OF B = 2 IF N OF A = 1 ACCEPT ELSE REJECT END-IF ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

(* Reviewer critical.py top-88: duplicate top-level 01s with 88s. *)
(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: value cell over duplicate top-level 01s). *)
let test_r5_top_88 _ =
  check_cbl77_decl ~label:"c77-r5-top-88"
    ~message:"N is declared twice in record N (N (WORKING-STORAGE, declared 2 times)); rename one"
    ~ws:ws_top88 ~linkage:lku
      ~body:[ "IF FIRST-READY ACCEPT ELSE REJECT END-IF." ]
    ~dline:11 ~dcol:3

(* E1 nested direct alias: N OF MID OF G reads G.MID.B (= 1). *)
(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: value cell reading the nested alias (1)). *)
let test_r5_deep_alias _ =
  check_cbl77_decl ~label:"c77-r5-deep-alias"
    ~message:"N is also declared as a REDEFINES item (N OF MID); rename one"
    ~ws:ws_deep ~linkage:lku
      ~body:[ "IF N OF MID OF G = 1 ACCEPT ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

let test_r5_deep_alias_set _ =
  let source, _ =
    build ~id:"c77-r5-deep-alias-set" ~ws:ws_deepset ~linkage:lku
      ~body:
        [ "SET N-IS-ONE TO TRUE.";
          "IF N OF MID OF G = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r5-deep-alias-set" source in
  check_accept_cli ~label:"c77-r5-deep-alias-set" uplc

(* E1 group-REDEFINES leaf: N OF A OF G is RAW's first digit (= 1). *)
(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: value cell reading the leaf (1)). *)
let test_r5_groupredef_leaf _ =
  check_cbl77_decl ~label:"c77-r5-groupredef-leaf"
    ~message:"A is also declared as a group-REDEFINES item (A OF G); rename one"
    ~ws:ws_gr ~linkage:lku
      ~body:[ "IF N OF A OF G = 1 ACCEPT ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

(* Negative control: the leaf is 1, not 0. *)
(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: negative control (was: value REJECT)). *)
let test_r5_groupredef_zero _ =
  check_cbl77_decl ~label:"c77-r5-groupredef-zero"
    ~message:"A is also declared as a group-REDEFINES item (A OF G); rename one"
    ~ws:ws_gr ~linkage:lku
      ~body:[ "IF N OF A OF G = 0 ACCEPT ELSE REJECT END-IF." ]
    ~dline:14 ~dcol:3

(* E1 mixed kinds (reviewer same-top-mixed): S9 twin reads -5. *)
(* User decision 2026-10-30b: this fixture declares a WS name
   twice in one record (or with an alias/leaf) — G1 refuses at
   the second declaration (was: value cell reading the S9 twin (-5)). *)
let test_r5_sametop_mixed _ =
  check_cbl77_decl ~label:"c77-r5-sametop-mixed"
    ~message:"N is declared twice in record G (N OF A, N OF B); rename one"
    ~ws:ws_mix ~linkage:lku
      ~body:[ "IF N OF A = -5 ACCEPT ELSE REJECT END-IF." ]
    ~dline:13 ~dcol:3

(* E1 three levels with 88s: SET RDY writes G.A.B.N, H untouched. *)
let test_r5_3lvl_set _ =
  let source, _ =
    build ~id:"c77-r5-3lvl-set" ~ws:ws_3lvl ~linkage:lku
      ~body:
        [ "SET RDY TO TRUE.";
          "IF N OF A OF G = 1 IF N OF A OF H = 2 ACCEPT ELSE REJECT END-IF ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r5-3lvl-set" source in
  check_accept_cli ~label:"c77-r5-3lvl-set" uplc

(* Reviewer edge_more.py map-binder-value: map iteration over
   duplicate WS K/V names sums the single entry (7 + 9 = 16). *)
let test_r5_map_binder _ =
  let source, _ =
    build ~id:"c77-r5-map-binder" ~ws:ws_map ~linkage:lk_map
      ~body:
        [ "PERFORM VARYING K, V IN M COMPUTE TOTAL = K + V END-PERFORM.";
          "IF TOTAL = 16 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r5-map-binder" source in
  check_accept_datum ~label:"c77-r5-map-binder" ~datum:datum_map uplc

(* E1 fail-closed: the REDEFINES base itself is ambiguous (twin B
   declarations under A), so the alias read is a located CBL-77. *)
(* User decision 2026-10-30b: the two B declarations are
   indistinguishable twins in one record — G1(a) refuses at the
   second declaration (was: identical-candidate reference
   refusal). *)
let test_r5_ambig_base _ =
  check_cbl77_decl ~label:"c77-r5-ambig-base"
    ~message:
      "B is declared twice in record G (B OF A OF G (WORKING-STORAGE, \
       declared 2 times)); rename one"
    ~ws:ws_ambb ~linkage:lku
    ~body:[ "IF N OF A = 1 ACCEPT ELSE REJECT END-IF." ]
    ~dline:12 ~dcol:3

(* E2 (blocker 3): LINKAGE H.N X(3)/G.N S9(3); MOVE N OF G unwraps by
   G.N (S9, -5), not by bare N (which finds H.N X(3)). *)
let test_r5_link_move _ =
  let source, _ =
    build ~id:"c77-r5-link-move" ~ws:ws_linkm ~linkage:lk_link
      ~body:
        [ "MOVE N OF G TO M."; "IF M = -5 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r5-link-move" source in
  check_accept_datum ~label:"c77-r5-link-move" ~datum:datum_link uplc

(* E2 CALL USING: the qualified X twin unwraps bytestring even though
   the bare lookup finds the S9 twin first (success vs fault). *)
let test_r5_link_call _ =
  let source, _ =
    build ~id:"c77-r5-link-call" ~ws:ws_linkm2 ~linkage:lk_link2
      ~body:
        [ "CALL \"sha256\" USING N OF H2 RETURNING DIGEST."; "ACCEPT." ]
  in
  let uplc = compile_both ~label:"c77-r5-link-call" source in
  check_accept_datum ~label:"c77-r5-link-call" ~datum:datum_link2 uplc

(* E2 FUNCTION twin (reviewer function-qualified-linkage). *)
let test_r5_link_func _ =
  let source, _ =
    build ~id:"c77-r5-link-func" ~ws:ws_linkm ~linkage:lk_link
      ~body:[ "IF FUNCTION ADD-INTEGER(N OF G, 6) = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r5-link-func" source in
  check_accept_datum ~label:"c77-r5-link-func" ~datum:datum_link uplc

(* G3.5: three-part LINKAGE sources dispatch through the shared
   resolution like the single-qualifier forms: N OF G OF INPUT-DATA
   unwraps by G.N S9 (not the bare first-match twin). *)
let test_q6_link3_move _ =
  let source, _ =
    build ~id:"c77-q6-link3-move" ~ws:ws_linkm ~linkage:lk_link
      ~body:
        [ "MOVE N OF G OF INPUT-DATA TO M.";
          "IF M = -5 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-q6-link3-move" source in
  check_accept_datum ~label:"c77-q6-link3-move" ~datum:datum_link uplc

(* G3.5 CALL counterpart: N OF H2 OF INPUT-DATA unwraps bytestring
   for the sha256 builtin. *)
let test_q6_link3_call _ =
  let source, _ =
    build ~id:"c77-q6-link3-call" ~ws:ws_linkm2 ~linkage:lk_link2
      ~body:
        [ "CALL \"sha256\" USING N OF H2 OF INPUT-DATA RETURNING DIGEST.";
          "ACCEPT." ]
  in
  let uplc = compile_both ~label:"c77-q6-link3-call" source in
  check_accept_datum ~label:"c77-q6-link3-call" ~datum:datum_link2 uplc

(* E3 (blocker 4): the REPLACING selector is scoped to FROM G — N
   selects G.N (= 1, replaced by 7), not a global bare read. *)
let test_r5_repl_selector _ =
  let source, _ =
    build ~id:"c77-r5-repl-selector" ~ws:ws_repl ~linkage:lku
      ~body:
        [ "ASSERT OUTPUT 0 HAS-DATUM FROM G REPLACING N BY 7."; "ACCEPT." ]
  in
  let uplc = compile_both ~label:"c77-r5-repl-selector" source in
  check_accept_txinfo ~label:"c77-r5-repl-selector" ~tx:tx_repl
    ~datum:"Constr 0 [Constr 0 [I 0]]" uplc

(* Negative control: replacing by 8 does not match the 7-datum. *)
let test_r5_repl_selector_neg _ =
  let source, _ =
    build ~id:"c77-r5-repl-selector-neg" ~ws:ws_repl ~linkage:lku
      ~body:
        [ "ASSERT OUTPUT 0 HAS-DATUM FROM G REPLACING N BY 8."; "ACCEPT." ]
  in
  let uplc = compile_both ~label:"c77-r5-repl-selector-neg" source in
  check_reject_txinfo ~label:"c77-r5-repl-selector-neg" ~tx:tx_repl
    ~datum:"Constr 0 [Constr 0 [I 0]]" uplc

(* E4: suggestions are unique among ALL declarations; each suggestion
   itself compiles to the G twin it names. *)
(* User decision 2026-10-30b: N is declared in G twice (A.N, B.N)
   with an H.A.N twin — G1(a) refuses at the second declaration, so
   the qualified-accept sub-cases no longer compile (were: reference
   refusal plus two value cells). *)
let test_r5_ambig_suggest _ =
  check_cbl77_decl ~label:"c77-r5-ambig-suggest"
    ~message:"N is declared twice in record G (N OF A OF G, N OF B); rename one"
    ~ws:ws_e4 ~linkage:lku
    ~body:[ "IF N OF G = 2 ACCEPT ELSE REJECT END-IF." ]
    ~dline:13 ~dcol:3

(* ---------- R7: independent-review r4 blockers H1-H4 ---------- *)

(* H1: the same-record rule is checked inside EVERY 01/77 record
   independently — the reviewer's third-record shape (G.N, H.N,
   J.A.N, J.B.N) refuses at the second declaration within J,
   regardless of the single declarations in G and H. *)
let test_r7_h1_third _ =
  check_cbl77_decl ~label:"c77-r7-h1-third"
    ~message:"N is declared twice in record J (N OF A, N OF B); rename one"
    ~ws:
      [ "01 G."; "05 N PIC 9 VALUE 1."; "01 H."; "05 N PIC 9 VALUE 2.";
        "01 J."; "05 A."; "10 N PIC 9 VALUE 3."; "05 B.";
        "10 N PIC 9 VALUE 4." ]
    ~linkage:lku
    ~body:[ "GOBACK RETURNING N OF A OF J." ]
    ~dline:17 ~dcol:3

(* H1: the pair in the FIRST of three records refuses at its second
   declaration within that record, regardless of later singles. *)
let test_r7_h1_first _ =
  check_cbl77_decl ~label:"c77-r7-h1-first"
    ~message:"N is declared twice in record G (N OF A, N OF B); rename one"
    ~ws:
      [ "01 G."; "05 A."; "10 N PIC 9 VALUE 3."; "05 B.";
        "10 N PIC 9 VALUE 4."; "01 H."; "05 N PIC 9 VALUE 2."; "01 J.";
        "05 N PIC 9 VALUE 1." ]
    ~linkage:lku
    ~body:[ "GOBACK RETURNING N OF H." ]
    ~dline:13 ~dcol:3

(* H1: the pair in the MIDDLE of three records refuses at its second
   declaration within that record. *)
let test_r7_h1_middle _ =
  check_cbl77_decl ~label:"c77-r7-h1-middle"
    ~message:"N is declared twice in record H (N OF A, N OF B); rename one"
    ~ws:
      [ "01 G."; "05 N PIC 9 VALUE 1."; "01 H."; "05 A.";
        "10 N PIC 9 VALUE 3."; "05 B."; "10 N PIC 9 VALUE 4."; "01 J.";
        "05 N PIC 9 VALUE 2." ]
    ~linkage:lku
    ~body:[ "GOBACK RETURNING N OF J." ]
    ~dline:15 ~dcol:3

(* H1: the nested pair (depth 3: 15-level items) in the last of
   three records refuses at its second declaration within J. *)
let test_r7_h1_depth3 _ =
  check_cbl77_decl ~label:"c77-r7-h1-depth3"
    ~message:"N is declared twice in record J (N OF X, N OF Y); rename one"
    ~ws:
      [ "01 G."; "05 N PIC 9 VALUE 1."; "01 H."; "05 N PIC 9 VALUE 2.";
        "01 J."; "05 A."; "10 X."; "15 N PIC 9 VALUE 3."; "05 B."; "10 Y.";
        "15 N PIC 9 VALUE 4." ]
    ~linkage:lku
    ~body:[ "GOBACK RETURNING N OF G." ]
    ~dline:19 ~dcol:3

(* H1: the nested pair (depth 4: 20-level items) in the last of
   three records refuses at its second declaration within J. *)
let test_r7_h1_depth4 _ =
  check_cbl77_decl ~label:"c77-r7-h1-depth4"
    ~message:"N is declared twice in record J (N OF P, N OF Q); rename one"
    ~ws:
      [ "01 G."; "05 N PIC 9 VALUE 1."; "01 H."; "05 N PIC 9 VALUE 2.";
        "01 J."; "05 A."; "10 X."; "15 P."; "20 N PIC 9 VALUE 3."; "05 B.";
        "10 Y."; "15 Q."; "20 N PIC 9 VALUE 4." ]
    ~linkage:lku
    ~body:[ "GOBACK RETURNING N OF G." ]
    ~dline:21 ~dcol:3

let ws_r7_corr_class =
  [ "01 G."; "05 A."; "10 N PIC X(3) VALUE \"ABC\"."; "01 H."; "05 B.";
    "10 N PIC 9(3) VALUE 42."; "01 OUT PIC X(3)." ]

(* H2: MOVE CORRESPONDING pairs by name AND relative path — G.A.N
   (alphanumeric) and H.B.N (numeric) are not corresponding, so the
   move copies nothing and must not touch H.N's Int proof: the
   STRING hook stays Int and the program returns "042". *)
let test_r7_h2_corr_class _ =
  let source, _ =
    build ~id:"c77-r7-h2-corr-class" ~ws:ws_r7_corr_class ~linkage:lku
      ~body:
        [ "MOVE CORRESPONDING G TO H.";
          "STRING N OF B OF H DELIMITED BY SIZE INTO OUT END-STRING.";
          "IF OUT = \"042\" ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r7-h2-corr-class" source in
  check_accept_cli ~label:"c77-r7-h2-corr-class" uplc

(* H2 negative control: without the MOVE the STRING already
   returns "042". *)
let test_r7_h2_corr_class_neg _ =
  let source, _ =
    build ~id:"c77-r7-h2-corr-class-neg" ~ws:ws_r7_corr_class ~linkage:lku
      ~body:
        [ "STRING N OF B OF H DELIMITED BY SIZE INTO OUT END-STRING.";
          "IF OUT = \"042\" ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r7-h2-corr-class-neg" source in
  check_accept_cli ~label:"c77-r7-h2-corr-class-neg" uplc

let ws_r7_own88 =
  [ "01 G."; "05 N PIC 9 VALUE 1."; "88 READY VALUE 1."; "01 H.";
    "05 N PIC X VALUE \"A\"." ]

(* H3: IF READY denotes G.N — its own parent — so no CBL-67 citing
   H.N's PIC X fires, and the program accepts. *)
let test_r7_h3_own88 _ =
  let source, _ =
    build ~id:"c77-r7-h3-own88" ~ws:ws_r7_own88 ~linkage:lku
      ~body:[ "IF READY ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r7-h3-own88" source in
  check_accept_cli ~label:"c77-r7-h3-own88" uplc

(* H3 control: the explicit reference denotes the same item. *)
let test_r7_h3_own88_explicit _ =
  let source, _ =
    build ~id:"c77-r7-h3-own88-explicit" ~ws:ws_r7_own88 ~linkage:lku
      ~body:[ "IF N OF G = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r7-h3-own88-explicit" source in
  check_accept_cli ~label:"c77-r7-h3-own88-explicit" uplc

let ws_r7_own88_renamed =
  [ "01 G."; "05 N PIC 9 VALUE 1."; "88 READY VALUE 1."; "01 H.";
    "05 M PIC X VALUE \"A\"." ]

(* H3 control: renaming the homonym accepts too. *)
let test_r7_h3_own88_renamed _ =
  let source, _ =
    build ~id:"c77-r7-h3-own88-renamed" ~ws:ws_r7_own88_renamed ~linkage:lku
      ~body:[ "IF READY ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r7-h3-own88-renamed" source in
  check_accept_cli ~label:"c77-r7-h3-own88-renamed" uplc

let ws_r7_own88_mirror =
  [ "01 G."; "05 N PIC X VALUE \"A\"."; "88 READY VALUE \"A\"."; "01 H.";
    "05 N PIC 9 VALUE 1." ]

(* H3 mirror twin: an alphanumeric own parent with a numeric twin —
   the check classifies G.N (Bytes), not H.N (Int). *)
let test_r7_h3_own88_mirror _ =
  let source, _ =
    build ~id:"c77-r7-h3-own88-mirror" ~ws:ws_r7_own88_mirror ~linkage:lku
      ~body:[ "IF READY ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r7-h3-own88-mirror" source in
  check_accept_cli ~label:"c77-r7-h3-own88-mirror" uplc

let ws_r7_own88_order =
  [ "01 H."; "05 N PIC X VALUE \"A\"."; "01 G."; "05 N PIC 9 VALUE 1.";
    "88 READY VALUE 1." ]

(* H3 order guard: the homonym is declared first, the own parent
   second — the check still classifies the own parent. *)
let test_r7_h3_own88_order _ =
  let source, _ =
    build ~id:"c77-r7-h3-own88-order" ~ws:ws_r7_own88_order ~linkage:lku
      ~body:[ "IF READY ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r7-h3-own88-order" source in
  check_accept_cli ~label:"c77-r7-h3-own88-order" uplc

let ws_r7_own88_set =
  [ "01 G."; "05 N PIC 9 VALUE 1."; "88 READY VALUE 1."; "01 H.";
    "05 N PIC 9 OCCURS 2 TIMES." ]

(* H3 SET: the write check refuses from the 88's own parent — a
   table homonym parent must not false-refuse the SET with CBL-62. *)
let test_r7_h3_own88_set _ =
  let source, _ =
    build ~id:"c77-r7-h3-own88-set" ~ws:ws_r7_own88_set ~linkage:lku
      ~body:
        [ "SET READY TO TRUE.";
          "IF N OF G = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r7-h3-own88-set" source in
  check_accept_cli ~label:"c77-r7-h3-own88-set" uplc

(* H4: MOVE CORRESPONDING on subgroups reads and writes the storage
   bindings the rest of the lowering uses — subgroup-named bindings
   (A_q_N/B_q_N) would leave N OF H at 2. *)
let test_r7_h4_nested _ =
  let source, _ =
    build ~id:"c77-r7-h4-nested"
      ~ws:
        [ "01 G."; "05 A."; "10 N PIC 9 VALUE 1."; "01 H."; "05 B.";
          "10 N PIC 9 VALUE 2." ]
      ~linkage:lku
      ~body:
        [ "MOVE CORRESPONDING A TO B.";
          "IF N OF H = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r7-h4-nested" source in
  check_accept_cli ~label:"c77-r7-h4-nested" uplc

(* H4 depth 3: the groups sit at the 10 level, the leaves at 15. *)
let test_r7_h4_depth3 _ =
  let source, _ =
    build ~id:"c77-r7-h4-depth3"
      ~ws:
        [ "01 G."; "05 A."; "10 C."; "15 N PIC 9 VALUE 1."; "01 H.";
          "05 B."; "10 D."; "15 N PIC 9 VALUE 2." ]
      ~linkage:lku
      ~body:
        [ "MOVE CORRESPONDING C TO D.";
          "IF N OF H = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r7-h4-depth3" source in
  check_accept_cli ~label:"c77-r7-h4-depth3" uplc

(* H4 mixed: a top-level group into a subgroup — G.N and B.N share
   the empty relative path, so the move copies. *)
let test_r7_h4_mixed _ =
  let source, _ =
    build ~id:"c77-r7-h4-mixed"
      ~ws:
        [ "01 G."; "05 N PIC 9 VALUE 1."; "01 H."; "05 B.";
          "10 N PIC 9 VALUE 2." ]
      ~linkage:lku
      ~body:
        [ "MOVE CORRESPONDING G TO B.";
          "IF N OF H = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r7-h4-mixed" source in
  check_accept_cli ~label:"c77-r7-h4-mixed" uplc

(* H4 control: top-level groups move through the same bindings as
   before (D1: unchanged pairing). *)
let test_r7_h4_top _ =
  let source, _ =
    build ~id:"c77-r7-h4-top"
      ~ws:
        [ "01 G."; "05 A."; "10 N PIC 9 VALUE 1."; "01 H."; "05 A.";
          "10 N PIC 9 VALUE 2." ]
      ~linkage:lku
      ~body:
        [ "MOVE CORRESPONDING G TO H.";
          "IF N OF A OF H = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_both ~label:"c77-r7-h4-top" source in
  check_accept_cli ~label:"c77-r7-h4-top" uplc

let suite =
  "reg_CBL77_ambiguous_names"
  >::: [ "r-cond-classic" >:: test_r_cond_classic;
         "r-cond" >:: test_r_cond;
         "r-move-src" >:: test_r_move_src;
         "r-move-dst" >:: test_r_move_dst;
         "r-arith" >:: test_r_arith;
         "r-compute" >:: test_r_compute;
         "r-func-arg" >:: test_r_func_arg;
         "r-string" >:: test_r_string;
         "r-unstring" >:: test_r_unstring;
         "r-set88" >:: test_r_set88;
         "r-cond88" >:: test_r_cond88;
         "r-search-when" >:: test_r_search_when;
         "r-varying" >:: test_r_varying;
         "r-call-using" >:: test_r_call_using;
         "r-goback" >:: test_r_goback;
         "r-length" >:: test_r_length;
         "r-subscript" >:: test_r_subscript;
         "r-redefines" >:: test_r_redefines;
         "r-group-leaf" >:: test_r_group_leaf;
         "r-wslink-read" >:: test_r_wslink_read;
         "r-wslink-write" >:: test_r_wslink_write;
         "r-qual-still" >:: test_r_qual_still_ambiguous;
         "r-table-dup" >:: test_r_table_dup;
         "r-case-dup" >:: test_r_case_dup;
         "r-cond67" >:: test_r_cond67;
         "r-l38-funcarg" >:: test_r_l38_funcarg;
         "r-l38-arith" >:: test_r_l38_arith;
         "r-l38-utxo" >:: test_r_l38_utxo;
         "r-linklink" >:: test_r_linklink_write;
         "r-funcparam-dup" >:: test_r_funcparam_dup;
         "a-single" >:: test_a_single;
         "a-mapbind" >:: test_a_map_binder;
         "a-searchidx" >:: test_a_search_idx;
         "a-patbind" >:: test_a_pattern_bind;
         "a-select" >:: test_a_select;
         "a-scparam" >:: test_a_script_param;
         "a-builtin" >:: test_a_builtin_homonym;
         "a-filler" >:: test_a_filler;
         "a-para" >:: test_a_para;
         "a-casesingle" >:: test_a_case_single;
         "a-88case" >:: test_a_88_case;
         "a-funcparam" >:: test_a_funcparam;
         "q-g" >:: test_q_g;
         "q-h" >:: test_q_h;
         "q-gneg" >:: test_q_gneg;
         "q-arith" >:: test_q_arith;
         "q-move" >:: test_q_move;
         "q6-loop" >:: test_q6_loop;
         "q6-string-g" >:: test_q6_string_g;
         "q6-string-h" >:: test_q6_string_h;
         "q6-movecorr" >:: test_q6_movecorr;
         "q6-movecorr-neg" >:: test_q6_movecorr_neg;
         "q6-class-g" >:: test_q6_class_g;
         "q6-class-h" >:: test_q6_class_h;
         "q6-nested" >:: test_q6_nested;
         "r3-reviewer-qual" >:: test_r3_reviewer_qual;
         "r3-ws-ambig-b" >:: test_r3_ws_ambig_b;
         "r3-ws-ambig-a" >:: test_r3_ws_ambig_a;
         "r3-c3-short" >:: test_r3_c3_short;
         "r3-link-ambig" >:: test_r3_link_ambig;
         "r3-redefines-gap" >:: test_r3_redefines_gap;
         "r3-subscript-gap" >:: test_r3_subscript_gap;
         "r3-reviewer-88" >:: test_r3_reviewer_88;
         "r3-88first" >:: test_r3_88first;
         "r3-88not" >:: test_r3_88not;
         "r3-88not-reject" >:: test_r3_88not_reject;
         "r3-88and" >:: test_r3_88and;
         "r3-88or" >:: test_r3_88or;
         "r3-88eval1" >:: test_r3_88eval1;
         "r3-88eval2" >:: test_r3_88eval2;
         "r3-88until-first" >:: test_r3_88until_first;
         "r3-88until-second" >:: test_r3_88until_second;
         "r3-88toplevel" >:: test_r3_88toplevel;
         "r4-singleparent" >:: test_r4_singleparent_term;
         "r3-88set-first" >:: test_r3_88set_first;
         "r3-88set-second" >:: test_r3_88set_second;
         "r3-q3-nofaofg" >:: test_r3_q3_nofaofg;
         "r3-q3-nofg" >:: test_r3_q3_nofg;
         "r3-qual-still-twin" >:: test_r3_qual_still_twin;
         "r3-q3-link2g" >:: test_r3_q3_link2g;
         "r3-q3-link2h" >:: test_r3_q3_link2h;
         "r3-q3-link3" >:: test_r3_q3_link3;
         "r5-alias-qual" >:: test_r5_alias_qual;
         "r5-alias-qual-neg" >:: test_r5_alias_qual_neg;
         "r5-alias-88" >:: test_r5_alias_88;
         "r5-alias-set-first" >:: test_r5_alias_set_first;
         "r5-alias-set-second" >:: test_r5_alias_set_second;
         "r5-sametop-88" >:: test_r5_sametop_88;
         "r5-sametop-qual" >:: test_r5_sametop_qual;
         "r5-sametop-neg" >:: test_r5_sametop_neg;
         "r5-sametop-qmulti-neg" >:: test_r5_sametop_qmulti_neg;
         "r5-sametop-88not" >:: test_r5_sametop_88not;
         "r5-sametop-88and" >:: test_r5_sametop_88and;
         "r5-sametop-88or" >:: test_r5_sametop_88or;
         "r5-sametop-88eval" >:: test_r5_sametop_88eval;
         "r5-sametop-88until" >:: test_r5_sametop_88until;
         "r5-sametop-88set" >:: test_r5_sametop_88set;
         "r5-sametop-set-first" >:: test_r5_sametop_set_first;
         "r5-sametop-set-second" >:: test_r5_sametop_set_second;
         "r5-top-88" >:: test_r5_top_88;
         "r5-deep-alias" >:: test_r5_deep_alias;
         "r5-deep-alias-set" >:: test_r5_deep_alias_set;
         "r5-groupredef-leaf" >:: test_r5_groupredef_leaf;
         "r5-groupredef-zero" >:: test_r5_groupredef_zero;
         "r5-sametop-mixed" >:: test_r5_sametop_mixed;
         "r5-3lvl-set" >:: test_r5_3lvl_set;
         "r5-map-binder" >:: test_r5_map_binder;
         "r5-ambig-base" >:: test_r5_ambig_base;
         "r5-link-move" >:: test_r5_link_move;
         "r5-link-call" >:: test_r5_link_call;
         "r5-link-func" >:: test_r5_link_func;
         "q6-link3-move" >:: test_q6_link3_move;
         "q6-link3-call" >:: test_q6_link3_call;
         "r5-repl-selector" >:: test_r5_repl_selector;
         "r5-repl-selector-neg" >:: test_r5_repl_selector_neg;
         "r5-ambig-suggest" >:: test_r5_ambig_suggest;
         "r7-h1-third" >:: test_r7_h1_third;
         "r7-h1-first" >:: test_r7_h1_first;
         "r7-h1-middle" >:: test_r7_h1_middle;
         "r7-h1-depth3" >:: test_r7_h1_depth3;
         "r7-h1-depth4" >:: test_r7_h1_depth4;
         "r7-h2-corr-class" >:: test_r7_h2_corr_class;
         "r7-h2-corr-class-neg" >:: test_r7_h2_corr_class_neg;
         "r7-h3-own88" >:: test_r7_h3_own88;
         "r7-h3-own88-explicit" >:: test_r7_h3_own88_explicit;
         "r7-h3-own88-renamed" >:: test_r7_h3_own88_renamed;
         "r7-h3-own88-mirror" >:: test_r7_h3_own88_mirror;
         "r7-h3-own88-order" >:: test_r7_h3_own88_order;
         "r7-h3-own88-set" >:: test_r7_h3_own88_set;
         "r7-h4-nested" >:: test_r7_h4_nested;
         "r7-h4-depth3" >:: test_r7_h4_depth3;
         "r7-h4-mixed" >:: test_r7_h4_mixed;
         "r7-h4-top" >:: test_r7_h4_top;
         "base-vector" >:: test_base_vector ]


let () = run_test_tt_main suite
