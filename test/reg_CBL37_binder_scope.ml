(** Lane 37 round 8 (controller decision 1): binder-scope
    resolution uses EXACTLY the lowering's name equality and
    qualification. One test per binder kind (SEARCH VARYING,
    PERFORM VARYING, MAP key/value, EVALUATE MATCHING) with
    lowercase and uppercase spellings and a qualified read inside
    the scope, plus the void rule (a write spelling the binder
    voids its proofs) and wrong-shape datum faults.

    Each case compiles with the BASE and HEAD exes at -O1 and
    default and evaluates with the real pluc: agreement cases
    assert identical outcomes (the binder is NOT observed, or the
    void rule drops the proof); pinned cases assert the exact HEAD
    value and the exact base outcome (the binder IS observed, or
    both sides fault on a wrong-shape datum). *)

open OUnit2

let head_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some exe -> exe
  | None ->
      failwith
        "reg_CBL37_binder_scope requires CABOL_REVIEW_CLI (the HEAD \
         cabol.exe); refusing to pass without the real compiler"

(** Base exe: pinned commit 0a2b269ac via test/ref_exe.ml ($CABOL_CBL37_BASE
    override, else the `make reference-exes` cache). *)
let base_exe = Ref_exe.resolve Ref_exe.Binder_scope

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith
      "reg_CBL37_binder_scope requires pluc on PATH; refusing to \
       pass without the real evaluator"

let require_base () =
  if not (Sys.file_exists base_exe) then
    failwith
      "reg_CBL37_binder_scope: the resolved base exe vanished; run `make \
       reference-exes` and retry"

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

(** Datum builder mirroring the reviewer's probe [arg]: [d] is the
    DATUM child's own datum. *)
let datum_arg d =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [%s]]]))"
    txinfo d

let unused_datum_arg = datum_arg "Constr 0 [Constr 0 [I 0]]"

let datum_match_int42 = datum_arg "Constr 0 [Constr 0 [I 42]]"

let datum_match_bytes = datum_arg "Constr 0 [Constr 0 [B #4142]]"

let datum_input_n_bytes = datum_arg "Constr 0 [B #412c42]"

let datum_map_key =
  datum_arg "Constr 0 [Map [(B #412c425859, B #56)]]"

let linkage_input_n =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 INPUT-N PIC 9(3).\n"

let linkage_map =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 M MAP-OF BYTESTRING TO BYTESTRING.\n"

let linkage_match_datum =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 M USAGE DATA.\n"

let ws_out = "       01 OUT PIC X(24) VALUE \"------------------------\".\n"

let ws_alias_kt =
  "       01 RAW PIC X(3) VALUE \"A,B\".\n       01 K REDEFINES RAW PIC 9(3).\n       01 N PIC 9(3) VALUE 42.\n       01 T PIC 9 OCCURS 1 TIMES VALUE 1.\n"

let prog ~id ~ws ~linkage body =
  Printf.sprintf
    {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. %s.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
%s%s       PROCEDURE DIVISION.
       MAIN-LOGIC.
%s       END CONTRACT %s.
|}
    id ws linkage body id

let compile_with exe ~label ~source level =
  let path = Filename.temp_file ("scope_" ^ label) ".cabol" in
  let out = path ^ ".uplc" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with Sys_error _ -> ())
        [ path; out ])
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc source);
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
      let rc =
        match status with
        | Unix.WEXITED n -> n
        | _ -> 127
      in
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
      (rc, Buffer.contents buf, uplc))

let eval_with uplc_text datum =
  let uplc_path = Filename.temp_file "scope_eval_" ".uplc" in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove uplc_path with Sys_error _ -> ()))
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
      let rc =
        match status with
        | Unix.WEXITED n -> n
        | _ -> 127
      in
      (rc, Buffer.contents buf))

let first_line s =
  match String.split_on_char '\n' s with
  | h :: _ -> String.trim h
  | [] -> ""

(** Compile with both exes at -O1 and default, evaluate, and assert
    identical outcomes (compile rc + message, eval rc + first
    line) — the binder is not observed, or the void rule drops the
    proof, so HEAD keeps base behavior exactly. *)
let check_agree name ~ws ~linkage ~body ~datum _ =
  require_pluc ();
  require_base ();
  let source = prog ~id:"SCOPE" ~ws ~linkage body in
  List.iter
    (fun level ->
      let label =
        Printf.sprintf "%s-%s" name
          (match level with `O1 -> "o1" | `Default -> "o3")
      in
      let brc, bout, buplc = compile_with base_exe ~label ~source level in
      let hrc, hout, huplc = compile_with head_exe ~label ~source level in
      assert_equal ~msg:(label ^ ": compile rc") ~printer:string_of_int brc
        hrc;
      (match (brc, buplc, huplc) with
      | 0, Some _, Some _ -> ()
      | 0, _, _ ->
          assert_failure (label ^ ": HEAD lowered but base did not, or vice versa")
      | _ ->
          assert_equal ~msg:(label ^ ": compile error") ~printer:(fun s -> s)
            (first_line bout) (first_line hout));
      match (buplc, huplc) with
      | Some b, Some h ->
          let brc, bout = eval_with b datum in
          let hrc, hout = eval_with h datum in
          assert_equal ~msg:(label ^ ": eval rc") ~printer:string_of_int brc
            hrc;
          assert_equal ~msg:(label ^ ": eval outcome") ~printer:(fun s -> s)
            (first_line bout) (first_line hout)
      | _ -> ())
    [ `O1; `Default ]

(** Lane 39 (CBL-77, user decision 2026-10-30): HEAD refuses the
    bare duplicate reference with the exact [msg] line (matched past
    the temporary path), while the pre-39 base compiles as before. *)
let check_head_cbl77 name ~ws ~linkage ~body ~msg _ =
  require_base ();
  let source = prog ~id:"SCOPE" ~ws ~linkage body in
  let contains needle hay =
    let n = String.length needle in
    let h = String.length hay in
    let rec go i =
      if i + n > h then false
      else if String.sub hay i n = needle then true
      else go (i + 1)
    in
    go 0
  in
  List.iter
    (fun level ->
      let label =
        Printf.sprintf "%s-%s" name
          (match level with `O1 -> "o1" | `Default -> "o3")
      in
      let brc, _, _ = compile_with base_exe ~label ~source level in
      let hrc, hout, _ = compile_with head_exe ~label ~source level in
      assert_equal ~msg:(label ^ ": base compile rc") ~printer:string_of_int
        0 brc;
      assert_bool
        (Printf.sprintf "%s: HEAD compiles, want CBL-77" label)
        (hrc <> 0);
      assert_bool
        (Printf.sprintf "%s: HEAD output lacks %S, got:\n%s" label msg hout)
        (contains msg hout))
    [ `O1; `Default ]

(** Lane 69 r21 (controller correction 2026-11-12, second sentence):
    HEAD refuses a case-only reference with the exact [msg] line
    (matched past the temporary path), while the pinned base compiles
    as before and evaluates to [base_value] at both levels. *)
let check_head_refuses name ~ws ~linkage ~body ~datum ~msg ~base_value _ =
  require_pluc ();
  require_base ();
  let source = prog ~id:"SCOPE" ~ws ~linkage body in
  let contains needle hay =
    let n = String.length needle in
    let h = String.length hay in
    let rec go i =
      if i + n > h then false
      else if String.sub hay i n = needle then true
      else go (i + 1)
    in
    go 0
  in
  List.iter
    (fun level ->
      let label =
        Printf.sprintf "%s-%s" name
          (match level with `O1 -> "o1" | `Default -> "o3")
      in
      let brc, _, buplc = compile_with base_exe ~label ~source level in
      let hrc, hout, huplc = compile_with head_exe ~label ~source level in
      (match buplc with
      | None ->
          assert_failure (Printf.sprintf "%s: base failed to compile" label)
      | Some b ->
          assert_equal ~msg:(label ^ ": base compile rc")
            ~printer:string_of_int 0 brc;
          let erc, eout = eval_with b datum in
          assert_equal
            ~msg:
              (Printf.sprintf "%s: base eval rc (out %s)" label
                 (String.trim eout))
            ~printer:string_of_int 0 erc;
          assert_bool
            (Printf.sprintf "%s: base value has %s, got %s" label base_value
               (first_line eout))
            (contains base_value eout));
      (match huplc with
      | Some _ ->
          assert_failure
            (Printf.sprintf "%s: HEAD compiled, want refusal" label)
      | None ->
          assert_bool
            (Printf.sprintf "%s: HEAD compiles, want refusal" label)
            (hrc <> 0);
          assert_bool
            (Printf.sprintf "%s: HEAD output lacks %S, got:\n%s" label msg
               hout)
            (contains msg hout)))
    [ `O1; `Default ]

(** Assert the exact HEAD eval value at both levels, and the exact
    base outcome (a fault message or a compile error): the binder
    IS observed (decided digits) or both sides fault. *)
let check_pin name ~ws ~linkage ~body ~datum ~head_value ~base_desc _ =
  require_pluc ();
  require_base ();
  let source = prog ~id:"SCOPE" ~ws ~linkage body in
  List.iter
    (fun level ->
      let label =
        Printf.sprintf "%s-%s" name
          (match level with `O1 -> "o1" | `Default -> "o3")
      in
      let brc, bout, buplc = compile_with base_exe ~label ~source level in
      let hrc, hout, huplc = compile_with head_exe ~label ~source level in
      (match huplc with
      | None ->
          assert_failure
            (Printf.sprintf "%s: HEAD failed to compile: %s" label
               (first_line hout))
      | Some h -> (
          assert_equal ~msg:(label ^ ": HEAD compile rc")
            ~printer:string_of_int 0 hrc;
          let erc, eout = eval_with h datum in
          assert_equal
            ~msg:
              (Printf.sprintf "%s: HEAD eval rc (out %s)" label
                 (String.trim eout))
            ~printer:string_of_int 0 erc;
          assert_bool
            (Printf.sprintf "%s: HEAD value has %s, got %s" label head_value
               (first_line eout))
            (let needle = head_value in
             let hay = eout in
             let n = String.length needle in
             let h = String.length hay in
             let rec go i =
               if i + n > h then false
               else if String.sub hay i n = needle then true
               else go (i + 1)
             in
             go 0)));
      match buplc with
      | Some b ->
          let erc, eout = eval_with b datum in
          assert_equal
            ~msg:
              (Printf.sprintf "%s: base eval rc (out %s)" label
                 (String.trim eout))
            ~printer:string_of_int 6 erc;
          assert_bool
            (Printf.sprintf "%s: base fault has %s, got %s" label base_desc
               (first_line eout))
            (let needle = base_desc in
             let hay = eout in
             let n = String.length needle in
             let h = String.length hay in
             let rec go i =
               if i + n > h then false
               else if String.sub hay i n = needle then true
               else go (i + 1)
             in
             go 0)
      | None ->
          assert_equal ~msg:(label ^ ": base compile rc") ~printer:string_of_int
            1 brc;
          assert_bool
            (Printf.sprintf "%s: base compile error has %s, got %s" label
               base_desc (first_line bout))
            (let needle = base_desc in
             let hay = bout in
             let n = String.length needle in
             let h = String.length hay in
             let rec go i =
               if i + n > h then false
               else if String.sub hay i n = needle then true
               else go (i + 1)
             in
             go 0))
    [ `O1; `Default ]

(** Both sides fault at run time (wrong-shape datum at a
    PIC-directed conversion): assert nonzero eval rc on both. *)
let check_both_fault name ~ws ~linkage ~body ~datum _ =
  require_pluc ();
  require_base ();
  let source = prog ~id:"SCOPE" ~ws ~linkage body in
  List.iter
    (fun level ->
      let label =
        Printf.sprintf "%s-%s" name
          (match level with `O1 -> "o1" | `Default -> "o3")
      in
      let hrc, hout, huplc = compile_with head_exe ~label ~source level in
      let brc, bout, buplc = compile_with base_exe ~label ~source level in
      (match huplc with
      | None ->
          assert_failure
            (Printf.sprintf "%s: HEAD failed to compile: %s" label
               (first_line hout))
      | Some h ->
          assert_equal ~msg:(label ^ ": HEAD compile rc")
            ~printer:string_of_int 0 hrc;
          let erc, eout = eval_with h datum in
          assert_bool
            (Printf.sprintf "%s: HEAD must fault, got rc %d: %s" label erc
               (first_line eout))
            (erc <> 0));
      (match buplc with
      | None ->
          assert_failure
            (Printf.sprintf "%s: base failed to compile: %s" label
               (first_line bout))
      | Some b ->
          assert_equal ~msg:(label ^ ": base compile rc")
            ~printer:string_of_int 0 brc;
          let erc, eout = eval_with b datum in
          assert_bool
            (Printf.sprintf "%s: base must fault, got rc %d: %s" label erc
               (first_line eout))
            (erc <> 0)))
    [ `O1; `Default ]

let ss op =
  Printf.sprintf
    "           STRING %s DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n"
    op

let search_cases =
  [
    (* Lowercase VARYING, uppercase WS alias (lane 69 r9 FIX-3,
       user decision 2026-11-12, overturning the r3 refusal): the
       `VARYING k` introduction shadows `01 K` with a flow-local, so
       HEAD compiles exactly like the pinned base (the WHEN body
       reads the untouched K in both). `search-upper` below stays
       the exact-spelling control. *)
    "search-lower"
    >:: check_agree "search-lower" ~ws:(ws_alias_kt ^ ws_out) ~linkage:""
         ~body:
           ("           SEARCH T VARYING k\n               AT END CONTINUE\n               WHEN 1 = 1 MOVE K TO N\n           END-SEARCH.\n"
          ^ ss "N")
         ~datum:unused_datum_arg;
    (* Uppercase binder and read: the override hits, the WHEN body
       observes the position VInt — HEAD decides the digit. *)
    "search-upper"
    >:: check_pin "search-upper" ~ws:(ws_alias_kt ^ ws_out) ~linkage:""
         ~body:
           ("           SEARCH T VARYING K\n               AT END CONTINUE\n               WHEN 1 = 1 MOVE K TO N\n           END-SEARCH.\n"
          ^ ss "N")
         ~datum:unused_datum_arg
         ~head_value:"(con bytestring #303031" ~base_desc:"Expected bytestring";
    (* A qualified read inside the scope is never the index: K OF
       SRCG reads the group's own item at both sides. *)
    "search-qualified"
    >:: check_agree "search-qualified"
         ~ws:
           ("       01 T PIC 9 OCCURS 1 TIMES VALUE 1.\n       01 K PIC 9.\n       01 SRCG.\n          05 K PIC X(3) VALUE \"A,B\".\n       01 DSTG.\n          05 K PIC 9(3) VALUE 42.\n"
           ^ ws_out)
         ~linkage:""
         ~body:
           ("           SEARCH T VARYING K\n               AT END CONTINUE\n               WHEN 1 = 1 MOVE CORRESPONDING SRCG TO DSTG\n           END-SEARCH.\n"
          ^ ss "K OF DSTG")
         ~datum:unused_datum_arg;
    (* AT END observes the not-found binding: one position unrolls,
       so AT-END reads see the last VInt — HEAD decides the digit. *)
    "search-at-end"
    >:: check_pin "search-at-end" ~ws:(ws_alias_kt ^ ws_out) ~linkage:""
         ~body:
           ("           SEARCH T VARYING K\n               AT END MOVE K TO N\n               WHEN K = 999 CONTINUE\n           END-SEARCH.\n"
          ^ ss "N")
         ~datum:unused_datum_arg
         ~head_value:"(con bytestring #303031" ~base_desc:"Expected bytestring";
    (* A sibling write spelling the binder voids its proofs: the
       in-body write hits the index TLet, so later reads are
       unproven and HEAD keeps the base fault. *)
    "search-void"
    >:: check_agree "search-void"
         ~ws:
           ("       01 K PIC 9(3) VALUE 0.\n       01 N PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 1 TIMES VALUE 1.\n"
           ^ ws_out)
         ~linkage:""
         ~body:
           ("           SEARCH T VARYING K\n               AT END CONTINUE\n               WHEN K = 1 MOVE 7 TO K MOVE K TO N\n           END-SEARCH.\n"
          ^ ss "N")
         ~datum:unused_datum_arg;
  ]

let varying_cases =
  [
    (* Lane 69 r21 (controller correction 2026-11-12, second
       sentence): `PERFORM VARYING k` over declared `01 K` is a
       case-only REFERENCE, not an introduction — HEAD refuses CBL-84
       at the VARYING operand at both levels. The r9 FIX-3
       introduction reading is wrong for PERFORM VARYING over a
       declared WS item (reg_CBL84 PERF-VARYING re-pin c61e4b6e1);
       SEARCH/SELECT VARYING introductions still shadow (their
       reg_CBL84 classes stay Compiled). The pinned base compiles as
       before (body reads the untouched K, "A,B" + dashes). *)
    "varying-lower"
    >:: check_head_refuses "varying-lower" ~ws:(ws_alias_kt ^ ws_out)
         ~linkage:""
         ~body:
           ("           PERFORM VARYING k FROM 1 BY 1 UNTIL k > 1\n               MOVE K TO N\n           END-PERFORM.\n"
          ^ ss "N")
         ~datum:unused_datum_arg
         ~msg:
           "16:28: error: [CBL-84] k is not declared; did you mean K \
            (declared at 10:11)? Names are case-sensitive."
         ~base_value:
           "(con bytestring \
            #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)";
    (* Uppercase counter over an alias: the alias read still goes
       to its base (aliases never observe the counter) — bytes at
       both sides. *)
    "varying-upper-alias"
    >:: check_agree "varying-upper-alias" ~ws:(ws_alias_kt ^ ws_out)
         ~linkage:""
         ~body:
           ("           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 1\n               MOVE K TO N\n           END-PERFORM.\n"
          ^ ss "N")
         ~datum:unused_datum_arg;
    (* Uppercase counter over a plain item: reads spell the counter
       and observe it — HEAD decides the digit. *)
    "varying-upper-plain"
    >:: check_pin "varying-upper-plain"
         ~ws:
           ("       01 K PIC 9(3) VALUE 0.\n       01 N PIC 9(3) VALUE 0.\n"
           ^ ws_out)
         ~linkage:""
         ~body:
           ("           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n               MOVE K TO N\n           END-PERFORM.\n"
          ^ ss "N")
         ~datum:unused_datum_arg
         ~head_value:"(con bytestring #303032" ~base_desc:"Expected bytestring";
    (* Lane 39 re-pin: the loop counter itself is a bare duplicate
       reference (top-level K and G.K) at a write position (A1 lists
       PERFORM VARYING), so HEAD refuses CBL-77 at the counter — the
       base compiles the ambiguous counter as before. *)
    "varying-qualified"
    >:: check_head_cbl77 "varying-qualified"
         ~ws:
           ("       01 K PIC 9(3) VALUE 0.\n       01 M PIC X(3) VALUE \"---\".\n       01 G.\n          05 K PIC X(3) VALUE \"A,B\".\n"
           ^ ws_out)
         ~linkage:""
         ~body:
           ("           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 1\n               MOVE K OF G TO M\n           END-PERFORM.\n"
          ^ ss "M")
         ~msg:"16:28: error: [CBL-77] K is ambiguous (K, K OF G); qualify it";
    (* Lane-39 disambiguated variant: the counter is a single-decl
       name, so the original purpose holds — a qualified read inside
       the loop body is never the counter: K OF G reads the group's
       own item at both sides. *)
    "varying-qualified-ctr"
    >:: check_agree "varying-qualified-ctr"
         ~ws:
           ("       01 CTR PIC 9(3) VALUE 0.\n       01 K PIC 9(3) VALUE 0.\n       01 M PIC X(3) VALUE \"---\".\n       01 G.\n          05 K PIC X(3) VALUE \"A,B\".\n"
           ^ ws_out)
         ~linkage:""
         ~body:
           ("           PERFORM VARYING CTR FROM 1 BY 1 UNTIL CTR > 1\n               MOVE K OF G TO M\n           END-PERFORM.\n"
          ^ ss "M")
         ~datum:unused_datum_arg;
  ]

let map_cases =
  [
    (* Lowercase key bind, lowercase copy: the override hits, the
       copy observes raw Data — Unknown at both sides. *)
    "map-lower"
    >:: check_agree "map-lower"
         ~ws:
           ("       01 k PIC 9(3) VALUE 0.\n       01 v PIC 9(3) VALUE 0.\n       01 N PIC 9(3) VALUE 42.\n"
           ^ ws_out)
         ~linkage:linkage_map
         ~body:
           ("           PERFORM VARYING k, v IN M\n               MOVE k TO N\n           END-PERFORM.\n"
          ^ ss "N")
         ~datum:datum_map_key;
    (* Uppercase copies miss a lowercase bind and read the WS
       homonym (proven Int, never touched by the loop, which binds
       a different CPS variable) — HEAD decides the digit. *)
    "map-upper-read"
    >:: check_pin "map-upper-read"
         ~ws:
           ("       01 K PIC 9(3) VALUE 0.\n       01 V PIC 9(3) VALUE 0.\n       01 N PIC 9(3) VALUE 42.\n"
           ^ ws_out)
         ~linkage:linkage_map
         ~body:
           ("           PERFORM VARYING k, v IN M\n               MOVE K TO N\n           END-PERFORM.\n"
          ^ ss "N")
         ~datum:datum_map_key ~head_value:"(con bytestring #303030"
         ~base_desc:"Expected bytestring";
    (* A qualified read inside the loop is never the key: K OF G
       reads the group's own item at both sides. *)
    "map-qualified"
    >:: check_agree "map-qualified"
         ~ws:
           ("       01 K PIC 9(3) VALUE 0.\n       01 V PIC 9(3) VALUE 0.\n       01 MW PIC X(3) VALUE \"---\".\n       01 G.\n          05 K PIC X(3) VALUE \"A,B\".\n"
           ^ ws_out)
         ~linkage:linkage_map
         ~body:
           ("           PERFORM VARYING K, V IN M\n               MOVE K OF G TO MW\n           END-PERFORM.\n"
          ^ ss "MW")
         ~datum:datum_map_key;
  ]

let matching_cases =
  [
    (* An integer MATCHING bind unwraps by PIC at the bind: the arm
       observes the integer — HEAD decides the digit. *)
    "match-upper-int"
    >:: check_pin "match-upper-int"
         ~ws:("       01 N PIC 9(3).\n" ^ ws_out)
         ~linkage:linkage_match_datum
         ~body:
           "           EVALUATE MATCHING M\n               WHEN CONSTR 0 (N)\n                   STRING N DELIMITED BY SIZE INTO OUT END-STRING\n           END-EVALUATE.\n           GOBACK RETURNING OUT.\n"
         ~datum:datum_match_int42 ~head_value:"(con bytestring #303432"
         ~base_desc:"Expected bytestring";
    (* A lowercase bind converts the same way: the arm spelling
       observes the bind — HEAD decides the digit. *)
    "match-lower-int"
    >:: check_pin "match-lower-int"
         ~ws:("       01 N PIC 9(3).\n" ^ ws_out)
         ~linkage:linkage_match_datum
         ~body:
           "           EVALUATE MATCHING M\n               WHEN CONSTR 0 (n)\n                   STRING n DELIMITED BY SIZE INTO OUT END-STRING\n           END-EVALUATE.\n           GOBACK RETURNING OUT.\n"
         ~datum:datum_match_int42 ~head_value:"(con bytestring #303432"
         ~base_desc:"Expected bytestring";
    (* Lane 40 S4 (review N2, before/after): the binder K was
       declared twice with conflicting conversions (top K PIC 9(3)
       vs G.K PIC X(3)) and first-match bound it; the arm only ever
       read the qualified K OF G, and both sides agreed. After S4 the
       conflicting bind itself is a CBL-77 refusal at the binder's
       span; the renamed twin below keeps the agreement coverage. *)
    "match-qualified"
    >:: check_head_cbl77 "match-qualified"
         ~ws:
           ("       01 K PIC 9(3) VALUE 42.\n       01 G.\n          05 K PIC X(3) VALUE \"A,B\".\n"
           ^ ws_out)
         ~linkage:linkage_match_datum
         ~body:
           "           EVALUATE MATCHING M\n               WHEN CONSTR 0 (K)\n                   STRING K OF G DELIMITED BY SIZE INTO OUT END-STRING\n           END-EVALUATE.\n           GOBACK RETURNING OUT.\n"
         ~msg:"[CBL-77] K is ambiguous (K, K OF G); qualify it";
    (* Lane 40 S4 twin of match-qualified: G.K becomes G.Q, so the
       binder K is singly-declared and the arm reads the qualified
       Q OF G — both sides agree exactly as before. *)
    "match-qualified-uniq"
    >:: check_agree "match-qualified-uniq"
         ~ws:
           ("       01 K PIC 9(3) VALUE 42.\n       01 G.\n          05 Q PIC X(3) VALUE \"A,B\".\n"
           ^ ws_out)
         ~linkage:linkage_match_datum
         ~body:
           "           EVALUATE MATCHING M\n               WHEN CONSTR 0 (K)\n                   STRING Q OF G DELIMITED BY SIZE INTO OUT END-STRING\n           END-EVALUATE.\n           GOBACK RETURNING OUT.\n"
         ~datum:datum_match_int42;
    (* A raw (PIC-less) bind converts nothing: the arm observes
       Data — base behavior at both sides. *)
    "match-raw-picless"
    >:: check_agree "match-raw-picless"
         ~ws:("       01 U.\n" ^ ws_out)
         ~linkage:linkage_match_datum
         ~body:
           "           EVALUATE MATCHING M\n               WHEN CONSTR 0 (U)\n                   STRING U DELIMITED BY SIZE INTO OUT END-STRING\n           END-EVALUATE.\n           GOBACK RETURNING OUT.\n"
         ~datum:datum_match_bytes;
    (* A wrong-shape datum fails at the PIC-directed bind at both
       sides: bytes where the PIC 9 bind unwraps an integer. *)
    "match-wrong-shape"
    >:: check_both_fault "match-wrong-shape"
         ~ws:("       01 N PIC 9(3).\n" ^ ws_out)
         ~linkage:linkage_match_datum
         ~body:
           "           EVALUATE MATCHING M\n               WHEN CONSTR 0 (N)\n                   STRING N DELIMITED BY SIZE INTO OUT END-STRING\n           END-EVALUATE.\n           GOBACK RETURNING OUT.\n"
         ~datum:datum_match_bytes;
  ]

let linkage_cases =
  [
    (* A wrong-shape LINKAGE datum fails at the PIC-directed use-site
       conversion at both sides: bytes where PIC 9 unwraps. *)
    "linkage-wrong-shape"
    >:: check_both_fault "linkage-wrong-shape"
         ~ws:
           ("       01 L PIC 9(3).\n" ^ ws_out)
         ~linkage:linkage_input_n
         ~body:
           "           IF INPUT-N = 42 GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF.\n"
         ~datum:datum_input_n_bytes;
  ]

let suite =
  "binder_scope"
  >::: (search_cases @ varying_cases @ map_cases @ matching_cases
       @ linkage_cases)

let () = run_test_tt_main suite
