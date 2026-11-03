(** reg_CBL52_occurs_datum_list — lane 52: an OCCURS table inside a
    USAGE DATA TAG datum group is one field holding a Data List of
    exactly n elements.

    The S-02A datum-boundary gate ([check_declared]) matched only
    [(declared_type, occurs_dynamic)], so a static [OCCURS n TIMES]
    leaf with a typed USAGE took the scalar arm ([expect_bytes28] for
    PAYMENT-KEY-HASH): the gate demanded field 0 be bytes(28) while
    the indexed reader ([transform_expr.ml] flat-array path) unLists
    that same field. No datum passed both (class-1 always-reject):
    flat [B x5, I] fails arity, [List [B x5], I] fails the kind gate,
    [B key, I 1] passes the gate then faults in [unListData].
    The documents prescribe the list shape (CU-032 banner: [owner pkh
    (n entries)] is one entry of the datum Constr; the register: every
    array is a [List Data]), so the fix teaches the shared gate the
    same shape the reader already uses: one List field of exactly n
    elements, each checked as the element kind per PIC/USAGE.
    FIELD-INDEX aliases keep the legacy treatment (the index names a
    ledger field whose length the ledger owns), and an OCCURS item
    whose element kind the boundary cannot express (POSIX-TIME-RANGE)
    refuses at compile time, located at the declaration.

    Each case below compiles a small contract in-process and evaluates
    the emitted UPLC with the real [pluc] on PATH (fail closed when
    absent). Pre-fix every ACCEPT leg below rejects (the gate) or
    faults (the reader); post-fix the accept legs accept and every
    miscount/miskind leg rejects in the script's own error term, not
    in a builtin fault. *)

open OUnit2
open Cabol_parser
open Cabol_cps

module Backend = Cabol_backend
module Opt = Cabol_common.Optimization_level

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    assert_failure
      "reg_CBL52_occurs_datum_list requires pluc on PATH; refusing to \
       silently skip"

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
  let uplc_path = Filename.temp_file "reg_c52_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_c52_" ".out" in
      let stderr_path = Filename.temp_file "reg_c52_" ".err" in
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

(* Sixteen-field TxInfo template (field 7: the validity interval;
   field 8: the signatory list, filled per vector). *)
let txinfo sigs =
  Printf.sprintf
    "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
     Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
     [], Constr 1 []]], List [%s], Map [], Map [], Constr 0 [B #00], Map \
     [], List [], Constr 1 [], I 0]"
    sigs

(* Spending context whose datum is [datum_data] (UPLC Data text). *)
let spending_arg sigs datum_data =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [%s]]]))"
    (txinfo sigs) datum_data

let k1 = "B #" ^ String.make 56 'a'
let k2 = "B #" ^ String.make 56 'b'
let k3 = "B #" ^ String.make 56 'c'
let kx = "B #" ^ String.make 56 'd'

let prog ~id ~ws ~linkage body =
  Printf.sprintf
    {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. %s.
       AUTHOR. "LANE-52-CABOL".
       DATE-WRITTEN. "2026-11-03".
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
%s
%s
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
%s
       END CONTRACT %s.
|}
    id ws linkage body id

(* TAG 0 OPTIONAL datum group with a static OCCURS leaf, modelled on
   CU-032/CU-144 (bound 3 keeps the vectors small). *)
let linkage_of_datum datum_group =
  Printf.sprintf
    {|       LINKAGE SECTION.
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
             03 FILLER         USAGE DATA. *> inputs
             03 FILLER         USAGE DATA. *> reference inputs
             03 FILLER         USAGE DATA. *> outputs
             03 FILLER         USAGE DATA. *> fee
             03 FILLER         USAGE DATA. *> mint
             03 FILLER         USAGE DATA. *> certificates
             03 FILLER         USAGE DATA. *> withdrawals
             03 TIME-RANGE     USAGE POSIX-TIME-RANGE.
             03 SIGNATORY
                PIC X(28) USAGE PAYMENT-KEY-HASH
                OCCURS DYNAMIC.
             03 FILLER         USAGE DATA. *> redeemers
             03 FILLER         USAGE DATA. *> datums
             03 FILLER         USAGE DATA. *> transaction ID
             03 FILLER         USAGE DATA. *> votes
             03 FILLER         USAGE DATA. *> proposals
             03 FILLER         USAGE DATA. *> treasury amount
             03 FILLER         USAGE DATA. *> treasury donation
          02 REDEEMER          USAGE DATA.
          02 SPENDING-INFO     USAGE DATA TAG SPENDING.
             03 SPENDING-REF   USAGE DATA TAG 0.
                04 TX-ID       PIC X(32) USAGE BYTE-STRING.
                04 TX-INDEX    USAGE INTEGER.
%s|}
    datum_group

let ws_counters =
  {|
       01 WS-COUNTERS.
          05 WS-PRESENT       PIC 9(2) VALUE 0.
          05 WS-IDX           PIC 9(2) VALUE 0.
|}

let check_accept ~label ~uplc ~arg =
  let status, out = eval_uplc uplc arg in
  assert_bool
    (Printf.sprintf "%s: expected ACCEPT (status 0), got %d out %s"
       label status
       (String.sub out 0 (min 200 (String.length out))))
    (status = 0)

(* The reject must come from the script's own error term (the S-02A
   gate or the policy REJECT), not from a builtin fault: a fault
   means gate and reader still disagree on the wire shape. *)
let check_reject ~label ~uplc ~arg =
  let status, out = eval_uplc uplc arg in
  let head = String.sub out 0 (min 300 (String.length out)) in
  assert_bool
    (Printf.sprintf "%s: expected REJECT (status <> 0), got %d out %s"
       label status head)
    (status <> 0);
  assert_bool
    (Printf.sprintf
       "%s: reject must be the script error term, not a type mismatch, \
        got %s" label head)
    (count_sub "Type mismatch" out = 0 && count_sub "Expected " out = 0);
  assert_bool
    (Printf.sprintf "%s: reject must reach the script error term, got %s"
       label head)
    (count_sub "Encountered error term" out > 0)

(* ---------- PKH table (CU-032/CU-144 shape, bound 3) ---------- *)

let pkh_datum_group =
  {|             03 VAULT-DATUM    USAGE DATA TAG 0 OPTIONAL.
                04 TBL
                   PIC X(28) USAGE PAYMENT-KEY-HASH
                   OCCURS 3 TIMES.
                04 THR USAGE INTEGER.
|}

let pkh_body =
  {|       AUTHORISE-SPEND.
           IF VAULT-DATUM IS NOT OMITTED
               PERFORM COUNT-AUTHORISED-SIGNERS
               PERFORM CHECK-THRESHOLD
           ELSE
               REJECT BECAUSE "VAULT DATUM IS REQUIRED"
           END-IF.
       COUNT-AUTHORISED-SIGNERS.
           PERFORM VARYING WS-IDX FROM 1 BY 1
                   UNTIL WS-IDX > 3
              IF SIGNATORY CONTAINS TBL(WS-IDX)
                 ADD 1 TO WS-PRESENT
              END-IF
           END-PERFORM.
       CHECK-THRESHOLD.
           IF WS-PRESENT IS LESS THAN THR
              REJECT BECAUSE "Insufficient signatures"
           END-IF.
           ACCEPT.
|}

let pkh_src ~id =
  prog ~id ~ws:ws_counters ~linkage:(linkage_of_datum pkh_datum_group)
    pkh_body

let pkh_datum thr elems =
  Printf.sprintf "Constr 0 [List [%s], I %d]" (String.concat ", " elems) thr

(* 1-of-1 signed: the headline fix — pre-fix the kind gate rejects a
   list field, so this vector could never accept. Pinned at both
   optimization levels. *)
let test_pkh_accept_1of1 _ =
  require_pluc ();
  let arg = spending_arg k1 (pkh_datum 1 [ k1; k2; k3 ]) in
  let uplc_o1 = compile_source ~label:"c52-pkh-acc" ~source:(pkh_src ~id:"REG-C52-PKH") Opt.O1 in
  check_accept ~label:"pkh-1of1-O1" ~uplc:uplc_o1 ~arg;
  let uplc_o0 = compile_source ~label:"c52-pkh-acc0" ~source:(pkh_src ~id:"REG-C52-PKH") Opt.O0 in
  check_accept ~label:"pkh-1of1-O0" ~uplc:uplc_o0 ~arg

(* 2-of-3 owners signed meets a threshold of 2. *)
let test_pkh_accept_2of3 _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-pkh-acc2" ~source:(pkh_src ~id:"REG-C52-PKH") Opt.O1 in
  let arg = spending_arg (k1 ^ ", " ^ k3) (pkh_datum 2 [ k1; k2; k3 ]) in
  check_accept ~label:"pkh-2of3" ~uplc ~arg

(* Threshold not met rejects in the policy error term. *)
let test_pkh_reject_threshold _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-pkh-thr" ~source:(pkh_src ~id:"REG-C52-PKH") Opt.O1 in
  let arg = spending_arg k1 (pkh_datum 2 [ k1; k2; k3 ]) in
  check_reject ~label:"pkh-threshold" ~uplc ~arg

(* Short and long lists reject in the gate's error term (never a
   head/tail fault): the count is part of the wire shape. *)
let test_pkh_reject_short _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-pkh-short" ~source:(pkh_src ~id:"REG-C52-PKH") Opt.O1 in
  let arg = spending_arg k1 (pkh_datum 1 [ k1; k2 ]) in
  check_reject ~label:"pkh-short" ~uplc ~arg

let test_pkh_reject_long _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-pkh-long" ~source:(pkh_src ~id:"REG-C52-PKH") Opt.O1 in
  let arg = spending_arg k1 (pkh_datum 1 [ k1; k2; k3; kx ]) in
  check_reject ~label:"pkh-long" ~uplc ~arg

(* An integer element where a key hash belongs rejects in the
   element check's error term. *)
let test_pkh_reject_elem_kind _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-pkh-kind" ~source:(pkh_src ~id:"REG-C52-PKH") Opt.O1 in
  let arg = spending_arg k1 (pkh_datum 1 [ k1; "I 7"; k3 ]) in
  check_reject ~label:"pkh-elem-kind" ~uplc ~arg

(* A scalar field where the table belongs: post-fix the gate rejects
   (error term); pre-fix this passed the gate and faulted in
   unListData. Same verdict, honest location. *)
let test_pkh_reject_scalar_field _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-pkh-scal" ~source:(pkh_src ~id:"REG-C52-PKH") Opt.O1 in
  let arg = spending_arg k1 (Printf.sprintf "Constr 0 [%s, I 1]" k1) in
  check_reject ~label:"pkh-scalar-field" ~uplc ~arg

(* The flat n-scalar-fields spelling fails the arity gate. *)
let test_pkh_reject_flat_arity _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-pkh-flat" ~source:(pkh_src ~id:"REG-C52-PKH") Opt.O1 in
  let arg =
    spending_arg k1 (Printf.sprintf "Constr 0 [%s, %s, %s, I 1]" k1 k2 k3)
  in
  check_reject ~label:"pkh-flat-arity" ~uplc ~arg

(* A missing REQUIRED-SIGNERS field fails the arity gate; an omitted
   datum takes the policy's own missing-datum leg. *)
let test_pkh_reject_missing_field _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-pkh-miss" ~source:(pkh_src ~id:"REG-C52-PKH") Opt.O1 in
  let arg = spending_arg k1 "Constr 0 [List [B #aa, B #bb, B #cc]]" in
  check_reject ~label:"pkh-missing-field" ~uplc ~arg

let test_pkh_reject_nothing _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-pkh-noth" ~source:(pkh_src ~id:"REG-C52-PKH") Opt.O1 in
  let arg = spending_arg k1 "Constr 1 []" in
  check_reject ~label:"pkh-nothing" ~uplc ~arg

(* ---------- INTEGER table (numeric OCCURS) ---------- *)

let num_datum_group =
  {|             03 NUM-DATUM     USAGE DATA TAG 0 OPTIONAL.
                04 N-TBL USAGE INTEGER OCCURS 3 TIMES.
                04 N-PAD USAGE INTEGER.
|}

let num_src ~id =
  prog ~id ~ws:"\n       01 WS-PAD PIC X(1).\n"
    ~linkage:(linkage_of_datum num_datum_group)
    {|       MAIN-LOGIC.
           IF FUNCTION EQ-INTEGER(N-TBL(2), 7)
               ACCEPT
           ELSE REJECT
           END-IF.
|}

let test_num_accept _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-num-acc" ~source:(num_src ~id:"REG-C52-NUM") Opt.O1 in
  let arg = spending_arg "" "Constr 0 [List [I 5, I 7, I 9], I 0]" in
  check_accept ~label:"num-accept" ~uplc ~arg

let test_num_reject_elem_kind _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-num-kind" ~source:(num_src ~id:"REG-C52-NUM") Opt.O1 in
  let arg = spending_arg "" (Printf.sprintf "Constr 0 [List [I 5, %s, I 9], I 0]" k1) in
  check_reject ~label:"num-elem-kind" ~uplc ~arg

let test_num_reject_short _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-num-short" ~source:(num_src ~id:"REG-C52-NUM") Opt.O1 in
  let arg = spending_arg "" "Constr 0 [List [I 5, I 7], I 0]" in
  check_reject ~label:"num-short" ~uplc ~arg

(* ---------- GROUP table (OCCURS of a group item) ---------- *)

(* Level family 01/02/03/04 with token-spelled 20 grandchildren:
   integer 04 maps to token Level15, so 05-children of a 04 group
   would map past their parent (PARSE-041); 20 lexes as LEVEL20 at
   this indent, keeping source and mapped parents identical. *)
let grp_datum_group =
  {|             03 G-DATUM USAGE DATA TAG 0 OPTIONAL.
                04 G OCCURS 2 TIMES.
                   20 GA PIC X(28).
                   20 GB USAGE INTEGER.
|}

let grp_src ~id =
  prog ~id ~ws:"\n       01 WS-PAD PIC X(1).\n"
    ~linkage:(linkage_of_datum grp_datum_group)
    {|       MAIN-LOGIC.
           IF FUNCTION EQ-INTEGER(GB(2), 7)
               ACCEPT
           ELSE REJECT
           END-IF.
|}

let grp_constr a b = Printf.sprintf "Constr 0 [%s, I %d]" a b

let test_grp_accept _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-grp-acc" ~source:(grp_src ~id:"REG-C52-GRP") Opt.O1 in
  let datum =
    Printf.sprintf "Constr 0 [List [%s, %s]]" (grp_constr k1 5)
      (grp_constr k2 7)
  in
  check_accept ~label:"grp-accept" ~uplc ~arg:(spending_arg "" datum)

(* A short table rejects at the gate; a non-list field rejects at
   the kind gate — both error terms, never reader faults. *)
let test_grp_reject_short _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-grp-short" ~source:(grp_src ~id:"REG-C52-GRP") Opt.O1 in
  let datum = Printf.sprintf "Constr 0 [List [%s]]" (grp_constr k1 5) in
  check_reject ~label:"grp-short" ~uplc ~arg:(spending_arg "" datum)

let test_grp_reject_nonlist _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-grp-nonlist" ~source:(grp_src ~id:"REG-C52-GRP") Opt.O1 in
  let datum = Printf.sprintf "Constr 0 [%s]" (grp_constr k1 5) in
  check_reject ~label:"grp-nonlist" ~uplc ~arg:(spending_arg "" datum)

(* ---------- UNTYPED table (no USAGE: kind unknown, count known) ---------- *)

let unt_datum_group =
  {|             03 U-DATUM USAGE DATA TAG 0 OPTIONAL.
                04 U-TBL PIC X(3) OCCURS 2 TIMES.
                04 U-N USAGE INTEGER.
|}

let unt_src ~id =
  prog ~id ~ws:"\n       01 WS-PAD PIC X(1).\n"
    ~linkage:(linkage_of_datum unt_datum_group)
    {|       MAIN-LOGIC.
           IF FUNCTION EQUALS-BYTES(U-TBL(1), "abc")
               ACCEPT
           ELSE REJECT
           END-IF.
|}

let test_unt_accept _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-unt-acc" ~source:(unt_src ~id:"REG-C52-UNT") Opt.O1 in
  let arg = spending_arg "" "Constr 0 [List [B #616263, B #646566], I 0]" in
  check_accept ~label:"unt-accept" ~uplc ~arg

(* A scalar field where the untyped table belongs now rejects at the
   gate (error term) instead of faulting in the reader. *)
let test_unt_reject_scalar _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-unt-scal" ~source:(unt_src ~id:"REG-C52-UNT") Opt.O1 in
  let arg = spending_arg "" "Constr 0 [B #616263, I 0]" in
  check_reject ~label:"unt-scalar" ~uplc ~arg

(* ---------- Unsupported shape refuses at compile time ---------- *)

let range_src =
  prog ~id:"REG-C52-RANGE" ~ws:"\n       01 WS-PAD PIC X(1).\n"
    ~linkage:
      (linkage_of_datum
         {|             03 R-DATUM USAGE DATA TAG 0 OPTIONAL.
                04 R-TBL USAGE POSIX-TIME-RANGE OCCURS 2 TIMES.
                04 R-N USAGE INTEGER.
|})
    {|       MAIN-LOGIC.
           ACCEPT.
|}

let test_range_occurs_refuses _ =
  match Parse.parse_string ~filename:"reg-c52-range.cabol" range_src with
  | Error err ->
      assert_failure
        ("reg-c52-range: unexpected parse error: " ^ Parse.format_error err)
  | Ok program -> (
      match Transform.transform_program_with_locations program with
      | _ -> assert_failure "reg-c52-range: RANGE OCCURS compiled; must refuse"
      | exception Cabol_cps.Transform_error.Error err ->
          let rendered = Cabol_cps.Transform_error.to_string err in
          assert_bool
            ("reg-c52-range: refusal must be located at the declaration, \
              got " ^ rendered)
            (count_sub "reg-c52-range.cabol:" rendered > 0);
          assert_bool
            ("reg-c52-range: refusal must name the item and usage, got "
             ^ rendered)
            (count_sub "OCCURS item R-TBL" rendered > 0
             && count_sub "POSIX-TIME-RANGE" rendered > 0))

(* ---------- BYTE-STRING table without PIC (B1) ---------- *)

(* A BYTE-STRING table with no PIC: the gate checks bytes and the
   reader must unwrap bytes too (pre-fix the reader picked unIData
   for the missing PIC, so a valid datum faulted). *)
let bytes_datum_group =
  {|             03 B-DATUM USAGE DATA TAG 0 OPTIONAL.
                04 B-TBL USAGE BYTE-STRING OCCURS 2 TIMES.
                04 B-N USAGE INTEGER.
|}

let bytes_src ~id =
  prog ~id ~ws:"\n       01 WS-PAD PIC X(1).\n"
    ~linkage:(linkage_of_datum bytes_datum_group)
    {|       MAIN-LOGIC.
           IF FUNCTION EQUALS-BYTES(B-TBL(1), "abc")
               ACCEPT
           ELSE REJECT
           END-IF.
|}

let bytes_datum elems =
  Printf.sprintf "Constr 0 [List [%s], I 0]" (String.concat ", " elems)

let abc = "B #616263"

let test_bytes_accept _ =
  require_pluc ();
  let arg = spending_arg "" (bytes_datum [ abc; abc ]) in
  let uplc_o1 =
    compile_source ~label:"c52-bytes-acc" ~source:(bytes_src ~id:"REG-C52-BYTES") Opt.O1
  in
  check_accept ~label:"bytes-accept-O1" ~uplc:uplc_o1 ~arg;
  let uplc_o0 =
    compile_source ~label:"c52-bytes-acc0" ~source:(bytes_src ~id:"REG-C52-BYTES") Opt.O0
  in
  check_accept ~label:"bytes-accept-O0" ~uplc:uplc_o0 ~arg

(* An integer where bytes belong rejects in the element check — never
   a reader unIData fault — in both the consumed and the
   never-consumed slot. *)
let test_bytes_reject_bad_used _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-bytes-bu" ~source:(bytes_src ~id:"REG-C52-BYTES") Opt.O1 in
  check_reject ~label:"bytes-bad-used" ~uplc
    ~arg:(spending_arg "" (bytes_datum [ "I 7"; abc ]))

let test_bytes_reject_bad_unused _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-bytes-bn" ~source:(bytes_src ~id:"REG-C52-BYTES") Opt.O1 in
  check_reject ~label:"bytes-bad-unused" ~uplc
    ~arg:(spending_arg "" (bytes_datum [ abc; "I 7" ]))

let test_bytes_reject_short _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-bytes-short" ~source:(bytes_src ~id:"REG-C52-BYTES") Opt.O1 in
  check_reject ~label:"bytes-short" ~uplc
    ~arg:(spending_arg "" (bytes_datum [ abc ]))

let test_bytes_reject_long _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-bytes-long" ~source:(bytes_src ~id:"REG-C52-BYTES") Opt.O1 in
  check_reject ~label:"bytes-long" ~uplc
    ~arg:(spending_arg "" (bytes_datum [ abc; abc; abc ]))

let test_bytes_reject_scalar _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-bytes-scal" ~source:(bytes_src ~id:"REG-C52-BYTES") Opt.O1 in
  check_reject ~label:"bytes-scalar" ~uplc
    ~arg:(spending_arg "" (Printf.sprintf "Constr 0 [%s, I 0]" abc))

(* ---------- RANGE refusal scope (B2) ---------- *)

(* An untagged record's interior is opaque to the datum boundary, so a
   POSIX-TIME-RANGE table there compiles (pre-fix the whole-tree scan
   refused it). The program never reads the table and ACCEPTs. *)
let untagged_range_src ~id =
  prog ~id ~ws:"\n       01 WS-PAD PIC X(1).\n"
    ~linkage:(linkage_of_datum
       {|             03 D.
                04 R-TBL USAGE POSIX-TIME-RANGE OCCURS 2 TIMES.
|})
    {|       MAIN-LOGIC.
           ACCEPT.
|}

let test_range_untagged_compiles _ =
  require_pluc ();
  let txid = "B #" ^ String.make 64 'a' in
  let datum =
    Printf.sprintf "Constr 0 [Constr 0 [%s, I 0], Constr 0 []]" txid
  in
  let arg = spending_arg "" datum in
  let uplc_o1 =
    compile_source ~label:"c52-range-untag"
      ~source:(untagged_range_src ~id:"REG-C52-RANGE-U") Opt.O1
  in
  check_accept ~label:"range-untagged-O1" ~uplc:uplc_o1 ~arg;
  let uplc_o0 =
    compile_source ~label:"c52-range-untag0"
      ~source:(untagged_range_src ~id:"REG-C52-RANGE-U") Opt.O0
  in
  check_accept ~label:"range-untagged-O0" ~uplc:uplc_o0 ~arg

(* ---------- PIC-only and implicit-integer tables (N1) ---------- *)

(* A PIC X table with no typed USAGE: elements are bytes. *)
let pic_datum_group =
  {|             03 X-DATUM USAGE DATA TAG 0 OPTIONAL.
                04 X-TBL PIC X(3) OCCURS 2 TIMES.
                04 X-N USAGE INTEGER.
|}

let pic_src ~id =
  prog ~id ~ws:"\n       01 WS-PAD PIC X(1).\n"
    ~linkage:(linkage_of_datum pic_datum_group)
    {|       MAIN-LOGIC.
           IF FUNCTION EQUALS-BYTES(X-TBL(1), "abc")
               ACCEPT
           ELSE REJECT
           END-IF.
|}

let pic_datum elems =
  Printf.sprintf "Constr 0 [List [%s], I 0]" (String.concat ", " elems)

let test_pic_accept _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-pic-acc" ~source:(pic_src ~id:"REG-C52-PIC") Opt.O1 in
  check_accept ~label:"pic-accept" ~uplc
    ~arg:(spending_arg "" (pic_datum [ abc; "B #646566" ]))

(* A wrong-kind element faults pre-fix (unBData) in the consumed slot
   and is silently accepted pre-fix in the other slot; both reject in
   the error term post-fix. *)
let test_pic_reject_bad_used _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-pic-bu" ~source:(pic_src ~id:"REG-C52-PIC") Opt.O1 in
  check_reject ~label:"pic-bad-used" ~uplc
    ~arg:(spending_arg "" (pic_datum [ "I 7"; abc ]))

let test_pic_reject_bad_unused _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-pic-bn" ~source:(pic_src ~id:"REG-C52-PIC") Opt.O1 in
  check_reject ~label:"pic-bad-unused" ~uplc
    ~arg:(spending_arg "" (pic_datum [ abc; "I 7" ]))

let test_pic_reject_short _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-pic-short" ~source:(pic_src ~id:"REG-C52-PIC") Opt.O1 in
  check_reject ~label:"pic-short" ~uplc
    ~arg:(spending_arg "" (pic_datum [ abc ]))

let test_pic_reject_scalar _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-pic-scal" ~source:(pic_src ~id:"REG-C52-PIC") Opt.O1 in
  check_reject ~label:"pic-scalar" ~uplc
    ~arg:(spending_arg "" (Printf.sprintf "Constr 0 [%s, I 0]" abc))

(* A table with neither PIC nor USAGE: the missing-PIC integer
   fallback — elements are integers. *)
let imp_datum_group =
  {|             03 I-DATUM USAGE DATA TAG 0 OPTIONAL.
                04 I-TBL OCCURS 2 TIMES.
                04 I-N USAGE INTEGER.
|}

let imp_src ~id =
  prog ~id ~ws:"\n       01 WS-PAD PIC X(1).\n"
    ~linkage:(linkage_of_datum imp_datum_group)
    {|       MAIN-LOGIC.
           IF FUNCTION EQ-INTEGER(I-TBL(1), 7)
               ACCEPT
           ELSE REJECT
           END-IF.
|}

let imp_datum elems =
  Printf.sprintf "Constr 0 [List [%s], I 0]" (String.concat ", " elems)

let test_imp_accept _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-imp-acc" ~source:(imp_src ~id:"REG-C52-IMP") Opt.O1 in
  check_accept ~label:"imp-accept" ~uplc
    ~arg:(spending_arg "" (imp_datum [ "I 7"; "I 7" ]))

let test_imp_reject_bad_used _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-imp-bu" ~source:(imp_src ~id:"REG-C52-IMP") Opt.O1 in
  check_reject ~label:"imp-bad-used" ~uplc
    ~arg:(spending_arg "" (imp_datum [ "B #61"; "I 7" ]))

let test_imp_reject_bad_unused _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-imp-bn" ~source:(imp_src ~id:"REG-C52-IMP") Opt.O1 in
  check_reject ~label:"imp-bad-unused" ~uplc
    ~arg:(spending_arg "" (imp_datum [ "I 7"; "B #61" ]))

let test_imp_reject_short _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-imp-short" ~source:(imp_src ~id:"REG-C52-IMP") Opt.O1 in
  check_reject ~label:"imp-short" ~uplc
    ~arg:(spending_arg "" (imp_datum [ "I 7" ]))

(* ---------- Out-of-path tables keep the legacy PIC rule (B3) ---------- *)

(* A WORKING-STORAGE table whose PIC and USAGE disagree reads by PIC:
   the datum boundary never checks WS tables, so the legacy PIC
   X/A-unwraps-bytes rule applies (USAGE-first faulted on the VALUE
   bytes). *)
let ws_conflict_src ~id =
  prog ~id
    ~ws:"\n       01 TBL PIC X(3) USAGE INTEGER OCCURS 2 TIMES VALUE \"abc\".\n"
    ~linkage:(linkage_of_datum grp_datum_group)
    {|       MAIN-LOGIC.
           IF FUNCTION EQUALS-BYTES(TBL(2), "abc")
               ACCEPT
           ELSE REJECT
           END-IF.
|}

let ws_conflict_datum =
  Printf.sprintf "Constr 0 [List [%s, %s]]" (grp_constr k1 5)
    (grp_constr k2 7)

let test_ws_conflict_accept _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-wsconf-acc"
      ~source:(ws_conflict_src ~id:"REG-C52-WSCONF") Opt.O1
  in
  check_accept ~label:"ws-conflict-accept" ~uplc
    ~arg:(spending_arg "" ws_conflict_datum)

(* The MOVE source path takes the same legacy rule: the moved element
   is bytes, so the alphanumeric destination compares equal. *)
let ws_conflict_move_src ~id =
  prog ~id
    ~ws:"\n       01 TBL PIC X(3) USAGE INTEGER OCCURS 2 TIMES VALUE \"abc\".\n       01 RES PIC X(3).\n"
    ~linkage:(linkage_of_datum grp_datum_group)
    {|       MAIN-LOGIC.
           MOVE TBL(2) TO RES.
           IF RES = "abc"
               ACCEPT
           ELSE REJECT
           END-IF.
|}

let test_ws_conflict_move_accept _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-wsconf-mv"
      ~source:(ws_conflict_move_src ~id:"REG-C52-WSCONF-MV") Opt.O1
  in
  check_accept ~label:"ws-conflict-move-accept" ~uplc
    ~arg:(spending_arg "" ws_conflict_datum)

(* An untagged LINKAGE table whose PIC and USAGE disagree reads by
   PIC: untagged records keep the legacy bind, which checks nothing.
   The datum shape below is the legacy untagged spend (D holds the
   table value). *)
let untagged_tables_linkage tbl_decl =
  Printf.sprintf
    {|       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
       05 FILLER PIC X(1).
       05 SCRIPT-INFO.
       10 D.
%s|}
    tbl_decl

let untagged_tables_arg datum_d =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 [%s]]]]))"
    (txinfo "") datum_d

let test_untagged_conflict_bytes_accept _ =
  require_pluc ();
  let src =
    prog ~id:"REG-C52-LKCONF-B"
      ~ws:"\n       01 WS-PAD PIC 9.\n"
      ~linkage:
        (untagged_tables_linkage
           "          15 TBL PIC X(3) USAGE INTEGER OCCURS 2 TIMES.\n")
      {|       MAIN-LOGIC.
           IF FUNCTION EQUALS-BYTES(TBL(2), "abc")
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"c52-lkconf-b" ~source:src Opt.O1 in
  check_accept ~label:"lk-conflict-bytes-accept" ~uplc
    ~arg:(untagged_tables_arg "List [B #616263, B #616263]")

let test_untagged_conflict_int_accept _ =
  require_pluc ();
  let src =
    prog ~id:"REG-C52-LKCONF-I"
      ~ws:"\n       01 WS-PAD PIC 9.\n"
      ~linkage:
        (untagged_tables_linkage
           "          15 TBL PIC 9 USAGE BYTE-STRING OCCURS 2 TIMES.\n")
      {|       MAIN-LOGIC.
           IF FUNCTION EQ-INTEGER(TBL(2), 7)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"c52-lkconf-i" ~source:src Opt.O1 in
  check_accept ~label:"lk-conflict-int-accept" ~uplc
    ~arg:(untagged_tables_arg "List [I 7, I 7]")

(* ---------- GROUP-element tables (N2) ---------- *)

(* A non-Constr element, a wrong-kind subordinate field, a short
   element, and a bad never-consumed element all reject in the error
   term (pre-fix: unConstrData / unIData / headList faults, or a silent
   accept of the unused slot). *)
let test_grp_reject_bad_element _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-grp-belem" ~source:(grp_src ~id:"REG-C52-GRP") Opt.O1 in
  let datum =
    Printf.sprintf "Constr 0 [List [%s, I 7]]" (grp_constr k1 5)
  in
  check_reject ~label:"grp-bad-element" ~uplc ~arg:(spending_arg "" datum)

let test_grp_reject_bad_field _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-grp-bfld" ~source:(grp_src ~id:"REG-C52-GRP") Opt.O1 in
  let datum =
    Printf.sprintf "Constr 0 [List [%s, %s]]" (grp_constr k1 5)
      (Printf.sprintf "Constr 0 [%s, B #61]" k2)
  in
  check_reject ~label:"grp-bad-field" ~uplc ~arg:(spending_arg "" datum)

let test_grp_reject_missing_child _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-grp-bmiss" ~source:(grp_src ~id:"REG-C52-GRP") Opt.O1 in
  let datum =
    Printf.sprintf "Constr 0 [List [%s, Constr 0 [%s]]]" (grp_constr k1 5) k2
  in
  check_reject ~label:"grp-missing-child" ~uplc ~arg:(spending_arg "" datum)

let test_grp_reject_bad_unused _ =
  require_pluc ();
  let uplc = compile_source ~label:"c52-grp-bun" ~source:(grp_src ~id:"REG-C52-GRP") Opt.O1 in
  let datum =
    Printf.sprintf "Constr 0 [List [I 7, %s]]" (grp_constr k2 7)
  in
  check_reject ~label:"grp-bad-unused" ~uplc ~arg:(spending_arg "" datum)

(* ---------- PIC-only group subordinate fields (N2) ---------- *)

(* GA carries only PIC X(28): the group check proves it bytes, so an
   integer GA rejects in the error term — in the consumed slot and in
   the never-consumed slot alike (pre-fix: an unBData fault, or a
   silent accept). *)
let grp_ga_src ~id =
  prog ~id ~ws:"\n       01 WS-PAD PIC X(1).\n"
    ~linkage:(linkage_of_datum grp_datum_group)
    {|       MAIN-LOGIC.
           IF FUNCTION EQUALS-BYTES(GA(2), "b")
               ACCEPT
           ELSE REJECT
           END-IF.
|}

let test_grp_ga_accept _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-grp-ga-acc"
      ~source:(grp_ga_src ~id:"REG-C52-GRP-GA") Opt.O1
  in
  (* Single-byte GA values, as in the r3 group-ga probe: the gate
     proves kind (bytes), not length, and EQUALS-BYTES(GA(2), "b")
     accepts only for B #62. *)
  let datum = "Constr 0 [List [Constr 0 [B #61, I 5], Constr 0 [B #62, I 7]]]" in
  check_accept ~label:"grp-ga-accept" ~uplc ~arg:(spending_arg "" datum)

let test_grp_ga_reject_bad_used _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-grp-ga-bu"
      ~source:(grp_ga_src ~id:"REG-C52-GRP-GA") Opt.O1
  in
  let datum =
    Printf.sprintf "Constr 0 [List [%s, Constr 0 [I 7, I 7]]]"
      (grp_constr k1 5)
  in
  check_reject ~label:"grp-ga-bad-used" ~uplc ~arg:(spending_arg "" datum)

let test_grp_ga_reject_bad_unused _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-grp-ga-bn"
      ~source:(grp_ga_src ~id:"REG-C52-GRP-GA") Opt.O1
  in
  let datum =
    Printf.sprintf "Constr 0 [List [%s, %s]]"
      (Printf.sprintf "Constr 0 [I 7, I 5]")
      (grp_constr k2 7)
  in
  check_reject ~label:"grp-ga-bad-unused" ~uplc ~arg:(spending_arg "" datum)

(* The PIC 9 twin: GB carries only PIC 9, so a bytes GB rejects in the
   error term — in the consumed slot and in the never-consumed slot
   alike. *)
let grp_pic_datum_group =
  {|             03 G-DATUM USAGE DATA TAG 0 OPTIONAL.
                04 G OCCURS 2 TIMES.
                   20 GA PIC X(28).
                   20 GB PIC 9.
|}

let grp_pic_src ~id =
  prog ~id ~ws:"\n       01 WS-PAD PIC X(1).\n"
    ~linkage:(linkage_of_datum grp_pic_datum_group)
    {|       MAIN-LOGIC.
           IF FUNCTION EQ-INTEGER(GB(2), 7)
               ACCEPT
           ELSE REJECT
           END-IF.
|}

let test_grp_pic_accept _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-grp-pic-acc"
      ~source:(grp_pic_src ~id:"REG-C52-GRP-PIC") Opt.O1
  in
  let datum =
    Printf.sprintf "Constr 0 [List [%s, %s]]" (grp_constr k1 5)
      (grp_constr k2 7)
  in
  check_accept ~label:"grp-pic-accept" ~uplc ~arg:(spending_arg "" datum)

let test_grp_pic_reject_bad_used _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-grp-pic-bu"
      ~source:(grp_pic_src ~id:"REG-C52-GRP-PIC") Opt.O1
  in
  let datum =
    Printf.sprintf "Constr 0 [List [%s, %s]]" (grp_constr k1 5)
      (Printf.sprintf "Constr 0 [%s, B #61]" k2)
  in
  check_reject ~label:"grp-pic-bad-used" ~uplc ~arg:(spending_arg "" datum)

let test_grp_pic_reject_bad_unused _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-grp-pic-bn"
      ~source:(grp_pic_src ~id:"REG-C52-GRP-PIC") Opt.O1
  in
  let datum =
    Printf.sprintf "Constr 0 [List [%s, %s]]"
      (Printf.sprintf "Constr 0 [%s, B #61]" k1)
      (grp_constr k2 7)
  in
  check_reject ~label:"grp-pic-bad-unused" ~uplc ~arg:(spending_arg "" datum)

(* ---------- NESTED tables (N3) ---------- *)

(* A static table buried in an ordinary nested group is still exactly
   its declared count, wherever it sits. *)
let nested_datum_group tag =
  Printf.sprintf
    {|             03 N-DATUM USAGE DATA TAG 0 OPTIONAL.
                04 NEST%s.
                   20 N-TBL USAGE INTEGER OCCURS 2 TIMES.
|} tag

let nested_src ~id tag =
  prog ~id ~ws:"\n       01 WS-PAD PIC X(1).\n"
    ~linkage:(linkage_of_datum (nested_datum_group tag))
    {|       MAIN-LOGIC.
           IF FUNCTION EQ-INTEGER(N-TBL(2), 7)
               ACCEPT
           ELSE REJECT
           END-IF.
|}

let nested_datum elems =
  Printf.sprintf "Constr 0 [Constr 0 [List [%s]]]"
    (String.concat ", " elems)

let test_nested_accept _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-nst-acc" ~source:(nested_src ~id:"REG-C52-NST" "") Opt.O1
  in
  check_accept ~label:"nested-accept" ~uplc
    ~arg:(spending_arg "" (nested_datum [ "I 5"; "I 7" ]))

(* A long table is silently accepted pre-fix; short/scalar/miskind
   legs fault in the reader pre-fix. All reject in the error term
   post-fix. *)
let test_nested_reject_long _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-nst-long" ~source:(nested_src ~id:"REG-C52-NST" "") Opt.O1
  in
  check_reject ~label:"nested-long" ~uplc
    ~arg:(spending_arg "" (nested_datum [ "I 5"; "I 7"; "I 9" ]))

let test_nested_reject_short _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-nst-short" ~source:(nested_src ~id:"REG-C52-NST" "") Opt.O1
  in
  check_reject ~label:"nested-short" ~uplc
    ~arg:(spending_arg "" (nested_datum [ "I 5" ]))

let test_nested_reject_scalar _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-nst-scal" ~source:(nested_src ~id:"REG-C52-NST" "") Opt.O1
  in
  check_reject ~label:"nested-scalar" ~uplc
    ~arg:(spending_arg "" "Constr 0 [Constr 0 [I 7]]")

let test_nested_reject_bad_kind _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-nst-kind" ~source:(nested_src ~id:"REG-C52-NST" "") Opt.O1
  in
  check_reject ~label:"nested-bad-kind" ~uplc
    ~arg:(spending_arg "" (nested_datum [ "I 5"; "B #61" ]))

(* Same legs with a TAGged nested group. *)
let test_nestedtag_accept _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-ntg-acc"
      ~source:(nested_src ~id:"REG-C52-NTG" " USAGE DATA TAG 0") Opt.O1
  in
  check_accept ~label:"nestedtag-accept" ~uplc
    ~arg:(spending_arg "" (nested_datum [ "I 5"; "I 7" ]))

let test_nestedtag_reject_long _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-ntg-long"
      ~source:(nested_src ~id:"REG-C52-NTG" " USAGE DATA TAG 0") Opt.O1
  in
  check_reject ~label:"nestedtag-long" ~uplc
    ~arg:(spending_arg "" (nested_datum [ "I 5"; "I 7"; "I 9" ]))

let test_nestedtag_reject_short _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-ntg-short"
      ~source:(nested_src ~id:"REG-C52-NTG" " USAGE DATA TAG 0") Opt.O1
  in
  check_reject ~label:"nestedtag-short" ~uplc
    ~arg:(spending_arg "" (nested_datum [ "I 5" ]))

let test_nestedtag_reject_scalar _ =
  require_pluc ();
  let uplc =
    compile_source ~label:"c52-ntg-scal"
      ~source:(nested_src ~id:"REG-C52-NTG" " USAGE DATA TAG 0") Opt.O1
  in
  check_reject ~label:"nestedtag-scalar" ~uplc
    ~arg:(spending_arg "" "Constr 0 [Constr 0 [I 7]]")

(* ---------- OCCURS DYNAMIC tables keep the legacy element rule (B3) ---------- *)

(* An OCCURS DYNAMIC list whose elements the gate does NOT check (every
   typed DYNAMIC except PAYMENT-KEY-HASH is container-checked only)
   reads its elements by the legacy PIC rule, even inside a tagged
   datum: PIC X unwraps bytes, PIC 9 or a missing PIC unwraps an
   integer. Pre-fix the in-scope predicate treated the DYNAMIC leaf as
   element-checked and decoded USAGE-first, so a valid datum faulted
   in unIData/unBData. Post-fix the three PIC/USAGE-conflicting
   spellings accept at both levels, byte-identical to main. *)
let dyn_datum_group tbl_decl =
  Printf.sprintf
    {|             03 D-DATUM USAGE DATA TAG 0 OPTIONAL.
                04 D-TBL %s OCCURS DYNAMIC.
|} tbl_decl

let dyn_src ~id tbl_decl body =
  prog ~id ~ws:"\n       01 WS-PAD PIC X(1).\n"
    ~linkage:(linkage_of_datum (dyn_datum_group tbl_decl))
    (Printf.sprintf {|       MAIN-LOGIC.
           IF FUNCTION %s
               ACCEPT
           ELSE REJECT
           END-IF.
|} body)

let dyn_datum elems =
  Printf.sprintf "Constr 0 [List [%s]]" (String.concat ", " elems)

let test_dyn_xint_accept _ =
  require_pluc ();
  let src = dyn_src ~id:"REG-C52-DYNX" "PIC X(3) USAGE INTEGER"
      "EQUALS-BYTES(D-TBL(2), \"abc\")" in
  let arg = spending_arg "" (dyn_datum [ abc; abc ]) in
  let uplc_o1 = compile_source ~label:"c52-dynx-acc" ~source:src Opt.O1 in
  check_accept ~label:"dyn-xint-accept-O1" ~uplc:uplc_o1 ~arg;
  let uplc_o0 = compile_source ~label:"c52-dynx-acc0" ~source:src Opt.O0 in
  check_accept ~label:"dyn-xint-accept-O0" ~uplc:uplc_o0 ~arg

let test_dyn_9bytes_accept _ =
  require_pluc ();
  let src = dyn_src ~id:"REG-C52-DYN9" "PIC 9 USAGE BYTE-STRING"
      "EQ-INTEGER(D-TBL(2), 7)" in
  let arg = spending_arg "" (dyn_datum [ "I 7"; "I 7" ]) in
  let uplc_o1 = compile_source ~label:"c52-dyn9-acc" ~source:src Opt.O1 in
  check_accept ~label:"dyn-9bytes-accept-O1" ~uplc:uplc_o1 ~arg;
  let uplc_o0 = compile_source ~label:"c52-dyn9-acc0" ~source:src Opt.O0 in
  check_accept ~label:"dyn-9bytes-accept-O0" ~uplc:uplc_o0 ~arg

let test_dyn_bytes_accept _ =
  require_pluc ();
  let src = dyn_src ~id:"REG-C52-DYNB" "USAGE BYTE-STRING"
      "EQ-INTEGER(D-TBL(2), 7)" in
  let arg = spending_arg "" (dyn_datum [ "I 7"; "I 7" ]) in
  let uplc_o1 = compile_source ~label:"c52-dynb-acc" ~source:src Opt.O1 in
  check_accept ~label:"dyn-bytes-accept-O1" ~uplc:uplc_o1 ~arg;
  let uplc_o0 = compile_source ~label:"c52-dynb-acc0" ~source:src Opt.O0 in
  check_accept ~label:"dyn-bytes-accept-O0" ~uplc:uplc_o0 ~arg

(* The PAYMENT-KEY-HASH DYNAMIC twin IS element-checked (the gate
   proves every element 28 bytes), so the USAGE-first reader agrees
   with it in path: a well-formed list accepts, and a short element
   rejects in the error term rather than faulting. *)
let dyn_pkh_lit = "\"abcdefghijklmnopqrstuvwxyzAB\""

let dyn_pkh_elem = "B #6162636465666768696a6b6c6d6e6f707172737475767778797a4142"

let test_dyn_pkh_accept _ =
  require_pluc ();
  let src = dyn_src ~id:"REG-C52-DYNP"
      "PIC X(28) USAGE PAYMENT-KEY-HASH"
      (Printf.sprintf "EQUALS-BYTES(D-TBL(2), %s)" dyn_pkh_lit) in
  let arg = spending_arg "" (dyn_datum [ dyn_pkh_elem; dyn_pkh_elem ]) in
  let uplc = compile_source ~label:"c52-dynp-acc" ~source:src Opt.O1 in
  check_accept ~label:"dyn-pkh-accept" ~uplc ~arg

let test_dyn_pkh_reject_short_elem _ =
  require_pluc ();
  let src = dyn_src ~id:"REG-C52-DYNP"
      "PIC X(28) USAGE PAYMENT-KEY-HASH"
      (Printf.sprintf "EQUALS-BYTES(D-TBL(2), %s)" dyn_pkh_lit) in
  let arg = spending_arg "" (dyn_datum [ dyn_pkh_elem; abc ]) in
  let uplc = compile_source ~label:"c52-dynp-bad" ~source:src Opt.O1 in
  check_reject ~label:"dyn-pkh-short-elem" ~uplc ~arg

let suite =
  "reg-CBL52-occurs-datum-list"
  >::: [
         "PKH table 1-of-1 accepts (O1+O0)" >:: test_pkh_accept_1of1;
         "PKH table 2-of-3 accepts" >:: test_pkh_accept_2of3;
         "PKH threshold unmet rejects" >:: test_pkh_reject_threshold;
         "PKH short table rejects" >:: test_pkh_reject_short;
         "PKH long table rejects" >:: test_pkh_reject_long;
         "PKH bad element kind rejects" >:: test_pkh_reject_elem_kind;
         "PKH scalar field rejects" >:: test_pkh_reject_scalar_field;
         "PKH flat fields reject (arity)" >:: test_pkh_reject_flat_arity;
         "PKH missing field rejects" >:: test_pkh_reject_missing_field;
         "PKH omitted datum rejects" >:: test_pkh_reject_nothing;
         "INTEGER table element reads" >:: test_num_accept;
         "INTEGER table bad element rejects" >:: test_num_reject_elem_kind;
         "INTEGER short table rejects" >:: test_num_reject_short;
         "GROUP table element reads" >:: test_grp_accept;
         "GROUP short table rejects" >:: test_grp_reject_short;
         "GROUP non-list field rejects" >:: test_grp_reject_nonlist;
         "UNTYPED table element reads" >:: test_unt_accept;
         "UNTYPED scalar field rejects" >:: test_unt_reject_scalar;
         "RANGE table refuses at compile time" >:: test_range_occurs_refuses;
         "BYTE-STRING table accepts (O1+O0)" >:: test_bytes_accept;
         "BYTE-STRING bad used element rejects" >:: test_bytes_reject_bad_used;
         "BYTE-STRING bad unused element rejects"
         >:: test_bytes_reject_bad_unused;
         "BYTE-STRING short table rejects" >:: test_bytes_reject_short;
         "BYTE-STRING long table rejects" >:: test_bytes_reject_long;
         "BYTE-STRING scalar field rejects" >:: test_bytes_reject_scalar;
         "RANGE in untagged record compiles and accepts (O1+O0)"
         >:: test_range_untagged_compiles;
         "PIC-only table accepts" >:: test_pic_accept;
         "PIC-only bad used element rejects" >:: test_pic_reject_bad_used;
         "PIC-only bad unused element rejects" >:: test_pic_reject_bad_unused;
         "PIC-only short table rejects" >:: test_pic_reject_short;
         "PIC-only scalar field rejects" >:: test_pic_reject_scalar;
         "implicit-integer table accepts" >:: test_imp_accept;
         "implicit-integer bad used element rejects"
         >:: test_imp_reject_bad_used;
         "implicit-integer bad unused element rejects"
         >:: test_imp_reject_bad_unused;
         "implicit-integer short table rejects" >:: test_imp_reject_short;
         "GROUP bad element rejects" >:: test_grp_reject_bad_element;
         "GROUP bad subordinate field rejects" >:: test_grp_reject_bad_field;
         "GROUP short element rejects" >:: test_grp_reject_missing_child;
         "GROUP bad unused element rejects" >:: test_grp_reject_bad_unused;
         "WS conflicting table reads by PIC" >:: test_ws_conflict_accept;
         "WS conflicting MOVE source reads by PIC"
         >:: test_ws_conflict_move_accept;
         "untagged conflicting table reads bytes by PIC"
         >:: test_untagged_conflict_bytes_accept;
         "untagged conflicting table reads integers by PIC"
         >:: test_untagged_conflict_int_accept;
         "GROUP PIC-only field reads" >:: test_grp_ga_accept;
         "GROUP PIC-only bad used field rejects"
         >:: test_grp_ga_reject_bad_used;
         "GROUP PIC-only bad unused field rejects"
         >:: test_grp_ga_reject_bad_unused;
         "GROUP PIC 9 field reads" >:: test_grp_pic_accept;
         "GROUP PIC 9 bad used field rejects"
         >:: test_grp_pic_reject_bad_used;
         "GROUP PIC 9 bad unused field rejects"
         >:: test_grp_pic_reject_bad_unused;
         "nested table accepts" >:: test_nested_accept;
         "nested long table rejects" >:: test_nested_reject_long;
         "nested short table rejects" >:: test_nested_reject_short;
         "nested scalar field rejects" >:: test_nested_reject_scalar;
         "nested bad element kind rejects" >:: test_nested_reject_bad_kind;
         "nested-TAG table accepts" >:: test_nestedtag_accept;
         "nested-TAG long table rejects" >:: test_nestedtag_reject_long;
         "nested-TAG short table rejects" >:: test_nestedtag_reject_short;
         "nested-TAG scalar field rejects" >:: test_nestedtag_reject_scalar;
         "DYNAMIC X/INTEGER table reads by PIC" >:: test_dyn_xint_accept;
         "DYNAMIC 9/BYTE-STRING table reads by PIC"
         >:: test_dyn_9bytes_accept;
         "DYNAMIC untyped BYTE-STRING table reads by PIC"
         >:: test_dyn_bytes_accept;
         "DYNAMIC PAYMENT-KEY-HASH table reads in path"
         >:: test_dyn_pkh_accept;
         "DYNAMIC PAYMENT-KEY-HASH short element rejects"
         >:: test_dyn_pkh_reject_short_elem;
       ]

let () = run_test_tt_main suite
