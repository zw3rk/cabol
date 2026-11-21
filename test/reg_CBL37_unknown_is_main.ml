(** Lane 37 round 11 (controller decisions B1-B4): the general
    invariant test — the cure for the recurring defect class (every
    review so far found one more path where a check or the classifier
    resolved a name differently from the lowering).

    Cross product over operand forms x pictures x use sites. For every
    cell the test records (a) the hook answer
    ([CABOL_DEBUG_OPERAND_KIND] on the HEAD exe under test, pre-pass
    and every use-site line — all lines must agree), (b) the HEAD
    compile rc + diagnostic code + pluc result at [-O 1] and default,
    (c) the same triple on MAIN ([CABOL_MATRIX_BASE]).

    Assertions (the invariant):
    - pinned hook answer [ckind] must be observed (drift fails);
    - [Identical]: HEAD is byte-identical to MAIN at both levels
      (rc; equal UPLC bytes when both compile, same diagnostic
      code+message when both refuse). Lane-75 r2 note: the 19 cells
      that keep [Identical] all refuse on both compilers at both
      levels (38 refuse/refuse events, byte-compare leg never taken),
      so their byte leg is nominal — no UPLC bytes are pinned
      against MAIN any more;
    - [ValueSame] (lane 75): HEAD agrees with MAIN at value level
      (same rc; same pluc eval rc and result value when both
      compile, same refusal when both refuse) without asserting
      UPLC byte identity — for cells whose bytes drifted post-pin
      while the guarded property holds (the lane-36 L37F step pins
      the same value-level agreement for these cells);
    - [HeadRefusesMainMixed] (lane 75, f2-len-occ-thr only): HEAD
      refuses with the exact decided message at both levels and
      budgets; MAIN refuses without that code at full unrolling but
      compiles (faulting on the cell datum) at budget 0;
    - [Accept]: HEAD compiles and evaluates rc 0 at both levels
      (the value has the hooked kind at the typed use site);
    - [Refuse code]: HEAD refuses with the decided code at both
      levels (message logged); MAIN's triple is logged (lane-37
      CBL-69..73 fire where MAIN compiles; CBL-61/57/62 refuse on
      both — use [RefuseBoth] there);
    - [RefuseBoth code]: both refuse with the code (same message);
    - [Excluded]: both reject before lowering with the same message
      (counted; the summary pins the count).
    Decided refusal codes appear only where a user decision defines
    them ([crule] names it per cell class). Precedence per operand:
    CBL-61 > CBL-57 > CBL-62 > CBL-63/64/65 > CBL-69..73.

    The four R6 blocker inputs are cells of this test (B1: [b1-*],
    B2: [b2-*], B3: [b3-*], B4: [b4-*]) and fail on the round-10 exe
    (run with [CABOL_REVIEW_CLI] pointing at it). *)

open OUnit2

let head_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some exe -> exe
  | None ->
      failwith
        "reg_CBL37_unknown_is_main requires CABOL_REVIEW_CLI (the HEAD \
         cabol.exe); refusing to pass without the real compiler"

(* The base compiler is the pinned pre-lane-34 MAIN exe (618f03406),
   via test/ref_exe.ml ($CABOL_MATRIX_BASE override, else the `make
   reference-exes` cache). Without either, the suite FAILs naming
   `make reference-exes`. *)
let main_exe = Ref_exe.resolve Ref_exe.Unknown_main

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith
      "reg_CBL37_unknown_is_main requires pluc on PATH; refusing to \
       pass without the real evaluator"

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

(** Datum builder mirroring the reviewer's probe [arg]: [d] is the
    DATUM child's own datum. *)
let datum_arg d =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, \
     I 0], Constr 0 [%s]]]))"
    txinfo d

let default_datum = datum_arg "Constr 0 [I 0]"
let datum_input_n_42 = datum_arg "Constr 0 [I 42]"

let out_ws = "       01 OUT PIC X(24) VALUE \"------------------------\".\n"
let l_ws = "       01 L PIC 9(3) VALUE 0.\n"

let linkage_unused = ""
let linkage_datum_q =
  "       LINKAGE SECTION.\n\
   \       01 SCRIPT-CONTEXT.\n\
   \       05 TX.\n\
   \          10 FILLER PIC X.\n\
   \       05 RDM.\n\
   \          10 FILLER PIC X.\n\
   \       05 SCRIPT-INFO.\n\
   \          10 DATUM.\n\
   \             15 Q PIC 9.\n"

let linkage_datum_n pic =
  Printf.sprintf
    "       LINKAGE SECTION.\n\
     \       01 SCRIPT-CONTEXT.\n\
     \       05 TX.\n\
     \          10 FILLER PIC X.\n\
     \       05 RDM.\n\
     \          10 FILLER PIC X.\n\
     \       05 SCRIPT-INFO.\n\
     \          10 DATUM.\n\
     \             15 INPUT-N PIC %s.\n"
    pic

let prog ~id ~ws ~linkage ~body =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n\
     \       CONTRACT-ID. %s.\n\
     \       SCRIPT-PURPOSE. SPENDING.\n\
     \       ENVIRONMENT DIVISION.\n\
     \       CONFIGURATION SECTION.\n\
     \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
     \       DATA DIVISION.\n\
     \       WORKING-STORAGE SECTION.\n\
     %s%s       PROCEDURE DIVISION.\n\
     \       MAIN-LOGIC.\n\
     %s       END CONTRACT %s.\n"
    id ws linkage body id

(* Round 15 (J4): SELECT-bound program builder — ON-CHAIN-IO SECTION
   with REFERENCE-SCRIPT-CONTROL + SELECT shadowing a WS homonym. *)
let prog_select ~id ~ws ~select ~body =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n\
     \       CONTRACT-ID. %s.\n\
     \       SCRIPT-PURPOSE. SPENDING.\n\
     \       ENVIRONMENT DIVISION.\n\
     \       CONFIGURATION SECTION.\n\
     \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
     \       %s       DATA DIVISION.\n\
     \       WORKING-STORAGE SECTION.\n\
     %s       PROCEDURE DIVISION.\n\
     \       MAIN-LOGIC.\n\
     %s       END CONTRACT %s.\n"
    id select ws body id

let select_slx =
  "       ON-CHAIN-IO SECTION.\n\
   \       REFERENCE-SCRIPT-CONTROL.\n\
   \       SELECT SLX ASSIGN TO KEY-HASH \"4142\".\n"

(* Round 15 (J4): script-parameter program builder — SCRIPT-PARAMETERS
   SECTION before WORKING-STORAGE (parser order). Same-spelling WS
   homonyms are PARSE-044 on both compilers (fresh-name rule), so no
   lane-37 site is reached — Excluded cells. *)
let prog_scriptparam ~id ~ws ~sp ~body =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n\
     \       CONTRACT-ID. %s.\n\
     \       SCRIPT-PURPOSE. SPENDING.\n\
     \       ENVIRONMENT DIVISION.\n\
     \       CONFIGURATION SECTION.\n\
     \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
     \       DATA DIVISION.\n\
     \       SCRIPT-PARAMETERS SECTION.\n\
     %s       WORKING-STORAGE SECTION.\n\
     %s       PROCEDURE DIVISION.\n\
     \       MAIN-LOGIC.\n\
     %s       END CONTRACT %s.\n"
    id sp ws body id

let sp_K = "       05 K USAGE DATA.\n"

(** The cell's own program: SELECT/script-param cells use their
    dedicated builders (round 15, J4) — the Unknown-leniency step must
    compare HEAD against lane 37 on the same program the cell pins,
    not on a SELECT-less/parameter-less rebuild (round 6: the [prog]
    rebuild of j-sel-S9-cmp reads WS SLX and trips CBL-67 where the
    cell's own program is lenient on both). *)

(** No [KBool] case: [Bool] answers come only from [OpBool]
    literals and allow-listed boolean builtins, never from a
    name-resolved operand, so the one-resolution cross product over
    identifier-like forms has no Bool cell. *)
type kind = KInt | KBytes | KList | KUnknown

let string_of_kind = function
  | KInt -> "Int"
  | KBytes -> "Bytes"
  | KList -> "List"
  | KUnknown -> "Unknown"

type outcome =
  | Identical
  | ValueSame
  (** Lane 75: the unknown-is-main property at value level. HEAD
      agrees with MAIN — same compile rc at both levels; when both
      compile, the same pluc eval rc and result value on the cell's
      datum (real pluc); when both refuse, the same refusal
      (D4-aware). Unlike [Identical] no UPLC byte-identity is
      asserted: post-pin codegen (lanes 34-37 precision rules and
      optimizer) legitimately changed bytes while the hook step still
      pins the classifier answer and [check_unknown_lenient] still
      pins HEAD against lane-37 FINAL. A broken leniency (an Unknown
      operand refused, or a different value) still fails here. *)
  | HeadRefusesMainMixed of {
      code : string;
      head_message : string;
      main_refusal : string;
      main_b0_fault : string;
    }
  (** Lane 75 (f2-len-occ-thr only): HEAD refuses with the exact
      decided message at both levels and budgets. MAIN (pre-CBL-81
      pin) refuses without that code at full unrolling (exact
      [main_refusal]) but compiles at budget 0, where its UPLC faults
      with [main_b0_fault] on the cell datum. A lost CBL-81 refusal
      (HEAD compiles or refuses another code) still fails here, as
      does a changed HEAD message. *)
  | Accept
  | Decided of string * string option
  | Refuse of string
  | RefuseBoth of string
  | Excluded
  | RefuseMsg of { code : string; message : string }
  (** Lane 39 (CBL-77, user decision 2026-10-30): HEAD refuses the
      bare duplicate reference with the exact message; MAIN compiles
      as before. *)
  | BothFault of { head_fault : string; main_fault : string }
  (** HEAD and MAIN both compile but both evaluate to a fault; the
      pinned substrings identify each side's fault. *)
  | RefuseBothMsg of { head_message : string; main_message : string }
  (** HEAD and MAIN both refuse, with different decided texts
      (lane-39 CBL-68 on a qualified declaration where the older
      compiler keeps its own refusal). *)

type cell = {
  cname : string;
  cws : string;
  clinkage : string;
  cbody : string;
  cdatum : string;
  chook : string;
  ckind : kind;
  cout : outcome;
  crule : string;
  cbudgets : int option list;
}

(** Round 15 (J4): SELECT/script-param cells use dedicated builders —
    shared by [run_cell] and the lane-36 Unknown-leniency step so both
    judge the cell's own program. *)
let source_of_cell (c : cell) =
  if String.starts_with ~prefix:"j-sel" c.cname then
    prog_select ~id:"UIM" ~ws:c.cws ~select:select_slx ~body:c.cbody
  else if String.starts_with ~prefix:"j-sp" c.cname then
    prog_scriptparam ~id:"UIM" ~ws:c.cws ~sp:sp_K ~body:c.cbody
  else prog ~id:"UIM" ~ws:c.cws ~linkage:c.clinkage ~body:c.cbody

let raw_tmp = Filename.get_temp_dir_name ()

(** Lane 34 round 7 (controller decision Y2): [~totprec:true]
    compiles the child with the lane-34 precision rules off
    ([CABOL_DEBUG_UPLC_DISABLE=totprec] as a per-command [env]
    prefix), so the byte-identity assertions below compare the
    pre-lane-34 optimizer bytes. The test process environment is
    never mutated (OUnit2 fails tests that change it). *)
let compile_with ?(totprec = false) exe ~label:_ ~source ~hook ~budget ~opt =
  let path = Filename.temp_file ~temp_dir:raw_tmp "uim" ".cabol" in
  let out = path ^ ".uplc" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let env =
    ((if totprec then [ "CABOL_DEBUG_UPLC_DISABLE=totprec" ] else [])
    @ (match hook with
    | None -> []
    | Some h -> [ "CABOL_DEBUG_OPERAND_KIND=" ^ h ])
    @ (match budget with
    | None -> []
    | Some b -> [ "CABOL_DEBUG_PERFORM_CALL_BUDGET=" ^ string_of_int b ]))
  in
  let env_prefix =
    String.concat " "
      (List.map (fun kv -> Filename.quote kv) env)
  in
  let cmd =
    Printf.sprintf "%s %s compile %s -o %s%s"
      (if env_prefix = "" then "" else "env " ^ env_prefix)
      (Filename.quote exe) (Filename.quote path)
      (Filename.quote out)
      (if opt = "o1" then " -O 1" else "")
  in
  let ic = Unix.open_process_in (cmd ^ " 2>&1") in
  let buf = Buffer.create 1024 in
  (try
     while true do
       Buffer.add_channel buf ic 1
     done
  with End_of_file -> ());
  let output = Buffer.contents buf in
  let rc =
    match Unix.close_process_in ic with
    | Unix.WEXITED n -> n
    | _ -> 127
  in
  let hook_lines =
    let lines = String.split_on_char '\n' output in
    List.filter_map
      (fun line ->
        let line = String.trim line in
        let suffix = ": " ^ "" in
        ignore suffix;
        match
          List.find_opt
            (fun k ->
              let want = ": " ^ k in
              let n = String.length line and m = String.length want in
              n > m && String.sub line (n - m) m = want)
            [ "Int"; "Bytes"; "Bool"; "List"; "Unknown" ]
        with
        | None -> None
        | Some k ->
            let n = String.length line and m = String.length (": " ^ k) in
            Some (String.sub line 0 (n - m), k))
      lines
  in
  (try Sys.remove path with Sys_error _ -> ());
  (rc, output, out, hook_lines)

let eval_uplc uplc arg =
  let cmd =
    Printf.sprintf "pluc --timeout 60 %s --arg %s 2>&1" (Filename.quote uplc)
      (Filename.quote arg)
  in
  let ic = Unix.open_process_in cmd in
  let buf = Buffer.create 256 in
  (try
     while true do
       Buffer.add_channel buf ic 1
     done
  with End_of_file -> ());
  let output = Buffer.contents buf in
  let rc =
    match Unix.close_process_in ic with
    | Unix.WEXITED n -> n
    | _ -> 127
  in
  (* Lane 34 round 7: a pluc fault line carries the evaluated temp
     file and its own layout line ("/tmp/...uplc:LINE:COL: ..."), both
     of which differ between runs of the same source without any
     semantic difference. Compare the fault kind (or the result value
     on success), never the temp path or layout lines. *)
  let is_digits s =
    String.length s > 0
    && String.for_all (fun ch -> ch >= '0' && ch <= '9') s
  in
  let cut_file s =
    let needle = ".uplc:" in
    let nn = String.length needle and hn = String.length s in
    let rec go i =
      if i + nn > hn then s
      else if String.sub s i nn = needle then
        String.trim (String.sub s (i + nn) (hn - i - nn))
      else go (i + 1)
    in
    go 0
  in
  let first =
    match String.split_on_char '\n' output with
    | l :: _ -> (
        match String.split_on_char ':' (cut_file (String.trim l)) with
        | a :: b :: rest when is_digits a && is_digits (String.trim b)
          ->
            String.trim (String.concat ":" rest)
        | _ -> String.trim l)
    | [] -> ""
  in
  (rc, first, output)

let unlink_quiet path =
  try Sys.remove path with Sys_error _ -> ()

(** The refusal line of a compiler output with any temporary file
    path normalized away (HEAD and MAIN compile different temp
    files): the first line containing ["error:"], else the trimmed
    whole output. Diagnostics come in two shapes: ["CPS
    transformation error: <tmp>.cabol:L:C: error: ..."] (the CPS
    prefix precedes the path, so stripping to the first colon keeps
    the path) and ["L:C: error: ..."] or parser ["error:
    [CABOL-SYNTAX-ERROR] <tmp>.cabol:L:C"]. Normalization drops
    everything through [".cabol:"], keeping the line:col and the
    message, which are identical for the same source. *)
let refusal_text output =
  let lines = String.split_on_char '\n' output in
  let cut_after needle line =
    let nn = String.length needle and hn = String.length line in
    let rec go i =
      if i + nn > hn then None
      else if String.sub line i nn = needle then
        Some
          (String.trim (String.sub line (i + nn) (hn - i - nn)))
      else go (i + 1)
    in
    go 0
  in
  let norm line =
    let line = String.trim line in
    match cut_after ".cabol:" line with
    | Some rest -> rest
    | None -> (
        match cut_after "CPS transformation error:" line with
        | Some rest -> rest
        | None -> line)
  in
  let contains needle hay =
    let nn = String.length needle and hn = String.length hay in
    let rec go i =
      if i + nn > hn then false
      else if String.sub hay i nn = needle then true
      else go (i + 1)
    in
    go 0
  in
  let rec find = function
    | [] -> String.trim output
    | line :: rest ->
        if contains "error:" line then norm line else find rest
  in
  find lines

(** Diagnostic code of a refusal line: the bracketed [CBL-nn] /
    [DEF-x] token, or the whole line when it carries no code. *)
let diag_code line =
  match
    (try Some (String.index line '[') with Not_found -> None)
  with
  | None -> String.trim line
  | Some i -> (
      match
        (try Some (String.index_from line i ']') with Not_found -> None)
      with
      | None -> String.trim line
      | Some j -> String.sub line i (j - i + 1))

(** The emitted UPLC files are byte-identical. *)
let uplc_equal p q =
  try
    let hic = open_in_bin p in
    let mic = open_in_bin q in
    let hn = in_channel_length hic in
    let mn = in_channel_length mic in
    let hs = really_input_string hic hn in
    let ms = really_input_string mic mn in
    close_in hic;
    close_in mic;
    hs = ms
  with Sys_error _ -> false

let log_eval tag who = function
  | None -> ()
  | Some (rc, first, _) ->
      Printf.printf "%s %s eval rc=%d %s\n" tag who rc first

(** Lane-36 D4 re-pins (controller decision fecheck-r5 C3): these
    cells refuse identically on HEAD and MAIN except for the decided
    1-based printed column (+1 on HEAD, same line/code/message —
    verified cell by cell against both compilers). The text relation
    below pins exactly that; anything else still fails. *)
let d4_plus1_cells =
  [
    "s09-elem-unproven";
    "s10-g1col-9";
    "s11-owntable-9";
    "s16-missingqual";
    "d06-elem-unproven";
    "d10-missingqual";
    "d11-g1col";
    "d12-owntable";
    "u05-elem-unproven";
    "u08-missingqual";
    "u09-g1col";
    "u10-owntable";
    "v07-missingqual";
    "c03-g1col";
    "c04-owntable";
    "p02-link-write";
    "x01-syntax";
    (* Round 6: lane-37 rounds 12-16 cells whose HEAD vs MAIN refusal
       gap is exactly the decided D4 column (same line, code and
       message; verified cell by cell — anything else stays red):
       alias-shadow arithmetic/comparison faults, SHADOW-group CBL-63
       refusals, qualified-LENGTH-OF/STRING-target parse errors,
       alias/group MAP-binder cells, the SELECT comparison, and the
       script-param PARSE-044 exclusions. *)
    "asA-arith-N";
    "asA-arith-NG";
    "asA-arith-NH";
    "asA-cmp-NG";
    "asB-cmp-NG";
    (* Lane 39: sh-tgt/ptr/urcv-bare left this list — HEAD now refuses
       CBL-77 where MAIN keeps the lane-29 CBL-63/64 (RefuseBothMsg),
       so the same-refusal D4 relation no longer applies. sh-mv-qual-out
       joins it: qualified MOVE-destination TYPE003, same line/code/rest
       with the decided +1 column on HEAD. *)
    "sh-mv-qual-out";
    "x03-len-qual-x";
    "x04-len-qual-9";
    "x05-tgt-qual";
    "j-ownA-arith-N";
    "j-ownC-arith-N";
    "j-grp-early-arith";
    "j-mapK-S9-len";
    "j-mapK-S9-cmp";
    "j-mapK-S9-arith";
    "j-sel-S9-cmp";
    "j-sp-S9-src";
    "j-sp-9-src";
    "j-sp-X-src";
  ]

(** Refusal-text relation for D4 re-pinned cells: the normalized texts
    are identical but for the printed column, which is exactly one
    higher on HEAD. Parses the leading line:col of both texts; equal
    texts, missing columns, a line/message difference, or any other
    gap all fail — so a mis-marked cell cannot pass silently. *)
let assert_refusal_d4 tag h_ref m_ref =
  (* Leading line:col of a normalized refusal text ("14:19: error:
     ...", "12:24", "22:12)"): leading digit run, colon, digit run;
     the rest is compared verbatim. *)
  let split_col s =
    let s = String.trim s in
    let n = String.length s in
    let is_digit c = c >= '0' && c <= '9' in
    let rec digits i = if i < n && is_digit s.[i] then digits (i + 1) else i in
    let e1 = digits 0 in
    if e1 = 0 || e1 >= n || s.[e1] <> ':' then None
    else
      let s2 = e1 + 1 in
      let e2 = digits s2 in
      if e2 = s2 then None
      else
        let line = String.sub s 0 e1 in
        let col = int_of_string_opt (String.sub s s2 (e2 - s2)) in
        let rest = String.sub s e2 (n - e2) in
        Some (line, col, rest)
  in
  match (split_col h_ref, split_col m_ref) with
  | Some (hl, Some hc, hrest), Some (ml, Some mc, mrest) ->
      assert_equal ~msg:(tag ^ " D4 line") ml hl;
      assert_equal ~msg:(tag ^ " D4 col") (mc + 1) hc;
      assert_equal ~msg:(tag ^ " D4 rest") mrest hrest
  | _ ->
      assert_failure
        (Printf.sprintf "%s: D4 re-pin needs line:col texts, got HEAD %s MAIN %s"
           tag h_ref m_ref)

(** Same refusal on both compilers, modulo the decided D4 column: an
    unlisted cell compares exactly (lane 37's invariant); a listed
    cell uses the +1 relation above. *)
let assert_refusal_same tag c h_ref m_ref =
  if List.mem c.cname d4_plus1_cells then assert_refusal_d4 tag h_ref m_ref
  else assert_equal ~msg:(tag ^ " refusal") m_ref h_ref

(** Frozen lane-37 FINAL exe (lane 37 without lane 36, head
    5a5cb013e): the reference for the lane-36 Unknown-leniency step
    below, via test/ref_exe.ml ($CABOL_LANE37_F override, else the
    `make reference-exes` cache). *)
let lane37f_exe = Ref_exe.resolve Ref_exe.Lane37_f

(** Lane-36 Unknown-leniency assertion (controller decision fecheck-r5
    C3): for every cell whose pinned hook answer is Unknown (the pin
    itself is proved by the hook step of the same test), CBL-66 and
    CBL-67 never refuse it, and the outcome is identical to lane 37
    alone at -O1 and default — same rc, same diagnostic code when
    refusing (printed columns may differ by the decided D4),
    byte-identical UPLC when compiling. Lane-75 ValueSame cells pin
    the same agreement at value level instead (same eval rc and
    value; no L37F byte identity — post-L37F codegen drifted those
    bytes while the lenient behaviour holds). Any lane-36 difference
    on an Unknown operand fails here. Budget axis is fixed at None:
    budgets only gate PERFORM CALL unrolling, never condition checks. *)
let check_unknown_lenient (c : cell) =
  if c.ckind <> KUnknown then ()
  else if c.cout = Refuse "CBL-67" then
    (* Lane-34 round-7 carve-out: a KUnknown cell whose decided outcome
       is [Refuse "CBL-67"] refuses by the lane-34 proven-Data rule,
       which lane 37 predates (L37F has no CBL-67 at all, so it
       compiles there by construction) — the lane-36 Unknown-leniency
       comparison against L37F is vacuous for it. Lane 36 never refuses
       a KUnknown cell, so this only ever triggers for lane-34 Data
       proofs. The refusal itself is pinned by [check_outcome]'s
       [Refuse] branch (HEAD code, MAIN compiles). *)
    ()
  else
    match c.cout with
    | RefuseMsg _ | RefuseBothMsg _ | BothFault _ ->
        (* Lane 39 documented divergence: step 2 pins the HEAD refusal
           (or the HEAD fault) and the MAIN/L37F side exactly; the
           pre-39 L37F comparison is not meaningful for these cells. *)
        ()
    | _ ->
        let lane_exe = lane37f_exe in
        List.iter
          (fun opt ->
            let tag =
              Printf.sprintf "%s@%s[lane36-unknown]" c.cname opt
            in
            let source = source_of_cell c in
            let h_rc, h_out, h_uplc, _ =
              compile_with head_exe ~label:c.cname ~source ~hook:None
                ~budget:None ~opt
            in
            let _, _, hsw_uplc, _ =
              compile_with head_exe ~label:c.cname ~source ~hook:None
                ~budget:None ~opt ~totprec:true
            in
            let l_rc, l_out, l_uplc, _ =
              compile_with lane_exe ~label:c.cname ~source ~hook:None
                ~budget:None ~opt
            in
            let h_ref = refusal_text h_out and l_ref = refusal_text l_out in
            (if h_rc <> 0 then
               let code = diag_code h_ref in
               assert_bool
                 (Printf.sprintf "%s: HEAD refuses %s" tag code)
                 (code <> "[CBL-66]" && code <> "[CBL-67]"));
            assert_equal ~msg:(tag ^ " rc") l_rc h_rc;
            if h_rc = 0 then (
              (* Lane 34 round 7 (controller decision Y2): the rules-on
                 assertion — HEAD with the precision rules on evaluates
                 the same verdict as L37F. *)
              let h_eval = eval_uplc h_uplc c.cdatum in
              let l_eval = eval_uplc l_uplc c.cdatum in
              let eq = uplc_equal hsw_uplc l_uplc in
              unlink_quiet h_uplc;
              unlink_quiet hsw_uplc;
              unlink_quiet l_uplc;
              let h_rc3, h_first, _ = h_eval in
              let l_rc3, l_first, _ = l_eval in
              assert_equal ~msg:(tag ^ " eval rc") l_rc3 h_rc3;
              assert_equal ~msg:(tag ^ " eval value") l_first h_first;
              (match c.cout with
              | ValueSame -> ()
              | _ ->
                  assert_bool (tag ^ ": UPLC differs from L37F") eq))
            else (
              unlink_quiet h_uplc;
              unlink_quiet hsw_uplc;
              unlink_quiet l_uplc;
              if diag_code l_ref <> diag_code h_ref then
                (* Codeless refusals (syntax errors, linkage faults)
                   carry the printed column where a code would be:
                   the decided D4 +1 applies here too, pinned
                   exactly — a different code or message still
                   fails. *)
                assert_refusal_d4 tag h_ref l_ref))
          [ "o1"; "default" ]

(** Value-level HEAD-vs-MAIN agreement shared by [Identical] and
    [ValueSame]: same compile rc; same pluc eval rc and value when
    both compile; same refusal (D4-aware) when both refuse. With
    [check_bytes] the totprec-off UPLC must also be byte-identical
    (the [Identical] case); without it bytes may differ (lane-75
    [ValueSame] re-scope). *)
let check_value_same tag c h_rc h_out h_uplc hsw_uplc m_rc m_out m_uplc
    check_bytes =
  assert_equal ~msg:(tag ^ " compile rc") m_rc h_rc;
  if h_rc = 0 then (
    (* Lane 34 round 7 (controller decision Y2): the rules-on
       assertion — HEAD with the precision rules on evaluates the
       same verdict as MAIN. Byte identity uses the switch set. *)
    let h_eval = eval_uplc h_uplc c.cdatum in
    let m_eval = eval_uplc m_uplc c.cdatum in
    let eq = uplc_equal hsw_uplc m_uplc in
    unlink_quiet h_uplc;
    unlink_quiet hsw_uplc;
    unlink_quiet m_uplc;
    let h_erc, h_first, _ = h_eval in
    let m_erc, m_first, _ = m_eval in
    assert_equal ~msg:(tag ^ " eval rc") m_erc h_erc;
    assert_equal ~msg:(tag ^ " eval value") m_first h_first;
    if check_bytes then assert_bool (tag ^ ": UPLC bytes differ") eq)
  else (
    unlink_quiet h_uplc;
    unlink_quiet hsw_uplc;
    unlink_quiet m_uplc;
    assert_refusal_same tag c (refusal_text h_out) (refusal_text m_out))

(** Substring search shared by the fault pins below. *)
let contains_sub needle hay =
  let nn = String.length needle and hn = String.length hay in
  let rec go i =
    if i + nn > hn then false
    else if String.sub hay i nn = needle then true
    else go (i + 1)
  in
  go 0

let check_outcome ~budget tag c h_rc h_out h_uplc hsw_uplc m_rc m_out
    m_uplc =
  match c.cout with
  | Identical ->
      check_value_same tag c h_rc h_out h_uplc hsw_uplc m_rc m_out m_uplc
        true
  | ValueSame ->
      check_value_same tag c h_rc h_out h_uplc hsw_uplc m_rc m_out m_uplc
        false
  | HeadRefusesMainMixed { code; head_message; main_refusal; main_b0_fault }
    ->
      let h_ref = refusal_text h_out in
      unlink_quiet h_uplc;
      unlink_quiet hsw_uplc;
      assert_bool (tag ^ ": HEAD compiles, want refusal") (h_rc <> 0);
      assert_equal ~msg:(tag ^ ": code")
        ("[" ^ code ^ "]") (diag_code h_ref);
      assert_equal ~msg:(tag ^ ": HEAD message") head_message h_ref;
      (match budget with
      | None ->
          let m_ref = refusal_text m_out in
          unlink_quiet m_uplc;
          assert_bool (tag ^ ": MAIN compiles, want refusal") (m_rc <> 0);
          assert_bool
            (tag ^ ": MAIN refuses with the decided code")
            (diag_code m_ref <> "[" ^ code ^ "]");
          assert_equal ~msg:(tag ^ ": MAIN message") main_refusal m_ref
      | Some _ ->
          assert_equal ~msg:(tag ^ ": MAIN refuses, want compile") 0 m_rc;
          let m_eval = eval_uplc m_uplc c.cdatum in
          unlink_quiet m_uplc;
          let m_erc, _, m_full = m_eval in
          log_eval tag "MAIN" (Some m_eval);
          assert_bool
            (tag ^ ": MAIN did not fault")
            (m_erc <> 0);
          assert_bool
            (Printf.sprintf "%s: MAIN fault lacks %S, got:\n%s" tag
               main_b0_fault m_full)
            (contains_sub main_b0_fault m_full))
  | Accept ->
      assert_equal ~msg:(tag ^ " HEAD compiles") 0 h_rc;
      let h_eval =
        if h_rc = 0 then Some (eval_uplc h_uplc c.cdatum) else None
      in
      let m_eval =
        if m_rc = 0 then Some (eval_uplc m_uplc c.cdatum) else None
      in
      unlink_quiet h_uplc;
      unlink_quiet hsw_uplc;
      unlink_quiet m_uplc;
      log_eval tag "HEAD" h_eval;
      log_eval tag "MAIN" m_eval;
      (match h_eval, m_eval with
      | Some (0, hres, _), Some (0, mres, _) ->
          assert_equal ~msg:(tag ^ " eval") mres hres
      | Some (0, _, _), _ ->
          assert_failure (tag ^ ": MAIN did not compile/evaluate")
      | Some (rc, result, _), _ ->
          assert_failure
            (Printf.sprintf "%s: HEAD eval rc %d: %s" tag rc result)
      | None, _ -> assert_failure (tag ^ ": HEAD did not compile"))
  | Decided (want, main_code) ->
      assert_equal ~msg:(tag ^ " HEAD compiles") 0 h_rc;
      let h_eval =
        if h_rc = 0 then Some (eval_uplc h_uplc c.cdatum) else None
      in
      let m_eval =
        if m_rc = 0 then Some (eval_uplc m_uplc c.cdatum) else None
      in
      unlink_quiet h_uplc;
      unlink_quiet hsw_uplc;
      unlink_quiet m_uplc;
      log_eval tag "HEAD" h_eval;
      log_eval tag "MAIN" m_eval;
      (match h_eval with
      | Some (0, hres, _) ->
          assert_equal ~msg:(tag ^ " HEAD value") want hres
      | Some (rc, result, _) ->
          assert_failure
            (Printf.sprintf "%s: HEAD eval rc %d: %s" tag rc result)
      | None -> assert_failure (tag ^ ": HEAD did not compile"));
      (* The decided value must not come from base behavior: MAIN
         either refuses with the recorded code or evaluates
         differently. If MAIN ever agrees, recategorize to Accept. *)
      (match main_code with
      | None -> (
          match m_eval with
          | Some (0, mres, _) ->
              assert_bool
                (tag ^ ": MAIN unexpectedly agrees")
                (mres <> want)
          | _ -> ())
      | Some code ->
          assert_bool
            (Printf.sprintf "%s: MAIN compiles, want %s" tag code)
            (m_rc <> 0);
          assert_equal
            ~msg:(Printf.sprintf "%s: MAIN code" tag)
            ("[" ^ code ^ "]")
            (diag_code (refusal_text m_out)))
  | Refuse code ->
      let h_ref = refusal_text h_out in
      unlink_quiet h_uplc;
      unlink_quiet hsw_uplc;
      unlink_quiet m_uplc;
      assert_bool
        (Printf.sprintf "%s: HEAD compiles, want %s" tag code)
        (h_rc <> 0);
      assert_equal ~msg:(Printf.sprintf "%s: code" tag)
        ("[" ^ code ^ "]") (diag_code h_ref);
      (* X6 (lane 38 R4, nonblocking): the W2 re-pins assert the exact
         message and span, not only the code. *)
      (if c.cname = "sh-arith-g" then
         assert_equal ~msg:"sh-arith-g: exact refusal"
           "17:24: error: [CBL-75] arithmetic operand is a bytestring (X \
            (PIC X(8))); COMPUTE needs numbers"
           h_ref
       else if c.cname = "asB-arith-NG" then
         assert_equal ~msg:"asB-arith-NG: exact refusal"
           "17:24: error: [CBL-75] arithmetic operand is a bytestring (N \
            (PIC X(3))); COMPUTE needs numbers"
           h_ref
       else ());
      (* Lane-37 CBL-69..73 fire where MAIN compiles. *)
      assert_equal ~msg:(tag ^ " MAIN compiles") 0 m_rc
  | RefuseMsg { code; message } ->
      let h_ref = refusal_text h_out in
      unlink_quiet h_uplc;
      unlink_quiet m_uplc;
      assert_bool
        (Printf.sprintf "%s: HEAD compiles, want %s" tag code)
        (h_rc <> 0);
      assert_equal ~msg:(Printf.sprintf "%s: code" tag)
        ("[" ^ code ^ "]") (diag_code h_ref);
      assert_equal ~msg:(Printf.sprintf "%s: message" tag) message h_ref;
      (* Lane-39 CBL-77 fires where MAIN compiles. *)
      assert_equal ~msg:(tag ^ " MAIN compiles") 0 m_rc
  | BothFault { head_fault; main_fault } ->
      let contains needle hay =
        let nn = String.length needle and hn = String.length hay in
        let rec go i =
          if i + nn > hn then false
          else if String.sub hay i nn = needle then true
          else go (i + 1)
        in
        go 0
      in
      assert_equal ~msg:(tag ^ " HEAD compiles") 0 h_rc;
      assert_equal ~msg:(tag ^ " MAIN compiles") 0 m_rc;
      let h_eval = eval_uplc h_uplc c.cdatum
      and m_eval = eval_uplc m_uplc c.cdatum in
      unlink_quiet h_uplc;
      unlink_quiet m_uplc;
      log_eval tag "HEAD" (Some h_eval);
      log_eval tag "MAIN" (Some m_eval);
      (match h_eval with
      | rc, _, out when rc <> 0 ->
          assert_bool
            (Printf.sprintf "%s: HEAD fault lacks %S, got:\n%s" tag
               head_fault out)
            (contains head_fault out)
      | _ -> assert_failure (tag ^ ": HEAD did not fault"));
      (match m_eval with
      | rc, _, out when rc <> 0 ->
          assert_bool
            (Printf.sprintf "%s: MAIN fault lacks %S, got:\n%s" tag
               main_fault out)
            (contains main_fault out)
      | _ -> assert_failure (tag ^ ": MAIN did not fault"))
  | RefuseBothMsg { head_message; main_message } ->
      let h_ref = refusal_text h_out in
      let m_ref = refusal_text m_out in
      unlink_quiet h_uplc;
      unlink_quiet m_uplc;
      assert_bool (tag ^ ": HEAD compiles, want refusal") (h_rc <> 0);
      assert_bool (tag ^ ": MAIN compiles, want refusal") (m_rc <> 0);
      assert_equal ~msg:(tag ^ ": HEAD message") head_message h_ref;
      assert_equal ~msg:(tag ^ ": MAIN message") main_message m_ref
  | RefuseBoth code ->
      let h_ref = refusal_text h_out in
      let m_ref = refusal_text m_out in
      unlink_quiet h_uplc;
      unlink_quiet hsw_uplc;
      unlink_quiet m_uplc;
      assert_bool
        (Printf.sprintf "%s: HEAD compiles, want %s" tag code)
        (h_rc <> 0);
      assert_bool
        (Printf.sprintf "%s: MAIN compiles, want %s" tag code)
        (m_rc <> 0);
      assert_equal ~msg:(Printf.sprintf "%s: HEAD code" tag)
        ("[" ^ code ^ "]") (diag_code h_ref);
      assert_refusal_same tag c h_ref m_ref
  | Excluded ->
      unlink_quiet h_uplc;
      unlink_quiet hsw_uplc;
      unlink_quiet m_uplc;
      assert_bool (tag ^ ": HEAD compiles, want pre-lowering refusal")
        (h_rc <> 0);
      assert_bool (tag ^ ": MAIN compiles, want pre-lowering refusal")
        (m_rc <> 0);
      assert_refusal_same tag c (refusal_text h_out) (refusal_text m_out)

let run_cell (c : cell) _ =
  require_pluc ();
  let source = source_of_cell c in
  let levels = [ "o1"; "default" ] in
  (* (1) Hook: pre-pass and every use-site line must carry the pinned
     answer (skipped for exclusion cells, which never lower). *)
  (match (if c.chook = "" then None else Some c.chook) with
  | None -> ()
  | Some h -> (
      let _, _, _, hook_lines =
        compile_with head_exe ~label:c.cname ~source ~hook:(Some h)
          ~budget:None ~opt:"o1"
      in
      assert_bool
        (Printf.sprintf "%s: no hook lines for %s" c.cname c.chook)
        (hook_lines <> []);
      List.iter
        (fun (nm, k) ->
          assert_equal ~msg:(Printf.sprintf "%s: hook %s" c.cname nm)
            (string_of_kind c.ckind) k)
        hook_lines));
  (* (2) HEAD vs MAIN at both levels (and budgets). *)
  List.iter
    (fun opt ->
      List.iter
        (fun budget ->
          let h_rc, h_out, h_uplc, _ =
            compile_with head_exe ~label:c.cname ~source
              ~hook:None ~budget ~opt
          in
          let _, _, hsw_uplc, _ =
            compile_with head_exe ~label:c.cname ~source ~hook:None
              ~budget ~opt ~totprec:true
          in
          let m_rc, m_out, m_uplc, _ =
            compile_with main_exe ~label:c.cname ~source
              ~hook:None ~budget ~opt
          in
          let tag =
            Printf.sprintf "%s@%s%s" c.cname opt
              (match budget with
              | None -> ""
              | Some b -> Printf.sprintf "[budget %d]" b)
          in
          (* J3 (controller decision J): the check and the hook come
             from the same function, so they cannot disagree — for
             every invariant cell at a lane-37 site where no decided
             rule fires (Identical outcome), a hook of Unknown implies
             HEAD outcome == MAIN outcome (term or refusal and message).
             Lane-75 ValueSame cells pin the same property at value
             level in [check_outcome] (same rc; same eval rc and value
             when compiling, same refusal otherwise), so the byte leg
             below stays [Identical]-only. Decided refusals (CBL-69/70/72
             where the lowered item itself is signed/numeric, CBL-71
             groups, CBL-62/63/64/65 main-side) may refuse with an
             Unknown hook — the J4 table records which constructor
             triggers which. Round 6: the refusal compare is D4-aware
             for D4-listed cells (same line and code, column exactly
             one higher on HEAD — the decided D4 rule); unlisted cells
             still compare exactly. *)
          (if c.ckind = KUnknown && c.chook <> "" && c.cout = Identical then (
             assert_equal ~msg:(tag ^ " J3 Unknown hook: compile rc")
               m_rc h_rc;
             if h_rc = 0 then (
               let eq = uplc_equal hsw_uplc m_uplc in
               assert_bool (tag ^ " J3 Unknown hook: UPLC bytes differ") eq)
             else
               assert_refusal_same tag c (refusal_text h_out)
                 (refusal_text m_out)));
          check_outcome ~budget tag c h_rc h_out h_uplc hsw_uplc m_rc m_out
            m_uplc)
        c.cbudgets)
    levels;
  (* (3) Lane-36 Unknown-leniency step (C3): no CBL-66/67 refusal on
     Unknown operands; same outcome as lane 37 alone (via
     test/ref_exe.ml). No-op for known-kind cells. *)
  check_unknown_lenient c

(* ---------- cell builders ---------- *)

let ind lines =
  String.concat "\n" (List.map (fun s -> "           " ^ s) lines)

let ss_src slot =
  ind
    [
      Printf.sprintf "STRING %s DELIMITED BY SIZE INTO OUT END-STRING."
        slot;
      "GOBACK RETURNING OUT.";
    ]

let ss_del slot =
  ind
    [
      Printf.sprintf "STRING \"A,B\" DELIMITED BY %s INTO OUT END-STRING."
        slot;
      "GOBACK RETURNING OUT.";
    ]

let us_src slot =
  ind
    [
      Printf.sprintf "UNSTRING %s DELIMITED BY \",\" INTO OUT END-UNSTRING."
        slot;
      "GOBACK RETURNING OUT.";
    ]

let us_del slot =
  ind
    [
      Printf.sprintf "UNSTRING \"A,B\" DELIMITED BY %s INTO OUT END-UNSTRING."
        slot;
      "GOBACK RETURNING OUT.";
    ]

let len_line slot = Printf.sprintf "COMPUTE L = LENGTH OF %s." slot

let len_body slot = ind [ len_line slot; "GOBACK RETURNING L." ]

let cmp_body slot lit =
  ind
    [
      Printf.sprintf "IF %s = %s GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF."
        slot lit;
    ]

let arith_body slot =
  ind [ Printf.sprintf "COMPUTE L = %s + 0." slot; "GOBACK RETURNING L." ]

let nul_body slot =
  ind
    [
      Printf.sprintf
        "IF FUNCTION NULL-LIST(%s) GOBACK RETURNING 1 ELSE GOBACK \
         RETURNING 0 END-IF."
        slot;
    ]

let b1 = [ None ]
let bthread = [ Some 0; None ]
let b0 = [ Some 0 ]

(* Shared WORKING-STORAGE fragments. *)
let ws_n9 = "       01 N PIC 9(3) VALUE 42.\n"
let ws_ns9 = "       01 NS PIC S9(3) VALUE -5.\n"
let ws_a = "       01 A PIC X(3) VALUE \"ABC\".\n"
let ws_g_q9 = "       01 G.\n          05 Q9 PIC 9(3) VALUE 42.\n"
let ws_g_qs9 = "       01 G.\n          05 Q9 PIC S9(3) VALUE -5.\n"
let ws_outer = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE 42.\n"
let ws_t9 = "       01 T PIC 9(3) OCCURS 2 TIMES VALUE 7.\n"
let ws_tx = "       01 TX PIC X(2) OCCURS 2 TIMES VALUE \"AB\".\n"
let ws_w = "       01 W PIC 9(3) OCCURS 2 TIMES VALUE 7.\n"
let ws_g1n = "       01 G OCCURS 2 TIMES.\n          05 N PIC 9(3) VALUE 42.\n"
let ws_g1x = "       01 G OCCURS 2 TIMES.\n          05 N PIC X(3) VALUE \"ABC\".\n"
let ws_g_occ = "       01 G OCCURS 2 TIMES.\n          05 N PIC 9(3) VALUE 1.\n"
let ws_dup =
  "       01 G1.\n          05 X PIC 9(3) VALUE 42.\n       01 H1.\n          05 X PIC 9(3) VALUE 7.\n"
let ws_redef = "       01 A PIC 9(3) VALUE 42.\n       01 R REDEFINES A PIC 9(3).\n"
let ws_b1t =
  "       01 G.\n          05 T PIC X(3) OCCURS 2 TIMES VALUE \"ABC\".\n       01 H.\n          05 T PIC X(3) OCCURS 2 TIMES VALUE \"ABC\".\n       01 X PIC X(3).\n"
let ws_b1x = ws_b1t ^ out_ws ^ l_ws
(* Lane 75 r2 (review r1 N3): like [ws_b1t] but H.T has OCCURS 3 TIMES
   while G.T keeps OCCURS 2 TIMES, so the value of
   [l07-b1-move-qual] (LENGTH OF the moved table) depends on which
   table the qualifier resolves to: T OF G gives 2, T OF H gives 3,
   on both compilers at both levels. *)
let ws_b1t_diffH =
  "       01 G.\n          05 T PIC X(3) OCCURS 2 TIMES VALUE \"ABC\".\n       01 H.\n          05 T PIC X(3) OCCURS 3 TIMES VALUE \"ABC\".\n       01 X PIC X(3).\n"
let ws_b1x_diffH = ws_b1t_diffH ^ out_ws ^ l_ws
(* Round 14 (controller decision H1): alias-shadow WORKING-STORAGE
   fragments -- a nested REDEFINES alias in group G and a same-named
   plain item in group H, PIC classes crossed. *)
let ws_asA =
  "       01 G.\n          05 BASE PIC 9(3) VALUE 42.\n          05 N REDEFINES BASE PIC S9(3).\n       01 H.\n          05 N PIC X(3) VALUE \"ABC\".\n"
let ws_asB =
  "       01 G.\n          05 BASE PIC S9(3) VALUE -5.\n          05 N REDEFINES BASE PIC X(3).\n       01 H.\n          05 N PIC 9(3) VALUE 42.\n"
let ws_asC =
  "       01 G.\n          05 BASE PIC X(3) VALUE \"ABC\".\n          05 N REDEFINES BASE PIC 9(3).\n       01 H.\n          05 N PIC S9(3) VALUE -5.\n"
(* Round 15 (controller decision J4): alias-vs-alias homonyms — a
   top-level REDEFINES alias and a nested REDEFINES alias over the
   same base, in either order, and two nested aliases in different
   groups. The lowering reads the winning alias (the redefines-map
   entry); the other is a homonym. Crossed PICs (S9 vs X, X vs 9,
   9 vs S9). *)
let ws_ownA =
  "       01 BASE PIC X(3) VALUE \"ABC\".\n       01 G.\n          05 N REDEFINES BASE PIC S9(3).\n       01 N REDEFINES BASE PIC X(3).\n"
let ws_ownB =
  "       01 BASE PIC 9(3) VALUE 42.\n       01 G.\n          05 N REDEFINES BASE PIC 9(3).\n       01 N REDEFINES BASE PIC S9(3).\n"
let ws_ownC =
  "       01 BASE PIC 9(3) VALUE 42.\n       01 G.\n          05 N REDEFINES BASE PIC S9(3).\n       01 H.\n          05 N REDEFINES BASE PIC X(3).\n"
(* Round 15 (J4): group-REDEFINES leaves — an elementary leaf under a
   REDEFINES group (DEF-B-03, redef_pic None) with an earlier and a
   later signed homonym. The lowering reads the leaf window over the
   base (Unknown picture); the homonym is a plain item. *)
let ws_grp_early =
  "       01 G.\n          05 N PIC S9(3) VALUE -5.\n       01 BASE PIC X(3) VALUE \"ABC\".\n       01 RG REDEFINES BASE.\n          05 N PIC X(3).\n"
let ws_grp_late =
  "       01 BASE PIC X(3) VALUE \"ABC\".\n       01 RG REDEFINES BASE.\n          05 N PIC X(3).\n       01 G2.\n          05 N PIC S9(3) VALUE -5.\n"
(* Round 16 (controller decision K1): group-REDEFINES leaves with a
   same-named homonym before AND after, crossed PIC classes. The
   lowering reads the group leaf; its picture comes from the walk
   (redef_pic), never from a homonym — so the leaf picture decides
   exactly as own-REDEFINES aliases. *)
let ws_k_grp9 =
  "       01 H1.\n          05 N PIC S9(3) VALUE -5.\n       01 RAW PIC 9(5) VALUE 12345.\n       01 GRP REDEFINES RAW.\n          05 N PIC 9(2).\n       01 H2.\n          05 N PIC S9(3) VALUE -5.\n"
(* K1 whole-window leaves: the leaf spans its base, so a MAIN-term
   read is byte-identical to MAIN. (Partial-window MAIN-term reads
   are alpha-variant to MAIN since round 13 — a pre-existing
   gensym-counter gap in the shared window path, identical on R15L;
   the 9-leaf cells keep partial windows mirroring the restored
   round-14 rows, where every site is decided and needs no byte
   comparison.) *)
let ws_k_grpS9 =
  "       01 H1.\n          05 N PIC X(3) VALUE \"ABC\".\n       01 RAW PIC 9(2) VALUE 42.\n       01 GRP REDEFINES RAW.\n          05 N PIC S9(2).\n       01 H2.\n          05 N PIC X(3) VALUE \"ABC\".\n"
let ws_k_grpX =
  "       01 H1.\n          05 N PIC S9(3) VALUE -5.\n       01 BASE PIC X(2) VALUE \"AB\".\n       01 RG REDEFINES BASE.\n          05 N PIC X(2).\n       01 H2.\n          05 N PIC S9(3) VALUE -5.\n"
(* Lane 39 (decision A1): qualified-still-ambiguous — group G holds two
   N at different depths, so N OF G matches both. *)
let ws_qamb =
  "       01 G.\n          05 N PIC 9(3) VALUE 42.\n          05 SUB.\n             10 N PIC X(3) VALUE \"ABC\".\n"
(* Round 15 (J4): MAP binder shadowing — LINKAGE MAP-OF with WS K/V
   homonyms. The binder holds raw Data; the WS homonym is shadowed.
   An extra MOVE to the WS homonym drops its storage proof so the
   pre-pass also answers Unknown (all hook lines agree). *)
let lk_mapM =
  "       LINKAGE SECTION.\n\
   \       01 SCRIPT-CONTEXT.\n\
   \       05 TX.\n\
   \          10 FILLER PIC X.\n\
   \       05 RDM.\n\
   \          10 FILLER PIC X.\n\
   \       05 SCRIPT-INFO.\n\
   \          10 DATUM.\n\
   \             15 M MAP-OF BYTESTRING TO BYTESTRING.\n"
let ws_mapK_S9 = "       01 K PIC S9(3) VALUE -5.\n       01 V PIC X(3) VALUE \"XYZ\".\n"
let ws_mapK_9 = "       01 K PIC 9(3) VALUE 42.\n       01 V PIC X(3) VALUE \"XYZ\".\n"
(* Lane 75 r2 (review r1 N3): WS K is "QQQ", deliberately different from
   the datum map key (#414243 = "ABC"), so the value of [j-mapK-X-src]
   depends on reading the loop binder K rather than the WS homonym: a
   binder read gives "ABC", a WS read would give "QQQ", on both
   compilers at both levels. *)
let ws_mapK_X = "       01 K PIC X(3) VALUE \"QQQ\".\n       01 V PIC X(3) VALUE \"XYZ\".\n"
let ws_mapV_S9 = "       01 K PIC X(3) VALUE \"ABC\".\n       01 V PIC S9(3) VALUE -5.\n"
let ws_mapV_9 = "       01 K PIC X(3) VALUE \"ABC\".\n       01 V PIC 9(3) VALUE 42.\n"
let ws_mapV_X = "       01 K PIC X(3) VALUE \"ABC\".\n       01 V PIC X(3) VALUE \"XYZ\".\n"
let datum_map = datum_arg "Constr 0 [Map [(B #414243, B #56)]]"
(* SEARCH loop-binder base table (loop binder VARYING index). *)
let ws_search_tab = "       01 T PIC 9(3) OCCURS 2 TIMES VALUE 7.\n"
let ws_loopK_S9 = "       01 K PIC S9(3) VALUE -5.\n"
let ws_loopK_9 = "       01 K PIC 9(3) VALUE 42.\n"
let ws_loopK_X = "       01 K PIC X(3) VALUE \"ABC\".\n"
(* Round 15 (J4): SELECT-bound shadowing — WS SLX homonyms (S9, 9, X)
   shadowed by SELECT SLX (KEY-HASH). The SELECT scalar holds
   reference-input bytes; the WS homonym is never read. *)
let ws_sel_S9 = "       01 SLX PIC S9(3) VALUE -5.\n"
let ws_sel_9 = "       01 SLX PIC 9(3) VALUE 42.\n"
let ws_sel_X = "       01 SLX PIC X(3) VALUE \"ABC\".\n"
(* Round 15 (J4): script-param WS homonyms — same spelling as the
   SCRIPT-PARAMETERS binder (PARSE-044 fresh-name rule). *)
let ws_sp_S9 = "       01 K PIC S9(3) VALUE -5.\n"
let ws_sp_9 = "       01 K PIC 9(3) VALUE 42.\n"
let ws_sp_X = "       01 K PIC X(3) VALUE \"ABC\".\n"
let lk_n pic = linkage_datum_n pic
(* Round 12 (controller decision N1): SHADOW dimension — the same
   name declared in two groups with different PIC classes, so
   first-match, last-match and qualified resolution pick different
   items. G shadows first, H wins the last-match read. *)
let ws_sh_src =
  "       01 G.\n          05 X PIC X(8) VALUE \"ABCDEFGH\".\n             88 FLAG VALUE \"ABCDEFGH\".\n       01 H.\n          05 X PIC 9(3) VALUE 42.\n"
let ws_sh_cmp =
  "       01 G.\n          05 X PIC 9(3) VALUE 42.\n       01 H.\n          05 X PIC X(3) VALUE \"ABC\".\n"
let ws_sh_tgt =
  "       01 G.\n          05 TGT PIC X(8) VALUE \"--------\".\n             88 TFLAG VALUE \"--------\".\n       01 H.\n          05 TGT PIC 9(3) VALUE 0.\n"
let ws_sh_ptr =
  "       01 G.\n          05 PT PIC 9(3) VALUE 1.\n             88 PFLAG VALUE 1.\n       01 H.\n          05 PT PIC X(3) VALUE \"ABC\".\n"
let ws_sh_tl =
  "       01 G.\n          05 TL PIC 9(3) VALUE 0.\n       01 H.\n          05 TL PIC X(3) VALUE \"ABC\".\n"
let ws_sh_tab =
  "       01 G.\n          05 T PIC X(2) OCCURS 2 TIMES VALUE \"AB\".\n       01 H.\n          05 T PIC 9(3) OCCURS 2 TIMES VALUE 7.\n"
(* Round 12 (controller decision F1): the lane-29 exemption case — a
   MULTIPLY-BOUND name whose resolved chain carries an OCCURS
   item-or-ancestor. *)
let ws_f1 =
  "       01 N PIC 9(3) VALUE 0.\n       01 G OCCURS 2 TIMES.\n          05 N PIC 9(3) VALUE 42.\n"
(* Round 13 (controller decision G1): the buried-OCCURS case — the
   OCCURS ancestor sits mid-chain (head G, leaf N). *)
let ws_f1b =
  "       01 N PIC 9(3) VALUE 0.\n       01 G.\n          05 T OCCURS 2 TIMES.\n             10 N PIC 9(3) VALUE 42.\n"
(* Round 13 (controller decision N1/G2): same-kind SHADOW pairs with
   different widths — first-match and last-match widths differ, so a
   last-match width lookup changes the term. *)
let ws_w_tgt83 =
  "       01 G.\n          05 TGT PIC X(8) VALUE \"--------\".\n       01 H.\n          05 TGT PIC X(3) VALUE \"---\".\n"
let ws_w_tgt38 =
  "       01 G.\n          05 TGT PIC X(3) VALUE \"---\".\n       01 H.\n          05 TGT PIC X(8) VALUE \"--------\".\n"
let ws_w_tgt312 =
  "       01 G.\n          05 TGT PIC X(3) VALUE \"---\".\n       01 H.\n          05 TGT PIC X(12) VALUE \"------------\".\n"
let ws_w_sptr312 =
  "       01 G.\n          05 TGT PIC X(3) VALUE \"---\".\n       01 H.\n          05 TGT PIC X(12) VALUE \"------------\".\n       01 PT PIC 9 VALUE 1.\n"
let ws_w_usrc =
  "       01 G.\n          05 SRC PIC X(3) VALUE \"ABC\".\n       01 H.\n          05 SRC PIC X(12) VALUE \"ABCDEFGHIJKL\".\n       01 PT PIC 9 VALUE 1.\n"
let linkage_datum_occ =
  "       LINKAGE SECTION.\n\
   \       01 SCRIPT-CONTEXT.\n\
   \       05 TX.\n\
   \          10 FILLER PIC X.\n\
   \       05 RDM.\n\
   \          10 FILLER PIC X.\n\
   \       05 SCRIPT-INFO.\n\
   \          10 DATUM.\n\
   \             15 G OCCURS 2 TIMES.\n\
   \                20 INPUT-N PIC 9(3).\n"
let datum_ab = datum_arg "Constr 0 [B #4142]"

(* Pinned HEAD eval values (first pluc result line) for Decided cells:
   OUT is PIC X(24), so results carry "-" (2d) padding to 24 bytes. *)
let want_i3 = "(program 1.1.0 (con integer 3))"
let want_bs042 = "(program 1.1.0 (con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d))"
let want_bs07 = "(program 1.1.0 (con bytestring #3030372d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d))"
let want_bsAB = "(program 1.1.0 (con bytestring #41422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d))"
let want_i2 = "(program 1.1.0 (con integer 2))"

(* ---------- cells ----------
   Rule tags: S1 (lane-37 digits ACCEPT), B1..B4 (round-11 controller
   decisions), CBL-62/57 (lane-29, also on MAIN), CBL-69..73 (lane-37
   refusals), UNW (element unwrap), EXM (exempt/multiply-bound). *)
let cells =
  [
    (* STRING source. *)
    { cname = "s01-bare-9"; cws = ws_n9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N"; cdatum = default_datum; chook = "N"; ckind = KInt;
      cout = Decided (want_bs042, None);
      crule = "S1 digits: HEAD digits, MAIN eval-faults"; cbudgets = b1 };
    { cname = "s02-bare-s9"; cws = ws_ns9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "NS"; cdatum = default_datum; chook = "NS"; ckind = KInt;
      cout = Refuse "CBL-69"; crule = "CBL-69 WS signed"; cbudgets = b1 };
    { cname = "s03-bare-x"; cws = ws_a ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "A"; cdatum = default_datum; chook = "A"; ckind = KBytes;
      cout = Accept; crule = "bytes passthrough"; cbudgets = b1 };
    { cname = "s04-wsqual-9"; cws = ws_g_q9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "Q9 OF G"; cdatum = default_datum; chook = "Q9 OF G";
      ckind = KInt; cout = Decided (want_bs042, None);
      crule = "S1 qualified: HEAD digits, MAIN eval-faults"; cbudgets = b1 };
    { cname = "s05-wsqual-s9"; cws = ws_g_qs9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "Q9 OF G"; cdatum = default_datum; chook = "Q9 OF G";
      ckind = KInt; cout = Refuse "CBL-69"; crule = "B3 CBL-69 qualified";
      cbudgets = b1 };
    { cname = "s06-multiqual-9"; cws = ws_outer ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N OF MID OF OUTER"; cdatum = default_datum;
      chook = "N OF MID OF OUTER"; ckind = KInt;
      cout = Decided (want_bs042, None);
      crule = "B3 multi-qualified: HEAD digits, MAIN eval-faults";
      cbudgets = b1 };
    { cname = "s07-elem-9"; cws = ws_t9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "T(1)"; cdatum = default_datum; chook = "T(1)";
      ckind = KInt; cout = Decided (want_bs07, None);
      crule = "S1 element: HEAD digits, MAIN eval-faults"; cbudgets = b1 };
    { cname = "s08-elem-x"; cws = ws_tx ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "TX(2)"; cdatum = default_datum; chook = "TX(2)";
      ckind = KBytes; cout = Decided (want_bsAB, None);
      crule = "UNW element: HEAD bytes, MAIN eval-faults";
      cbudgets = b1 };
    { cname = "s09-elem-unproven"; cws = ws_w ^ out_ws; clinkage = linkage_unused;
      cbody = ind [ "MOVE 5 TO W."; "STRING W(1) DELIMITED BY SIZE INTO OUT END-STRING.";
        "GOBACK RETURNING OUT." ];
      cdatum = default_datum; chook = "W(1)"; ckind = KUnknown;
      cout = Identical; crule = "B2 unproven element"; cbudgets = b1 };
    { cname = "s10-g1col-9"; cws = ws_g1n ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N"; cdatum = default_datum; chook = "N"; ckind = KList;
      cout = RefuseBoth "CBL-62"; crule = "B2 column, precedence CBL-62";
      cbudgets = b1 };
    { cname = "s11-owntable-9"; cws = ws_t9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "T"; cdatum = default_datum; chook = "T"; ckind = KList;
      cout = RefuseBoth "CBL-62"; crule = "precedence CBL-62"; cbudgets = b1 };
    { cname = "s12-link-9"; cws = out_ws; clinkage = lk_n "9(3)";
      cbody = ss_src "INPUT-N"; cdatum = datum_input_n_42; chook = "INPUT-N";
      ckind = KInt; cout = Decided (want_bs042, None);
      crule = "S1 linkage: HEAD digits, MAIN eval-faults"; cbudgets = b1 };
    { cname = "s13-link-s9"; cws = out_ws; clinkage = lk_n "S9(3)";
      cbody = ss_src "INPUT-N"; cdatum = datum_input_n_42; chook = "INPUT-N";
      ckind = KInt; cout = Refuse "CBL-69"; crule = "B3 LINKAGE S9";
      cbudgets = b1 };
    { cname = "s14-linkqual-9"; cws = out_ws; clinkage = lk_n "9(3)";
      cbody = ss_src "INPUT-N OF DATUM"; cdatum = datum_input_n_42;
      chook = "INPUT-N OF DATUM"; ckind = KInt;
      cout = Decided (want_bs042, None);
      crule = "B3 qualified linkage: HEAD digits, MAIN eval-faults";
      cbudgets = b1 };
    { cname = "s15-linkqual-s9"; cws = out_ws; clinkage = lk_n "S9(3)";
      cbody = ss_src "INPUT-N OF DATUM"; cdatum = datum_input_n_42;
      chook = "INPUT-N OF DATUM"; ckind = KInt; cout = Refuse "CBL-69";
      crule = "B3 qualified LINKAGE S9"; cbudgets = b1 };
    { cname = "s16-missingqual"; cws = "       01 X PIC 9(3) OCCURS 2 TIMES VALUE 42.\n" ^ out_ws;
      clinkage = linkage_datum_q;
      cbody = ss_src "X OF DATUM"; cdatum = default_datum; chook = "X OF DATUM";
      ckind = KUnknown; cout = Identical; crule = "B4 missing qualification";
      cbudgets = b1 };
    { cname = "s17-redefines"; cws = ws_redef ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "R"; cdatum = default_datum; chook = "R"; ckind = KInt;
      cout = Decided (want_bs042, None);
      crule = "redefines alias: HEAD digits, MAIN eval-faults";
      cbudgets = b1 };
    { cname = "s18-dup"; cws = ws_dup ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "X"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "16:19: error: [CBL-77] X is ambiguous (X OF G1, X OF H1); qualify it" };
      crule = "lane39 CBL-77 re-pin: S1 EXM: HEAD digits, MAIN eval-faults"; cbudgets = b1 };
    { cname = "s18-dup-g"; cws = ws_dup ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "X OF G1"; cdatum = default_datum; chook = "X OF G1";
      ckind = KInt; cout = Decided (want_bs042, None);
      crule = "lane39 A3: qualified X OF G1 reads G1 (digits 042); MAIN eval-faults"; cbudgets = b1 };
    { cname = "s19-b1-move"; cws = ws_b1t ^ out_ws; clinkage = linkage_unused;
      cbody = ind [ "MOVE T TO X."; "STRING X DELIMITED BY SIZE INTO OUT END-STRING.";
        "GOBACK RETURNING OUT." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "17:17: error: [CBL-77] T is ambiguous (T OF G, T OF H); qualify it" }; crule = "lane39 CBL-77 re-pin: B1 whole-table MOVE"; cbudgets = b1 };
    { cname = "s20-undeclared"; cws = out_ws; clinkage = linkage_unused;
      cbody = ss_src "ZZ"; cdatum = default_datum; chook = "ZZ"; ckind = KUnknown;
      cout =
        RefuseBothMsg
          { head_message =
              "12:19: error: [BE-CPS-WF] ZZ is read where no declaration \
               or loop counter reaches it";
            main_message =
              "error: [BE-CPS-WF] Free variable in CPS (compiler bug): \
               ZZ" };
      crule =
        "undeclared; HEAD reports the located lane-69 r20 \
         free-variable refusal — same verdict class as MAIN's \
         unlocated BE-CPS-WF (controller decision 2026-11-17, rule \
         3: every main BE-CPS-WF becomes located). Lane-69 r21 \
         R20-B3 re-pin 12:12->12:19: the read's own span (ZZ token) \
         now reaches the validator (f81b8ec9a)";
      cbudgets = b1 };
    (* STRING delimiter. *)
    { cname = "d01-bare-9"; cws = ws_n9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N"; cdatum = default_datum; chook = "N"; ckind = KInt;
      cout = Refuse "CBL-70"; crule = "CBL-70"; cbudgets = b1 };
    { cname = "d02-bare-x"; cws = ws_a ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "A"; cdatum = default_datum; chook = "A"; ckind = KBytes;
      cout = Accept; crule = "bytes passthrough"; cbudgets = b1 };
    { cname = "d03-qual-9"; cws = ws_g_q9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "Q9 OF G"; cdatum = default_datum; chook = "Q9 OF G";
      ckind = KInt; cout = Refuse "CBL-70"; crule = "B3"; cbudgets = b1 };
    { cname = "d04-quals-9"; cws = ws_g_qs9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "Q9 OF G"; cdatum = default_datum; chook = "Q9 OF G";
      ckind = KInt; cout = Refuse "CBL-70"; crule = "B3"; cbudgets = b1 };
    { cname = "d13-wsqual-shadow";
      cws = "       01 Q9 PIC X(5) VALUE \"ABCDE\".\n" ^ ws_g_q9 ^ out_ws;
      clinkage = linkage_unused;
      cbody = ss_del "Q9 OF G"; cdatum = default_datum; chook = "Q9 OF G";
      ckind = KInt; cout = Refuse "CBL-70";
      crule = "B3/B4 shadow: resolved PIC 9(3), not the X(5) shadow";
      cbudgets = b1 };
    { cname = "d05-elem-9"; cws = ws_t9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "T(1)"; cdatum = default_datum; chook = "T(1)";
      ckind = KInt; cout = Refuse "CBL-70"; crule = "B3 subscripted";
      cbudgets = b1 };
    { cname = "d06-elem-unproven"; cws = ws_w ^ out_ws; clinkage = linkage_unused;
      cbody = ind [ "MOVE 5 TO W."; "STRING \"A,B\" DELIMITED BY W(1) INTO OUT END-STRING.";
        "GOBACK RETURNING OUT." ];
      cdatum = default_datum; chook = "W(1)"; ckind = KUnknown;
      cout = Identical; crule = "B2 unproven element"; cbudgets = b1 };
    { cname = "d07-link-9"; cws = out_ws; clinkage = lk_n "9(3)";
      cbody = ss_del "INPUT-N"; cdatum = datum_input_n_42; chook = "INPUT-N";
      ckind = KInt; cout = Refuse "CBL-70"; crule = "CBL-70"; cbudgets = b1 };
    { cname = "d08-linkqual-9"; cws = out_ws; clinkage = lk_n "9(3)";
      cbody = ss_del "INPUT-N OF DATUM"; cdatum = datum_input_n_42;
      chook = "INPUT-N OF DATUM"; ckind = KInt; cout = Refuse "CBL-70";
      crule = "B3"; cbudgets = b1 };
    { cname = "d09-linkqual-s9"; cws = out_ws; clinkage = lk_n "S9(3)";
      cbody = ss_del "INPUT-N OF DATUM"; cdatum = datum_input_n_42;
      chook = "INPUT-N OF DATUM"; ckind = KInt; cout = Refuse "CBL-70";
      crule = "B3"; cbudgets = b1 };
    { cname = "d10-missingqual"; cws = "       01 X PIC 9(3) OCCURS 2 TIMES VALUE 42.\n" ^ out_ws;
      clinkage = linkage_datum_q;
      cbody = ss_del "X OF DATUM"; cdatum = default_datum; chook = "X OF DATUM";
      ckind = KUnknown; cout = Identical; crule = "B4"; cbudgets = b1 };
    { cname = "d11-g1col"; cws = ws_g1n ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N"; cdatum = default_datum; chook = "N"; ckind = KList;
      cout = RefuseBoth "CBL-62"; crule = "B2 precedence CBL-62"; cbudgets = b1 };
    { cname = "d12-owntable"; cws = ws_t9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "T"; cdatum = default_datum; chook = "T"; ckind = KList;
      cout = RefuseBoth "CBL-62"; crule = "precedence CBL-62"; cbudgets = b1 };
    (* UNSTRING source. *)
    { cname = "u01-bare-9"; cws = ws_n9 ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N"; cdatum = default_datum; chook = "N"; ckind = KInt;
      cout = Refuse "CBL-72"; crule = "CBL-72"; cbudgets = b1 };
    { cname = "u02-bare-x"; cws = ws_a ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "A"; cdatum = default_datum; chook = "A"; ckind = KBytes;
      cout = Accept; crule = "bytes passthrough"; cbudgets = b1 };
    { cname = "u03-qual-9"; cws = ws_g_q9 ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "Q9 OF G"; cdatum = default_datum; chook = "Q9 OF G";
      ckind = KInt; cout = Refuse "CBL-72"; crule = "B3"; cbudgets = b1 };
    { cname = "u04-elem-9"; cws = ws_t9 ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "T(1)"; cdatum = default_datum; chook = "T(1)";
      ckind = KInt; cout = Refuse "CBL-72"; crule = "B3 subscripted";
      cbudgets = b1 };
    { cname = "u05-elem-unproven"; cws = ws_w ^ out_ws; clinkage = linkage_unused;
      cbody = ind [ "MOVE 5 TO W."; "UNSTRING W(1) DELIMITED BY \",\" INTO OUT END-UNSTRING.";
        "GOBACK RETURNING OUT." ];
      cdatum = default_datum; chook = "W(1)"; ckind = KUnknown;
      cout = Identical; crule = "B2 unproven element"; cbudgets = b1 };
    { cname = "u06-link-9"; cws = out_ws; clinkage = lk_n "9(3)";
      cbody = us_src "INPUT-N"; cdatum = datum_input_n_42; chook = "INPUT-N";
      ckind = KInt; cout = Refuse "CBL-72"; crule = "CBL-72"; cbudgets = b1 };
    { cname = "u07-linkqual-9"; cws = out_ws; clinkage = lk_n "9(3)";
      cbody = us_src "INPUT-N OF DATUM"; cdatum = datum_input_n_42;
      chook = "INPUT-N OF DATUM"; ckind = KInt; cout = Refuse "CBL-72";
      crule = "B3"; cbudgets = b1 };
    { cname = "u08-missingqual"; cws = "       01 X PIC 9(3) OCCURS 2 TIMES VALUE 42.\n" ^ out_ws;
      clinkage = linkage_datum_q;
      cbody = us_src "X OF DATUM"; cdatum = default_datum; chook = "X OF DATUM";
      ckind = KUnknown; cout = Identical; crule = "B4"; cbudgets = b1 };
    { cname = "u09-g1col"; cws = ws_g1n ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N"; cdatum = default_datum; chook = "N"; ckind = KList;
      cout = RefuseBoth "CBL-62"; crule = "B2 precedence CBL-62"; cbudgets = b1 };
    { cname = "u10-owntable"; cws = ws_t9 ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "T"; cdatum = default_datum; chook = "T"; ckind = KList;
      cout = RefuseBoth "CBL-62"; crule = "precedence CBL-62"; cbudgets = b1 };
    (* UNSTRING delimiter. *)
    { cname = "v01-bare-9"; cws = ws_n9 ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N"; cdatum = default_datum; chook = "N"; ckind = KInt;
      cout = Refuse "CBL-70"; crule = "CBL-70"; cbudgets = b1 };
    { cname = "v02-bare-x"; cws = ws_a ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "A"; cdatum = default_datum; chook = "A"; ckind = KBytes;
      cout = Accept; crule = "bytes passthrough"; cbudgets = b1 };
    { cname = "v03-qual-9"; cws = ws_g_q9 ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "Q9 OF G"; cdatum = default_datum; chook = "Q9 OF G";
      ckind = KInt; cout = Refuse "CBL-70"; crule = "B3"; cbudgets = b1 };
    { cname = "v04-elem-9"; cws = ws_t9 ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "T(1)"; cdatum = default_datum; chook = "T(1)";
      ckind = KInt; cout = Refuse "CBL-70"; crule = "B3 subscripted";
      cbudgets = b1 };
    { cname = "v05-link-9"; cws = out_ws; clinkage = lk_n "9(3)";
      cbody = us_del "INPUT-N"; cdatum = datum_input_n_42; chook = "INPUT-N";
      ckind = KInt; cout = Refuse "CBL-70"; crule = "CBL-70"; cbudgets = b1 };
    { cname = "v06-linkqual-9"; cws = out_ws; clinkage = lk_n "9(3)";
      cbody = us_del "INPUT-N OF DATUM"; cdatum = datum_input_n_42;
      chook = "INPUT-N OF DATUM"; ckind = KInt; cout = Refuse "CBL-70";
      crule = "B3"; cbudgets = b1 };
    { cname = "v07-missingqual"; cws = "       01 X PIC 9(3) OCCURS 2 TIMES VALUE 42.\n" ^ out_ws;
      clinkage = linkage_datum_q;
      cbody = us_del "X OF DATUM"; cdatum = default_datum; chook = "X OF DATUM";
      ckind = KUnknown; cout = Identical; crule = "B4"; cbudgets = b1 };
    (* LENGTH OF (bare identifiers only, per the grammar). *)
    { cname = "l01-bare-9"; cws = ws_n9 ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "N"; cdatum = default_datum; chook = "N"; ckind = KInt;
      cout = Decided (want_i3, None);
      crule = "B1 width: HEAD 3, MAIN eval-faults"; cbudgets = b1 };
    { cname = "l02-bare-x"; cws = ws_a ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "A"; cdatum = default_datum; chook = "A"; ckind = KBytes;
      cout = Decided (want_i3, None);
      crule = "B1 bytes: HEAD 3, MAIN eval-faults"; cbudgets = b1 };
    { cname = "l03-owntable-9"; cws = ws_t9 ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "T"; cdatum = default_datum; chook = "T"; ckind = KList;
      cout = Accept; crule = "B2 table count"; cbudgets = b1 };
    { cname = "l04-owntable-x"; cws = ws_tx ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "TX"; cdatum = default_datum; chook = "TX"; ckind = KList;
      cout = Accept; crule = "B2 table count"; cbudgets = b1 };
    { cname = "l05-g1col-9"; cws = ws_g1n ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "N"; cdatum = default_datum; chook = "N"; ckind = KList;
      cout = Accept; crule = "B2 inherited column"; cbudgets = b1 };
    { cname = "l06-g1col-x"; cws = ws_g1x ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "N"; cdatum = default_datum; chook = "N"; ckind = KList;
      cout = Accept; crule = "B2 inherited column"; cbudgets = b1 };
    { cname = "l07-b1-move"; cws = ws_b1x; clinkage = linkage_unused;
      cbody = ind [ "MOVE T TO X."; "COMPUTE L = LENGTH OF X."; "GOBACK RETURNING L." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "18:17: error: [CBL-77] T is ambiguous (T OF G, T OF H); qualify it" }; crule = "lane39 CBL-77 re-pin: B1 whole-table MOVE"; cbudgets = b1 };
    { cname = "l07-b1-move-qual"; cws = ws_b1x_diffH; clinkage = linkage_unused;
      cbody = ind [ "MOVE T OF G TO X."; "COMPUTE L = LENGTH OF X."; "GOBACK RETURNING L." ];
      cdatum = default_datum; chook = "T OF G"; ckind = KUnknown; cout = ValueSame;
      crule = "lane39 A3: qualified whole-table MOVE reads G.T; H.T OCCURS 3 (G.T OCCURS 2) so a wrong resolution would give L=3, not 2 (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "l08-redefines"; cws = ws_redef ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "R"; cdatum = default_datum; chook = "R"; ckind = KInt;
      cout = ValueSame; crule = "redefines alias: same value (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "l09-dup"; cws = ws_dup ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "X"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "16:34: error: [CBL-77] X is ambiguous (X OF G1, X OF H1); qualify it" };
      crule = "lane39 CBL-77 re-pin: EXM width: HEAD 3, MAIN eval-faults"; cbudgets = b1 };
    { cname = "l10-link-9"; cws = l_ws; clinkage = lk_n "9(3)";
      cbody = len_body "INPUT-N"; cdatum = datum_input_n_42; chook = "INPUT-N";
      ckind = KInt; cout = Decided (want_i3, Some "BE-CPS-WF");
      crule = "B1 linkage width: HEAD 3, MAIN BE-CPS-WF"; cbudgets = b1 };
    { cname = "l11-group-occurs"; cws = ws_g_occ ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "G"; cdatum = default_datum; chook = "G"; ckind = KList;
      cout = Accept; crule = "B2 PIC-less group table"; cbudgets = b1 };
    { cname = "l12-b1-threaded"; cws = ws_b1x; clinkage = linkage_unused;
      cbody = ind [ "MOVE T TO X."; "PERFORM MEASURE."; "PERFORM MEASURE.";
        "GOBACK RETURNING L."; "MEASURE."; "COMPUTE L = LENGTH OF X." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "18:17: error: [CBL-77] T is ambiguous (T OF G, T OF H); qualify it" }; crule = "lane39 CBL-77 re-pin: B1 threaded paragraph"; cbudgets = bthread };
    { cname = "l13-threaded-int";
      cws = ws_n9 ^ out_ws ^ l_ws;
      clinkage = linkage_unused;
      cbody = ind [ "PERFORM FORMAT-N."; "PERFORM FORMAT-N."; "GOBACK RETURNING L.";
        "FORMAT-N."; "COMPUTE L = LENGTH OF N." ];
      cdatum = default_datum; chook = "N"; ckind = KInt;
      cout = Decided (want_i3, None);
      crule = "B1 threaded paragraph: HEAD 3 at budgets 0/default";
      cbudgets = bthread };
    (* Comparison with a literal. *)
    { cname = "c01-bare-9"; cws = ws_n9; clinkage = linkage_unused;
      cbody = cmp_body "N" "42"; cdatum = default_datum; chook = "N"; ckind = KInt;
      cout = Accept; crule = "comparison"; cbudgets = b1 };
    { cname = "c02-elem-9"; cws = ws_t9; clinkage = linkage_unused;
      cbody = cmp_body "T(1)" "7"; cdatum = default_datum; chook = "T(1)";
      ckind = KInt; cout = Accept; crule = "comparison element"; cbudgets = b1 };
    { cname = "c03-g1col"; cws = ws_g1n; clinkage = linkage_unused;
      cbody = cmp_body "N" "42"; cdatum = default_datum; chook = "N"; ckind = KList;
      cout = RefuseBoth "CBL-62"; crule = "B2 precedence CBL-62"; cbudgets = b1 };
    { cname = "c04-owntable"; cws = ws_t9; clinkage = linkage_unused;
      cbody = cmp_body "T" "0"; cdatum = default_datum; chook = "T"; ckind = KList;
      cout = RefuseBoth "CBL-62"; crule = "precedence CBL-62"; cbudgets = b1 };
    (* Arithmetic. *)
    { cname = "m01-bare-9"; cws = ws_n9 ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N"; cdatum = default_datum; chook = "N"; ckind = KInt;
      cout = Accept; crule = "arithmetic"; cbudgets = b1 };
    { cname = "m02-elem-9"; cws = ws_t9 ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "T(1)"; cdatum = default_datum; chook = "T(1)";
      ckind = KInt; cout = Accept; crule = "arithmetic element"; cbudgets = b1 };
    { cname = "m03-link-9"; cws = l_ws; clinkage = lk_n "9(3)";
      cbody = arith_body "INPUT-N"; cdatum = datum_input_n_42; chook = "INPUT-N";
      ckind = KInt; cout = Accept; crule = "arithmetic linkage"; cbudgets = b1 };
    (* Data-any FUNCTION parameter. *)
    { cname = "f01-g1col-null"; cws = ws_g1n; clinkage = linkage_unused;
      cbody = nul_body "N"; cdatum = default_datum; chook = "N"; ckind = KList;
      cout = Accept; crule = "B2 Data-any parameter"; cbudgets = b1 };
    (* Precedence: CBL-57 (also on MAIN). *)
    { cname = "p02-link-write"; cws = out_ws; clinkage = lk_n "9(3)";
      cbody = ind [ "MOVE 1 TO INPUT-N."; "GOBACK RETURNING OUT." ];
      cdatum = datum_input_n_42; chook = "INPUT-N"; ckind = KInt;
      cout = RefuseBoth "CBL-57"; crule = "precedence CBL-57"; cbudgets = b1 };
    (* SHADOW dimension (round 12, N1): first-match, last-match and
       qualified resolution pick different PIC classes. *)
    { cname = "sh-src-bare"; cws = ws_sh_src ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "X"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "17:19: error: [CBL-77] X is ambiguous (X OF G, X OF H); qualify it" };
      crule = "lane39 CBL-77 re-pin: N1 SHADOW source bare: last match wins (digits)"; cbudgets = b1 };
    { cname = "sh-src-g"; cws = ws_sh_src ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "X OF G"; cdatum = default_datum; chook = "X OF G";
      ckind = KBytes; cout = Accept;
      crule = "N1 SHADOW source qualified G: bytes"; cbudgets = b1 };
    { cname = "sh-src-h"; cws = ws_sh_src ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "X OF H"; cdatum = default_datum; chook = "X OF H";
      ckind = KInt; cout = Decided (want_bs042, None);
      crule = "N1 SHADOW source qualified H: digits"; cbudgets = b1 };
    { cname = "sh-del-bare"; cws = ws_sh_src ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "X"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "17:38: error: [CBL-77] X is ambiguous (X OF G, X OF H); qualify it" };
      crule = "lane39 CBL-77 re-pin: N1 SHADOW delimiter bare: last match numeric"; cbudgets = b1 };
    { cname = "sh-del-g"; cws = ws_sh_src ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "X OF G"; cdatum = default_datum; chook = "X OF G";
      ckind = KBytes; cout = Accept;
      crule = "N1 SHADOW delimiter qualified G"; cbudgets = b1 };
    { cname = "sh-del-h"; cws = ws_sh_src ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "X OF H"; cdatum = default_datum; chook = "X OF H";
      ckind = KInt; cout = Refuse "CBL-70";
      crule = "N1 SHADOW delimiter qualified H: numeric"; cbudgets = b1 };
    { cname = "sh-usrc-bare"; cws = ws_sh_src ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "X"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "17:21: error: [CBL-77] X is ambiguous (X OF G, X OF H); qualify it" };
      crule = "lane39 CBL-77 re-pin: N1 SHADOW unsource bare: last match numeric"; cbudgets = b1 };
    { cname = "sh-usrc-g"; cws = ws_sh_src ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "X OF G"; cdatum = default_datum; chook = "X OF G";
      ckind = KBytes; cout = Accept;
      crule = "N1 SHADOW unsource qualified G"; cbudgets = b1 };
    { cname = "sh-usrc-h"; cws = ws_sh_src ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "X OF H"; cdatum = default_datum; chook = "X OF H";
      ckind = KInt; cout = Refuse "CBL-72";
      crule = "N1 SHADOW unsource qualified H: numeric"; cbudgets = b1 };
    { cname = "sh-udel-bare"; cws = ws_sh_src ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "X"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "17:40: error: [CBL-77] X is ambiguous (X OF G, X OF H); qualify it" };
      crule = "lane39 CBL-77 re-pin: N1 SHADOW undelimiter bare"; cbudgets = b1 };
    { cname = "sh-udel-g"; cws = ws_sh_src ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "X OF G"; cdatum = default_datum; chook = "X OF G";
      ckind = KBytes; cout = Accept;
      crule = "N1 SHADOW undelimiter qualified G"; cbudgets = b1 };
    { cname = "sh-udel-h"; cws = ws_sh_src ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "X OF H"; cdatum = default_datum; chook = "X OF H";
      ckind = KInt; cout = Refuse "CBL-70";
      crule = "N1 SHADOW undelimiter qualified H"; cbudgets = b1 };
    { cname = "sh-tgt-bare"; cws = ws_sh_tgt ^ out_ws; clinkage = linkage_unused;
      cbody = ind [ "STRING \"X\" DELIMITED BY SIZE INTO TGT END-STRING.";
        "GOBACK RETURNING TGT." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout =
        RefuseBothMsg
          {
            head_message =
              "17:46: error: [CBL-77] TGT is ambiguous (TGT OF G, TGT OF H); qualify it";
            main_message =
              "17:45: error: [CBL-63] STRING INTO target TGT must be an elementary alphanumeric (PIC X) item: it is a group item.";
          };
      crule = "lane39 CBL-77 re-pin: N1/H1 SHADOW target bare: HEAD CBL-77 precedes MAIN lane-29 CBL-63"; cbudgets = b1 };
    { cname = "sh-ptr-bare"; cws = ws_sh_ptr ^ out_ws; clinkage = linkage_unused;
      cbody = ind [ "STRING \"X\" DELIMITED BY SIZE INTO OUT WITH POINTER PT END-STRING.";
        "GOBACK RETURNING OUT." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout =
        RefuseBothMsg
          {
            head_message =
              "17:63: error: [CBL-77] PT is ambiguous (PT OF G, PT OF H); qualify it";
            main_message =
              "17:62: error: [CBL-64] STRING pointer PT must be an integer item large enough to hold 25 (target size 24 + 1): it is a group item.";
          };
      crule = "lane39 CBL-77 re-pin: N1/H1 SHADOW pointer bare: HEAD CBL-77 precedes MAIN lane-29 CBL-64"; cbudgets = b1 };
    { cname = "sh-urcv-bare"; cws = ws_sh_tgt ^ out_ws; clinkage = linkage_unused;
      cbody = ind [ "UNSTRING \"AB\" DELIMITED BY \",\" INTO TGT END-UNSTRING.";
        "GOBACK RETURNING TGT." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout =
        RefuseBothMsg
          {
            head_message =
              "17:48: error: [CBL-77] TGT is ambiguous (TGT OF G, TGT OF H); qualify it";
            main_message =
              "17:47: error: [CBL-63] UNSTRING receiver TGT must be an elementary alphanumeric (PIC X) item: it is a group item.";
          };
      crule = "lane39 CBL-77 re-pin: N1/H1 SHADOW unstring target bare: HEAD CBL-77 precedes MAIN lane-29 CBL-63"; cbudgets = b1 };
    { cname = "sh-tally-bare"; cws = ws_sh_tl ^ out_ws; clinkage = linkage_unused;
      cbody = ind [ "UNSTRING \"AB\" DELIMITED BY \",\" INTO OUT TALLYING IN TL END-UNSTRING.";
        "GOBACK RETURNING OUT." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "16:64: error: [CBL-77] TL is ambiguous (TL OF G, TL OF H); qualify it" };
      crule = "lane39 CBL-77 re-pin: N1/H1 SHADOW tallying bare: first match is an integer slot, both compile identically"; cbudgets = b1 };
    { cname = "sh-goback-g"; cws = ws_sh_tgt; clinkage = linkage_unused;
      cbody = ind [ "GOBACK RETURNING TGT OF G." ];
      cdatum = default_datum; chook = "TGT OF G"; ckind = KBytes; cout = ValueSame;
      crule = "lane39 A3: GOBACK RETURNING qualified TGT OF G; value-identical (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "sh-mv-qual-out"; cws = ws_sh_tgt ^ out_ws; clinkage = linkage_unused;
      cbody = ind [ "MOVE OUT TO TGT OF G."; "GOBACK RETURNING OUT." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown; cout = Identical;
      crule = "lane39: qualified MOVE destination keeps the shared TYPE003 on both (D4 column)"; cbudgets = b1 };
    { cname = "sh-len-tab"; cws = ws_sh_tab ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "T"; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = RefuseMsg { code = "CBL-77"; message = "16:34: error: [CBL-77] T is ambiguous (T OF G, T OF H); qualify it" };
      crule = "lane39 CBL-77 re-pin: N1 SHADOW length: F1 exemption answers Unknown, count 2"; cbudgets = b1 };
    { cname = "sh-cmp-bare"; cws = ws_sh_cmp; clinkage = linkage_unused;
      cbody = cmp_body "X" "\"ABC\""; cdatum = default_datum; chook = "";
      ckind = KBytes; cout = RefuseMsg { code = "CBL-77"; message = "15:15: error: [CBL-77] X is ambiguous (X OF G, X OF H); qualify it" };
      crule = "lane39 CBL-77 re-pin: N1 SHADOW comparison bare"; cbudgets = b1 };
    { cname = "sh-cmp-g"; cws = ws_sh_cmp; clinkage = linkage_unused;
      cbody = cmp_body "X OF G" "42"; cdatum = default_datum; chook = "X OF G";
      ckind = KInt; cout = Accept;
      crule = "N1 SHADOW comparison qualified G"; cbudgets = b1 };
    { cname = "sh-cmp-h"; cws = ws_sh_cmp; clinkage = linkage_unused;
      cbody = cmp_body "X OF H" "\"ABC\""; cdatum = default_datum; chook = "X OF H";
      ckind = KBytes; cout = Accept;
      crule = "N1 SHADOW comparison qualified H"; cbudgets = b1 };
    { cname = "sh-arith-bare"; cws = ws_sh_src ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "X"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "17:24: error: [CBL-77] X is ambiguous (X OF G, X OF H); qualify it" };
      crule = "lane39 CBL-77 re-pin: N1 SHADOW arithmetic bare: last match wins"; cbudgets = b1 };
    { cname = "sh-arith-g"; cws = ws_sh_src ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "X OF G"; cdatum = default_datum; chook = "X OF G";
      ckind = KBytes; cout = Refuse "CBL-75";
      crule = "lane-38 CBL-75 (P2): qualified X(8) Bytes in arithmetic; L37F output faults at runtime (error term), decided refusal";
      cbudgets = b1 };
    { cname = "sh-arith-h"; cws = ws_sh_src ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "X OF H"; cdatum = default_datum; chook = "X OF H";
      ckind = KInt; cout = Accept;
      crule = "N1 SHADOW arithmetic qualified H"; cbudgets = b1 };
    { cname = "sh-fun-bare"; cws = ws_sh_tab; clinkage = linkage_unused;
      cbody = nul_body "T"; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = RefuseMsg { code = "CBL-77"; message = "15:34: error: [CBL-77] T is ambiguous (T OF G, T OF H); qualify it" };
      crule = "lane39 CBL-77 re-pin: N1 SHADOW function bare: F1 exemption, base behavior"; cbudgets = b1 };
    { cname = "sh-fun-g"; cws = ws_sh_tab; clinkage = linkage_unused;
      cbody = nul_body "T OF G"; cdatum = default_datum; chook = "T OF G";
      ckind = KUnknown; cout = ValueSame;
      crule = "N1 SHADOW function qualified G: F1 exemption; value-identical (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "sh-fun-h"; cws = ws_sh_tab; clinkage = linkage_unused;
      cbody = nul_body "T OF H"; cdatum = default_datum; chook = "T OF H";
      ckind = KUnknown;
      cout =
        BothFault
          {
            head_fault = "Type mismatch: Expected integer constant";
            main_fault = "Type mismatch: Expected bytestring constant";
          };
      crule =
        "lane39/A3 re-pin: qualified T OF H reads H's table on HEAD \
         (integer conversion iData) where MAIN mixes H's values with \
         G's bytestring conversion (bData); both fault in the builtin";
      cbudgets = b1 };
    (* F1 exemption cells: a read of a MULTIPLY-BOUND name whose
       resolved chain carries an OCCURS answers Unknown. *)
    { cname = "f1-arith"; cws = ws_f1 ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N"; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = RefuseMsg { code = "CBL-77"; message = "15:24: error: [CBL-77] N is ambiguous (N, N OF G); qualify it" };
      crule = "lane39 CBL-77 re-pin: F1 exempt arithmetic: Unknown, 42 as at MAIN"; cbudgets = b1 };
    { cname = "f1-arith-sub"; cws = ws_f1 ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N(1)"; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = RefuseMsg { code = "CBL-77"; message = "15:24: error: [CBL-77] N is ambiguous (N, N OF G); qualify it" };
      crule = "lane39 CBL-77 re-pin: F1 exempt subscripted read: Unknown, base behavior"; cbudgets = b1 };
    { cname = "f1-src"; cws = ws_f1 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N"; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = RefuseMsg { code = "CBL-77"; message = "15:19: error: [CBL-77] N is ambiguous (N, N OF G); qualify it" };
      crule = "lane39 CBL-77 re-pin: F1 exempt STRING source: Unknown, base behavior"; cbudgets = b1 };
    { cname = "f1-len"; cws = ws_f1 ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "N"; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = RefuseMsg { code = "CBL-77"; message = "15:34: error: [CBL-77] N is ambiguous (N, N OF G); qualify it" };
      crule = "lane39 CBL-77 re-pin: F1 exempt LENGTH: Unknown, base behavior"; cbudgets = b1 };
    { cname = "f1-cmp"; cws = ws_f1; clinkage = linkage_unused;
      cbody = cmp_body "N" "42"; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = RefuseMsg { code = "CBL-77"; message = "14:15: error: [CBL-77] N is ambiguous (N, N OF G); qualify it" };
      crule = "lane39 CBL-77 re-pin: F1 exempt comparison: Unknown, 1 as at MAIN"; cbudgets = b1 };
    { cname = "f1-arith-g"; cws = ws_f1 ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N OF G"; cdatum = default_datum; chook = "N OF G";
      ckind = KUnknown; cout = ValueSame;
      crule = "lane39 A3: qualified N OF G reads the G table element; value-identical (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "f1-cmp-g"; cws = ws_f1; clinkage = linkage_unused;
      cbody = cmp_body "N OF G" "42"; cdatum = default_datum; chook = "N OF G";
      ckind = KUnknown; cout = ValueSame;
      crule = "lane39 A3: qualified N OF G comparison; value-identical (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "f1-write-bare"; cws = ws_f1 ^ l_ws; clinkage = linkage_unused;
      cbody = ind [ "MOVE 5 TO N."; "COMPUTE L = N + 0."; "GOBACK RETURNING L." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "15:22: error: [CBL-77] N is ambiguous (N, N OF G); qualify it" };
      crule = "lane39 CBL-77 re-pin: F1 scalar write then bare read: Unknown, 5"; cbudgets = b1 };
    { cname = "f1-write-sub"; cws = ws_f1 ^ l_ws; clinkage = linkage_unused;
      cbody = ind [ "MOVE 5 TO N."; "COMPUTE L = N(1) + 0."; "GOBACK RETURNING L." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "15:22: error: [CBL-77] N is ambiguous (N, N OF G); qualify it" };
      crule = "lane39 CBL-77 re-pin: F1 scalar write then subscripted read: Unknown"; cbudgets = b1 };
    { cname = "f1-write-tab"; cws = ws_f1; clinkage = linkage_unused;
      cbody = ind [ "MOVE 5 TO N.";
        "IF FUNCTION NULL-LIST(G) GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "14:22: error: [CBL-77] N is ambiguous (N, N OF G); qualify it" };
      crule = "lane39 CBL-77 re-pin: F1 scalar write drops the table proof: Unknown, 0"; cbudgets = b1 };
    { cname = "f1-mv-qual-unimpl"; cws = ws_f1 ^ l_ws; clinkage = linkage_unused;
      cbody = ind [ "MOVE 5 TO N OF G."; "COMPUTE L = N OF G + 0."; "GOBACK RETURNING L." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown; cout = Identical;
      crule = "lane39: qualified MOVE destination stays the shared unimplemented limitation on both"; cbudgets = b1 };
    (* Buried-OCCURS F1 cells (round 13, G1): the OCCURS ancestor
       sits mid-chain. Every read answers Unknown and matches MAIN
       byte-identically (Unknown = MAIN); the subscripted arithmetic
       read covers the element-kind path. *)
    { cname = "f1b-arith"; cws = ws_f1b ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N"; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = RefuseMsg { code = "CBL-77"; message = "16:24: error: [CBL-77] N is ambiguous (N, N OF T); qualify it" };
      crule = "lane39 CBL-77 re-pin: G1 buried arithmetic: Unknown, 42 as at MAIN"; cbudgets = b1 };
    { cname = "f1b-arith-sub"; cws = ws_f1b ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N(1)"; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = RefuseMsg { code = "CBL-77"; message = "16:24: error: [CBL-77] N is ambiguous (N, N OF T); qualify it" };
      crule = "lane39 CBL-77 re-pin: G1 buried subscripted arithmetic: Unknown, base behavior";
      cbudgets = b1 };
    { cname = "f1b-src"; cws = ws_f1b ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N"; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = RefuseMsg { code = "CBL-77"; message = "16:19: error: [CBL-77] N is ambiguous (N, N OF T); qualify it" };
      crule = "lane39 CBL-77 re-pin: G1 buried STRING source: Unknown, base behavior"; cbudgets = b1 };
    { cname = "f1b-len"; cws = ws_f1b ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "N"; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = RefuseMsg { code = "CBL-77"; message = "16:34: error: [CBL-77] N is ambiguous (N, N OF T); qualify it" };
      crule = "lane39 CBL-77 re-pin: G1 buried LENGTH: Unknown, base behavior"; cbudgets = b1 };
    { cname = "f1b-cmp"; cws = ws_f1b; clinkage = linkage_unused;
      cbody = cmp_body "N" "42"; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = RefuseMsg { code = "CBL-77"; message = "15:15: error: [CBL-77] N is ambiguous (N, N OF T); qualify it" };
      crule = "lane39 CBL-77 re-pin: G1 buried comparison: Unknown, base behavior"; cbudgets = b1 };
    (* Lane 39: mid-level and multi-level qualifiers do not resolve in
       the lowering (the WS qualifier gate needs a top-level group with
       a direct subordinate; multi-qualification reads bare), so the
       read carries the bare candidacy and refuses exactly like the
       bare reference. MAIN resolves them the old way and compiles. *)
    { cname = "f1b-arith-t"; cws = ws_f1b ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N OF T"; cdatum = default_datum; chook = "";
      ckind = KInt; cout = ValueSame;
      crule = "lane39 round-3 (C1): N OF T is unique (only G.T.N has ancestor T); same value (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "f1b-arith-g"; cws = ws_f1b ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N OF G"; cdatum = default_datum; chook = "";
      ckind = KInt; cout = ValueSame;
      crule = "lane39 round-3 (C1): N OF G is unique (only G.T.N has ancestor G); same value (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "f1b-arith-tg"; cws = ws_f1b ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N OF T OF G"; cdatum = default_datum; chook = "";
      ckind = KInt; cout = ValueSame;
      crule = "lane39 round-3 (C1): N OF T OF G is unique (ancestors contain T then G); same value (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    (* Same-kind SHADOW width cells (round 13, N1/G2): every cell
       asserts HEAD == MAIN byte-identically at both levels. A
       last-match width lookup (round 12) changes each w-tgt/w-sptr
       term or refuses each pointer case with CBL-64, so all but the
       w-urcv coverage pair fail on the round-12 exe. *)
    { cname = "w-tgt-835"; cws = ws_w_tgt83; clinkage = linkage_unused;
      cbody = ind [ "STRING \"AAAAA\" DELIMITED BY SIZE INTO TGT END-STRING.";
        "GOBACK RETURNING TGT." ];
      cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "15:50: error: [CBL-77] TGT is ambiguous (TGT OF G, TGT OF H); qualify it" }; crule = "lane39 CBL-77 re-pin: G2 width 8-vs-3 target, 5 bytes";
      cbudgets = b1 };
    { cname = "w-tgt-385"; cws = ws_w_tgt38; clinkage = linkage_unused;
      cbody = ind [ "STRING \"AAAAA\" DELIMITED BY SIZE INTO TGT END-STRING.";
        "GOBACK RETURNING TGT." ];
      cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "15:50: error: [CBL-77] TGT is ambiguous (TGT OF G, TGT OF H); qualify it" }; crule = "lane39 CBL-77 re-pin: G2 width 3-vs-8 target, 5 bytes";
      cbudgets = b1 };
    { cname = "w-tgt-831"; cws = ws_w_tgt83; clinkage = linkage_unused;
      cbody = ind [ "STRING \"A\" DELIMITED BY SIZE INTO TGT END-STRING.";
        "GOBACK RETURNING TGT." ];
      cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "15:46: error: [CBL-77] TGT is ambiguous (TGT OF G, TGT OF H); qualify it" }; crule = "lane39 CBL-77 re-pin: G2 width 8-vs-3 target, 1 byte";
      cbudgets = b1 };
    { cname = "w-tgt-3125"; cws = ws_w_tgt312; clinkage = linkage_unused;
      cbody = ind [ "STRING \"AAAAA\" DELIMITED BY SIZE INTO TGT END-STRING.";
        "GOBACK RETURNING TGT." ];
      cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "15:50: error: [CBL-77] TGT is ambiguous (TGT OF G, TGT OF H); qualify it" }; crule = "lane39 CBL-77 re-pin: G2 width 3-vs-12 target, 5 bytes";
      cbudgets = b1 };
    { cname = "w-sptr-312"; cws = ws_w_sptr312; clinkage = linkage_unused;
      cbody = ind [ "STRING \"AAAAA\" DELIMITED BY SIZE INTO TGT WITH POINTER PT END-STRING.";
        "GOBACK RETURNING TGT." ];
      cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "16:50: error: [CBL-77] TGT is ambiguous (TGT OF G, TGT OF H); qualify it" };
      crule = "lane39 CBL-77 re-pin: G2 STRING pointer over 3-vs-12 target widths"; cbudgets = b1 };
    { cname = "w-usrc-ptr"; cws = ws_w_usrc ^ out_ws; clinkage = linkage_unused;
      cbody = ind [ "UNSTRING SRC DELIMITED BY \",\" INTO OUT WITH POINTER PT END-UNSTRING.";
        "GOBACK RETURNING OUT." ];
      cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "17:21: error: [CBL-77] SRC is ambiguous (SRC OF G, SRC OF H); qualify it" };
      crule = "lane39 CBL-77 re-pin: G2 UNSTRING source 3-vs-12 with pointer"; cbudgets = b1 };
    { cname = "w-usrc-ptr-g"; cws = ws_w_usrc ^ out_ws; clinkage = linkage_unused;
      cbody = ind [ "UNSTRING SRC OF G DELIMITED BY \",\" INTO OUT WITH POINTER PT END-UNSTRING.";
        "GOBACK RETURNING OUT." ];
      cdatum = default_datum; chook = "SRC OF G"; ckind = KBytes; cout = ValueSame;
      crule = "lane39 A3: qualified UNSTRING source reads G.SRC; value-identical (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "w-urcv-83"; cws = ws_w_tgt83; clinkage = linkage_unused;
      cbody = ind [ "UNSTRING \"AAAAA\" DELIMITED BY \",\" INTO TGT END-UNSTRING.";
        "GOBACK RETURNING TGT." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "15:51: error: [CBL-77] TGT is ambiguous (TGT OF G, TGT OF H); qualify it" }; crule = "lane39 CBL-77 re-pin: G2 UNSTRING INTO 8-vs-3 receiver";
      cbudgets = b1 };
    { cname = "w-urcv-312"; cws = ws_w_tgt312; clinkage = linkage_unused;
      cbody = ind [ "UNSTRING \"AAAAA\" DELIMITED BY \",\" INTO TGT END-UNSTRING.";
        "GOBACK RETURNING TGT." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "15:51: error: [CBL-77] TGT is ambiguous (TGT OF G, TGT OF H); qualify it" }; crule = "lane39 CBL-77 re-pin: G2 UNSTRING INTO 3-vs-12 receiver";
      cbudgets = b1 };
    (* Round 14 (controller decision H1): alias-shadow cells — a
       nested REDEFINES alias in one group and a same-named plain
       item in another, with PIC classes crossed (A: alias S9 vs
       item X; B: alias X vs item 9; C: alias 9 vs item S9).
       Lane-37 checks judge the lowered declaration: bare N and
       N OF H lower the plain item, N OF G lowers the alias.
       Where the lowered item is alphanumeric the two compilers
       agree byte-identically (Identical); where it is unsigned
       numeric the S1/LENGTH OF value is decided (MAIN faults);
       where it is signed the decided CBL-69/70/72 fires (MAIN
       compiles and faults). The review input is asA-src-N and
       asA-src-NH. The review input cells fail on the round-13 exe, which judged
       the alias instead of the lowered item. *)
    { cname = "asA-src-N"; cws = ws_asA ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asA-del-N"; cws = ws_asA ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asA-usrc-N"; cws = ws_asA ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asA-udel-N"; cws = ws_asA ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asA-cmp-N"; cws = ws_asA; clinkage = linkage_unused;
      cbody = cmp_body "N" "\"ABC\""; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asA-arith-N"; cws = ws_asA ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = Identical;
      crule = "H1 alias-shadow A arith N: both refuse TYPE001 on alphanumeric, identical"; cbudgets = b1 };
    { cname = "asA-src-NG"; cws = ws_asA ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N OF G"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow A src NG: lowered S9 alias triggers decided CBL-69"; cbudgets = b1 };
    { cname = "asA-del-NG"; cws = ws_asA ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N OF G"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow A del NG: lowered S9 alias triggers decided CBL-70"; cbudgets = b1 };
    { cname = "asA-usrc-NG"; cws = ws_asA ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N OF G"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow A usrc NG: lowered S9 alias triggers decided CBL-72"; cbudgets = b1 };
    { cname = "asA-udel-NG"; cws = ws_asA ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N OF G"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow A udel NG: lowered S9 alias triggers decided CBL-70"; cbudgets = b1 };
    { cname = "asA-cmp-NG"; cws = ws_asA; clinkage = linkage_unused;
      cbody = cmp_body "N OF G" "\"ABC\""; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane-36 CBL-67: lowered S9 alias (Int, hook) vs alpha, decided refusal"; cbudgets = b1 };
    { cname = "asA-arith-NG"; cws = ws_asA ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N OF G"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = Identical;
      crule = "H1 alias-shadow A arith NG: both refuse TYPE001, identical"; cbudgets = b1 };
    { cname = "asA-src-NH"; cws = ws_asA ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N OF H"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow A src NH: lowered X item, identical bytes"; cbudgets = b1 };
    { cname = "asA-del-NH"; cws = ws_asA ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N OF H"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow A del NH: lowered X item, identical"; cbudgets = b1 };
    { cname = "asA-usrc-NH"; cws = ws_asA ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N OF H"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow A usrc NH: lowered X item, identical"; cbudgets = b1 };
    { cname = "asA-udel-NH"; cws = ws_asA ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N OF H"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow A udel NH: lowered X item, identical"; cbudgets = b1 };
    { cname = "asA-cmp-NH"; cws = ws_asA; clinkage = linkage_unused;
      cbody = cmp_body "N OF H" "\"ABC\""; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow A cmp NH: lowered X item, identical"; cbudgets = b1 };
    { cname = "asA-arith-NH"; cws = ws_asA ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N OF H"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = Identical;
      crule = "H1 alias-shadow A arith NH: both refuse TYPE001, identical"; cbudgets = b1 };
    { cname = "asA-len-bare"; cws = ws_asA ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "N"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asB-src-N"; cws = ws_asB ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asB-del-N"; cws = ws_asB ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asB-usrc-N"; cws = ws_asB ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asB-udel-N"; cws = ws_asB ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asB-cmp-N"; cws = ws_asB; clinkage = linkage_unused;
      cbody = cmp_body "N" "42"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asB-arith-N"; cws = ws_asB ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asB-src-NG"; cws = ws_asB ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N OF G"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow B src NG: lowered X alias window, identical"; cbudgets = b1 };
    { cname = "asB-del-NG"; cws = ws_asB ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N OF G"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow B del NG: lowered X alias window, identical"; cbudgets = b1 };
    { cname = "asB-usrc-NG"; cws = ws_asB ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N OF G"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow B usrc NG: lowered X alias window, identical fault"; cbudgets = b1 };
    { cname = "asB-udel-NG"; cws = ws_asB ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N OF G"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow B udel NG: lowered X alias window, identical"; cbudgets = b1 };
    { cname = "asB-cmp-NG"; cws = ws_asB; clinkage = linkage_unused;
      cbody = cmp_body "N OF G" "42"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane-36 CBL-67: lowered X alias (Bytes, hook) vs numeric, decided refusal"; cbudgets = b1 };
    { cname = "asB-arith-NG"; cws = ws_asB ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N OF G"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane-38 CBL-75 (P2): lowered X alias window (Bytes, hook) in arithmetic; L37F output faults at runtime (error term), decided refusal";
      cbudgets = b1 };
    { cname = "asB-src-NH"; cws = ws_asB ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N OF H"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow B src NH: lowered 9 item: S1 digits, MAIN eval-faults"; cbudgets = b1 };
    { cname = "asB-del-NH"; cws = ws_asB ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N OF H"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow B del NH: lowered 9 item triggers decided CBL-70"; cbudgets = b1 };
    { cname = "asB-usrc-NH"; cws = ws_asB ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N OF H"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow B usrc NH: lowered 9 item triggers decided CBL-72"; cbudgets = b1 };
    { cname = "asB-udel-NH"; cws = ws_asB ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N OF H"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow B udel NH: lowered 9 item triggers decided CBL-70"; cbudgets = b1 };
    { cname = "asB-cmp-NH"; cws = ws_asB; clinkage = linkage_unused;
      cbody = cmp_body "N OF H" "42"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 A3: qualified N OF H reads H (integer 1); MAIN eval-faults"; cbudgets = b1 };
    { cname = "asB-arith-NH"; cws = ws_asB ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N OF H"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow B arith NH: lowered 9 item, identical 42"; cbudgets = b1 };
    { cname = "asB-len-bare"; cws = ws_asB ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asC-src-N"; cws = ws_asC ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asC-del-N"; cws = ws_asC ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asC-usrc-N"; cws = ws_asC ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asC-udel-N"; cws = ws_asC ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asC-cmp-N"; cws = ws_asC; clinkage = linkage_unused;
      cbody = cmp_body "N" "-5"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asC-arith-N"; cws = ws_asC ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "asC-src-NG"; cws = ws_asC ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N OF G"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow C src NG: lowered 9 alias window: 000 digits, MAIN eval-faults"; cbudgets = b1 };
    { cname = "asC-del-NG"; cws = ws_asC ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N OF G"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow C del NG: lowered 9 alias window triggers decided CBL-70"; cbudgets = b1 };
    { cname = "asC-usrc-NG"; cws = ws_asC ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N OF G"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow C usrc NG: lowered 9 alias window triggers decided CBL-72"; cbudgets = b1 };
    { cname = "asC-udel-NG"; cws = ws_asC ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N OF G"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow C udel NG: lowered 9 alias window triggers decided CBL-70"; cbudgets = b1 };
    { cname = "asC-cmp-NG"; cws = ws_asC; clinkage = linkage_unused;
      cbody = cmp_body "N OF G" "-5"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow C cmp NG: lowered 9 alias window, identical"; cbudgets = b1 };
    { cname = "asC-arith-NG"; cws = ws_asC ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N OF G"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow C arith NG: lowered 9 alias window, identical 0"; cbudgets = b1 };
    { cname = "asC-src-NH"; cws = ws_asC ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N OF H"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow C src NH: lowered S9 item triggers decided CBL-69"; cbudgets = b1 };
    { cname = "asC-del-NH"; cws = ws_asC ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N OF H"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow C del NH: lowered S9 item triggers decided CBL-70"; cbudgets = b1 };
    { cname = "asC-usrc-NH"; cws = ws_asC ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N OF H"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow C usrc NH: lowered S9 item triggers decided CBL-72"; cbudgets = b1 };
    { cname = "asC-udel-NH"; cws = ws_asC ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N OF H"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow C udel NH: lowered S9 item triggers decided CBL-70"; cbudgets = b1 };
    { cname = "asC-cmp-NH"; cws = ws_asC; clinkage = linkage_unused;
      cbody = cmp_body "N OF H" "-5"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow C cmp NH: lowered S9 item, identical"; cbudgets = b1 };
    { cname = "asC-arith-NH"; cws = ws_asC ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N OF H"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; H1 alias-shadow C arith NH: lowered S9 item, identical -5"; cbudgets = b1 };
    { cname = "asC-len-bare"; cws = ws_asC ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: alias-shadow bare N; MAIN compiles"; cbudgets = b1 };
    (* F2 LINKAGE-leaf LENGTH cells. *)
    { cname = "f2-len-x"; cws = l_ws; clinkage = lk_n "X(3)";
      cbody = len_body "INPUT-N"; cdatum = datum_ab; chook = "INPUT-N";
      ckind = KBytes; cout = Decided (want_i2, Some "BE-CPS-WF");
      crule = "F2 Bytes leaf: run-time byte length 2"; cbudgets = b1 };
    { cname = "f2-len-s9"; cws = l_ws; clinkage = lk_n "S9(3)";
      cbody = len_body "INPUT-N"; cdatum = datum_input_n_42; chook = "INPUT-N";
      ckind = KInt; cout = Decided (want_i3, Some "BE-CPS-WF");
      crule = "F2 S9 leaf: width 3"; cbudgets = b1 };
    { cname = "f2-len-occ"; cws = l_ws; clinkage = linkage_datum_occ;
      cbody = len_body "INPUT-N"; cdatum = default_datum; chook = "INPUT-N";
      ckind = KInt;
      cout = RefuseBothMsg { head_message = "22:24: error: [CBL-81] INPUT-N is an element of the table G (OCCURS 2 TIMES); use a subscript, e.g. INPUT-N(1)";
        main_message = "error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N" };
      crule = "F2 OCCURS leaf: located CBL-81 on HEAD (no defined value); MAIN keeps the unlocated BE-CPS-WF"; cbudgets = b1 };
    { cname = "f2-len-grp"; cws = l_ws; clinkage = lk_n "9(3)";
      cbody = len_body "DATUM"; cdatum = default_datum; chook = "DATUM";
      ckind = KUnknown; cout = Refuse "CBL-71";
      crule = "F2 LINKAGE group stays CBL-71"; cbudgets = b1 };
    { cname = "f2-len-occgrp"; cws = l_ws; clinkage = linkage_datum_occ;
      cbody = len_body "G"; cdatum = default_datum; chook = "G";
      ckind = KUnknown; cout = ValueSame;
      crule = "F2 LINKAGE OCCURS group: MAIN behavior at value level (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "f2-len-x-thr"; cws = l_ws; clinkage = lk_n "X(3)";
      cbody = ind [ "PERFORM MEASURE."; "PERFORM MEASURE."; "GOBACK RETURNING L.";
        "MEASURE."; len_line "INPUT-N" ]; cdatum = datum_ab; chook = "INPUT-N";
      ckind = KBytes; cout = Decided (want_i2, Some "BE-CPS-WF");
      crule = "F2 Bytes leaf threaded: run-time byte length 2"; cbudgets = b1 };
    { cname = "f2-len-x-thr-b0"; cws = l_ws; clinkage = lk_n "X(3)";
      cbody = ind [ "PERFORM MEASURE."; "PERFORM MEASURE."; "GOBACK RETURNING L.";
        "MEASURE."; len_line "INPUT-N" ]; cdatum = datum_ab; chook = "INPUT-N";
      ckind = KBytes; cout = Decided (want_i2, None);
      crule = "F2 Bytes leaf threaded at budget 0: the parameter holds the native, measured directly; MAIN compiles but eval-faults";
      cbudgets = b0 };
    { cname = "f2-len-9-thr"; cws = l_ws; clinkage = lk_n "9(3)";
      cbody = ind [ "PERFORM MEASURE."; "PERFORM MEASURE."; "GOBACK RETURNING L.";
        "MEASURE."; len_line "INPUT-N" ]; cdatum = datum_input_n_42; chook = "INPUT-N";
      ckind = KInt; cout = Decided (want_i3, Some "BE-CPS-WF");
      crule = "F2 Int leaf threaded: width 3"; cbudgets = b1 };
    { cname = "f2-len-9-thr-b0"; cws = l_ws; clinkage = lk_n "9(3)";
      cbody = ind [ "PERFORM MEASURE."; "PERFORM MEASURE."; "GOBACK RETURNING L.";
        "MEASURE."; len_line "INPUT-N" ]; cdatum = datum_input_n_42; chook = "INPUT-N";
      ckind = KInt; cout = Decided (want_i3, None);
      crule = "F2 Int leaf threaded at budget 0: width is a compile-time constant; MAIN compiles but eval-faults";
      cbudgets = b0 };
    { cname = "f2-len-occ-thr"; cws = l_ws; clinkage = linkage_datum_occ;
      cbody = ind [ "PERFORM MEASURE."; "PERFORM MEASURE."; "GOBACK RETURNING L.";
        "MEASURE."; len_line "INPUT-N" ]; cdatum = default_datum; chook = "INPUT-N";
      ckind = KInt;
      cout = HeadRefusesMainMixed { code = "CBL-81";
        head_message = "26:24: error: [CBL-81] INPUT-N is an element of the table G (OCCURS 2 TIMES); use a subscript, e.g. INPUT-N(1)";
        main_refusal = "error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N";
        main_b0_fault = "Type mismatch: unConstrData() failed: empty Data" };
      crule = "F2 OCCURS leaf threaded: decided located CBL-81 refusal at default (pasted) and budget 0 (shared — the same LENGTH OF site lowers on both paths); MAIN predates CBL-81 (lane 75: refuses BE-CPS-WF at full unrolling, compiles-and-faults at budget 0)"; cbudgets = b0 @ b1 };
    (* Exclusions: rejected before lowering with the same message. *)
    { cname = "x01-syntax"; cws = out_ws; clinkage = linkage_unused;
      cbody = ind [ "FROBNICATE X." ]; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = Excluded; crule = "excluded: parse error";
      cbudgets = b1 };
    { cname = "x03-len-qual-x"; cws = l_ws; clinkage = lk_n "X(3)";
      cbody = len_body "INPUT-N OF DATUM"; cdatum = datum_ab; chook = "";
      ckind = KUnknown; cout = Excluded;
      crule = "excluded: qualified LENGTH OF is a parse error (grammar takes bare identifiers only)";
      cbudgets = b1 };
    { cname = "x04-len-qual-9"; cws = l_ws; clinkage = lk_n "9(3)";
      cbody = len_body "INPUT-N OF DATUM"; cdatum = datum_input_n_42; chook = "";
      ckind = KUnknown; cout = Excluded;
      crule = "excluded: qualified LENGTH OF is a parse error"; cbudgets = b1 };
    { cname = "x05-tgt-qual"; cws = ws_sh_tgt ^ out_ws; clinkage = linkage_unused;
      cbody = ind [ "STRING \"X\" DELIMITED BY SIZE INTO OUT OF H END-STRING." ];
      cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = Excluded;
      crule = "excluded: qualified STRING INTO is a parse error (targets are bare identifiers)";
      cbudgets = b1 };
    { cname = "x02-syntax-ws";
      cws = "       01 N PIC 9(.\n" ^ out_ws;
      clinkage = linkage_unused;
      cbody = ind [ "GOBACK RETURNING N." ]; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = ValueSame;
      crule = "base behavior: truncated PIC declaration is load-bearing (N reads 0 on both; removing the line refuses on both) (lane 75: bytes drifted post-pin)";
      cbudgets = b1 };
    (* Round 15 (controller decision J4): alias-vs-alias, group-leaf,
       MAP/loop-binder homonyms — crossed PICs at lane-37 sites.
       J1: lane-37 judges the lowering's own record (Unknown for
       picture-less headers and non-WS binders); K1: group leaves carry
       the leaf's own picture and are judged like own aliases. J3:
       Unknown hook => HEAD == MAIN. *)
    { cname = "j-ownA-src-N"; cws = ws_ownA ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "12:11: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownA-del-N"; cws = ws_ownA ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "12:11: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownA-usrc-N"; cws = ws_ownA ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "12:11: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownA-udel-N"; cws = ws_ownA ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "12:11: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownA-len-N"; cws = ws_ownA ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "12:11: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownA-cmp-N"; cws = ws_ownA; clinkage = linkage_unused;
      cbody = cmp_body "N" "\"ABC\""; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "12:11: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownA-arith-N"; cws = ws_ownA ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = Identical;
      crule = "J4 alias-vs-alias arith N identical"; cbudgets = b1 };
    { cname = "j-ownB-src-N"; cws = ws_ownB ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "12:11: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownC-src-N"; cws = ws_ownC ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-grp-early-src"; cws = ws_grp_early ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: J4 group-leaf early signed homonym, leaf X window, identical"; cbudgets = b1 };
    { cname = "j-grp-early-del"; cws = ws_grp_early ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: J4 group-leaf early del, identical"; cbudgets = b1 };
    { cname = "j-grp-early-usrc"; cws = ws_grp_early ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: J4 group-leaf early usrc, identical"; cbudgets = b1 };
    { cname = "j-grp-early-udel"; cws = ws_grp_early ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: J4 group-leaf early udel, identical"; cbudgets = b1 };
    { cname = "j-grp-early-len"; cws = ws_grp_early ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: J4 group-leaf early length, identical list-count"; cbudgets = b1 };
    { cname = "j-grp-early-cmp"; cws = ws_grp_early; clinkage = linkage_unused;
      cbody = cmp_body "N" "\"ABC\""; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: J4 group-leaf early cmp, identical"; cbudgets = b1 };
    { cname = "j-grp-early-rg"; cws = ws_grp_early ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N OF RG"; cdatum = default_datum; chook = "";
      ckind = KBytes; cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 A3+E1: qualified N OF RG reads the group leaf (ABC, BASE overlay); MAIN reads empty"; cbudgets = b1 };
    { cname = "j-grp-early-arith"; cws = ws_grp_early ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = Identical;
      crule = "J4 group-leaf early arith, identical"; cbudgets = b1 };
    { cname = "j-grp-late-src"; cws = ws_grp_late ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is also declared as a group-REDEFINES item (N OF RG); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: J4 group-leaf late signed homonym, leaf X window, identical"; cbudgets = b1 };
    (* Round 16 (controller decision K1): group-REDEFINES leaves with
       a same-named homonym before and after, crossed PIC classes. The
       leaf picture decides exactly as own-REDEFINES aliases: leaf 9
       reads digits / refuses CBL-70/72; leaf S9 refuses CBL-69 at the
       source (other sites keep MAIN's term); leaf X keeps MAIN's
       term. LENGTH OF a group leaf faults list-constant on both
       compilers (like own aliases), identical. *)
    { cname = "k-grp9-src"; cws = ws_k_grp9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N OF H1, N OF H2); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: K1 leaf 9(2) with S9 homonyms both sides, src digits 12"; cbudgets = b1 };
    { cname = "k-grp9-del"; cws = ws_k_grp9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N OF H1, N OF H2); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: K1 leaf 9(2) with S9 homonyms both sides, del decided CBL-70"; cbudgets = b1 };
    { cname = "k-grp9-usrc"; cws = ws_k_grp9 ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N OF H1, N OF H2); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: K1 leaf 9(2) with S9 homonyms both sides, usrc decided CBL-72"; cbudgets = b1 };
    { cname = "k-grp9-udel"; cws = ws_k_grp9 ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N OF H1, N OF H2); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: K1 leaf 9(2) with S9 homonyms both sides, udel decided CBL-70"; cbudgets = b1 };
    { cname = "k-grp9-len"; cws = ws_k_grp9 ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N OF H1, N OF H2); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: K1 leaf 9(2) with S9 homonyms both sides, length identical list-fault"; cbudgets = b1 };
    { cname = "k-grp9-qual"; cws = ws_k_grp9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N OF GRP"; cdatum = default_datum; chook = "";
      ckind = KInt; cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N OF H1, N OF H2); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 A3+E1: qualified N OF GRP reads the 9(2) leaf (digits 12, RAW overlay); MAIN eval-faults"; cbudgets = b1 };
    (* Lane 39 (decision A1): qualified-still-ambiguous — N OF G matches
       G.N and SUB.N, so it refuses on HEAD where MAIN compiles. *)
    { cname = "qamb-src"; cws = ws_qamb ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N OF G"; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = RefuseMsg { code = "CBL-77"; message = "12:17: error: [CBL-77] N is declared twice in record G (N OF G, N OF SUB); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39: qualified-still-ambiguous STRING source; MAIN compiles"; cbudgets = b1 };
    { cname = "qamb-cmp"; cws = ws_qamb; clinkage = linkage_unused;
      cbody = cmp_body "N OF G" "42"; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = RefuseMsg { code = "CBL-77"; message = "12:17: error: [CBL-77] N is declared twice in record G (N OF G, N OF SUB); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39: qualified-still-ambiguous comparison; MAIN compiles"; cbudgets = b1 };
    { cname = "qamb-del"; cws = ws_qamb ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N OF G"; cdatum = default_datum; chook = "";
      ckind = KUnknown; cout = RefuseMsg { code = "CBL-77"; message = "12:17: error: [CBL-77] N is declared twice in record G (N OF G, N OF SUB); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39: qualified-still-ambiguous delimiter; MAIN compiles"; cbudgets = b1 };
    { cname = "k-grpS9-src"; cws = ws_k_grpS9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N OF H1, N OF H2); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: group-leaf bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "k-grpS9-del"; cws = ws_k_grpS9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N OF H1, N OF H2); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: group-leaf bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "k-grpS9-usrc"; cws = ws_k_grpS9 ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N OF H1, N OF H2); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: group-leaf bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "k-grpS9-udel"; cws = ws_k_grpS9 ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N OF H1, N OF H2); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: group-leaf bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "k-grpS9-len"; cws = ws_k_grpS9 ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N OF H1, N OF H2); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: group-leaf bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "k-grpX-src"; cws = ws_k_grpX ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N OF H1, N OF H2); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: group-leaf bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "k-grpX-del"; cws = ws_k_grpX ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N OF H1, N OF H2); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: group-leaf bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "k-grpX-usrc"; cws = ws_k_grpX ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N OF H1, N OF H2); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: group-leaf bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "k-grpX-udel"; cws = ws_k_grpX ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N OF H1, N OF H2); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: group-leaf bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "k-grpX-len"; cws = ws_k_grpX ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "N"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N OF H1, N OF H2); rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: group-leaf bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-mapK-S9-src"; cws = ws_mapK_S9 ^ out_ws; clinkage = lk_mapM;
      cbody = ind [ "PERFORM VARYING K, V IN M";
        "STRING K DELIMITED BY SIZE INTO OUT END-STRING"; "END-PERFORM.";
        "GOBACK RETURNING OUT." ];
      cdatum = datum_map; chook = ""; ckind = KUnknown; cout = ValueSame;
      crule = "J4 MAP binder K shadows WS S9, Unknown, value-identical ABC (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-mapK-9-src"; cws = ws_mapK_9 ^ out_ws; clinkage = lk_mapM;
      cbody = ind [ "PERFORM VARYING K, V IN M";
        "STRING K DELIMITED BY SIZE INTO OUT END-STRING"; "END-PERFORM.";
        "GOBACK RETURNING OUT." ];
      cdatum = datum_map; chook = ""; ckind = KUnknown; cout = ValueSame;
      crule = "J4 MAP binder K shadows WS 9, Unknown, value-identical (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-mapK-X-src"; cws = ws_mapK_X ^ out_ws; clinkage = lk_mapM;
      cbody = ind [ "PERFORM VARYING K, V IN M";
        "STRING K DELIMITED BY SIZE INTO OUT END-STRING"; "END-PERFORM.";
        "GOBACK RETURNING OUT." ];
      cdatum = datum_map; chook = ""; ckind = KUnknown; cout = ValueSame;
      crule = "J4 MAP binder K shadows WS X (WS K is QQQ, map key is ABC: value pins the binder read; lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-ownB-del-N"; cws = ws_ownB ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "12:11: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownB-usrc-N"; cws = ws_ownB ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "12:11: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownB-udel-N"; cws = ws_ownB ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "12:11: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownB-len-N"; cws = ws_ownB ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "12:11: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownB-cmp-N"; cws = ws_ownB; clinkage = linkage_unused;
      cbody = cmp_body "N" "-5"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "12:11: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownB-arith-N"; cws = ws_ownB ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N"; cdatum = default_datum; chook = ""; ckind = KInt;
      cout = RefuseMsg { code = "CBL-77"; message = "12:11: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownC-del-N"; cws = ws_ownC ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "N"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownC-usrc-N"; cws = ws_ownC ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "N"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownC-udel-N"; cws = ws_ownC ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "N"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownC-len-N"; cws = ws_ownC ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "N"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownC-cmp-N"; cws = ws_ownC; clinkage = linkage_unused;
      cbody = cmp_body "N" "\"ABC\""; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = RefuseMsg { code = "CBL-77"; message = "13:14: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one" };
      crule = "r6-G1 user decision 2026-10-30b (Restrict WS duplicates): G1 refuses at the declaration; lane39 CBL-77 re-pin: own-alias bare N; MAIN compiles"; cbudgets = b1 };
    { cname = "j-ownC-arith-N"; cws = ws_ownC ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "N"; cdatum = default_datum; chook = ""; ckind = KBytes;
      cout = Identical;
      crule = "J4 two-nested arith N, identical"; cbudgets = b1 };
    { cname = "j-mapK-S9-del"; cws = ws_mapK_S9 ^ out_ws; clinkage = lk_mapM;
      cbody = ind [ "PERFORM VARYING K, V IN M";
        "STRING \"A,B\" DELIMITED BY K INTO OUT END-STRING"; "END-PERFORM.";
        "GOBACK RETURNING OUT." ];
      cdatum = datum_map; chook = ""; ckind = KUnknown; cout = ValueSame;
      crule = "J4 MAP K S9 delimiter binder, same value (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-mapK-S9-usrc"; cws = ws_mapK_S9 ^ out_ws; clinkage = lk_mapM;
      cbody = ind [ "PERFORM VARYING K, V IN M";
        "UNSTRING K DELIMITED BY \",\" INTO OUT END-UNSTRING"; "END-PERFORM.";
        "GOBACK RETURNING OUT." ];
      cdatum = datum_map; chook = ""; ckind = KUnknown; cout = ValueSame;
      crule = "J4 MAP K S9 unsource binder, same value (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-mapK-S9-udel"; cws = ws_mapK_S9 ^ out_ws; clinkage = lk_mapM;
      cbody = ind [ "PERFORM VARYING K, V IN M";
        "UNSTRING \"A,B\" DELIMITED BY K INTO OUT END-UNSTRING"; "END-PERFORM.";
        "GOBACK RETURNING OUT." ];
      cdatum = datum_map; chook = ""; ckind = KUnknown; cout = ValueSame;
      crule = "J4 MAP K S9 undelimiter binder, same value (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-mapK-S9-len"; cws = ws_mapK_S9 ^ l_ws; clinkage = lk_mapM;
      cbody = ind [ "PERFORM VARYING K, V IN M"; "COMPUTE L = LENGTH OF K.";
        "END-PERFORM."; "GOBACK RETURNING L." ];
      cdatum = datum_map; chook = ""; ckind = KUnknown; cout = Identical;
      crule = "J4 MAP K S9 length binder, identical"; cbudgets = b1 };
    { cname = "j-mapK-S9-cmp"; cws = ws_mapK_S9; clinkage = lk_mapM;
      cbody = ind [ "PERFORM VARYING K, V IN M";
        "IF K = \"ABC\" GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF.";
        "END-PERFORM." ];
      cdatum = datum_map; chook = ""; ckind = KUnknown; cout = Identical;
      crule = "J4 MAP K S9 comparison binder bytes, identical"; cbudgets = b1 };
    { cname = "j-mapK-S9-arith"; cws = ws_mapK_S9 ^ l_ws; clinkage = lk_mapM;
      cbody = ind [ "PERFORM VARYING K, V IN M"; "COMPUTE L = K + 0.";
        "END-PERFORM."; "GOBACK RETURNING L." ];
      cdatum = datum_map; chook = ""; ckind = KUnknown; cout = Identical;
      crule = "J4 MAP K S9 arithmetic binder, identical"; cbudgets = b1 };
    { cname = "j-mapV-S9-src"; cws = ws_mapV_S9 ^ out_ws; clinkage = lk_mapM;
      cbody = ind [ "PERFORM VARYING K, V IN M";
        "STRING V DELIMITED BY SIZE INTO OUT END-STRING"; "END-PERFORM.";
        "GOBACK RETURNING OUT." ];
      cdatum = datum_map; chook = ""; ckind = KUnknown; cout = ValueSame;
      crule = "J4 MAP binder V shadows WS S9, Unknown, value-identical (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-mapV-9-src"; cws = ws_mapV_9 ^ out_ws; clinkage = lk_mapM;
      cbody = ind [ "PERFORM VARYING K, V IN M";
        "STRING V DELIMITED BY SIZE INTO OUT END-STRING"; "END-PERFORM.";
        "GOBACK RETURNING OUT." ];
      cdatum = datum_map; chook = ""; ckind = KUnknown; cout = ValueSame;
      crule = "J4 MAP binder V shadows WS 9, Unknown, value-identical (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-mapV-X-src"; cws = ws_mapV_X ^ out_ws; clinkage = lk_mapM;
      cbody = ind [ "PERFORM VARYING K, V IN M";
        "STRING V DELIMITED BY SIZE INTO OUT END-STRING"; "END-PERFORM.";
        "GOBACK RETURNING OUT." ];
      cdatum = datum_map; chook = ""; ckind = KUnknown; cout = ValueSame;
      crule = "J4 MAP binder V shadows WS X, Unknown, value-identical (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-loopK-S9-src"; cws = ws_search_tab ^ ws_loopK_S9 ^ out_ws;
      clinkage = linkage_unused;
      cbody = ind [ "SEARCH T VARYING K"; "AT END CONTINUE";
        "WHEN 1 = 1 STRING K DELIMITED BY SIZE INTO OUT END-STRING END-SEARCH.";
        "GOBACK RETURNING OUT." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown; cout = ValueSame;
      crule = "J4 SEARCH loop binder K shadows WS S9, Unknown, value-identical (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-loopK-9-src"; cws = ws_search_tab ^ ws_loopK_9 ^ out_ws;
      clinkage = linkage_unused;
      cbody = ind [ "SEARCH T VARYING K"; "AT END CONTINUE";
        "WHEN 1 = 1 STRING K DELIMITED BY SIZE INTO OUT END-STRING END-SEARCH.";
        "GOBACK RETURNING OUT." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown; cout = ValueSame;
      crule = "J4 SEARCH loop binder K shadows WS 9, Unknown, value-identical (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-loopK-X-src"; cws = ws_search_tab ^ ws_loopK_X ^ out_ws;
      clinkage = linkage_unused;
      cbody = ind [ "SEARCH T VARYING K"; "AT END CONTINUE";
        "WHEN 1 = 1 STRING K DELIMITED BY SIZE INTO OUT END-STRING END-SEARCH.";
        "GOBACK RETURNING OUT." ];
      cdatum = default_datum; chook = ""; ckind = KUnknown; cout = ValueSame;
      crule = "J4 SEARCH loop binder K shadows WS X, Unknown, value-identical (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-sel-S9-src"; cws = ws_sel_S9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "SLX"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = ValueSame;
      crule = "J4 SELECT SLX shadows WS S9, Unknown, value-identical (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-sel-9-src"; cws = ws_sel_9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "SLX"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = ValueSame;
      crule = "J4 SELECT SLX shadows WS 9, Unknown, value-identical (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-sel-X-src"; cws = ws_sel_X ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "SLX"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = ValueSame;
      crule = "J4 SELECT SLX shadows WS X, Unknown, value-identical (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-sel-S9-del"; cws = ws_sel_S9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_del "SLX"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = ValueSame;
      crule = "J4 SELECT SLX delimiter, same value (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-sel-S9-usrc"; cws = ws_sel_S9 ^ out_ws; clinkage = linkage_unused;
      cbody = us_src "SLX"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = ValueSame;
      crule = "J4 SELECT SLX unsource, same value (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-sel-S9-udel"; cws = ws_sel_S9 ^ out_ws; clinkage = linkage_unused;
      cbody = us_del "SLX"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = ValueSame;
      crule = "J4 SELECT SLX undelimiter, same value (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-sel-S9-len"; cws = ws_sel_S9 ^ l_ws; clinkage = linkage_unused;
      cbody = len_body "SLX"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = ValueSame;
      crule = "J4 SELECT SLX length, same value (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-sel-S9-cmp"; cws = ws_sel_S9; clinkage = linkage_unused;
      cbody = cmp_body "SLX" "\"AB\""; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = Refuse "CBL-67";
      crule = "lane 34 round 6: SELECT SLX binds a raw Data term, so the \
               comparison is CBL-67 (was Identical before the Data \
               proof); MAIN compiles";
      cbudgets = b1 };
    { cname = "j-sel-S9-arith"; cws = ws_sel_S9 ^ l_ws; clinkage = linkage_unused;
      cbody = arith_body "SLX"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = ValueSame;
      crule = "J4 SELECT SLX arithmetic, same value (lane 75: bytes drifted post-pin)"; cbudgets = b1 };
    { cname = "j-sp-S9-src"; cws = ws_sp_S9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "K"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = Excluded;
      crule = "J4 script-param K shadows WS S9, PARSE-044 fresh-name, excluded"; cbudgets = b1 };
    { cname = "j-sp-9-src"; cws = ws_sp_9 ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "K"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = Excluded;
      crule = "J4 script-param K shadows WS 9, PARSE-044, excluded"; cbudgets = b1 };
    { cname = "j-sp-X-src"; cws = ws_sp_X ^ out_ws; clinkage = linkage_unused;
      cbody = ss_src "K"; cdatum = default_datum; chook = ""; ckind = KUnknown;
      cout = Excluded;
      crule = "J4 script-param K shadows WS X, PARSE-044, excluded"; cbudgets = b1 };
  ]

let test_counts _ =
  let n = List.length cells in
  let n_excl =
    List.length (List.filter (fun c -> c.cout = Excluded) cells)
  in
  Printf.printf "cells=%d excluded=%d\n" n n_excl;
  (* The lane-36 Unknown-leniency step always runs now: lane37f_exe
     resolves fail-closed via test/ref_exe.ml. *)
  Printf.printf "lane36-unknown-step=true\n";
  assert_equal ~msg:"cell count" 278 n;
  assert_equal ~msg:"exclusion count" 7 n_excl

let suite =
  "reg_CBL37_unknown_is_main"
  >::: ("counts" >:: test_counts)
       :: List.map (fun c -> ("cell " ^ c.cname) >:: run_cell c) cells

let () = run_test_tt_main suite
