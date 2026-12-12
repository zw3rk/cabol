(** reg_CBL66_67_68_r8 — lane 36 round 8 (N1/N2/N3) cells.

    N1 (reviewer r3 blocker 1, precedence): CBL-68 on a destination
    runs only after every check the lowering makes on that destination,
    including its subscript expressions. A table index (bare or inside
    a FUNCTION call) reports CBL-62 exactly as L37F (code, message,
    span +1 per D4); a qualified subscripted destination keeps the
    write arm's order (the write stays unimplemented without lowering
    any subscript); a LINKAGE scalar index passes through to the
    decided width check.

    N2 (reviewer r3 blocker 2, M2 scalar provenance; round 6 G1,
    user decision 2026-10-30b): every N2 WS block below duplicates N
    through a REDEFINES alias or a group-REDEFINES leaf, so the G1
    declaration pre-pass refuses each cell at the second declaration
    and the round-8 CBL-68 read/write outcomes no longer apply to
    them. The scalar-provenance machinery itself is unchanged (the
    r8-n2-grpleaf-plain guard cell still pins decided CBL-68 on an
    unambiguous program).

    N3 (reviewer r3 blocker 3, one classifier): CBL-66/67 judge named
    operands only through the shared classifier [operand_runtime_kind];
    the hook and the check agree by construction. The classifier
    answers Bytes for CURRENT-POLICY-ID and the minting payload
    symbols exactly where the lowering reads that built-in binding
    (Minting purpose, no homonym); a WS/LINKAGE/alias/binder homonym
    or another script purpose gets that binding's answer, or Unknown.
    The MINTING refusals stay (D2); under SPENDING both exes report
    the purpose gate (L37F outcome).

    Method: every cell compiles the same source with the HEAD exe
    ([CABOL_REVIEW_CLI]) and the lane-37 final exe ([CABOL_LANE37_F])
    at -O1 and default, with CABOL_DEBUG_OPERAND_KIND set so the
    hook==check agreement is asserted on HEAD's stderr. HEAD refuses
    with the decided code only where the item the lowering reads or
    writes triggers it; everywhere else HEAD == L37F (same rc,
    byte-identical UPLC when both compile, same refusal up to the
    decided D4 column when both refuse). Refusal messages are pinned
    exactly, including the decided D4 column.

    Round-8-exe note: the N1 table/arithmetic cells, the four N2
    duplicate cells, the N2 group-leaf-OCCURS cell, the four MINTING
    cells, the two SPENDING CPI cells and both homonym cells fail on
    the round-7 exe (CBL-68 instead of CBL-62; CBL-68 on the
    duplicates; Unknown hook; CBL-66/67 instead of the purpose gate;
    alphanumeric instead of integer). The guard cells (qualified
    subscript, LINKAGE index, duplicate plain alias, group-leaf
    twins, SPENDING payload) pass there too.
*)

open OUnit2

let head_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some e -> e
  | None ->
      failwith "reg_CBL66_67_68_r8 requires CABOL_REVIEW_CLI (the HEAD exe)"

(** Base exe: the lane-37 final compiler at the pinned commit, via
    test/ref_exe.ml ($CABOL_LANE37_F override, else the `make
    reference-exes` cache). *)
let base_exe = Ref_exe.resolve Ref_exe.Lane37_f

let raw_tmp = Filename.get_temp_dir_name ()

(** The hook names the hook assertions observe, passed explicitly on
    every child compile command (the reg_CBL37_unknown_is_main idiom):
    a test-stanza setenv does not reach grandchildren under
    `dune exec`, so ambient inheritance alone is not reliable. *)
let hook_env = "CABOL_DEBUG_OPERAND_KIND=CURRENT-POLICY-ID,DATUM"

(** Byte-identity switch set (controller decision, lane 60 round 3):
    the CBL62 set, as in reg_CBL62_operand_matrix.ml and
    reg_CBL66_67_68_r7.ml: the totprec switch
    ([CABOL_DEBUG_UPLC_DISABLE=totprec]), [CABOL_DEBUG_D2_DISABLE=1]
    (lane 57 D2 kind-probe drops) and
    [CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1] (lane 57 P4 roundtrip removals),
    [CABOL_DEBUG_CONT_MOVE_DISABLE=1] (lane 86 single-use
    continuation move),
    plus [--unchecked=payload-shape] (lane 48 payload-shape gate,
    passed as an argument). Only the HEAD side of an [Identical]
    comparison compiles with the set; every refusal pin and every
    other assertion stay unswitched. Threaded per child process
    ([~extra_env]/[~extra_args]); the test process environment is never
    mutated. *)
let head_sw_env =
  [
    "CABOL_DEBUG_UPLC_DISABLE=totprec";
    "CABOL_DEBUG_D2_DISABLE=1";
    "CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1";
    "CABOL_DEBUG_CONT_MOVE_DISABLE=1";
  ]

let head_sw_args = [ "--unchecked=payload-shape" ]

let compile_with ?(extra_env = []) ?(extra_args = []) exe ~source ~opt =
  let path = Filename.temp_file ~temp_dir:raw_tmp "r8" ".cabol" in
  let out = path ^ ".uplc" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let cmd =
    Printf.sprintf "env %s %s %s compile %s -o %s%s%s"
      (Filename.quote hook_env)
      (String.concat " " (List.map Filename.quote extra_env))
      (Filename.quote exe)
      (Filename.quote path) (Filename.quote out)
      (if opt = "o1" then " -O 1" else "")
      (if extra_args = [] then ""
       else " " ^ String.concat " " (List.map Filename.quote extra_args))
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
  (try Sys.remove path with Sys_error _ -> ());
  (rc, output, out)

let unlink_quiet path = try Sys.remove path with Sys_error _ -> ()

(** The refusal line with any temporary file path normalized away (HEAD
    and L37F compile different temp files): the first line containing
    "error:", cut to after ".cabol:" when present. *)
let refusal_text output =
  let lines = String.split_on_char '\n' output in
  let cut_after needle line =
    let nn = String.length needle and hn = String.length line in
    let rec go i =
      if i + nn > hn then None
      else if String.sub line i nn = needle then
        Some (String.trim (String.sub line (i + nn) (hn - i - nn)))
      else go (i + 1)
    in
    go 0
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
    | line :: rest -> (
        if contains "error:" line then (
          match cut_after ".cabol:" (String.trim line) with
          | Some rest -> rest
          | None -> String.trim line)
        else find rest)
  in
  find lines

(** Diagnostic code of a refusal line: the bracketed [CBL-nn] token. *)
let diag_code line =
  match (try Some (String.index line '[') with Not_found -> None) with
  | None -> String.trim line
  | Some i -> (
      match (try Some (String.index_from line i ']') with Not_found -> None) with
      | None -> String.trim line
      | Some j -> String.sub line i (j - i + 1))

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

let contains needle hay =
  let nn = String.length needle and hn = String.length hay in
  let rec go i =
    if i + nn > hn then false
    else if String.sub hay i nn = needle then true
    else go (i + 1)
  in
  go 0

type expectation =
  | HeadRefuses of { code : string; message : string; hint : string }
  | BothRefuse of { head_message : string; base_message : string }
  | Identical
  | HeadBuiltin of { o1 : string * string; default : string * string }
  (** Lane 34 round 9 (N3): both compilers compile, but HEAD lowers
      the comparison from the operands' proven kinds while L37F used
      the picture dispatch. The per-opt (head, base) needles name the
      two sides of that builtin swap. *)
  | HeadCBL77 of { message : string }
  (** Lane 39 (CBL-77, user decision 2026-10-30): HEAD refuses the
      cell's bare duplicate reference as CBL-77 while the L37F base
      behaves as before (compiles here). *)

type cell = {
  cname : string;
  purpose : string;
  ws : string;
  linkage : string;
  body : string;
  hook : string;
  expect : expectation;
  rule : string;
}

let prog ~purpose ~ws ~linkage ~body =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. "
  ^ purpose
  ^ ".\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ linkage
  ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n" ^ body
  ^ "       END CONTRACT PROBE.\n"

(** N1/N2/N3 refusal-message pins (HEAD text, decided D4 column). *)

let n1_tbl_head =
  "13:26: error: [CBL-62] IDX is a table field (IDX OCCURS 2); use IDX(n)"

let n1_tbl_base =
  "13:25: error: [CBL-62] IDX is a table field (IDX OCCURS 2); use IDX(n)"

let n1_arith_head =
  "13:47: error: [CBL-62] IDX is a table field (IDX OCCURS 2); use IDX(n)"

let n1_arith_base =
  "13:46: error: [CBL-62] IDX is a table field (IDX OCCURS 2); use IDX(n)"

let n1_unimpl =
  "CPS transformation error: Unsupported pattern: Qualified array field \
   assignment in MOVE not yet implemented"

let n1_link68 =
  "19:19: error: [CBL-68] literal is 1 bytes but N is PIC X(3); use a \
   3-byte literal or PIC X(1)"

let n2_dupe68 =
  "error: [CBL-68] literal is 1 bytes but N is PIC X(3); use a 3-byte \
   literal or PIC X(1)"

(* Round-6 G1 declaration-refusal pins (user decision 2026-10-30b):
   every N2 WS block duplicates N through a REDEFINES alias or a
   group-REDEFINES leaf, so HEAD refuses at the second declaration
   whatever the body references. *)
let n2_g1_occurs = "12:11: error: [CBL-77] N is also declared as a REDEFINES item (N); rename one"
let n2_g1_grpleaf = "13:11: error: [CBL-77] N is also declared as a group-REDEFINES item (N OF R); rename one"
let n2_g1_occurs_after = "12:11: error: [CBL-77] N is a REDEFINES item and is also declared as N OF H; rename one"
let n2_g1_grpleaf_after = "13:11: error: [CBL-77] N is a group-REDEFINES item and is also declared as N OF H; rename one"

let n3_pol67 =
  "12:15: error: [CBL-67] cannot compare CURRENT-POLICY-ID (alphanumeric) \
   with numeric literal 1"

let n3_pol66_head =
  "12:15: error: [CBL-66] IF condition must be a condition (comparison, \
   condition name, Bool function); got an alphanumeric expression"

let n3_pay67 =
  "20:15: error: [CBL-67] cannot compare DATUM (alphanumeric) with numeric \
   literal 1"

let n3_pay66_head =
  "20:15: error: [CBL-66] IF condition must be a condition (comparison, \
   condition name, Bool function); got an alphanumeric expression"

let n3_spend suffix =
  "12:"
  ^ suffix
  ^ ": CURRENT-POLICY-ID requires SCRIPT-PURPOSE. MINTING. (the policy \
     id exists only in Minting ScriptInfo); SPENDING ScriptInfo carries \
     no policy id"

let n3_homws66 =
  "12:15: error: [CBL-66] IF condition must be a condition (comparison, \
   condition name, Bool function); got an integer expression"

let ws_tab_idx =
  "       01 N PIC X(3) OCCURS 2 TIMES VALUE \"ABC\".\n       01 IDX PIC 9 \
   OCCURS 2 TIMES VALUE 1.\n"

let lk_idx =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 FILLER \
   PIC X(1).\n       05 FILLER PIC X(1).\n       05 SCRIPT-INFO.\n       10 \
   INPUT-DATA.\n       15 IDX PIC 9.\n"

let lk_pay_x =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n       10 \
   FILLER PIC X.\n       05 RDM.\n       10 FILLER PIC X.\n       05 \
   SCRIPT-INFO.\n       10 DATUM PIC X(28).\n"

let lk_pay_9 =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n       10 \
   FILLER PIC X.\n       05 RDM.\n       10 FILLER PIC X.\n       05 \
   SCRIPT-INFO.\n       10 DATUM PIC 9(5).\n"

let lk_pay_bare =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n       10 \
   FILLER PIC X.\n       05 RDM.\n       10 FILLER PIC X.\n       05 \
   SCRIPT-INFO.\n       10 DATUM.\n"

let ws_9 = "       01 N PIC 9 VALUE 7.\n"

let if7 cond =
  "           IF " ^ cond
  ^ "\n               GOBACK RETURNING 7\n           ELSE\n               GOBACK \
     RETURNING 8\n           END-IF.\n"

let cells =
  [
    (* N1: the subscript checks precede CBL-68 on the destination. *)
    {
      cname = "r8-n1-table";
      purpose = "SPENDING";
      ws = ws_tab_idx;
      linkage = "";
      body =
        "           MOVE \"A\" TO N(IDX).\n           GOBACK RETURNING N(1).\n";
      hook = "";
      expect =
        BothRefuse { head_message = n1_tbl_head; base_message = n1_tbl_base };
      rule = "table index: CBL-68 after the index check; CBL-62 wins";
    };
    {
      cname = "r8-n1-arith";
      purpose = "SPENDING";
      ws = ws_tab_idx;
      linkage = "";
      body =
        "           MOVE \"A\" TO N(FUNCTION ADD-INTEGER(IDX, \
         1)).\n           GOBACK RETURNING N(1).\n";
      hook = "";
      expect =
        BothRefuse
          { head_message = n1_arith_head; base_message = n1_arith_base };
      rule = "call index holding a table name: the argument check wins";
    };
    {
      cname = "r8-n1-qualsub";
      purpose = "SPENDING";
      ws =
        "       01 G.\n       05 F PIC X(3) VALUE \"ABC\".\n       01 IDX PIC 9 \
         OCCURS 2 TIMES VALUE 1.\n";
      linkage = "";
      body = "           MOVE \"A\" TO F OF G(IDX).\n           GOBACK RETURNING 7.\n";
      hook = "";
      expect =
        BothRefuse { head_message = n1_unimpl; base_message = n1_unimpl };
      rule =
        "qualified subscripted write stays unimplemented on both (no \
         subscript is lowered there)";
    };
    {
      cname = "r8-n1-linkage";
      purpose = "SPENDING";
      ws = "       01 N PIC X(3) OCCURS 2 TIMES VALUE \"ABC\".\n";
      linkage = lk_idx;
      body =
        "           MOVE \"A\" TO N(IDX).\n           GOBACK RETURNING N(1).\n";
      hook = "";
      expect =
        HeadRefuses { code = "CBL-68"; message = n1_link68; hint = "" };
      rule =
        "LINKAGE scalar index is a read (no CBL-57); the decided width \
         check fires";
    };
    (* N2: the record's OCCURS fact decides alias/leaf scalar-ness.
       Round 6 G1 (user decision 2026-10-30b): every N2 WS block
       duplicates N through an alias or group leaf, so HEAD refuses
       at the second declaration (re-pinned with exact messages,
       bare and -qual alike); L37F behaves as before. *)
    {
      cname = "r8-n2-dupe-occurs";
      purpose = "SPENDING";
      ws =
        "       01 X PIC X(6) VALUE \"ABCDEF\".\n       01 N REDEFINES X PIC \
         X(3) OCCURS 2 TIMES.\n       01 H.\n       05 N PIC X VALUE \"A\".\n";
      linkage = "";
      body = "           MOVE \"A\" TO N.\n           GOBACK RETURNING N.\n";
      hook = "";
      expect = HeadCBL77 { message = n2_g1_occurs };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): the alias \
         duplicates N; HEAD refuses at the second declaration, L37F \
         compiles as before";
    };
    {
      cname = "r8-n2-dupe-grpleaf";
      purpose = "SPENDING";
      ws =
        "       01 X PIC X(6) VALUE \"ABCDEF\".\n       01 R REDEFINES \
         X.\n       05 N PIC X(3) OCCURS 2 TIMES.\n       01 H.\n       05 N PIC \
         X VALUE \"A\".\n";
      linkage = "";
      body = "           MOVE \"A\" TO N.\n           GOBACK RETURNING N.\n";
      hook = "";
      expect = HeadCBL77 { message = n2_g1_grpleaf };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): the group leaf \
         duplicates N; HEAD refuses at the second declaration, L37F \
         compiles as before";
    };
    {
      cname = "r8-n2-dupe-occurs-after";
      purpose = "SPENDING";
      ws =
        "       01 H.\n       05 N PIC X VALUE \"A\".\n       01 X PIC X(6) \
         VALUE \"ABCDEF\".\n       01 N REDEFINES X PIC X(3) OCCURS 2 TIMES.\n";
      linkage = "";
      body = "           MOVE \"A\" TO N.\n           GOBACK RETURNING N.\n";
      hook = "";
      expect = HeadCBL77 { message = n2_g1_occurs_after };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): the alias \
         duplicates N; HEAD refuses at the second declaration, L37F \
         compiles as before";
    };
    {
      cname = "r8-n2-dupe-grpleaf-after";
      purpose = "SPENDING";
      ws =
        "       01 H.\n       05 N PIC X VALUE \"A\".\n       01 X PIC X(6) \
         VALUE \"ABCDEF\".\n       01 R REDEFINES X.\n       05 N PIC X(3) \
         OCCURS 2 TIMES.\n";
      linkage = "";
      body = "           MOVE \"A\" TO N.\n           GOBACK RETURNING N.\n";
      hook = "";
      expect = HeadCBL77 { message = n2_g1_grpleaf_after };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): the group leaf \
         duplicates N; HEAD refuses at the second declaration, L37F \
         compiles as before";
    };
    {
      cname = "r8-n2-dupe-plain";
      purpose = "SPENDING";
      ws =
        "       01 X PIC X(6) VALUE \"ABCDEF\".\n       01 N REDEFINES X PIC \
         X(3).\n       01 H.\n       05 N PIC X VALUE \"A\".\n";
      linkage = "";
      body = "           MOVE \"A\" TO N.\n           GOBACK RETURNING 7.\n";
      hook = "";
      expect = HeadCBL77 { message = n2_g1_occurs };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): the alias \
         duplicates N; HEAD refuses at the second declaration, L37F \
         compiles as before";
    };
    {
      cname = "r8-n2-dupe-grpleaf-plain";
      purpose = "SPENDING";
      ws =
        "       01 X PIC X(6) VALUE \"ABCDEF\".\n       01 R REDEFINES \
         X.\n       05 N PIC X(3).\n       01 H.\n       05 N PIC X VALUE \"A\".\n";
      linkage = "";
      body = "           MOVE \"A\" TO N.\n           GOBACK RETURNING 7.\n";
      hook = "";
      expect = HeadCBL77 { message = n2_g1_grpleaf };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): the group leaf \
         duplicates N; HEAD refuses at the second declaration, L37F \
         compiles as before";
    };
    {
      cname = "r8-n2-dupe-grpleaf-plain-after";
      purpose = "SPENDING";
      ws =
        "       01 H.\n       05 N PIC X VALUE \"A\".\n       01 X PIC X(6) \
         VALUE \"ABCDEF\".\n       01 R REDEFINES X.\n       05 N PIC X(3).\n";
      linkage = "";
      body = "           MOVE \"A\" TO N.\n           GOBACK RETURNING 7.\n";
      hook = "";
      expect = HeadCBL77 { message = n2_g1_grpleaf_after };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): the group leaf \
         duplicates N; HEAD refuses at the second declaration, L37F \
         compiles as before";
    };
    (* Lane 39 qualified variants: every reference names H.N, so no
       CBL-77 fires; the write hits the X(1) H.N exactly on both. *)
    {
      cname = "r8-n2-dupe-occurs-qual";
      purpose = "SPENDING";
      ws =
        "       01 X PIC X(6) VALUE \"ABCDEF\".\n       01 N REDEFINES X PIC \
         X(3) OCCURS 2 TIMES.\n       01 H.\n       05 N PIC X VALUE \"A\".\n";
      linkage = "";
      body =
        "           MOVE \"ABC\" TO N OF H.\n           GOBACK RETURNING 7.\n";
      hook = "";
      expect =
        BothRefuse
          {
            head_message = n2_g1_occurs;
            base_message =
              "CPS transformation error: Unsupported pattern: Qualified \
               field assignment in MOVE not yet implemented";
          };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): qualifying no \
         longer helps — the declaration refusal precedes any reference \
         check; L37F keeps the unimplemented write";
    };
    {
      cname = "r8-n2-dupe-grpleaf-qual";
      purpose = "SPENDING";
      ws =
        "       01 X PIC X(6) VALUE \"ABCDEF\".\n       01 R REDEFINES \
         X.\n       05 N PIC X(3) OCCURS 2 TIMES.\n       01 H.\n       05 N PIC \
         X VALUE \"A\".\n";
      linkage = "";
      body =
        "           MOVE \"ABC\" TO N OF H.\n           GOBACK RETURNING 7.\n";
      hook = "";
      expect =
        BothRefuse
          {
            head_message = n2_g1_grpleaf;
            base_message =
              "CPS transformation error: Unsupported pattern: Qualified \
               field assignment in MOVE not yet implemented";
          };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): qualifying no \
         longer helps — the declaration refusal precedes any reference \
         check; L37F keeps the unimplemented write";
    };
    {
      cname = "r8-n2-dupe-occurs-after-qual";
      purpose = "SPENDING";
      ws =
        "       01 H.\n       05 N PIC X VALUE \"A\".\n       01 X PIC X(6) \
         VALUE \"ABCDEF\".\n       01 N REDEFINES X PIC X(3) OCCURS 2 TIMES.\n";
      linkage = "";
      body =
        "           MOVE \"ABC\" TO N OF H.\n           GOBACK RETURNING 7.\n";
      hook = "";
      expect =
        BothRefuse
          {
            head_message = n2_g1_occurs_after;
            base_message =
              "CPS transformation error: Unsupported pattern: Qualified \
               field assignment in MOVE not yet implemented";
          };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): qualifying no \
         longer helps — the declaration refusal precedes any reference \
         check; L37F keeps the unimplemented write";
    };
    {
      cname = "r8-n2-dupe-grpleaf-after-qual";
      purpose = "SPENDING";
      ws =
        "       01 H.\n       05 N PIC X VALUE \"A\".\n       01 X PIC X(6) \
         VALUE \"ABCDEF\".\n       01 R REDEFINES X.\n       05 N PIC X(3) \
         OCCURS 2 TIMES.\n";
      linkage = "";
      body =
        "           MOVE \"ABC\" TO N OF H.\n           GOBACK RETURNING 7.\n";
      hook = "";
      expect =
        BothRefuse
          {
            head_message = n2_g1_grpleaf_after;
            base_message =
              "CPS transformation error: Unsupported pattern: Qualified \
               field assignment in MOVE not yet implemented";
          };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): qualifying no \
         longer helps — the declaration refusal precedes any reference \
         check; L37F keeps the unimplemented write";
    };
    {
      cname = "r8-n2-dupe-plain-qual";
      purpose = "SPENDING";
      ws =
        "       01 X PIC X(6) VALUE \"ABCDEF\".\n       01 N REDEFINES X PIC \
         X(3).\n       01 H.\n       05 N PIC X VALUE \"A\".\n";
      linkage = "";
      body = "           MOVE \"ABC\" TO N OF H.\n           GOBACK RETURNING 7.\n";
      hook = "";
      expect =
        BothRefuse
          {
            head_message = n2_g1_occurs;
            base_message =
              "CPS transformation error: Unsupported pattern: Qualified \
               field assignment in MOVE not yet implemented";
          };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): qualifying no \
         longer helps — the declaration refusal precedes any reference \
         check; L37F keeps the unimplemented write";
    };
    {
      cname = "r8-n2-dupe-grpleaf-plain-qual";
      purpose = "SPENDING";
      ws =
        "       01 X PIC X(6) VALUE \"ABCDEF\".\n       01 R REDEFINES \
         X.\n       05 N PIC X(3).\n       01 H.\n       05 N PIC X VALUE \"A\".\n";
      linkage = "";
      body = "           MOVE \"ABC\" TO N OF H.\n           GOBACK RETURNING 7.\n";
      hook = "";
      expect =
        BothRefuse
          {
            head_message = n2_g1_grpleaf;
            base_message =
              "CPS transformation error: Unsupported pattern: Qualified \
               field assignment in MOVE not yet implemented";
          };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): qualifying no \
         longer helps — the declaration refusal precedes any reference \
         check; L37F keeps the unimplemented write";
    };
    {
      cname = "r8-n2-dupe-grpleaf-plain-after-qual";
      purpose = "SPENDING";
      ws =
        "       01 H.\n       05 N PIC X VALUE \"A\".\n       01 X PIC X(6) \
         VALUE \"ABCDEF\".\n       01 R REDEFINES X.\n       05 N PIC X(3).\n";
      linkage = "";
      body = "           MOVE \"ABC\" TO N OF H.\n           GOBACK RETURNING 7.\n";
      hook = "";
      expect =
        BothRefuse
          {
            head_message = n2_g1_grpleaf_after;
            base_message =
              "CPS transformation error: Unsupported pattern: Qualified \
               field assignment in MOVE not yet implemented";
          };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): qualifying no \
         longer helps — the declaration refusal precedes any reference \
         check; L37F keeps the unimplemented write";
    };
    {
      cname = "r8-n2-grpleaf-plain";
      purpose = "SPENDING";
      ws =
        "       01 X PIC X(6) VALUE \"ABCDEF\".\n       01 GRP REDEFINES \
         X.\n       05 N PIC X(3).\n";
      linkage = "";
      body = "           MOVE \"A\" TO N.\n           GOBACK RETURNING 7.\n";
      hook = "";
      expect =
        HeadRefuses { code = "CBL-68"; message = "14:19: " ^ n2_dupe68; hint = "" };
      rule = "group leaf without OCCURS: scalar window; decided CBL-68";
    };
    (* N3: one classifier for named operands; hook and check agree. *)
    {
      cname = "r8-n3-pol67";
      purpose = "MINTING";
      ws = ws_9;
      linkage = "";
      body = if7 "CURRENT-POLICY-ID = 1";
      hook = "CURRENT-POLICY-ID: Bytes";
      expect =
        HeadRefuses { code = "CBL-67"; message = n3_pol67; hint = "" };
      rule = "MINTING policy id vs number: CBL-67 stays; hook Bytes";
    };
    {
      cname = "r8-n3-pol66";
      purpose = "MINTING";
      ws = ws_9;
      linkage = "";
      body = if7 "CURRENT-POLICY-ID = TRUE";
      hook = "CURRENT-POLICY-ID: Bytes";
      expect =
        HeadRefuses { code = "CBL-66"; message = n3_pol66_head; hint = "" };
      rule = "MINTING policy id as condition: CBL-66 stays; hook Bytes";
    };
    {
      cname = "r8-n3-pay67";
      purpose = "MINTING";
      ws = ws_9;
      linkage = lk_pay_x;
      body = if7 "DATUM = 1";
      hook = "DATUM: Bytes";
      expect =
        HeadRefuses { code = "CBL-67"; message = n3_pay67; hint = "" };
      rule = "MINTING PIC X payload symbol vs number: CBL-67; hook Bytes";
    };
    {
      cname = "r8-n3-pay66";
      purpose = "MINTING";
      ws = ws_9;
      linkage = lk_pay_x;
      body = if7 "DATUM = TRUE";
      hook = "DATUM: Bytes";
      expect =
        HeadRefuses { code = "CBL-66"; message = n3_pay66_head; hint = "" };
      rule = "MINTING PIC X payload symbol as condition: CBL-66; hook Bytes";
    };
    {
      cname = "r8-n3-spend67";
      purpose = "SPENDING";
      ws = ws_9;
      linkage = "";
      body = if7 "CURRENT-POLICY-ID = 1";
      hook = "";
      expect =
        BothRefuse
          { head_message = n3_spend "12"; base_message = n3_spend "11" };
      rule = "SPENDING policy id: the purpose gate (L37F outcome)";
    };
    {
      cname = "r8-n3-spend66";
      purpose = "SPENDING";
      ws = ws_9;
      linkage = "";
      body = if7 "CURRENT-POLICY-ID = TRUE";
      hook = "";
      expect =
        BothRefuse
          { head_message = n3_spend "12"; base_message = n3_spend "11" };
      rule = "SPENDING policy id as condition: the purpose gate";
    };
    {
      cname = "r8-n3-spend-pay";
      purpose = "SPENDING";
      ws = ws_9;
      linkage = lk_pay_bare;
      body = if7 "DATUM = 1";
      hook = "";
      expect = Identical;
      rule = "SPENDING payload: not a builtin binding; lenient on both";
    };
    {
      cname = "r8-n3-homonym-ws";
      purpose = "MINTING";
      ws = "       01 CURRENT-POLICY-ID PIC 9 VALUE 1.\n";
      linkage = "";
      body = if7 "CURRENT-POLICY-ID = TRUE";
      hook = "CURRENT-POLICY-ID: Int";
      expect =
        HeadRefuses { code = "CBL-66"; message = n3_homws66; hint = "" };
      rule = "WS homonym shadows the builtin: the homonym's answer";
    };
    {
      cname = "r8-n3-homonym-link";
      purpose = "MINTING";
      ws = ws_9;
      linkage = lk_pay_9;
      body = if7 "DATUM = 1";
      hook = "DATUM: Int";
      expect = HeadBuiltin { o1 = ("x_1_int", "x_1_bs"); default = ("unIData", "equalsByteString") };
      rule =
        "LINKAGE homonym shadows the builtin: the homonym's answer; lane 34 \
         round 9 (N3) lowers the proven-Int comparison with \
         equalsInteger/unIData where L37F used equalsByteString/unBData";
    };
  ]

let run_cell (c : cell) _ =
  let source = prog ~purpose:c.purpose ~ws:c.ws ~linkage:c.linkage ~body:c.body in
  List.iter
    (fun opt ->
      (* Only the byte-identity comparison uses the switch set, on the
         HEAD side only; refusal cells and every other assertion keep
         the plain command so their pins still exercise gate-on
         behavior. *)
      let h_rc, h_out, h_uplc =
        match c.expect with
        | Identical ->
            compile_with head_exe ~source ~opt ~extra_env:head_sw_env
              ~extra_args:head_sw_args
        | _ -> compile_with head_exe ~source ~opt
      in
      let b_rc, b_out, b_uplc = compile_with base_exe ~source ~opt in
      let tag = Printf.sprintf "%s@%s" c.cname opt in
      (if c.hook <> "" then
         assert_bool
           (tag ^ ": hook/classifier agreement (" ^ c.hook ^ ")")
           (contains c.hook h_out));
      (match c.expect with
      | HeadRefuses { code; message; hint } ->
          assert_bool
            (Printf.sprintf "%s: HEAD compiles, want %s" tag code)
            (h_rc <> 0);
          assert_equal ~msg:(tag ^ ": code") ("[" ^ code ^ "]")
            (diag_code (refusal_text h_out));
          assert_equal ~msg:(tag ^ ": message") message
            (refusal_text h_out);
          (if hint <> "" then
             assert_bool (tag ^ ": hint") (contains hint h_out));
          assert_equal ~msg:(tag ^ ": L37F refuses") 0 b_rc;
          unlink_quiet h_uplc;
          unlink_quiet b_uplc
      | BothRefuse { head_message; base_message } ->
          assert_bool
            (Printf.sprintf "%s: HEAD compiles, want refusal" tag)
            (h_rc <> 0);
          assert_bool
            (Printf.sprintf "%s: L37F compiles, want refusal" tag)
            (b_rc <> 0);
          assert_equal ~msg:(tag ^ ": HEAD message") head_message
            (refusal_text h_out);
          assert_equal ~msg:(tag ^ ": L37F message") base_message
            (refusal_text b_out);
          unlink_quiet h_uplc;
          unlink_quiet b_uplc
      | Identical ->
          assert_equal ~msg:(tag ^ " compile rc") b_rc h_rc;
          assert_equal ~msg:(tag ^ ": HEAD refuses") 0 h_rc;
          let eq = uplc_equal h_uplc b_uplc in
          unlink_quiet h_uplc;
          unlink_quiet b_uplc;
          assert_bool (tag ^ ": UPLC bytes differ") eq
      | HeadBuiltin { o1; default } ->
          assert_equal ~msg:(tag ^ " compile rc") b_rc h_rc;
          assert_equal ~msg:(tag ^ ": HEAD refuses") 0 h_rc;
          assert_equal ~msg:(tag ^ ": L37F refuses") 0 b_rc;
          let hn, bn = if opt = "o1" then o1 else default in
          let read_all path =
            let ic = open_in_bin path in
            let n = in_channel_length ic in
            let s = really_input_string ic n in
            close_in ic;
            s
          in
          let h_text = read_all h_uplc and b_text = read_all b_uplc in
          unlink_quiet h_uplc;
          unlink_quiet b_uplc;
          assert_bool (tag ^ ": HEAD builtin " ^ hn) (contains hn h_text);
          assert_bool (tag ^ ": L37F builtin " ^ bn) (contains bn b_text);
          assert_bool
            (tag ^ ": HEAD still emits " ^ bn)
            (not (contains bn h_text));
          assert_bool
            (tag ^ ": L37F emits " ^ hn)
            (not (contains hn b_text))
      | HeadCBL77 { message } ->
          assert_bool (tag ^ ": HEAD compiles, want CBL-77") (h_rc <> 0);
          assert_equal ~msg:(tag ^ ": code") "[CBL-77]"
            (diag_code (refusal_text h_out));
          assert_equal ~msg:(tag ^ ": message") message
            (refusal_text h_out);
          assert_equal ~msg:(tag ^ ": L37F refuses") 0 b_rc;
          unlink_quiet h_uplc;
          unlink_quiet b_uplc);
      Gc.full_major ())
    [ "o1"; "default" ]

let test_counts _ =
  let n = List.length cells in
  Printf.printf "cells=%d\n" n;
  assert_equal ~msg:"cell count" 28 n

let suite =
  "reg_CBL66_67_68_r8"
  >::: ("counts" >:: test_counts)
       :: List.map (fun c -> ("cell " ^ c.cname) >:: run_cell c) cells

let () = run_test_tt_main suite
