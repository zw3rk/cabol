(** Lane 40 (controller decision 2026-10-31 "Land now + lane 40"):
    duplicate-name lowering paths. Lane 39 (CBL-77) allows a
    WORKING-STORAGE name in different 01 records and LINKAGE/datum
    duplicates; qualified references must read and write exactly
    their own declaration. The lane-39 independent review
    (lode/critical-review/cabol-ambiguous-names/REVIEW-R5.md) found
    five lowering bugs in those allowed shapes (P1-P5); the lane-40
    audit found a sixth (P6: 88-level pairing). All six already
    exist on main (BASE2); all are silent wrong values or run-time
    faults at value level.

    P1. Loop CORR threading: a loop body writing MOVE CORRESPONDING
        threads the destination GROUP name; the loop must thread
        exactly the leaf storage bindings the lowering writes
        (corr_storage_binding). Cells: UNTIL loop, VARYING loop,
        top-level-group CORR, direct-CORR control.
    P2. Paragraph writes in loops: the loop mutation collector
        omitted writes of PERFORMed paragraphs (PERFORM p,
        PERFORM p THRU q, nested). Cells: reviewer input, direct
        control, transitive paragraph nest, author two-paragraph
        nest, THRU range in a loop (range head resets the counter),
        CORR via a THRU range, a loop calling a CORR paragraph.
        Controller decision 2026-10-31 (correctness over D1): the
        P1/P2 loop-threading fixes apply to every program, including
        all-once ones (p2_uniq_para re-pinned: HEAD == 1, BASE3 ==
        0, the historical staleness; q1_uniq_move/set/vary are the
        three controller probes, HEAD == 7/1/6, BASE3 == 0).
    P3. Qualified MAP dispatch: CALL map-* USING M OF G unwrapped
        at the first same-named map's value type. Every MAP-OF
        lookup goes through the shared operand resolution.
        Cells: reviewer input (INTEGER map under a BYTESTRING
        homonym), unique-name control, homonym read of the other
        map, bare-M VARYING refusal, bare-M MATCHING refusal,
        WS-duplicate MATCHING binder value.
    P4. MOVE group/scalar by declaration, not by name. Cells:
        reviewer group-to-DATA, unique-name control, reverse
        scalar MOVE (was falsely refused), scalar control.
    P5. Outer LINKAGE qualifiers: N OF G OF SCRIPT-CONTEXT must
        read exactly like N OF G. Cells: reviewer input, short
        control.
    P6. 88 CORR pairing: a condition name under a paired leaf
        belongs to the leaf and must not block the pair (source
        side, destination side, unrelated-88 control, reversed).
    Audit value cells: SET inside IF / EVALUATE / SEARCH arms
    (agree everywhere); CORR inside IF / EVALUATE arms (stale on
    both bases). Refusal cells: every bare-name write/read
    slot still refuses CBL-77 identically to BASE3, and the two
    pre-existing refusals (unknown CORR group, LINKAGE CORR
    destination) are unchanged.

    Each value cell compiles with HEAD, BASE3 (lane-39 final) and
    BASE2 (main before lane 39) at -O1 and default and evaluates
    with the real pluc: pinned HEAD value plus the recorded BASE3
    and BASE2 outcomes (the review inputs fail on BASE3 — that is
    the point). Each refusal cell asserts HEAD and BASE3 refuse
    with the identical located message, plus the recorded BASE2
    outcome (pre-39 accepted bare duplicates, or refused with its
    older rule).

    Run with CABOL_REVIEW_CLI (HEAD exe) and pluc on PATH; the
    BASE3/BASE2 exes resolve via test/ref_exe.ml ($CABOL_CBL40_BASE3
    / $CABOL_CBL40_BASE2 override, else the `make reference-exes`
    cache), failing closed without either. *)

open OUnit2

let head_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some exe -> exe
  | None ->
      failwith
        "reg_CBL40_duplicate_name_paths requires CABOL_REVIEW_CLI (the HEAD \
         cabol.exe); refusing to pass without the real compiler"

(** BASE3 exe: the lane-39 final compiler at the pinned commit, via
    test/ref_exe.ml ($CABOL_CBL40_BASE3 override, else the `make
    reference-exes` cache). *)
let base3_exe = Ref_exe.resolve Ref_exe.Cbl40_base3

(** BASE2 exe: the main-before-lane-39 compiler at the pinned commit,
    via test/ref_exe.ml ($CABOL_CBL40_BASE2 override, else the `make
    reference-exes` cache). *)
let base2_exe = Ref_exe.resolve Ref_exe.Cbl40_base2

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith
      "reg_CBL40_duplicate_name_paths requires pluc on PATH; refusing to pass \
       without the real evaluator"

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 \
   [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 \
   []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 \
   [], I 0]"

(** Datum builder mirroring the reviewer probes: [d] is the DATUM
    child's own datum. *)
let datum_arg d =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I 0], \
     Constr 0 [%s]]]))"
    txinfo d

let d_loop = datum_arg "Constr 0 [Constr 0 [I 1], Constr 0 [Constr 0 [I 2]]]"

let d_para = datum_arg "Constr 0 [Constr 0 [I 0], Constr 0 [Constr 0 [I 2]]]"

let d_map =
  datum_arg "Constr 0 [Constr 0 [Map [(I 1, I 7)]], Constr 0 [Map [(I 1, B \
   #41)]]]"

let d_group_src =
  datum_arg "Constr 0 [Constr 0 [I 1], Constr 0 [Constr 0 [I 7]]]"

let d_scalar_src =
  datum_arg "Constr 0 [Constr 0 [Constr 0 [I 7]], Constr 0 [I 7]]"

let d_link =
  datum_arg
    "Constr 0 [Constr 0 [Constr 0 [I 42]], Constr 0 [Constr 0 [B #414243]]]"

let d_wsdiv2 = datum_arg "Constr 0 [Constr 0 [I 42]]"

let d_bind = datum_arg "Constr 0 [Constr 0 [I 42]]"

(** Datum for the UNUSED-linkage audit probes: INPUT-DATA/UNUSED is
    PIC 9 holding 0. *)
let d0 = datum_arg "Constr 0 [I 0]"

let int0 = "(program 1.1.0 (con integer 0))"
let int1 = "(program 1.1.0 (con integer 1))"
let int2 = "(program 1.1.0 (con integer 2))"
let int4 = "(program 1.1.0 (con integer 4))"
let int6 = "(program 1.1.0 (con integer 6))"
let int7 = "(program 1.1.0 (con integer 7))"
let int24 = "(program 1.1.0 (con integer 24))"
let int42 = "(program 1.1.0 (con integer 42))"
let mem_limit = "Memory limit exceeded"
let bs41 = "(program 1.1.0 (con bytestring #41))"
let bs_empty = "(program 1.1.0 (con bytestring #))"
let bs_zzz = "(program 1.1.0 (con bytestring #7a7a7a))"
let bs_lt042gt = "(program 1.1.0 (con bytestring #3c3034323e))"
let bs042 = "(program 1.1.0 (con bytestring #303432))"
let grp7 = "(program 1.1.0 (con data (Constr 0 [I 7])))"

(** Full value: "042" followed by twenty "-" separators. Asserted by
    prefix (the exact expansion is in the P3 cell comment). *)
let bs042d = "(program 1.1.0 (con bytestring #303432"

(** Full value: "42" followed by three "-" separators (width-2
    formatting of 42). Asserted by prefix. *)
let bs422d = "(program 1.1.0 (con bytestring #34322d2d2d))"

let fault_unBData = "Type mismatch: unBData((I 7)) failed"
let fault_unIData = "Type mismatch: unIData((Constr 0 [I 7])) failed"
let fault_unConstr = "Type mismatch: unConstrData((B #00)) failed"
let fault_bsconst = "Type mismatch: Expected bytestring constant"

let prog ~id source =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. %s.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
%s
END CONTRACT %s.
|}
    id source id

(** Replace every occurrence of [sub] in [s] with [rep] (no Str
    dependency): temp paths differ per compile, so refusal lines are
    compared with the source path normalised away. *)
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
  match String.split_on_char '\n' s with
  | h :: _ -> String.trim h
  | [] -> ""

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
  (try Sys.remove out with Sys_error _ -> ());
  (rc, Buffer.contents buf, uplc)

let eval_uplc uplc_text datum =
  let uplc_path = Filename.temp_file "cbl40_eval_" ".uplc" in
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
      let rc =
        match status with
        | Unix.WEXITED n -> n
        | _ -> 127
      in
      (rc, Buffer.contents buf))

(** Run one exe: write the source once per cell (same path for all
    three exes), compile at [level], evaluate on success. Returns
    [`Eval of line | `Refuse of normalised-line]. *)
let run_exe exe ~label source level datum =
  let path = Filename.temp_file ("cbl40_" ^ label) ".cabol" in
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

(** Base outcome descriptor: [`Value prefix] pins the eval first
    line (prefix match — long bytestrings are pinned by head, base
    faults are short), [`Refuse sub] pins a compile refusal
    (substring of the normalised first line), [`Compiled] pins
    compile success. *)
let check_base label level exe desc outcome =
  (let tag =
     Printf.sprintf "%s-%s" label
       (match level with `O1 -> "o1" | `Default -> "default")
   in
   ignore exe;
   match (desc, outcome) with
      | `Value prefix, `Eval line ->
          assert_bool
            (Printf.sprintf "%s: base value %S lacks prefix %S" tag line prefix)
            (starts_with line ~prefix)
      | `Value prefix, `Refuse line ->
          assert_failure
            (Printf.sprintf "%s: base refused (%s), want value prefix %S" tag
               line prefix)
      | `Refuse sub, `Refuse line ->
          assert_bool
            (Printf.sprintf "%s: base refusal %S lacks %S" tag line sub)
            (contains line ~sub)
      | `Refuse sub, `Eval line ->
          assert_failure
            (Printf.sprintf "%s: base evaluated (%s), want refusal with %S" tag
               line sub)
      | `Compiled, `Eval _ -> ()
      | `Compiled, `Refuse line ->
          assert_failure
            (Printf.sprintf "%s: base refused (%s), want COMPILED" tag line))

(** Value cell: HEAD evaluates to [head] (prefix) at both levels;
    BASE3/BASE2 outcomes are the recorded [base3]/[base2]. *)
let check_value name ~source ~datum ~head ~base3 ~base2 _ =
  require_pluc ();
  List.iter
    (fun (level, lname) ->
      let tag = name ^ "-" ^ lname in
      let h = run_exe head_exe ~label:(name ^ "-h") source level datum in
      (match h with
      | `Eval line ->
          assert_bool
            (Printf.sprintf "%s: HEAD value %S lacks prefix %S" tag line head)
            (starts_with line ~prefix:head)
      | `Refuse line ->
          assert_failure
            (Printf.sprintf "%s: HEAD refused (%s), want value %S" tag line
               head));
      check_base tag level base3_exe base3
        (run_exe base3_exe ~label:(name ^ "-b3") source level datum);
      check_base tag level base2_exe base2
        (run_exe base2_exe ~label:(name ^ "-b2") source level datum))
    levels

(** Refusal cell: HEAD and BASE3 refuse with the identical
    normalised message containing [sub]; BASE2 outcome recorded. *)
let check_refuse name ~source ~sub ~base2 ?head_loc _ =
  require_pluc ();
  List.iter
    (fun (level, lname) ->
      let tag = name ^ "-" ^ lname in
      let source_text = prog ~id:name source in
      let h = run_exe head_exe ~label:(name ^ "-h") source_text level "" in
      let b3 = run_exe base3_exe ~label:(name ^ "-b3") source_text level "" in
      (match h with
      | `Refuse line ->
          assert_bool
            (Printf.sprintf "%s: HEAD refusal %S lacks %S" tag line sub)
            (contains line ~sub)
      | `Eval line ->
          assert_failure
            (Printf.sprintf "%s: HEAD evaluated (%s), want refusal with %S" tag
               line sub));
      (match (h, b3, head_loc) with
      | `Refuse hline, `Refuse b3line, None ->
          assert_equal ~msg:(tag ^ ": HEAD/BASE3 refusal") ~printer:(fun s -> s)
            b3line hline
      | `Refuse hline, `Refuse _, Some loc ->
          (* Lane 69 r17 (review r15 Q5): CBL-77 locates at the
             ambiguous name token (USAGE "at the reference"), not the
             statement start the pinned base3 still reports — pin the
             new span explicitly, keeping the message comparison. *)
          assert_bool
            (Printf.sprintf "%s: HEAD refusal %S lacks pinned loc %S" tag
               hline loc)
            (contains hline ~sub:loc)
      | _ ->
          assert_failure
            (tag ^ ": HEAD/BASE3 refusal shape mismatch; refusing to pass"));
      check_base tag level base2_exe base2
        (run_exe base2_exe ~label:(name ^ "-b2") source_text level ""))
    levels

(** S3 map helpers: extract the "mappings" string from a
    source-map JSON blob (the VLQ alphabet never contains a quote,
    so a naive scan to the closing quote is exact) and decode the
    0-based source lines it attributes anywhere. *)
let extract_mappings json =
  let key = "\"mappings\"" in
  let lj = String.length json and lk = String.length key in
  let rec find i =
    if i + lk > lj then failwith "source map has no mappings field"
    else if String.sub json i lk = key then i + lk
    else find (i + 1)
  in
  let rec colon i =
    if i >= lj then failwith "source map mappings field has no value"
    else if json.[i] = ':' then i + 1
    else colon (i + 1)
  in
  let rec quote i =
    if i >= lj then failwith "source map mappings value not a string"
    else if json.[i] = '"' then i + 1
    else quote (i + 1)
  in
  let s = quote (colon (find 0)) in
  let rec close i =
    if i >= lj then failwith "source map mappings string unterminated"
    else if json.[i] = '"' then i
    else close (i + 1)
  in
  String.sub json s (close s - s)

let vlq_digit c =
  match c with
  | 'A' .. 'Z' -> Char.code c - Char.code 'A'
  | 'a' .. 'z' -> Char.code c - Char.code 'a' + 26
  | '0' .. '9' -> Char.code c - Char.code '0' + 52
  | '+' -> 62
  | '/' -> 63
  | _ -> failwith "source map mappings: bad VLQ digit"

(** Decode one signed VLQ value at [pos]; returns (value, next). *)
let decode_vlq s pos =
  let rec go shift acc i =
    let d = vlq_digit s.[i] in
    let acc = acc lor ((d land 31) lsl shift) in
    if d land 32 = 0 then (acc, i + 1) else go (shift + 5) acc (i + 1)
  in
  let raw, next = go 0 0 pos in
  ((if raw land 1 = 1 then -(raw lsr 1) else raw lsr 1), next)

(** Every 0-based source line attributed anywhere in [mappings]. *)
let mappings_src_lines mappings =
  let seen = Hashtbl.create 64 in
  let n = String.length mappings in
  let src = ref 0 in
  let i = ref 0 in
  while !i < n do
    (match mappings.[!i] with
    | ';' | ',' -> incr i
    | _ ->
        let _, j = decode_vlq mappings !i in
        i := j;
        if !i < n then (
          match mappings.[!i] with
          | ';' | ',' -> ()
          | _ ->
              let _, j = decode_vlq mappings !i in
              i := j;
              let dl, j = decode_vlq mappings !i in
              i := j;
              src := !src + dl;
              Hashtbl.replace seen !src ();
              let _, j = decode_vlq mappings !i in
              i := j;
              if !i < n then (
                match mappings.[!i] with
                | ';' | ',' -> ()
                | _ ->
                    let _, j = decode_vlq mappings !i in
                    i := j)))
  done;
  Hashtbl.fold (fun k () acc -> k :: acc) seen []

(** Counts of (0-based source line, 0-based source column) segment
    starts in [mappings]. Same walk as [mappings_src_lines] field for
    field (line and column deltas are cumulative and never reset), so
    1-field (unattributed) segments are skipped exactly as there and
    the 4th field accumulates the source column. *)
let mappings_src_loc_counts mappings =
  let counts = Hashtbl.create 64 in
  let bump line col =
    let k = (line, col) in
    Hashtbl.replace counts k
      (1 + (try Hashtbl.find counts k with Not_found -> 0))
  in
  let n = String.length mappings in
  let src = ref 0 and col = ref 0 and i = ref 0 in
  while !i < n do
    (match mappings.[!i] with
    | ';' | ',' -> incr i
    | _ ->
        let _, j = decode_vlq mappings !i in
        i := j;
        if !i < n then (
          match mappings.[!i] with
          | ';' | ',' -> ()
          | _ ->
              let _, j = decode_vlq mappings !i in
              i := j;
              let dl, j = decode_vlq mappings !i in
              i := j;
              src := !src + dl;
              let dc, j = decode_vlq mappings !i in
              i := j;
              col := !col + dc;
              bump !src !col;
              if !i < n then (
                match mappings.[!i] with
                | ';' | ',' -> ()
                | _ ->
                    let _, j = decode_vlq mappings !i in
                    i := j)))
  done;
  counts

(** 0-based column of the first non-blank character of 0-based
    [line_0] in [source] (the statement column). *)
let stmt_col source line_0 =
  let line = List.nth (String.split_on_char '\n' source) line_0 in
  let n = String.length line in
  let i = ref 0 in
  while !i < n && (line.[!i] = ' ' || line.[!i] = '\t') do
    incr i
  done;
  !i

let read_file_bin path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let b = Bytes.create n in
      really_input ic b 0 n;
      Bytes.to_string b)

(** Compile the already-written [source_path] with [exe] at [level]
    to the caller's out paths; returns (uplc, map) contents. *)
let compile_map exe source_path level uplc_path map_path =
  let cmd =
    Printf.sprintf "%s compile %s -o %s --source-map --source-map-file %s%s"
      (Filename.quote exe) (Filename.quote source_path)
      (Filename.quote uplc_path) (Filename.quote map_path)
      (match level with `O1 -> " -O 1" | `Default -> "")
  in
  let ic = Unix.open_process_in (cmd ^ " 2>&1") in
  (try
     while true do
       ignore (input_line ic)
     done
   with End_of_file -> ());
  let status = Unix.close_process_in ic in
  let rc =
    match status with
    | Unix.WEXITED n -> n
    | _ -> 127
  in
  if rc <> 0 then failwith "map-cell compile failed";
  (read_file_bin uplc_path, read_file_bin map_path)

(** S3 attribution cell (lane 40 S3, reviewer N1/sm6d reproducer): the
    pasted paragraph-Q body must stay attributed to the PERFORM call
    site (0-based [perform_line_0]), not the preceding IF (0-based
    [if_line_0]). Both statements start at the same source column
    (derived from the source, asserted equal); the historical
    misattribution moved exactly the call-site-column segments from
    the PERFORM line to the IF line (review: moved {(26,8)->(23,8)} —
    1 segment at default, 8 at -O1), leaving the PERFORM statement
    position empty. No byte-identity against a reference compiler is
    asserted here: the lane-48 ledger-context checks (merge 77f5ec2b5)
    legitimately grew the UPLC, so HEAD differs byte-wise from BASE3
    while keeping this attribution (BASE3 shows the same
    per-position counts as HEAD; the lane-40 intermediate 28097b952
    shows the moved shape).

    Asserts on the HEAD source map alone, per level: the PERFORM line
    is attributed (the kept line-level assertion, implied by the
    position count below), the PERFORM statement position carries
    exactly [perform_n] segments (default / -O1), and the
    preceding-IF statement position carries exactly [if_n] (the IF's
    own lowering — constant across BASE3, the buggy intermediate,
    and HEAD). Each position count alone catches the historical move
    in its direction. *)
let check_map_attribution name ~source ~perform_line_0 ~if_line_0
    ~perform_default ~perform_o1 ~if_n _ =
  let col = stmt_col source perform_line_0 in
  assert_equal
    ~msg:(name ^ ": IF and PERFORM statement columns differ")
    ~printer:string_of_int col
    (stmt_col source if_line_0);
  List.iter
    (fun (level, lname) ->
      let tag = name ^ "-" ^ lname in
      let want =
        match level with `O1 -> perform_o1 | `Default -> perform_default
      in
      let path = Filename.temp_file ("cbl40_" ^ name) ".cabol" in
      let uplc_path = path ^ ".uplc" in
      let map_path = path ^ ".map" in
      Fun.protect
        ~finally:(fun () ->
          List.iter
            (fun p -> (try Sys.remove p with Sys_error _ -> ()))
            [ path; uplc_path; map_path ])
        (fun () ->
          let oc = open_out_bin path in
          Fun.protect
            ~finally:(fun () -> close_out_noerr oc)
            (fun () -> output_string oc source);
          let _, hm = compile_map head_exe path level uplc_path map_path in
          let mappings = extract_mappings hm in
          let lines = mappings_src_lines mappings in
          assert_bool
            (Printf.sprintf "%s: no map entry at PERFORM line (0-based %d)"
               tag perform_line_0)
            (List.mem perform_line_0 lines);
          let counts = mappings_src_loc_counts mappings in
          let at line =
            try Hashtbl.find counts (line, col) with Not_found -> 0
          in
          assert_equal
            ~msg:
              (Printf.sprintf
                 "%s: pasted body not at PERFORM line (0-based %d, col %d)"
                 tag perform_line_0 col)
            ~printer:string_of_int want (at perform_line_0);
          assert_equal
            ~msg:
              (Printf.sprintf
                 "%s: pasted body leaks onto preceding IF line (0-based %d, \
                  col %d)"
                 tag if_line_0 col)
            ~printer:string_of_int if_n (at if_line_0)))
    levels

(** Refusal cell for a NEW round-3 refusal: HEAD refuses with [sub]
    (substring of the normalised first line) at both levels, while
    the bases still compile — BASE3 / BASE2 outcomes are the recorded
    [base3] / [base2] (values need [datum], as in a value cell). *)
let check_refuse_new name ~source ~datum ~sub ~base3 ~base2 _ =
  require_pluc ();
  List.iter
    (fun (level, lname) ->
      let tag = name ^ "-" ^ lname in
      let h = run_exe head_exe ~label:(name ^ "-h") source level datum in
      (match h with
      | `Refuse line ->
          assert_bool
            (Printf.sprintf "%s: HEAD refusal %S lacks %S" tag line sub)
            (contains line ~sub)
      | `Eval line ->
          assert_failure
            (Printf.sprintf "%s: HEAD evaluated (%s), want refusal with %S" tag
               line sub));
      check_base tag level base3_exe base3
        (run_exe base3_exe ~label:(name ^ "-b3") source level datum);
      check_base tag level base2_exe base2
        (run_exe base2_exe ~label:(name ^ "-b2") source level datum))
    levels

(** Lane 40 T1: identical declarations bind first-match, so both
    declaration orders must produce byte-identical UPLC (HEAD, both
    levels). Value agreement is pinned by the two [check_value]
    cells; this cell pins the order-independence of the bytes. *)
let check_uplc_ident name ~source_first ~source_second _ =
  List.iter
    (fun (level, lname) ->
      let tag = name ^ "-" ^ lname in
      let with_path source f =
        let path = Filename.temp_file ("cbl40_" ^ name) ".cabol" in
        Fun.protect
          ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
          (fun () ->
            let oc = open_out_bin path in
            Fun.protect
              ~finally:(fun () -> close_out_noerr oc)
              (fun () -> output_string oc source);
            f path)
      in
      let uplc label source =
        with_path source (fun path ->
            match compile_path head_exe path level with
            | 0, _, Some u -> u
            | rc, out, _ ->
                assert_failure
                  (Printf.sprintf "%s: HEAD %s compile failed (rc=%d): %s" tag
                     label rc (first_line out)))
      in
      let u1 = uplc "first" source_first in
      let u2 = uplc "second" source_second in
      assert_equal ~msg:(tag ^ ": HEAD UPLC differs across declaration order")
        ~printer:(fun s -> s)
        u1 u2)
    levels

(** Lane 40 P1: the loop must thread the CORR leaf bindings, not the
    destination group name. Reviewer: G.A.N=1, H.B.N=2. *)
let p1_loop_corr_2 =
  prog ~id:"P1-LOOP-CORR-2"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM UNTIL I > 0 MOVE CORRESPONDING A TO B ADD 1 TO I END-PERFORM.
       GOBACK RETURNING N OF H.
|}

let p1_loop_corr_3 =
  prog ~id:"P1-LOOP-CORR-3"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1 MOVE CORRESPONDING A TO B END-PERFORM.
       GOBACK RETURNING N OF H.
|}

let p1_loop_corr_top =
  prog ~id:"P1-LOOP-CORR-TOP"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 1.
01 H.
05 A.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM UNTIL I > 0 MOVE CORRESPONDING G TO H ADD 1 TO I END-PERFORM.
       GOBACK RETURNING N OF H.
|}

let p1_corr_direct =
  prog ~id:"P1-CORR-DIRECT"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE CORRESPONDING A TO B.
       GOBACK RETURNING N OF H.
|}

(** Lane 40 P2: the loop must collect writes of PERFORMed paragraphs,
    transitively. Reviewer: unique 88 READY under G.A.N. *)
let p2_para_set =
  prog ~id:"P2-PARA-SET"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 0.
88 READY VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM UNTIL I > 0 PERFORM DO-SET ADD 1 TO I END-PERFORM.
       GOBACK RETURNING N OF G.
MIDDLE.
       PERFORM DO-SET.
DO-SET.
       SET READY TO TRUE.
|}

let p2_para_set_ctl =
  prog ~id:"P2-PARA-SET-CTL"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 0.
88 READY VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM DO-SET.
       GOBACK RETURNING N OF G.
MIDDLE.
       PERFORM DO-SET.
DO-SET.
       SET READY TO TRUE.
|}

let p2_transitive =
  prog ~id:"P2-TRANSITIVE"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 0.
88 READY VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM UNTIL I > 0 PERFORM MIDDLE ADD 1 TO I END-PERFORM.
       GOBACK RETURNING N OF G.
MIDDLE.
       PERFORM DO-SET.
DO-SET.
       SET READY TO TRUE.
|}

(** Unique-name loop threading (controller decision 2026-10-31:
    correctness over D1): every name here is declared once (N only
    under G.A; H carries Q), yet the loop threads the paragraph
    SET to 1. BASE3 keeps the historical cross-iteration staleness
    (0). Contrast p2_para_set (N duplicated), which the fix also
    threads to 1. *)
let p2_uniq_para =
  prog ~id:"P2-UNIQ-PARA"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 0.
88 READY VALUE 1.
01 H.
05 B.
10 Q PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM UNTIL I > 0 PERFORM DO-SET ADD 1 TO I END-PERFORM.
       GOBACK RETURNING N OF G.
MIDDLE.
       PERFORM DO-SET.
DO-SET.
       SET READY TO TRUE.
|}

(** Q1 controller probes (unique names; correctness over D1): the
    loop threads every storage binding the body writes, including
    writes of PERFORMed paragraphs. Mirrors .../dupfix/ctl/u-*.cabol
    (bare N, as the controller ran them). *)
let q1_uniq_move =
  prog ~id:"Q1-UNIQ-MOVE"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 0.
88 READY VALUE 1.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM UNTIL I > 0 PERFORM DO-MOVE ADD 1 TO I END-PERFORM.
       GOBACK RETURNING N.
DO-MOVE.
       MOVE 7 TO N.
|}

let q1_uniq_set =
  prog ~id:"Q1-UNIQ-SET"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 0.
88 READY VALUE 1.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM UNTIL I > 0 PERFORM DO-SET ADD 1 TO I END-PERFORM.
       GOBACK RETURNING N.
DO-SET.
       SET READY TO TRUE.
|}

let q1_uniq_vary =
  prog ~id:"Q1-UNIQ-VARY"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 0.
88 READY VALUE 1.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 PERFORM DO-ADD END-PERFORM.
       GOBACK RETURNING N.
DO-ADD.
       ADD 2 TO N.
|}

(** Two paragraphs called in sequence inside one loop iteration;
    the second SET must also thread through. *)
let p2_transitive_set =
  prog ~id:"P2-TRANSITIVE-SET"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 0.
88 READY VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM UNTIL I > 0 PERFORM MIDDLE ADD 1 TO I END-PERFORM.
       GOBACK RETURNING N OF G.
MIDDLE.
       PERFORM DO-SET.
       PERFORM DO-SET-TWICE.
DO-SET.
       SET READY TO TRUE.
DO-SET-TWICE.
       SET READY TO TRUE.
|}

(** A THRU range inside a loop: the range head resets the counter
    while the tail SETs; the SET must thread through. *)
let p2_thru_loop =
  prog ~id:"P2-THRU-LOOP"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 0.
88 READY VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM UNTIL I > 0 PERFORM MIDDLE THRU DO-SET ADD 1 TO I END-PERFORM.
       GOBACK RETURNING N OF G.
MIDDLE.
       MOVE 0 TO I.
DO-SET.
       SET READY TO TRUE.
|}

(** A THRU range inside a loop whose tail is a CORR: the CORR
    leaves must thread through. *)
let p2_thru_corr =
  prog ~id:"P2-THRU-CORR"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 1.
88 READY VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM UNTIL I > 0 PERFORM MIDDL2 THRU DO-CORR ADD 1 TO I END-PERFORM.
       GOBACK RETURNING N OF H.
MIDDL2.
       MOVE 0 TO I.
DO-CORR.
       MOVE CORRESPONDING A TO B.
|}

(** Lane 40 S2 (review B2): a dataless item carrying only 88s is
    an elementary CORR leaf unconditionally — condition names are
    never moved and never block a pair. Reviewer p6_dl_corr_ret:
    SET ON-A stores integer 1 in F OF G (p6_dl_set_read_g agrees on
    every exe); the CORR move copies whatever F OF G holds. The
    SET-vs-MOVE representation gap itself (MOVE "1" TO F gives #31)
    is backlog, untouched here. *)
let s2_dl_corr_ret =
  prog ~id:"S2-DL-CORR-RET"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 F.
88 ON-A VALUE "1".
01 H.
05 B.
10 F.
88 ON-B VALUE "1".
01 R PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       SET ON-A TO TRUE.
       MOVE CORRESPONDING A TO B.
       GOBACK RETURNING F OF H.
|}

(** A loop calling a paragraph whose body is a direct CORR: the
    paragraph's write threads through the loop. *)
let p2_loop_para_corr =
  prog ~id:"P2-LOOP-PARA-CORR"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 1.
88 READY VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM UNTIL I > 0 PERFORM DO-CORR ADD 1 TO I END-PERFORM.
       GOBACK RETURNING N OF H.
DO-CORR.
       MOVE CORRESPONDING A TO B.
|}

(** Lane 40 S1 (review B1): a loop body that is ONLY [PERFORM p
    THRU q] must splice the range's writes across iterations, like
    the multi-statement body path. Reviewer p2_thru_single_vary:
    VARYING with the tail adding 2 twice. *)
let s1_thru_single_vary =
  prog ~id:"S1-THRU-SINGLE-VARY"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9 VALUE 0.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 PERFORM PA THRU PB END-PERFORM.
       GOBACK RETURNING N.
PA.
       CONTINUE.
PB.
       ADD 2 TO N.
|}

(** Lane 40 S1 (review B1): single-statement THRU body with the
    loop counter advanced in the range head; the counter must
    advance or the loop never terminates. Reviewer
    p2_thru_single_counter_head. *)
let s1_thru_single_head =
  prog ~id:"S1-THRU-SINGLE-HEAD"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9 VALUE 0.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM UNTIL I > 1 PERFORM PA THRU PB END-PERFORM.
       GOBACK RETURNING N.
PA.
       ADD 1 TO I.
PB.
       ADD 2 TO N.
|}

(** Lane 40 S1 (review B1): single-statement THRU body under an
    UNTIL over the accumulated value itself. Reviewer
    p2_thru_single_until_n. *)
let s1_thru_single_until_n =
  prog ~id:"S1-THRU-SINGLE-UNTIL-N"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9 VALUE 0.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM UNTIL N > 3 PERFORM PA THRU PB END-PERFORM.
       GOBACK RETURNING N.
PA.
       CONTINUE.
PB.
       ADD 2 TO N.
|}

(** Lane 40 S1 (review B1): nested THRU ranges — the range head
    paragraph itself performs a second THRU range. Both ranges'
    writes thread through the loop (two iterations of 10 + 2). *)
let s1_nested_thru =
  prog ~id:"S1-NESTED-THRU"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9 VALUE 0.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 PERFORM PA THRU PB END-PERFORM.
       GOBACK RETURNING N.
PA.
       PERFORM PX THRU PY.
PB.
       ADD 2 TO N.
PX.
       CONTINUE.
PY.
       ADD 10 TO N.
|}

(** Lane 40 S1 (review B1): a single PERFORM of a paragraph whose
    body is itself a THRU range. Already right on L40R2 via the
    single-paragraph splice (regression pin: byte-identical UPLC
    before/after S1); stale on both bases. *)
let s1_para_thru =
  prog ~id:"S1-PARA-THRU"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9 VALUE 0.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 PERFORM P END-PERFORM.
       GOBACK RETURNING N.
P.
       PERFORM PA THRU PB.
PA.
       CONTINUE.
PB.
       ADD 2 TO N.
|}

(** Lane 40 S3 (review N1): the reviewer's sm6d reproducer —
    paragraph Q (a VARYING loop followed by an IF) performed once
    after an IF. The pasted body must stay attributed to the PERFORM
    call site (1-based line 26, 0-based 25), not the preceding IF
    (line 23). Embedded byte-for-byte from the reviewer probe so the
    line numbers are the ones mapcmp reported. *)
let s3_sm6d =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. REVIEW-PROBE.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 J PIC 9 VALUE 0.
01 R PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       IF I > 5
       REJECT BECAUSE "A"
       END-IF.
       PERFORM Q.
       REJECT BECAUSE "X".
Q.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2
           ADD 1 TO R
       END-PERFORM.
       IF R < 1
           REJECT BECAUSE "Y"
       END-IF.
END CONTRACT REVIEW-PROBE.
|}

(** Lane 40 P3: qualified MAP dispatch must use the referenced
    declaration's key/value types. Reviewer: G.M INT->INT under
    H.M INT->BYTESTRING. *)
let p3_map_g =
  prog ~id:"P3-MAP-G"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 R USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 G.
20 M MAP-OF INTEGER TO INTEGER.
15 H.
20 M MAP-OF INTEGER TO BYTESTRING.
PROCEDURE DIVISION.
MAIN-LOGIC.
       CALL "map-value-of-key" USING M OF G 1 RETURNING R.
       GOBACK RETURNING R.
|}

let p3_map_control =
  prog ~id:"P3-MAP-CONTROL"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 R USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 G.
20 M MAP-OF INTEGER TO INTEGER.
15 H.
20 TWIN MAP-OF INTEGER TO BYTESTRING.
PROCEDURE DIVISION.
MAIN-LOGIC.
       CALL "map-value-of-key" USING M OF G 1 RETURNING R.
       GOBACK RETURNING R.
|}

(** The homonym map itself still reads with its own value type. *)
let p3_map_h =
  prog ~id:"P3-MAP-H"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 R USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 G.
20 M MAP-OF INTEGER TO INTEGER.
15 H.
20 M MAP-OF INTEGER TO BYTESTRING.
PROCEDURE DIVISION.
MAIN-LOGIC.
       CALL "map-value-of-key" USING M OF H 1 RETURNING R.
       GOBACK RETURNING R.
|}

(** Lane 40 P4: MOVE group/scalar from the referenced declaration.
    Reviewer LINKAGE: G.N scalar, H.N a group; D USAGE DATA. *)
let p4_move_group_d =
  prog ~id:"P4-MOVE-GROUP-D"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 R PIC 9.
01 D USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 G.
20 N PIC 9.
15 H.
20 N.
25 X PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE N OF H TO D.
       GOBACK RETURNING D.
|}

let p4_move_group_ctl =
  prog ~id:"P4-MOVE-GROUP-CTL"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 R PIC 9.
01 D USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 G.
20 TWIN PIC 9.
15 H.
20 N.
25 X PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE N OF H TO D.
       GOBACK RETURNING D.
|}

(** The reverse shape: a scalar MOVE the old name check falsely
    refused as a group MOVE. *)
let p4_move_scalar_r =
  prog ~id:"P4-MOVE-SCALAR-R"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 R PIC 9.
01 D USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 G.
20 N.
25 X PIC 9.
15 H.
20 N PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE N OF H TO R.
       GOBACK RETURNING R.
|}

let p4_move_scalar_ctl =
  prog ~id:"P4-MOVE-SCALAR-CTL"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 R PIC 9.
01 D USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 G.
20 TWIN.
25 X PIC 9.
15 H.
20 N PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE N OF H TO R.
       GOBACK RETURNING R.
|}

(** Lane 40 P5: N OF G OF SCRIPT-CONTEXT must read exactly like
    N OF G. Reviewer datum: G.A.N=42, H.A.N="ABC". *)
let p5_link_skip =
  prog ~id:"P5-LINK-SKIP"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 R PIC X(3).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 G.
20 A.
25 N PIC 9(3).
15 H.
20 A.
25 N PIC X(3).
PROCEDURE DIVISION.
MAIN-LOGIC.
       STRING N OF G OF SCRIPT-CONTEXT DELIMITED BY SIZE INTO R END-STRING.
       GOBACK RETURNING R.
|}

let p5_context_ctl =
  prog ~id:"P5-CONTEXT-CTL"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 R PIC X(3).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 G.
20 A.
25 N PIC 9(3).
15 H.
20 A.
25 N PIC X(3).
PROCEDURE DIVISION.
MAIN-LOGIC.
       STRING N OF G DELIMITED BY SIZE INTO R END-STRING.
       GOBACK RETURNING R.
|}

(** Lane 40 P6 (audit-found): an 88 condition name under a paired
    leaf belongs to that leaf and must not block the pair. Direct
    CORR with the 88 under the source leaf moves the leaf value. *)
let p6_direct88 =
  prog ~id:"P6-DIRECT88"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 1.
88 READY VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE CORRESPONDING A TO B.
       GOBACK RETURNING N OF H.
|}

(** The 88 under the destination leaf: the pair still moves. *)
let p6_dst88 =
  prog ~id:"P6-DST88"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
88 READY VALUE 1.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE CORRESPONDING A TO B.
       GOBACK RETURNING N OF H.
|}

(** Reversed CORR with the 88 on the destination side moves the
    source leaf value. *)
let p6_rev88 =
  prog ~id:"P6-REV88"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 1.
88 READY VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE CORRESPONDING B TO A.
       GOBACK RETURNING N OF G.
|}

(** Control: an 88 on an unrelated item changes nothing. *)
let p6_clean88 =
  prog ~id:"P6-CLEAN88"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
01 J.
05 Q PIC 9 VALUE 0.
88 GOZZ VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE CORRESPONDING A TO B.
       GOBACK RETURNING N OF H.
|}

(** Audit: CORR inside an IF arm moves its leaves (was stale on
    both bases). *)
let a_if_corr =
  prog ~id:"A-IF-CORR"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 1.
88 READY VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       IF I = 0 MOVE CORRESPONDING A TO B ELSE MOVE 2 TO I END-IF.
       GOBACK RETURNING N OF H.
|}

(** Audit: SET inside an IF arm writes through. *)
let a_if_set0 =
  prog ~id:"A-IF-SET0"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 0.
88 READY VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       IF I = 0 SET READY TO TRUE ELSE MOVE 2 TO I END-IF.
       GOBACK RETURNING N OF G.
|}

(** Audit: SET inside an EVALUATE arm writes through. *)
let a_eval_set0 =
  prog ~id:"A-EVAL-SET0"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 0.
88 READY VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE I WHEN 0 SET READY TO TRUE WHEN OTHER MOVE 2 TO I END-EVALUATE.
       GOBACK RETURNING N OF G.
|}

(** Audit: CORR inside an EVALUATE arm moves its leaves (stale on
    both bases). *)
let a_eval_corr =
  prog ~id:"A-EVAL-CORR"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 1.
88 READY VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE I WHEN 0 MOVE CORRESPONDING A TO B WHEN OTHER MOVE 2 TO I END-EVALUATE.
       GOBACK RETURNING N OF H.
|}

(** Audit: SET inside a SEARCH arm writes through. *)
let a_search_set =
  prog ~id:"A-SEARCH-SET"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 0.
88 READY VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
01 T.
05 E PIC 9 OCCURS 3 TIMES.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       SEARCH E WHEN E(1) = 0 SET READY TO TRUE END-SEARCH.
       GOBACK RETURNING N OF G.
|}

(** Lane 40 S4 (review N2, before/after): a MATCHING bind over a
    WS-duplicate name with CONFLICTING conversions (M OF G PIC 9(3)
    vs M OF H PIC X(3)) was a first-match value (HEAD bound M OF G:
    "042" + twenty dashes; both bases faulted holding raw Data).
    After S4 it is a CBL-77 refusal at the binder's span, and the
    renamed twin below keeps the value coverage. *)
let a_bind_wsdiv2 =
  prog ~id:"A-BIND-WSDIV2"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 M PIC 9(3).
01 H.
05 M PIC X(3).
01 OUT PIC X(23) VALUE "-----------------------".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
EVALUATE MATCHING D
WHEN CONSTR 0 (m)
STRING m DELIMITED BY SIZE INTO OUT END-STRING
END-EVALUATE.
GOBACK RETURNING OUT.
|}

(** Lane 40 S4: renamed twin of [a_bind_wsdiv2] keeping the value
    coverage — H.M becomes H.K, so the binder is singly-declared and
    binds M OF G on every exe (byte-identical UPLC everywhere). *)
let s4_abind_uniq =
  prog ~id:"S4-ABIND-UNIQ"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 M PIC 9(3).
01 H.
05 K PIC X(3).
01 OUT PIC X(23) VALUE "-----------------------".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
EVALUATE MATCHING D
WHEN CONSTR 0 (m)
STRING m DELIMITED BY SIZE INTO OUT END-STRING
END-EVALUATE.
GOBACK RETURNING OUT.
|}

(** Lane 40 S4 (review N2, before/after): reviewer p3_bind_pic_first
    (G.M PIC 9(3), H.M MAP-OF) was a first-match value on HEAD
    ("042--") and a run-time fault on both bases; after S4 it is a
    CBL-77 refusal at the binder's span. *)
let s4_bind_pic_first =
  prog ~id:"S4-BIND-PIC-FIRST"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 M PIC 9(3).
01 H.
05 M MAP-OF INTEGER TO INTEGER.
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING m DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 S4: renamed twin of [s4_bind_pic_first] — H.M becomes
    H.K, so the binder binds the unique M OF G (byte-identical UPLC
    to the old first-match value on every exe). *)
let s4_pic_uniq =
  prog ~id:"S4-PIC-UNIQ"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 M PIC 9(3).
01 H.
05 K MAP-OF INTEGER TO INTEGER.
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING m DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 S4 (review N2, before/after): reviewer p3_bind_map_first
    (declarations swapped: G.M MAP-OF, H.M PIC 9(3)) was a run-time
    fault on HEAD and a first-match value on both bases; after S4 it
    is the same CBL-77 refusal at the binder's span. *)
let s4_bind_map_first =
  prog ~id:"S4-BIND-MAP-FIRST"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 M MAP-OF INTEGER TO INTEGER.
01 H.
05 M PIC 9(3).
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING m DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 S4: renamed twin of [s4_bind_map_first] — G.M becomes
    G.K, so the binder binds the unique M OF H (byte-identical UPLC
    to the old first-match value on every exe). *)
let s4_map_uniq =
  prog ~id:"S4-MAP-UNIQ"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 K MAP-OF INTEGER TO INTEGER.
01 H.
05 M PIC 9(3).
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING m DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 T1 (review B3): same-conversion duplicates whose
    pictures differ are ambiguous — G.M PIC 9(3) vs H.M PIC 9(2):
    first-match binds "042--" in this order and "42---" swapped.
    After T1 both orders refuse CBL-77 at the binder's span. *)
let t1_bind_w3_w2 =
  prog ~id:"T1-BIND-W3-W2"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 M PIC 9(3).
01 H.
05 M PIC 9(2).
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING m DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 T1 (review B3): declaration-order swap of
    [t1_bind_w3_w2] — G.M PIC 9(2), H.M PIC 9(3). After T1 this
    order refuses with the same CBL-77 at the binder's span. *)
let t1_bind_w2_w3 =
  prog ~id:"T1-BIND-W2-W3"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 M PIC 9(2).
01 H.
05 M PIC 9(3).
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING m DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 T1 (review B3): G.M PIC S9(3) vs H.M PIC 9(3) — the
    accept/refuse flips with declaration order under first-match
    (this order: CBL-69; swapped: accepted). After T1 both orders
    refuse CBL-77 at the binder's span. *)
let t1_bind_signed_first =
  prog ~id:"T1-BIND-SIGNED-FIRST"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 M PIC S9(3).
01 H.
05 M PIC 9(3).
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING m DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 T1 (review B3): declaration-order swap of
    [t1_bind_signed_first] — G.M PIC 9(3), H.M PIC S9(3). After T1
    this order refuses with the same CBL-77 at the binder's span. *)
let t1_bind_signed_second =
  prog ~id:"T1-BIND-SIGNED-SECOND"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 M PIC 9(3).
01 H.
05 M PIC S9(3).
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING m DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 T1: identical-declaration duplicates keep first-match —
    G.M PIC 9(3), H.M PIC 9(3): "042--" on every exe, both orders,
    byte-identical UPLC across the swap (pinned by
    [check_uplc_ident] below). *)
let t1_bind_ident_gh =
  prog ~id:"T1-BIND-IDENT-GH"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 M PIC 9(3).
01 H.
05 M PIC 9(3).
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING m DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 T1: declaration-order swap of [t1_bind_ident_gh] — the
    H record is declared first. Identical declarations, so the same
    "042--" on every exe. *)
let t1_bind_ident_hg =
  prog ~id:"T1-BIND-IDENT-HG"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 H.
05 M PIC 9(3).
01 G.
05 M PIC 9(3).
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING m DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 Q1 (review B4): G.M sits under an OCCURS parent, H.M
    is plain — same bare key, different chains. The OCCURS-parent
    order evaluates "042--"; the swapped order faults at run time.
    After Q1 both orders refuse CBL-77 at the binder's span. *)
let q1_bind_occurs_first =
  prog ~id:"Q1-BIND-OCCURS-FIRST"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 T OCCURS 2 TIMES.
10 M PIC 9(3).
01 H.
05 M PIC 9(3).
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING m DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 Q1 (review B4): declaration-order swap of
    [q1_bind_occurs_first] — the plain H record is declared first.
    After Q1 this order refuses with the same CBL-77 at the binder's
    span. *)
let q1_bind_occurs_second =
  prog ~id:"Q1-BIND-OCCURS-SECOND"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 H.
05 M PIC 9(3).
01 G.
05 T OCCURS 2 TIMES.
10 M PIC 9(3).
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING m DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 Q1 (review B4): the OCCURS DYNAMIC parent variant —
    same order-dependence (value vs run-time fault), same refusal
    after Q1. *)
let q1_bind_occdyn_first =
  prog ~id:"Q1-BIND-OCCDYN-FIRST"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 T OCCURS DYNAMIC.
10 M PIC 9(3).
01 H.
05 M PIC 9(3).
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING m DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 Q1 (review B4): declaration-order swap of
    [q1_bind_occdyn_first]. *)
let q1_bind_occdyn_second =
  prog ~id:"Q1-BIND-OCCDYN-SECOND"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 H.
05 M PIC 9(3).
01 G.
05 T OCCURS DYNAMIC.
10 M PIC 9(3).
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING m DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 Q1 (review B4): the OCCURS grandparent variant — M two
    levels under the OCCURS table. Same order-dependence, same
    refusal after Q1. *)
let q1_bind_deep_first =
  prog ~id:"Q1-BIND-DEEP-FIRST"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 T OCCURS 2 TIMES.
10 U.
15 M PIC 9(3).
01 H.
05 M PIC 9(3).
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING m DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 Q1 (review B4): declaration-order swap of
    [q1_bind_deep_first]. *)
let q1_bind_deep_second =
  prog ~id:"Q1-BIND-DEEP-SECOND"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 H.
05 M PIC 9(3).
01 G.
05 T OCCURS 2 TIMES.
10 U.
15 M PIC 9(3).
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING m DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 Q1 (review B4): two-operand STRING — the same chain
    gap with a "<" ... ">" frame. *)
let q1_bind_strtwo_first =
  prog ~id:"Q1-BIND-STRTWO-FIRST"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 T OCCURS 2 TIMES.
10 M PIC 9(3).
01 H.
05 M PIC 9(3).
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING "<" m ">" DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 Q1 (review B4): declaration-order swap of
    [q1_bind_strtwo_first]. *)
let q1_bind_strtwo_second =
  prog ~id:"Q1-BIND-STRTWO-SECOND"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 H.
05 M PIC 9(3).
01 G.
05 T OCCURS 2 TIMES.
10 M PIC 9(3).
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       STRING "<" m ">" DELIMITED BY SIZE INTO OUT END-STRING
       END-EVALUATE.
       GOBACK RETURNING OUT.
|}

(** Lane 40 Q1 (review N17): picture-less groups with different
    subordinates — same bare key, different subtrees. MOVE
    CORRESPONDING pairs the first declaration's subordinates, so
    the two orders return different values ("zzz" vs empty). After
    Q1 both orders refuse CBL-77 at the binder's span. *)
let q1_bind_corr_b_first =
  prog ~id:"Q1-BIND-CORR-B-FIRST"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 M.
10 A PIC 9(3).
01 H.
05 M.
10 B PIC X(3).
10 C PIC 9.
01 RG.
05 A PIC 9(3) VALUE 0.
05 B PIC X(3) VALUE "zzz".
05 C PIC 9 VALUE 0.
01 OUT PIC X(5) VALUE "-----".
01 OUT9 PIC 9(5) VALUE 0.
01 R PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       MOVE CORRESPONDING m TO RG
       END-EVALUATE.
       GOBACK RETURNING B OF RG.
|}

(** Lane 40 Q1 (review N17): declaration-order swap of
    [q1_bind_corr_b_first]. *)
let q1_bind_corr_b_second =
  prog ~id:"Q1-BIND-CORR-B-SECOND"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 H.
05 M.
10 B PIC X(3).
10 C PIC 9.
01 G.
05 M.
10 A PIC 9(3).
01 RG.
05 A PIC 9(3) VALUE 0.
05 B PIC X(3) VALUE "zzz".
05 C PIC 9 VALUE 0.
01 OUT PIC X(5) VALUE "-----".
01 OUT9 PIC 9(5) VALUE 0.
01 R PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       MOVE CORRESPONDING m TO RG
       END-EVALUATE.
       GOBACK RETURNING B OF RG.
|}

(** Lane 40 Q1 (review B4): the k17 OCCURS-parent shape with a
    MOVE sink — accepted as 42 under T1 (identical bare keys) in
    both orders. The chain key refuses it now, like the STRING
    twin. *)
let q1_bind_move_first =
  prog ~id:"Q1-BIND-MOVE-FIRST"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 T OCCURS 2 TIMES.
10 M PIC 9(3).
01 H.
05 M PIC 9(3).
01 OUT9 PIC 9(5) VALUE 0.
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       MOVE m TO OUT9
       END-EVALUATE.
       GOBACK RETURNING OUT9.
|}

(** Lane 40 Q1 (review B4): declaration-order swap of
    [q1_bind_move_first] — the plain G record is declared first. *)
let q1_bind_move_second =
  prog ~id:"Q1-BIND-MOVE-SECOND"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 M PIC 9(3).
01 H.
05 T OCCURS 2 TIMES.
10 M PIC 9(3).
01 OUT9 PIC 9(5) VALUE 0.
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       MOVE m TO OUT9
       END-EVALUATE.
       GOBACK RETURNING OUT9.
|}

(** Lane 40 Q1: identical declarations under identical contexts —
    both M under the same OCCURS shape — keep first-match: 42 on
    every exe, both orders, byte-identical UPLC across the swap
    (pinned by [check_uplc_ident] below). *)
let q1_bind_ident_occ_gh =
  prog ~id:"Q1-BIND-IDENT-OCC-GH"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 T OCCURS 2 TIMES.
10 M PIC 9(3).
01 H.
05 T OCCURS 2 TIMES.
10 M PIC 9(3).
01 OUT9 PIC 9(5) VALUE 0.
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       MOVE m TO OUT9
       END-EVALUATE.
       GOBACK RETURNING OUT9.
|}

(** Lane 40 Q1: declaration-order swap of [q1_bind_ident_occ_gh] —
    identical declarations, identical contexts, so the same 42 on
    every exe. *)
let q1_bind_ident_occ_hg =
  prog ~id:"Q1-BIND-IDENT-OCC-HG"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 H.
05 T OCCURS 2 TIMES.
10 M PIC 9(3).
01 G.
05 T OCCURS 2 TIMES.
10 M PIC 9(3).
01 OUT9 PIC 9(5) VALUE 0.
01 OUT PIC X(5) VALUE "-----".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE MATCHING D
       WHEN CONSTR 0 (m)
       MOVE m TO OUT9
       END-EVALUATE.
       GOBACK RETURNING OUT9.
|}

(** Shared skeleton for the bare-N refusal probes: N duplicated
    across G.A and H.B (the CBL-77 message names the immediate
    parents A and B). *)
let dup_ws_n body =
  Printf.sprintf
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 1.
88 READY VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
%s|} body

let r_bare_read = dup_ws_n {|       GOBACK RETURNING N.
|}

let r_bare_write = dup_ws_n {|       MOVE 1 TO N.
       GOBACK RETURNING N OF G.
|}

let r_bare_add = dup_ws_n {|       ADD 1 TO N.
       GOBACK RETURNING N OF G.
|}

let r_compute = dup_ws_n {|       COMPUTE N = 5.
       GOBACK RETURNING N OF G.
|}

let r_call_ret =
  dup_ws_n
    {|       CALL "integer-to-bytestring" USING I RETURNING N.
       GOBACK RETURNING N OF G.
|}

let dup_ws_x body =
  Printf.sprintf
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC X(3).
01 H.
05 B.
10 N PIC X(3).
01 S PIC X(3) VALUE "abc".
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
%s|} body

let r_string_into =
  dup_ws_x
    {|       STRING S DELIMITED BY SIZE INTO N END-STRING.
       GOBACK RETURNING N OF G.
|}

let r_unstring_into =
  dup_ws_x
    {|       UNSTRING S DELIMITED BY "b" INTO N END-UNSTRING.
       GOBACK RETURNING N OF G.
|}

let r_inspect =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 0.
01 H.
05 B.
10 N PIC 9 VALUE 0.
01 S PIC X(3) VALUE "aaa".
01 Q PIC X(1) VALUE "a".
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       INSPECT S TALLYING N FOR ALL Q.
       GOBACK RETURNING N OF G.
|}

let r_inspect_rep =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC X(3) VALUE "aaa".
01 H.
05 B.
10 N PIC X(3).
01 S PIC X(1) VALUE "b".
01 Q PIC X(1) VALUE "a".
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       INSPECT N REPLACING ALL Q BY S.
       GOBACK RETURNING N OF G.
|}

let r_varying_counter =
  dup_ws_n
    {|       PERFORM VARYING N FROM 1 BY 1 UNTIL N > 1 MOVE 1 TO I END-PERFORM.
       GOBACK RETURNING N OF G.
|}

(** Bare M over duplicate LINKAGE maps in a VARYING-IN-MAP slot. *)
let r_varying_dupmap =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 R USAGE DATA.
01 K PIC 9.
01 V PIC 9.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 G.
20 M MAP-OF INTEGER TO INTEGER.
15 H.
20 M MAP-OF INTEGER TO BYTESTRING.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING K, V IN M MOVE 1 TO K END-PERFORM.
       GOBACK RETURNING K.
|}

(** Bare N in a SET slot. *)
let r_bare_set =
  dup_ws_n
    {|       SET N TO 1.
       GOBACK RETURNING N OF G.
|}

(** Bare M binder over a D-USAGE-DATA scrutinee with duplicate
    LINKAGE maps: CBL-77 naming both map paths. *)
let r_bind_lkdup =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 OUT PIC X(24) VALUE "------------------------".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
15 G.
20 M MAP-OF INTEGER TO INTEGER.
15 H.
20 M MAP-OF INTEGER TO BYTESTRING.
PROCEDURE DIVISION.
MAIN-LOGIC.
EVALUATE MATCHING D
WHEN CONSTR 0 (M)
STRING M DELIMITED BY SIZE INTO OUT END-STRING
END-EVALUATE.
GOBACK RETURNING OUT.
|}

(** Bare M binder where M is also a WS item: CBL-77 naming the bare
    WS path and the LINKAGE path. *)
let r_map_bind =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 M PIC 9(3).
01 OUT PIC X(24) VALUE "------------------------".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
15 M MAP-OF INTEGER TO INTEGER.
PROCEDURE DIVISION.
MAIN-LOGIC.
EVALUATE MATCHING D
WHEN CONSTR 0 (M)
STRING M DELIMITED BY SIZE INTO OUT END-STRING
END-EVALUATE.
GOBACK RETURNING OUT.
|}

(** Pre-existing refusal: CORR over an unknown group. *)
let r_corrunk =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 1.
01 H.
05 B.
10 N PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE CORRESPONDING ZZZ TO H.
       GOBACK RETURNING N OF H.
|}

(** Pre-existing refusal: CORR into a read-only LINKAGE group
    inside a loop. *)
let r_corrlink2 =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 G.
20 A.
25 N PIC 9 VALUE 1.
15 H.
20 B.
25 N PIC 9 VALUE 2.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM UNTIL I > 0 MOVE CORRESPONDING A TO B ADD 1 TO I END-PERFORM.
       GOBACK RETURNING I.
|}

let amb_n = "[CBL-77] N is ambiguous (N OF A, N OF B); qualify it"
let amb_m = "[CBL-77] M is ambiguous (M OF G, M OF H); qualify it"
let amb_m_pat = "[CBL-77] m is ambiguous (M OF G, M OF H); qualify it"
let amb_m_pat_hg = "[CBL-77] m is ambiguous (M OF H, M OF G); qualify it"

(** Lane 40 Q1 (review B4): the OCCURS parent's immediate name, not
    the 01 record's, is what the declaration message names. *)
let amb_m_th = "[CBL-77] m is ambiguous (M OF T, M OF H); qualify it"
let amb_m_ht = "[CBL-77] m is ambiguous (M OF H, M OF T); qualify it"
let amb_m_uh = "[CBL-77] m is ambiguous (M OF U, M OF H); qualify it"
let amb_m_hu = "[CBL-77] m is ambiguous (M OF H, M OF U); qualify it"
let amb_m_gt = "[CBL-77] m is ambiguous (M OF G, M OF T); qualify it"

let suite =
  "CBL40"
  >::: [
         (* P1 *)
         "p1_loop_corr_2"
         >:: check_value "p1_loop_corr_2" ~source:p1_loop_corr_2 ~datum:d_loop
                ~head:int1
                ~base3:(`Value int2) ~base2:(`Value int2);
         "p1_loop_corr_3"
         >:: check_value "p1_loop_corr_3" ~source:p1_loop_corr_3 ~datum:d_loop
                ~head:int1
                ~base3:(`Value int2) ~base2:(`Value int2);
         "p1_loop_corr_top"
         >:: check_value "p1_loop_corr_top" ~source:p1_loop_corr_top
                ~datum:d_loop ~head:int1 ~base3:(`Value int2)
                ~base2:(`Value int2);
         "p1_corr_direct"
         >:: check_value "p1_corr_direct" ~source:p1_corr_direct ~datum:d_loop
                ~head:int1
                ~base3:(`Value int1) ~base2:(`Value int2);
         (* P2 *)
         "p2_para_set"
         >:: check_value "p2_para_set" ~source:p2_para_set ~datum:d_para
                ~head:int1
                ~base3:(`Value int0) ~base2:(`Value int2);
         "p2_para_set_ctl"
         >:: check_value "p2_para_set_ctl" ~source:p2_para_set_ctl
                ~datum:d_para ~head:int1 ~base3:(`Value int1)
                ~base2:(`Value int1);
         "p2_transitive"
         >:: check_value "p2_transitive" ~source:p2_transitive ~datum:d_para
                ~head:int1
                ~base3:(`Value int0) ~base2:(`Value int2);
         "p2_transitive_set"
         >:: check_value "p2_transitive_set" ~source:p2_transitive_set
                ~datum:d_para ~head:int1 ~base3:(`Value int0)
                ~base2:(`Value int2);
         "p2_uniq_para"
         >:: check_value "p2_uniq_para" ~source:p2_uniq_para ~datum:d0
                ~head:int1
                ~base3:(`Value int0) ~base2:(`Value int0);
         "q1_uniq_move"
         >:: check_value "q1_uniq_move" ~source:q1_uniq_move ~datum:d0
                ~head:int7
                ~base3:(`Value int0) ~base2:(`Value int0);
         "q1_uniq_set"
         >:: check_value "q1_uniq_set" ~source:q1_uniq_set ~datum:d0
                ~head:int1
                ~base3:(`Value int0) ~base2:(`Value int0);
         "q1_uniq_vary"
         >:: check_value "q1_uniq_vary" ~source:q1_uniq_vary ~datum:d0
                ~head:int6
                ~base3:(`Value int0) ~base2:(`Value int0);
         "p2_thru_loop"
         >:: check_value "p2_thru_loop" ~source:p2_thru_loop ~datum:d0
                ~head:int1
                ~base3:(`Value int0) ~base2:(`Value int2);
         "p2_thru_corr"
         >:: check_value "p2_thru_corr" ~source:p2_thru_corr ~datum:d0
                ~head:int1
                ~base3:(`Value int2) ~base2:(`Value int2);
         "p2_loop_para_corr"
         >:: check_value "p2_loop_para_corr" ~source:p2_loop_para_corr
                ~datum:d0 ~head:int1 ~base3:(`Value int2)
                ~base2:(`Value int2);
         (* S1 *)
         "s1_thru_single_vary"
         >:: check_value "s1_thru_single_vary" ~source:s1_thru_single_vary
                ~datum:d0 ~head:int4 ~base3:(`Value int0)
                ~base2:(`Value int0);
         "s1_thru_single_head"
         >:: check_value "s1_thru_single_head" ~source:s1_thru_single_head
                ~datum:d0 ~head:int4 ~base3:(`Value mem_limit)
                ~base2:(`Value mem_limit);
         "s1_thru_single_until_n"
         >:: check_value "s1_thru_single_until_n"
                ~source:s1_thru_single_until_n ~datum:d0 ~head:int4
                ~base3:(`Value mem_limit) ~base2:(`Value mem_limit);
         "s1_nested_thru"
         >:: check_value "s1_nested_thru" ~source:s1_nested_thru ~datum:d0
                ~head:int24 ~base3:(`Value int0) ~base2:(`Value int0);
         "s1_para_thru"
         >:: check_value "s1_para_thru" ~source:s1_para_thru ~datum:d0
                ~head:int4 ~base3:(`Value int0) ~base2:(`Value int0);
         (* S2 *)
         "s2_dl_corr_ret"
         >:: check_value "s2_dl_corr_ret" ~source:s2_dl_corr_ret ~datum:d0
                ~head:int1 ~base3:(`Value bs_empty) ~base2:(`Value int1);
         (* S3 *)
         "s3_sm6d"
         >:: check_map_attribution "s3_sm6d" ~source:s3_sm6d
                ~perform_line_0:25 ~if_line_0:22 ~perform_default:1
                ~perform_o1:8 ~if_n:4;
         (* P3 *)
         "p3_map_g"
         >:: check_value "p3_map_g" ~source:p3_map_g ~datum:d_map ~head:int7
                ~base3:(`Value fault_unBData)
                ~base2:(`Value fault_unBData);
         "p3_map_control"
         >:: check_value "p3_map_control" ~source:p3_map_control ~datum:d_map
                ~head:int7
                ~base3:(`Value int7) ~base2:(`Value int7);
         "p3_map_h"
         >:: check_value "p3_map_h" ~source:p3_map_h ~datum:d_map ~head:bs41
                ~base3:(`Value bs41) ~base2:(`Value bs41);
         (* P4 *)
         "p4_move_group_d"
         >:: check_value "p4_move_group_d" ~source:p4_move_group_d
                ~datum:d_group_src ~head:grp7
                ~base3:(`Value fault_unIData)
                ~base2:(`Value fault_unIData);
         "p4_move_group_ctl"
         >:: check_value "p4_move_group_ctl" ~source:p4_move_group_ctl
                ~datum:d_group_src ~head:grp7 ~base3:(`Value grp7)
                ~base2:(`Value grp7);
         "p4_move_scalar_r"
         >:: check_value "p4_move_scalar_r" ~source:p4_move_scalar_r
                ~datum:d_scalar_src ~head:int7
                ~base3:
                  (`Refuse
                    "Cannot MOVE group item N to scalar R: a group holds a \
                     Data constructor, not an integer or bytestring")
                ~base2:
                  (`Refuse
                    "Cannot MOVE group item N to scalar R: a group holds a \
                     Data constructor, not an integer or bytestring");
         "p4_move_scalar_ctl"
         >:: check_value "p4_move_scalar_ctl" ~source:p4_move_scalar_ctl
                ~datum:d_scalar_src ~head:int7 ~base3:(`Value int7)
                ~base2:(`Value int7);
         (* P5 *)
         "p5_link_skip"
         >:: check_value "p5_link_skip" ~source:p5_link_skip ~datum:d_link
                ~head:bs042
                ~base3:(`Value fault_unConstr)
                ~base2:(`Value fault_unConstr);
         "p5_context_ctl"
         >:: check_value "p5_context_ctl" ~source:p5_context_ctl ~datum:d_link
                ~head:bs042
                ~base3:(`Value bs042) ~base2:(`Value bs042);
         (* P6 *)
         "p6_direct88"
         >:: check_value "p6_direct88" ~source:p6_direct88 ~datum:d0
                ~head:int1
                ~base3:(`Value int2) ~base2:(`Value int2);
         "p6_dst88"
         >:: check_value "p6_dst88" ~source:p6_dst88 ~datum:d0 ~head:int1
                ~base3:(`Value int2) ~base2:(`Value int2);
         "p6_rev88"
         >:: check_value "p6_rev88" ~source:p6_rev88 ~datum:d0 ~head:int2
                ~base3:(`Value int1) ~base2:(`Value int2);
         "p6_clean88"
         >:: check_value "p6_clean88" ~source:p6_clean88 ~datum:d0 ~head:int1
                ~base3:(`Value int1) ~base2:(`Value int2);
         (* audit value *)
         "a_if_corr"
         >:: check_value "a_if_corr" ~source:a_if_corr ~datum:d0 ~head:int1
                ~base3:(`Value int2) ~base2:(`Value int2);
         "a_if_set0"
         >:: check_value "a_if_set0" ~source:a_if_set0 ~datum:d0 ~head:int1
                ~base3:(`Value int1) ~base2:(`Value int1);
         "a_eval_set0"
         >:: check_value "a_eval_set0" ~source:a_eval_set0 ~datum:d0
                ~head:int1
                ~base3:(`Value int1) ~base2:(`Value int1);
         "a_eval_corr"
         >:: check_value "a_eval_corr" ~source:a_eval_corr ~datum:d0
                ~head:int1
                ~base3:(`Value int2) ~base2:(`Value int2);
         "a_search_set"
         >:: check_value "a_search_set" ~source:a_search_set ~datum:d0
                ~head:int1
                ~base3:(`Value int1) ~base2:(`Value int1);
         "a_bind_wsdiv2"
         >:: check_refuse_new "a_bind_wsdiv2" ~source:a_bind_wsdiv2
                ~datum:d_wsdiv2 ~sub:amb_m_pat
                ~base3:(`Value fault_bsconst)
                ~base2:(`Value fault_bsconst);
         (* S4 *)
         "s4_abind_uniq"
         >:: check_value "s4_abind_uniq" ~source:s4_abind_uniq ~datum:d_bind
                ~head:bs042d
                ~base3:(`Value bs042d) ~base2:(`Value bs042d);
         "s4_bind_pic_first"
         >:: check_refuse_new "s4_bind_pic_first" ~source:s4_bind_pic_first
                ~datum:d_bind ~sub:amb_m_pat
                ~base3:(`Value fault_bsconst)
                ~base2:(`Value fault_bsconst);
         "s4_pic_uniq"
         >:: check_value "s4_pic_uniq" ~source:s4_pic_uniq ~datum:d_bind
                ~head:bs042d
                ~base3:(`Value bs042d) ~base2:(`Value bs042d);
         "s4_bind_map_first"
         >:: check_refuse_new "s4_bind_map_first" ~source:s4_bind_map_first
                ~datum:d_bind ~sub:amb_m_pat
                ~base3:(`Value bs042d) ~base2:(`Value bs042d);
         "s4_map_uniq"
         >:: check_value "s4_map_uniq" ~source:s4_map_uniq ~datum:d_bind
                ~head:bs042d
                ~base3:(`Value bs042d) ~base2:(`Value bs042d);
         (* T1 (review B3) *)
         "t1_bind_w3_w2"
         >:: check_refuse_new "t1_bind_w3_w2" ~source:t1_bind_w3_w2
                ~datum:d_bind ~sub:amb_m_pat
                ~base3:(`Value bs422d) ~base2:(`Value bs422d);
         "t1_bind_w2_w3"
         >:: check_refuse_new "t1_bind_w2_w3" ~source:t1_bind_w2_w3
                ~datum:d_bind ~sub:amb_m_pat
                ~base3:(`Value bs042d) ~base2:(`Value bs042d);
         "t1_bind_signed_first"
         >:: check_refuse_new "t1_bind_signed_first"
                ~source:t1_bind_signed_first ~datum:d_bind ~sub:amb_m_pat
                ~base3:(`Value bs042d) ~base2:(`Value bs042d);
         "t1_bind_signed_second"
         >:: check_refuse_new "t1_bind_signed_second"
                ~source:t1_bind_signed_second ~datum:d_bind ~sub:amb_m_pat
                ~base3:(`Refuse "CBL-69") ~base2:(`Refuse "CBL-69");
         "t1_bind_ident_gh"
         >:: check_value "t1_bind_ident_gh" ~source:t1_bind_ident_gh
                ~datum:d_bind ~head:bs042d
                ~base3:(`Value bs042d) ~base2:(`Value bs042d);
         "t1_bind_ident_hg"
         >:: check_value "t1_bind_ident_hg" ~source:t1_bind_ident_hg
                ~datum:d_bind ~head:bs042d
                ~base3:(`Value bs042d) ~base2:(`Value bs042d);
         "t1_bind_ident_swap"
         >:: check_uplc_ident "t1_bind_ident_swap"
                ~source_first:t1_bind_ident_gh
                ~source_second:t1_bind_ident_hg;
         (* Q1 (review B4 + N17) *)
         "q1_bind_occurs_first"
         >:: check_refuse_new "q1_bind_occurs_first"
                ~source:q1_bind_occurs_first ~datum:d_bind ~sub:amb_m_th
                ~base3:(`Value bs042d) ~base2:(`Value bs042d);
         "q1_bind_occurs_second"
         >:: check_refuse_new "q1_bind_occurs_second"
                ~source:q1_bind_occurs_second ~datum:d_bind ~sub:amb_m_ht
                ~base3:(`Value fault_bsconst)
                ~base2:(`Value fault_bsconst);
         "q1_bind_occdyn_first"
         >:: check_refuse_new "q1_bind_occdyn_first"
                ~source:q1_bind_occdyn_first ~datum:d_bind ~sub:amb_m_th
                ~base3:(`Value bs042d) ~base2:(`Value bs042d);
         "q1_bind_occdyn_second"
         >:: check_refuse_new "q1_bind_occdyn_second"
                ~source:q1_bind_occdyn_second ~datum:d_bind ~sub:amb_m_ht
                ~base3:(`Value fault_bsconst)
                ~base2:(`Value fault_bsconst);
         "q1_bind_deep_first"
         >:: check_refuse_new "q1_bind_deep_first"
                ~source:q1_bind_deep_first ~datum:d_bind ~sub:amb_m_uh
                ~base3:(`Value bs042d) ~base2:(`Value bs042d);
         "q1_bind_deep_second"
         >:: check_refuse_new "q1_bind_deep_second"
                ~source:q1_bind_deep_second ~datum:d_bind ~sub:amb_m_hu
                ~base3:(`Value fault_bsconst)
                ~base2:(`Value fault_bsconst);
         "q1_bind_strtwo_first"
         >:: check_refuse_new "q1_bind_strtwo_first"
                ~source:q1_bind_strtwo_first ~datum:d_bind ~sub:amb_m_th
                ~base3:(`Value bs_lt042gt) ~base2:(`Value bs_lt042gt);
         "q1_bind_strtwo_second"
         >:: check_refuse_new "q1_bind_strtwo_second"
                ~source:q1_bind_strtwo_second ~datum:d_bind ~sub:amb_m_ht
                ~base3:(`Value fault_bsconst)
                ~base2:(`Value fault_bsconst);
         "q1_bind_corr_b_first"
         >:: check_refuse_new "q1_bind_corr_b_first"
                ~source:q1_bind_corr_b_first ~datum:d_bind ~sub:amb_m_pat
                ~base3:(`Value bs_zzz) ~base2:(`Value bs_zzz);
         "q1_bind_corr_b_second"
         >:: check_refuse_new "q1_bind_corr_b_second"
                ~source:q1_bind_corr_b_second ~datum:d_bind
                ~sub:amb_m_pat_hg ~base3:(`Value bs_empty)
                (* BASE2 (l38) fails the H-first CORR at both levels;
                   the first output line differs by level ("CPS
                   optimizations: ..." at -O 1, "[BE-CPS-WF] ..."
                   at default), so pin the shared prefix. *)
                ~base2:(`Refuse "CPS");
         "q1_bind_move_first"
         >:: check_refuse_new "q1_bind_move_first"
                ~source:q1_bind_move_first ~datum:d_bind ~sub:amb_m_th
                ~base3:(`Value int42) ~base2:(`Value int42);
         "q1_bind_move_second"
         >:: check_refuse_new "q1_bind_move_second"
                ~source:q1_bind_move_second ~datum:d_bind ~sub:amb_m_gt
                ~base3:(`Value int42) ~base2:(`Value int42);
         "q1_bind_ident_occ_gh"
         >:: check_value "q1_bind_ident_occ_gh" ~source:q1_bind_ident_occ_gh
                ~datum:d_bind ~head:int42
                ~base3:(`Value int42) ~base2:(`Value int42);
         "q1_bind_ident_occ_hg"
         >:: check_value "q1_bind_ident_occ_hg" ~source:q1_bind_ident_occ_hg
                ~datum:d_bind ~head:int42
                ~base3:(`Value int42) ~base2:(`Value int42);
         "q1_bind_ident_occ_swap"
         >:: check_uplc_ident "q1_bind_ident_occ_swap"
                ~source_first:q1_bind_ident_occ_gh
                ~source_second:q1_bind_ident_occ_hg;
         (* refusals *)
         "r_bare_read"
         >:: check_refuse "r_bare_read" ~source:r_bare_read ~sub:amb_n
                ~base2:`Compiled;
         "r_bare_write"
         >:: check_refuse "r_bare_write" ~source:r_bare_write ~sub:amb_n
                ~base2:`Compiled;
         "r_bare_add"
         >:: check_refuse "r_bare_add" ~source:r_bare_add ~sub:amb_n
                ~base2:`Compiled;
         "r_compute"
         >:: check_refuse "r_compute" ~source:r_compute ~sub:amb_n
                ~base2:`Compiled;
         "r_call_ret"
         >:: check_refuse "r_call_ret" ~source:r_call_ret ~sub:amb_n
                ~base2:(`Refuse "Invalid CALL usage");
         "r_string_into"
         >:: check_refuse "r_string_into" ~source:r_string_into ~sub:amb_n
                ~base2:`Compiled;
         "r_unstring_into"
         >:: check_refuse "r_unstring_into" ~source:r_unstring_into ~sub:amb_n
                ~base2:`Compiled;
         "r_inspect"
         >:: check_refuse "r_inspect" ~source:r_inspect ~sub:amb_n
                ~base2:`Compiled;
         "r_inspect_rep"
         >:: check_refuse "r_inspect_rep" ~source:r_inspect_rep ~sub:amb_n
                ~base2:`Compiled;
         "r_varying_counter"
         >:: check_refuse "r_varying_counter" ~source:r_varying_counter
                ~sub:amb_n ~base2:`Compiled;
         "r_varying_dupmap"
         >:: check_refuse "r_varying_dupmap" ~source:r_varying_dupmap
                ~sub:amb_m ~base2:`Compiled ~head_loc:"SRC:24:32:";
         "r_bare_set"
         >:: check_refuse "r_bare_set" ~source:r_bare_set ~sub:amb_n
                ~base2:`Compiled;
         "r_bind_lkdup"
         >:: check_refuse "r_bind_lkdup" ~source:r_bind_lkdup ~sub:amb_m
                ~base2:(`Refuse "[CBL-57]");
         "r_map_bind"
         >:: check_refuse "r_map_bind" ~source:r_map_bind
                ~sub:"[CBL-77] M is ambiguous (M, M OF DATUM); qualify it"
                ~base2:(`Refuse "[CBL-61]");
         "r_corrunk"
         >:: check_refuse "r_corrunk" ~source:r_corrunk
                ~sub:"MOVE CORRESPONDING: group 'ZZZ' not found"
                ~base2:
                  (`Refuse "MOVE CORRESPONDING: group 'ZZZ' not found");
         "r_corrlink2"
         >:: check_refuse "r_corrlink2" ~source:r_corrlink2 ~sub:"[CBL-57]"
                ~base2:(`Refuse "[CBL-57]");
       ]

let () = run_test_tt_main suite
