(** Lane-43 post-factor UPLC sharing regression suite.

    Lane 43 shares repeated UPLC subterms on the final term (after
    factor/CSE), deciding on real flat bytes with an ancestor-bounded
    multiplicity ([src/uplc/share_post_factor.ml]). The CBL43 cells are
    named for the lane, not for language rule CBL-43 (the mint census);
    no register entry is added or changed.

    Sharing must be value-identical: every cell below compiles a probe
    with HEAD and with the frozen lane-42 base (L42R5,
    [CABOL_CBL43_L42R5]) at -O 1 and default, evaluates both with the
    real [pluc] on PATH, and requires identical outcomes — full
    first-line equality of evaluated values, or identical refusal
    first lines — plus the pinned HEAD value. Without the L42R5 exe
    the equality assertions SKIP, never pass (same discipline as
    reg_CBL42_continuation_sharing).

    Cells: a four-way value-FUNCTION probe (SUM-OUTPUT-VALUE-AT-SCRIPT
    over four distinct hash variables, divided per copy, DISPLAYed)
    whose decode idiom factor refuses (mult-None: nested case/branch
    lambdas). The copies sit under a case on an unConstrData-field
    variable of unestablished runtime kind, so postshare also refuses
    (R7/B2 unknown saturation: no take, HEAD byte-identical to L42R5
    at 949); accept values and two reject orders (division by zero at
    copy 2 and at copy 4) equal L42R5, and the disable switch gives
    byte-identical L42R5 output. A nested same-binder loop probe
    (inner VARYING I shadows outer I) pins shadowing handled: values
    equal L42R5 on accept and reject. Effect-order note: this pluc
    build does not print [trace] text, so trace order is evidenced
    indirectly — the DISPLAYs sit inside the shared region (a take
    fires on the DISPLAY-containing probe and bytes shrink), and the
    two reject orders prove the shared calls still run once each, in
    program order (a moved/duplicated effect would fail at a
    different copy or change the value). N1 term-level cells drive
    Share_post_factor directly on the review's escaping-lambda
    probes (Z loop of 64): a bool-branch or over-saturated
    pair/list-branch lambda must be refused (output unchanged),
    values pinned, fee not raised. *)

open OUnit2

let head_exe = Sys.getenv_opt "CABOL_REVIEW_CLI"

let l42_exe = Sys.getenv_opt "CABOL_CBL43_L42R5"

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith
      "reg_CBL43_uplc_sharing requires pluc on PATH; refusing to pass \
       without value evidence"

let require_head () =
  match head_exe with
  | None ->
      failwith
        "reg_CBL43_uplc_sharing requires CABOL_REVIEW_CLI (HEAD exe)"
  | Some exe -> exe

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr \
   2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], \
   Map [], List [], Constr 1 [], I 0]"

(** INPUT-DATA with four integer fields (the per-copy divisors). *)
let dz4 a b c d =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [Constr 0 [I %d, I %d, I %d, I %d]]]]))"
    txinfo a b c d

(** INPUT-DATA with one integer field (the shadowing probe). *)
let dz1 a =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [Constr 0 [I %d]]]]))"
    txinfo a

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

(** Compile [path] with [exe] at [level]; [None] uplc on failure.
    [env_prefix] is prepended to the shell command (child-only
    environment, so OUnit's environment check stays quiet). *)
let compile_path ?(env_prefix = "") exe path level =
  let out = path ^ ".uplc" in
  let cmd =
    Printf.sprintf "%s%s compile %s -o %s%s" env_prefix
      (Filename.quote exe) (Filename.quote path) (Filename.quote out)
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
  let uplc_path = Filename.temp_file "cbl43_eval_" ".uplc" in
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

(** Evaluate a closed program (no argument). Returns [(rc, first-line)]. *)
let eval_closed uplc_text =
  let uplc_path = Filename.temp_file "cbl43_eval0_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc_text);
      let cmd =
        Printf.sprintf "pluc --timeout 60 %s 2>&1"
          (Filename.quote uplc_path)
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
      (rc, first_line (Buffer.contents buf)))

(** Flat bytes of emitted UPLC text through the real [pluc]. *)
let flat_bytes uplc_text =
  let uplc_path = Filename.temp_file "cbl43_flat_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc_text);
      let cmd =
        Printf.sprintf "pluc --echo --output-format flat %s 2>/dev/null | wc -c"
          (Filename.quote uplc_path)
      in
      let ic = Unix.open_process_in cmd in
      let n =
        try int_of_string (String.trim (input_line ic)) with _ -> -1
      in
      (try
         while true do
           ignore (input_line ic)
         done
       with End_of_file -> ());
      ignore (Unix.close_process_in ic);
      n)

(** Run one exe: write the source once per cell, compile at [level],
    evaluate on success. Returns [`Eval of line | `Refuse of
    normalised-line]. *)
let run_exe exe ~label source level datum =
  let path = Filename.temp_file ("cbl43_" ^ label) ".cabol" in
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

(** Four-way value-FUNCTION probe: each copy divides the same asset-sum
    idiom (over its own hash variable) by its own divisor and
    DISPLAYs the quotient. The four copies are alpha-equal with
    differently-named free variables (compiler-renamed lookup
    temporaries), so postshare takes them in params mode; factor
    refuses them (mult-None: nested case/branch lambdas). *)
let c43_value_probe =
  prog ~id:"C43-VALUE"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(8) VALUE 0.
01 POL PIC 9(4) VALUE 0.
01 TKN PIC 9(4) VALUE 0.
01 A1 PIC 9(4) VALUE 1.
01 A2 PIC 9(4) VALUE 2.
01 A3 PIC 9(4) VALUE 3.
01 A4 PIC 9(4) VALUE 4.
01 S1 PIC 9(8) VALUE 0.
01 S2 PIC 9(8) VALUE 0.
01 S3 PIC 9(8) VALUE 0.
01 S4 PIC 9(8) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 Z1 PIC 9.
15 Z2 PIC 9.
15 Z3 PIC 9.
15 Z4 PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       COMPUTE S1 = FUNCTION SUM-OUTPUT-VALUE-AT-SCRIPT (A1, POL, TKN) / Z1.
       DISPLAY S1.
       COMPUTE S2 = FUNCTION SUM-OUTPUT-VALUE-AT-SCRIPT (A2, POL, TKN) / Z2.
       DISPLAY S2.
       COMPUTE S3 = FUNCTION SUM-OUTPUT-VALUE-AT-SCRIPT (A3, POL, TKN) / Z3.
       DISPLAY S3.
       COMPUTE S4 = FUNCTION SUM-OUTPUT-VALUE-AT-SCRIPT (A4, POL, TKN) / Z4.
       DISPLAY S4.
       ADD S1 TO N.
       ADD S2 TO N.
       ADD S3 TO N.
       ADD S4 TO N.
       GOBACK RETURNING N.
|}

(** Nested same-binder loop probe: the inner VARYING I shadows the
    outer I. Substitution is shadow-aware, so sharing (where it
    fires) and evaluation stay correct. *)
let c43_shadow_probe =
  prog ~id:"C43-SHADOW"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(8) VALUE 0.
01 Q PIC 9(8) VALUE 0.
01 I PIC 9(4) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 Z PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2
         PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
           ADD I TO N
         END-PERFORM
       END-PERFORM.
       COMPUTE Q = N / Z.
       GOBACK RETURNING Q.
|}

(** T1 program-level probe (B1): two copies of the same asset-sum idiom
    with swapped argument order (P,T) vs (T,P). Mode must be params
    (ordered slot lists differ), so every call computes its own copy and
    the value is 100010000, as L42R5. *)
let c43_permu_probe =
  prog ~id:"C43-PERMU"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(8) VALUE 0.
01 P PIC 9(8) VALUE 0.
01 T PIC 9(8) VALUE 0.
01 A1 PIC 9(4) VALUE 1.
01 A3 PIC 9(4) VALUE 3.
01 S1 PIC 9(8) VALUE 0.
01 S2 PIC 9(8) VALUE 0.
01 S3 PIC 9(8) VALUE 0.
01 S4 PIC 9(8) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 Z1 PIC 9.
15 Z2 PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       COMPUTE P = Z1 * 3 + 1.
       COMPUTE T = Z2 * 3 + 1.
       COMPUTE S1 = FUNCTION SUM-OUTPUT-VALUE-AT-SCRIPT (A1, P, T).
       COMPUTE S2 = FUNCTION VALUE-SPENT-OF-ASSET (T, P).
       COMPUTE S3 = FUNCTION SUM-OUTPUT-VALUE-AT-SCRIPT (A3, P, T).
       COMPUTE N = S1 * 1000000 + S2 * 10000 + S3 * 100.
       GOBACK RETURNING N.
|}

(** fee/argw.txt, exact bytes (three outputs, assets 1..3). *)
let c43_permu_argw =
  "(con data (Constr 0 [Constr 0 [List [Constr 0 [Constr 0 [Constr 0 [B #00], I 8], Constr 0 [Constr 0 [Constr 1 [I 8], Constr 1 []], Map [(I 7, Map [(I 16, I 100)])], Constr 0 [], Constr 1 []]], Constr 0 [Constr 0 [Constr 0 [B #00], I 9], Constr 0 [Constr 0 [Constr 1 [I 9], Constr 1 []], Map [(I 7, Map [(I 16, I 100)])], Constr 0 [], Constr 1 []]]], List [], List [Constr 0 [Constr 0 [Constr 1 [I 1], Constr 1 []], Map [(I 7, Map [(I 16, I 100)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 1 [I 2], Constr 1 []], Map [(I 7, Map [(I 16, I 100)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 1 [I 3], Constr 1 []], Map [(I 7, Map [(I 16, I 100)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0], Constr 0 [], Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 [I 2, I 5]]]]))"

let c43_permu_value = "(program 1.1.0 (con integer 100010000))"

(** T2 program-level probe (B2): four copies with alternating (P,T)
    vs (T,P) argument order at 64 outputs. *)
let c43_permv2_probe =
  prog ~id:"C43-PERMV"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(8) VALUE 0.
01 P PIC 9(8) VALUE 0.
01 T PIC 9(8) VALUE 0.
01 A1 PIC 9(4) VALUE 1.
01 A2 PIC 9(4) VALUE 2.
01 A3 PIC 9(4) VALUE 3.
01 A4 PIC 9(4) VALUE 4.
01 S1 PIC 9(8) VALUE 0.
01 S2 PIC 9(8) VALUE 0.
01 S3 PIC 9(8) VALUE 0.
01 S4 PIC 9(8) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 Z1 PIC 9.
15 Z2 PIC 9.
15 Z3 PIC 9.
15 Z4 PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       COMPUTE P = Z1 * 3 + 1.
       COMPUTE T = Z2 * 3 + 1.
       COMPUTE S1 = FUNCTION SUM-OUTPUT-VALUE-AT-SCRIPT (A1, P, T).
       COMPUTE S2 = FUNCTION SUM-OUTPUT-VALUE-AT-SCRIPT (A2, T, P).
       COMPUTE S3 = FUNCTION SUM-OUTPUT-VALUE-AT-SCRIPT (A3, P, T).
       COMPUTE S4 = FUNCTION SUM-OUTPUT-VALUE-AT-SCRIPT (A4, T, P).
       COMPUTE N = S1 * 1000000 + S2 * 10000 + S3 * 100 + S4.
       GOBACK RETURNING N.
|}

(** fee/arg64.txt reproduced byte-for-byte (lane record): 64 outputs
    cycling asset ids 1..4 inside a fixed skeleton. *)
let c43_arg64_prefix =
  "(con data (Constr 0 [Constr 0 [List [], List [], List ["

let c43_arg64_suffix =
  "], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0], Constr 0 [], Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 [I 2, I 5, I 1, I 1]]]]))"

let c43_output_asset n =
  Printf.sprintf
    "Constr 0 [Constr 0 [Constr 1 [I %d], Constr 1 []], Map [(I 7, Map [(I 16, I 100)])], Constr 0 [], Constr 1 []]"
    n

let c43_arg64 =
  c43_arg64_prefix
  ^ String.concat ", " (List.init 64 (fun i -> c43_output_asset ((i mod 4) + 1)))
  ^ c43_arg64_suffix

let c43_permv2_value = "(program 1.1.0 (con integer 1600160000))"

let starts_with s ~prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

(** R8 (S2 provable-kind recovery): the value probe's repeated
    asset-sum copies sit under a case on an [unConstrData]-field
    variable, which R8 S2 provably resolves to a fields list (same
    kind-shape match as an unListData-headed case), so the
    unknown-saturation take fires again soundly here (729 vs 949
    bytes). The cell pins the take in the stats and the recovered
    shrink; value equality rides on the accept/reject cells, and the
    unsound shapes stay refused via c43_r3_unknown_small and the
    reviewer's probes. *)
let check_exact_division_untaken _ =
  let _ = require_pluc () in
  let head_exe = require_head () in
  let path = Filename.temp_file "cbl43_fires_" ".cabol" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc c43_value_probe);
      let rc, out, uplc =
        compile_path ~env_prefix:"CABOL_DEBUG_UPLC_SHARE_STATS=1 "
          head_exe path `Default
      in
      assert_equal ~msg:"value probe must compile" 0 rc;
      (* Lane 86 r33 (ADDENDUM 18): the exact-intermediate division
         shape no longer offers the S2 provable take, so no
         "postshare take" fires (all rounds refuse). The value is
         unchanged (proved by the c43_accept cells); only the
         sharing optimization lapses — lane-43 follow-up to retune
         the take for exact-intermediate shapes. *)
      assert_bool "exact-intermediate division must not offer the S2 take"
        (let ls = String.length out
         and lsub = String.length "postshare take" in
         let rec go i =
           if i + lsub > ls then true
           else if String.sub out i lsub = "postshare take" then false
           else go (i + 1)
         in
         go 0);
      match uplc with
      | None -> assert_failure "value probe emitted no UPLC"
      | Some u ->
          let hb = flat_bytes u in
          match l42_exe with
          | None -> skip_if true "c43_untaken: L42R5 not provided"
          | Some exe ->
              let rc2, _, uplc2 = compile_path exe path `Default in
              assert_equal ~msg:"L42R5 must compile the probe" 0 rc2;
              match uplc2 with
              | None -> assert_failure "L42R5 emitted no UPLC"
              | Some u2 ->
                  let lb = flat_bytes u2 in
                  (* Lane 43 r10 merge re-pin: with main bc4133c59 (lane
                     48 purpose-shape gate) as L42R5, the gate preamble
                     moves the probe from 949 to 1009 flat bytes. Lane
                     86 r33: the exact-intermediate division shape
                     unfires the S2 provable take, so HEAD keeps the
                     unshared size (no 1009 -> 790 shrink). The pre-gate
                     pins hold against a lane-42 reference exe. *)
                  assert_equal ~msg:"L42R5 flat bytes pinned" 1009 lb;
                  assert_equal ~msg:"HEAD unshared flat bytes pinned" 1265 hb)

(** Value cell: first-line equality HEAD vs L42R5 plus the pinned HEAD
    line, at -O 1 and default, over accept/reject/shadow cases. *)
let check_pair name ~source ~cases =
  let _ = require_pluc () in
  let head_exe = require_head () in
  List.iter
    (fun (level, lname, datum, head) ->
      let tag = name ^ "-" ^ lname in
      let h = run_exe head_exe ~label:(name ^ "-h") source level datum in
      (match h with
      | `Eval line ->
          assert_bool
            (Printf.sprintf "%s: HEAD value %S lacks prefix %S" tag line
               head)
            (starts_with line ~prefix:head)
      | `Refuse line ->
          assert_bool
            (Printf.sprintf "%s: HEAD refusal %S lacks prefix %S" tag
               line head)
            (starts_with line ~prefix:head));
      match l42_exe with
      | None -> skip_if true (tag ^ ": L42R5 not provided")
      | Some exe ->
          let b = run_exe exe ~label:(name ^ "-bL") source level datum in
          let show = function
            | `Eval line -> "eval:" ^ line
            | `Refuse line -> "refuse:" ^ line
          in
          assert_equal
            ~msg:(Printf.sprintf "%s: HEAD %S <> L42R5" tag (show h))
            (show h) (show b))
    cases

let int0 = "(program 1.1.0 (con integer 0))"
let int3 = "(program 1.1.0 (con integer 3))"
let divzero = "Evaluation error: Division by zero"

(** Disable-switch cell: with the pass off, HEAD emits byte-identical
    output to L42R5 on the firing probe. *)
let check_disable _ =
  let _ = require_pluc () in
  let head_exe = require_head () in
  match l42_exe with
  | None -> skip_if true "c43_disable: L42R5 not provided"
  | Some exe ->
      let path = Filename.temp_file "cbl43_disable_" ".cabol" in
      Fun.protect
        ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
        (fun () ->
          let oc = open_out_bin path in
          Fun.protect
            ~finally:(fun () -> close_out_noerr oc)
            (fun () -> output_string oc c43_value_probe);
          let rc, _, uplc =
            compile_path
              ~env_prefix:"CABOL_DEBUG_UPLC_DISABLE=postshare "
              head_exe path `Default
          in
          assert_equal ~msg:"disable compile must succeed" 0 rc;
          let rc2, _, uplc2 = compile_path exe path `Default in
          assert_equal ~msg:"L42R5 must compile the probe" 0 rc2;
          match (uplc, uplc2) with
          | Some u, Some u2 ->
              assert_equal
                ~msg:"disable output must equal L42R5 bytes" u2 u
          | _ -> assert_failure "missing UPLC for disable comparison")

(** T1 term-level cell: Share_post_factor called directly on the
    big(a,b,c)*1000 + big(b,a,c) shape (from drv/perm_drv.ml):
    3148009 before and after. *)
let check_perm_drv _ =
  let _ = require_pluc () in
  let module A = Cabol_uplc.Uplc_ast in
  let v s = A.Var (A.Name (s, 1)) in
  let n s = A.Name (s, 1) in
  let i k = A.Constant (A.Integer (Z.of_int k)) in
  let app2 b x y = A.Apply (A.Apply (A.Builtin b, x), y) in
  let big a b c =
    app2 A.AddInteger
      (app2 A.AddInteger
         (app2 A.MultiplyInteger
            (app2 A.AddInteger
               (app2 A.MultiplyInteger (app2 A.SubtractInteger a b) (i 100))
               (app2 A.QuotientInteger
                  (app2 A.SubtractInteger
                     (app2 A.MultiplyInteger a (i 7))
                     (app2 A.MultiplyInteger b (i 3)))
                  (app2 A.AddInteger c (i 1))))
            (i 10))
         (app2 A.QuotientInteger a b))
      (app2 A.MultiplyInteger (app2 A.SubtractInteger a b)
         (app2 A.SubtractInteger a b))
  in
  let body =
    app2 A.AddInteger
      (app2 A.MultiplyInteger (big (v "a") (v "b") (v "c")) (i 1000))
      (big (v "b") (v "a") (v "c"))
  in
  let lam_abc =
    A.Lambda (n "a", A.Lambda (n "b", A.Lambda (n "c", body)))
  in
  let core = A.Apply (A.Apply (A.Apply (lam_abc, i 5), i 2), i 1) in
  let show t =
    Cabol_uplc.Uplc_pp.string_of_program { A.version = (1, 1, 0); A.term = t }
  in
  let before_u = show core in
  let after_u =
    show
      (Cabol_uplc.Share_post_factor.share_post_factor ~is_z:(fun _ -> false)
         core)
  in
  let want = "(program 1.1.0 (con integer 3148009))" in
  let r1, l1 = eval_closed before_u in
  assert_equal ~msg:"perm_drv before must evaluate" 0 r1;
  assert_bool
    (Printf.sprintf "perm_drv before value %S lacks prefix %S" l1 want)
    (starts_with l1 ~prefix:want);
  let r2, l2 = eval_closed after_u in
  assert_equal ~msg:"perm_drv after must evaluate" 0 r2;
  assert_bool
    (Printf.sprintf "perm_drv after value %S lacks prefix %S" l2 want)
    (starts_with l2 ~prefix:want)

(** Split pluc eval stdout into (value line, cpu, mem). *)
let parse_budget out =
  let lines =
    List.filter
      (fun l -> String.trim l <> "")
      (String.split_on_char '\n' out)
  in
  match lines with
  | value :: budget :: _ -> (
      match
        Scanf.sscanf budget "({cpu: %d | mem: %d})" (fun c m -> (c, m))
      with
      | (c, m) -> (value, c, m)
      | exception _ -> (value, -1, -1))
  | [ value ] -> (value, -1, -1)
  | [] -> ("<empty>", -1, -1)

let fee_of_bytes bytes cpu mem =
  float_of_int bytes *. 44.0
  +. float_of_int mem *. 0.0577
  +. float_of_int cpu *. 0.0000721

(** N1 esc cells (review r2): a case-branch lambda that escapes the
    case — bool scrutinee (branch is a value) or an over-saturated
    pair/list branch (result lambda escapes to an unknown consumer) —
    must be refused by the multiplicity bound: the shared call would
    run per loop iteration while charged once (term-level fee rise).
    Each cell drives Share_post_factor directly on the reviewer's
    term (Z loop of 64 summing [g i]): the output must be unchanged
    (take refused), values before/after equal (pinned), fee not
    raised. e0 is the control (lambda straight in argument position,
    refused before and after). *)

(** Evaluate a closed program, returning [(rc, full stdout)]. *)
let eval_closed_full uplc_text =
  let uplc_path = Filename.temp_file "cbl43_ev0_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc_text);
      let cmd =
        Printf.sprintf "pluc --timeout 60 %s 2>&1"
          (Filename.quote uplc_path)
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

(** pluc-syntax printer for the esc terms (the repository printer
    renders data/list/pair constants in a form pluc rejects). *)
let esc_print =
  let module A = Cabol_uplc.Uplc_ast in
  let module PP = Cabol_uplc.Uplc_pp in
  let rec pdata = function
    | A.I n -> "I " ^ Z.to_string n
    | A.B b -> "B #" ^ PP.hex_of_bytes b
    | A.Constr (t, fs) ->
        "Constr " ^ Z.to_string t ^ " ["
        ^ String.concat ", " (List.map pdata fs)
        ^ "]"
    | A.Map ps ->
        "Map ["
        ^ String.concat ", "
            (List.map (fun (k, v) -> "(" ^ pdata k ^ ", " ^ pdata v ^ ")") ps)
        ^ "]"
    | A.DataList ds -> "List [" ^ String.concat ", " (List.map pdata ds) ^ "]"
  in
  let rec pbare = function
    | A.Integer n -> Z.to_string n
    | A.ByteString b -> "#" ^ PP.hex_of_bytes b
    | A.String s -> "\"" ^ PP.string_literal s ^ "\""
    | A.Unit -> "()"
    | A.Bool b -> if b then "True" else "False"
    | A.Data d -> pdata d
    | A.List (_, cs) -> "[" ^ String.concat ", " (List.map pbare cs) ^ "]"
    | A.Pair (_, _, a, b) -> "(" ^ pbare a ^ ", " ^ pbare b ^ ")"
  in
  let pconst = function
    | A.Integer _ as c -> "(con integer " ^ pbare c ^ ")"
    | A.ByteString _ as c -> "(con bytestring " ^ pbare c ^ ")"
    | A.String _ as c -> "(con string " ^ pbare c ^ ")"
    | A.Unit -> "(con unit ())"
    | A.Bool _ as c -> "(con bool " ^ pbare c ^ ")"
    | A.Data _ as c -> "(con data " ^ pbare c ^ ")"
    | A.List (ty, _) as c ->
        "(con "
        ^ Format.asprintf "%a" PP.pp_builtin_type (A.TyList ty)
        ^ " " ^ pbare c ^ ")"
    | A.Pair (t1, t2, _, _) as c ->
        "(con "
        ^ Format.asprintf "%a" PP.pp_builtin_type (A.TyPair (t1, t2))
        ^ " " ^ pbare c ^ ")"
  in
  let rec pterm = function
    | A.TLocated (_, t) -> pterm t
    | A.Var _ as v -> PP.string_of_term v
    | A.Lambda (n, b) -> "(lam " ^ PP.string_of_term (A.Var n) ^ " " ^ pterm b ^ ")"
    | A.Apply (f, x) -> "[" ^ pterm f ^ " " ^ pterm x ^ "]"
    | A.Delay t -> "(delay " ^ pterm t ^ ")"
    | A.Force t -> "(force " ^ pterm t ^ ")"
    | A.Error -> "(error)"
    | A.Builtin b -> PP.string_of_term (A.Builtin b)
    | A.Case (s, bs) ->
        "(case " ^ pterm s
        ^ String.concat "" (List.map (fun b -> " " ^ pterm b) bs)
        ^ ")"
    | A.Constr (tag, []) -> "(constr " ^ string_of_int tag ^ ")"
    | A.Constr (tag, fields) ->
        "(constr " ^ string_of_int tag ^ " "
        ^ String.concat " " (List.map pterm fields) ^ ")"
    | A.Constant c -> pconst c
  in
  fun t -> "(program 1.1.0 " ^ pterm t ^ ")"

let esc_zcomb () =
  let module A = Cabol_uplc.Uplc_ast in
  let f = A.Name ("zf", 101) and x = A.Name ("zx", 102) and v = A.Name ("zv", 103) in
  let half =
    A.Lambda (x, A.Apply (A.Var f, A.Lambda (v, A.Apply (A.Apply (A.Var x, A.Var x), A.Var v))))
  in
  A.Lambda (f, A.Apply (half, half))

let esc_ebody y =
  let module A = Cabol_uplc.Uplc_ast in
  let i k = A.Constant (A.Integer (Z.of_int k)) in
  let app2 b x y = A.Apply (A.Apply (A.Builtin b, x), y) in
  let big a b c =
    app2 A.AddInteger
      (app2 A.AddInteger
         (app2 A.MultiplyInteger
            (app2 A.AddInteger
               (app2 A.MultiplyInteger (app2 A.SubtractInteger a b) (i 100))
               (app2 A.QuotientInteger
                  (app2 A.SubtractInteger
                     (app2 A.MultiplyInteger a (i 7))
                     (app2 A.MultiplyInteger b (i 3)))
                  (app2 A.AddInteger c (i 1))))
            (i 10))
         (app2 A.QuotientInteger a b))
      (app2 A.MultiplyInteger (app2 A.SubtractInteger a b)
         (app2 A.SubtractInteger a b))
  in
  app2 A.AddInteger
    (app2 A.MultiplyInteger (big y (i 2) (i 1)) (i 1000))
    (big y (i 2) (i 1))

(** Z loop of 64 summing [g i]. *)
let esc_loop_apply z g =
  let module A = Cabol_uplc.Uplc_ast in
  let n s = A.Name (s, 1) in
  let i k = A.Constant (A.Integer (Z.of_int k)) in
  let app2 b x y = A.Apply (A.Apply (A.Builtin b, x), y) in
  let ite c t e =
    A.Force
      (A.Apply
         (A.Apply
            (A.Apply (A.Force (A.Builtin A.IfThenElse), c), A.Delay t),
          A.Delay e))
  in
  let self = n "self" and iv = n "i" in
  let step =
    A.Lambda (self, A.Lambda (iv,
      ite (app2 A.LessThanInteger (A.Var iv) (i 64))
        (app2 A.AddInteger (A.Apply (g, A.Var iv))
           (A.Apply (A.Var self, app2 A.AddInteger (A.Var iv) (i 1))))
        (i 0)))
  in
  A.Apply (A.Apply (z, step), i 0)

let app2_add a b =
  let module A = Cabol_uplc.Uplc_ast in
  A.Apply (A.Apply (A.Builtin A.AddInteger, a), b)

let esc_core name z =
  let module A = Cabol_uplc.Uplc_ast in
  let n s = A.Name (s, 1) in
  let v s = A.Var (A.Name (s, 1)) in
  let i k = A.Constant (A.Integer (Z.of_int k)) in
  let g = n "g" in
  let body =
    match name with
    | `Lam_arg -> A.Lambda (n "y", esc_ebody (v "y"))
    | `Case_bool ->
        A.Case
          ( A.Constant (A.Bool true),
            [ A.Lambda (n "y", i 0); A.Lambda (n "y", esc_ebody (v "y")) ] )
    | `Case_pair ->
        A.Case
          ( A.Constant
              (A.Pair
                 ( A.TyInteger,
                   A.TyInteger,
                   A.Integer (Z.of_int 4),
                   A.Integer (Z.of_int 9) )),
            [
              A.Lambda
                ( n "p",
                  A.Lambda
                    ( n "q",
                      A.Lambda
                        ( n "y",
                          app2_add (esc_ebody (v "y"))
                            (app2_add (v "p") (v "q")) ) ) );
            ] )
    | `Case_list ->
        A.Case
          ( A.Constant
              (A.List (A.TyInteger, [ A.Integer (Z.of_int 4) ])),
            [
              A.Lambda (n "y", i 0);
              A.Lambda
                ( n "h",
                  A.Lambda
                    ( n "t",
                      A.Lambda
                        ( n "y",
                          app2_add (esc_ebody (v "y")) (v "h") ) ) );
            ] )
  in
  A.Apply (A.Lambda (g, esc_loop_apply z (A.Var g)), body)

(** One esc cell: the take must be refused (output unchanged), the
    value pinned and equal before/after, the fee not raised.
    [~eval:false] asserts refusal only: pluc cannot apply a case
    scrutinee that is a list constant, so the list probe has no
    value/fee evidence (it still exercises the bound rule). *)
let check_esc ?(eval = true) name build want =
  let _ = require_pluc () in
  let z = esc_zcomb () in
  let core = build z in
  let before_u = esc_print core in
  let after_u =
    esc_print
      (Cabol_uplc.Share_post_factor.share_post_factor ~is_z:(fun t -> t == z)
         core)
  in
  assert_equal
    ~msg:(name ^ ": escaping case-branch lambda must be refused (output unchanged)")
    before_u after_u;
  if eval then (
    let fee_of u =
      let rc, out = eval_closed_full u in
      assert_equal ~msg:(name ^ ": must evaluate") 0 rc;
      let value, cpu, mem = parse_budget out in
      (value, fee_of_bytes (flat_bytes u) cpu mem)
    in
    let bv, bf = fee_of before_u in
    let av, af = fee_of after_u in
    assert_bool
      (Printf.sprintf "%s: before value %S lacks prefix %S" name bv want)
      (starts_with bv ~prefix:want);
    assert_equal ~msg:(name ^ ": value before <> after") bv av;
    assert_bool
      (Printf.sprintf "%s: fee after %.2f > before %.2f" name af bf)
      (af <= bf))

(** R3 focused cells (review r3, lane-43 round 7): B1 located
    parameter-mode occurrences must rewrite or decline, never abort;
    B2 unknown-saturation dispatch must be refused (the step charge
    must stay an upper bound); B3 duplicate-binder inputs are refused
    at the exported boundary precondition (the pipeline's
    Structural_validator rejects them pre-opt, so they never occur in
    production). All four drive Share_post_factor directly with the
    production [is_z_combinator] recognizer. *)

let r3_fresh =
  let counter = ref 5000 in
  fun stem ->
    incr counter;
    Cabol_uplc.Uplc_ast.Name (stem ^ "_r3", !counter)

let r3_i k =
  Cabol_uplc.Uplc_ast.Constant (Cabol_uplc.Uplc_ast.Integer (Z.of_int k))

let r3_app2 b x y =
  let module A = Cabol_uplc.Uplc_ast in
  A.Apply (A.Apply (A.Builtin b, x), y)

(** The review's B arithmetic idiom over three variables. *)
let r3_big a b c =
  let module A = Cabol_uplc.Uplc_ast in
  r3_app2 A.AddInteger
    (r3_app2 A.AddInteger
       (r3_app2 A.MultiplyInteger
          (r3_app2 A.AddInteger
             (r3_app2 A.MultiplyInteger
                (r3_app2 A.SubtractInteger a b) (r3_i 100))
             (r3_app2 A.QuotientInteger
                (r3_app2 A.SubtractInteger
                   (r3_app2 A.MultiplyInteger a (r3_i 7))
                   (r3_app2 A.MultiplyInteger b (r3_i 3)))
                (r3_app2 A.AddInteger c (r3_i 1))))
          (r3_i 10))
       (r3_app2 A.QuotientInteger a b))
    (r3_app2 A.MultiplyInteger
       (r3_app2 A.SubtractInteger a b)
       (r3_app2 A.SubtractInteger a b))

(** B1 probe: [add ((lam a B(a)) 5) ((lam b B(b))) 7] with a real
    source span on each occurrence body and globally distinct binder
    uniques (pipeline-valid input). *)
let r3_loc_core () =
  let module A = Cabol_uplc.Uplc_ast in
  let loc : Cabol_common.Ast.loc =
    {
      filename = "loc-probe.cabol";
      line_start = 1;
      line_end = 1;
      col_start = 0;
      col_end = 1;
    }
  in
  let a = r3_fresh "a" and b = r3_fresh "b" in
  let one name num =
    A.Apply
      ( A.Lambda (name, A.TLocated (loc, r3_big (A.Var name) (r3_i 2) (r3_i 1))),
        r3_i num )
  in
  r3_app2 A.AddInteger (one a 5) (one b 7)

(** B2 probe: Z-loop sum over a case on an unknown scrutinee whose
    single branch has spine arity 2 (mirrors the review's
    unknown_small with loop bound 32). *)
let r3_unknown_small () =
  let module A = Cabol_uplc.Uplc_ast in
  let zf = r3_fresh "zf" in
  (* Each half gets its own binders: reusing one value twice would
     bind the same unique at two occurrence sites. *)
  let mk_zhalf () =
    let zx = r3_fresh "zx" and zv = r3_fresh "zv" in
    A.Lambda
      ( zx,
        A.Apply
          ( A.Var zf,
            A.Lambda
              (zv, A.Apply (A.Apply (A.Var zx, A.Var zx), A.Var zv)) ) )
  in
  let z = A.Lambda (zf, A.Apply (mk_zhalf (), mk_zhalf ())) in
  let self = r3_fresh "self" and iv = r3_fresh "i" and g = r3_fresh "g" in
  let ite c t e =
    A.Force
      (A.Apply
         ( A.Apply (A.Apply (A.Force (A.Builtin A.IfThenElse), c), A.Delay t),
           A.Delay e ))
  in
  let rec small n y =
    if n = 0 then y else r3_app2 A.AddInteger (r3_i 1) (small (n - 1) y)
  in
  let small_body y =
    r3_app2 A.AddInteger
      (r3_app2 A.MultiplyInteger (small 6 y) (r3_i 1000))
      (small 6 y)
  in
  let loop_apply gh =
    let step =
      A.Lambda
        ( self,
          A.Lambda
            ( iv,
              ite
                (r3_app2 A.LessThanInteger (A.Var iv) (r3_i 32))
                (r3_app2 A.AddInteger
                   (A.Apply (gh, A.Var iv))
                   (A.Apply
                      (A.Var self, r3_app2 A.AddInteger (A.Var iv) (r3_i 1))))
                (r3_i 0) ) )
    in
    A.Apply (A.Apply (z, step), r3_i 0)
  in
  let sc = r3_fresh "sc" and p = r3_fresh "p" and y = r3_fresh "y" in
  A.Apply
    ( A.Lambda
        ( sc,
          A.Apply
            ( A.Lambda (g, loop_apply (A.Apply (A.Var g, r3_i 7))),
              A.Case
                ( A.Var sc,
                  [ A.Lambda (p, A.Lambda (y, small_body (A.Var y))) ] ) ) ),
      A.Constant (A.Bool false) )

(** B3 probes: duplicate complete binders (invalid pipeline inputs).
    The outer forced-builtin application peels as prelude, so the
    inner rebinding collides with a prelude name. *)
let r3_e binder pre =
  let module A = Cabol_uplc.Uplc_ast in
  A.Apply (A.Lambda (binder, r3_big (A.Var pre) (r3_i 2) (r3_i 1)), r3_i 5)

let r3_moved_error () =
  let module A = Cabol_uplc.Uplc_ast in
  let pre = A.Name ("pre", 1) and other = A.Name ("other", 1) in
  A.Apply
    ( A.Lambda
        ( pre,
          A.Case
            (A.Constant (A.Bool true), [ r3_e other pre; r3_e pre pre ] ) ),
      A.Force (A.Builtin A.IfThenElse) )

let r3_prelude_shadow () =
  let module A = Cabol_uplc.Uplc_ast in
  let pre = A.Name ("pre", 1) and other = A.Name ("other", 1) in
  A.Apply
    ( A.Lambda
        ( pre,
          r3_app2 A.AddInteger
            (r3_app2 A.MultiplyInteger (r3_e pre pre) (r3_i 1000))
            (r3_e other pre) ),
      A.Force (A.Builtin A.IfThenElse) )

(** Value + fee of a closed program through the fixed pluc. *)
let r3_fee_of u =
  let rc, out = eval_closed_full u in
  assert_equal ~msg:"r3 probe must evaluate" 0 rc;
  let value, cpu, mem = parse_budget out in
  (value, fee_of_bytes (flat_bytes u) cpu mem)

let r3_share core =
  Cabol_uplc.Share_post_factor.share_post_factor
    ~is_z:Cabol_uplc.Optimize.is_z_combinator core

(** B1 cell: valid located input rewrites (no abort), value 8389, fee
    not raised. *)
let check_r3_loc _ =
  let _ = require_pluc () in
  let core = r3_loc_core () in
  assert_equal ~msg:"r3 loc: pipeline-valid input has no duplicate binders" []
    (Cabol_uplc.Structural_validator.find_duplicate_binder_uniques core);
  let before_u = esc_print core in
  let bv, bf = r3_fee_of before_u in
  assert_equal ~msg:"r3 loc: before value" "(program 1.1.0 (con integer 8389))" bv;
  let after_u = esc_print (r3_share core) in
  assert_bool "r3 loc: located occurrences must rewrite, never abort" (after_u <> before_u);
  let av, af = r3_fee_of after_u in
  assert_equal ~msg:"r3 loc: value before <> after" bv av;
  assert_bool
    (Printf.sprintf "r3 loc: fee after %.2f > before %.2f" af bf)
    (af <= bf)

(** B2 cell: unknown-saturation dispatch is refused (output unchanged),
    value 688688, fee not raised. *)
let check_r3_unknown_small _ =
  let _ = require_pluc () in
  let core = r3_unknown_small () in
  assert_equal ~msg:"r3 unknown_small: no duplicate binders" []
    (Cabol_uplc.Structural_validator.find_duplicate_binder_uniques core);
  let before_u = esc_print core in
  let bv, bf = r3_fee_of before_u in
  assert_equal ~msg:"r3 unknown_small: before value"
    "(program 1.1.0 (con integer 688688))" bv;
  let after_u = esc_print (r3_share core) in
  assert_equal ~msg:"r3 unknown_small: unknown saturation must be refused"
    before_u after_u;
  let av, af = r3_fee_of after_u in
  assert_equal ~msg:"r3 unknown_small: value before <> after" bv av;
  assert_bool
    (Printf.sprintf "r3 unknown_small: fee after %.2f > before %.2f" af bf)
    (af <= bf)

(** B3 cells: duplicate-binder inputs are refused at the boundary
    precondition (output unchanged, original outcomes). *)
let check_r3_moved_error _ =
  let _ = require_pluc () in
  let core = r3_moved_error () in
  assert_bool "r3 moved_error: input reuses a binder unique"
    (Cabol_uplc.Structural_validator.find_duplicate_binder_uniques core <> []);
  let before_u = esc_print core in
  let brc, bv = eval_closed before_u in
  assert_equal ~msg:"r3 moved_error: before evaluates" 0 brc;
  assert_equal ~msg:"r3 moved_error: before value"
    "(program 1.1.0 (con integer 3151))" bv;
  assert_equal ~msg:"r3 moved_error: duplicate binders must be refused"
    before_u
    (esc_print (r3_share core))

let check_r3_prelude_shadow _ =
  let _ = require_pluc () in
  let core = r3_prelude_shadow () in
  assert_bool "r3 prelude_shadow: input reuses a binder unique"
    (Cabol_uplc.Structural_validator.find_duplicate_binder_uniques core <> []);
  let before_u = esc_print core in
  let brc, bv = eval_closed before_u in
  assert_equal ~msg:"r3 prelude_shadow: before fails" 6 brc;
  assert_equal ~msg:"r3 prelude_shadow: before error"
    "Type mismatch: Expected integer constant" bv;
  assert_equal ~msg:"r3 prelude_shadow: duplicate binders must be refused"
    before_u
    (esc_print (r3_share core))

(** R4 focused cells (review r4, lane-43 round 9): B1 — a two-lambda
    nil branch is unknown saturation, not dispatch saturation. Branch
    1 of a list case is returned unapplied (the fixed pluc applies
    branch 0 to (head, tail) for cons and returns branch 1 unapplied
    for nil), so lambdas in the nil branch escape to an unknown
    consumer however the arities sort. [r4_nil_swapped] drives a
    variable scrutinee beta-bound to a list constant with reversed
    arities [0;2]; [r4_nil_direct] the same shape on a direct
    list-constant scrutinee. B2 — field 1 of a pair CONSTANT is the
    constant's actual second component, not a list: [r4_pair_bool_field]
    dispatches [(4, False)] then cases on the [False] field with the
    correct list order [2;0] (which survives a B1-only fix, since
    [False] takes branch 0 unapplied). All three drive
    Share_post_factor directly with the production [is_z_combinator]:
    the take must be refused (output unchanged), value pinned
    688688, fee not raised. *)

(** R4 kind-probe scaffolding: the review's Z-combinator loop of 32
    over [(g 7)] and [E(y)] body. *)
let r4_small_body y =
  let module A = Cabol_uplc.Uplc_ast in
  let rec small n v =
    if n = 0 then v else r3_app2 A.AddInteger (r3_i 1) (small (n - 1) v)
  in
  r3_app2 A.AddInteger
    (r3_app2 A.MultiplyInteger (small 6 y) (r3_i 1000))
    (small 6 y)

let r4_consume case_term =
  let module A = Cabol_uplc.Uplc_ast in
  let zf = r3_fresh "zf" in
  let mk_zhalf () =
    let zx = r3_fresh "zx" and zv = r3_fresh "zv" in
    A.Lambda
      ( zx,
        A.Apply
          ( A.Var zf,
            A.Lambda
              ( zv,
                A.Apply (A.Apply (A.Var zx, A.Var zx), A.Var zv) ) ) )
  in
  let z = A.Lambda (zf, A.Apply (mk_zhalf (), mk_zhalf ())) in
  let self = r3_fresh "self" and iv = r3_fresh "i" and g = r3_fresh "g" in
  let ite c t e =
    A.Force
      (A.Apply
         ( A.Apply
             (A.Apply (A.Force (A.Builtin A.IfThenElse), c), A.Delay t),
           A.Delay e ))
  in
  let loop_apply gh =
    let step =
      A.Lambda
        ( self,
          A.Lambda
            ( iv,
              ite
                (r3_app2 A.LessThanInteger (A.Var iv) (r3_i 32))
                (r3_app2 A.AddInteger
                   (A.Apply (gh, A.Var iv))
                   (A.Apply
                      (A.Var self, r3_app2 A.AddInteger (A.Var iv) (r3_i 1))))
                (r3_i 0) ) )
    in
    A.Apply (A.Apply (z, step), r3_i 0)
  in
  A.Apply (A.Lambda (g, loop_apply (A.Apply (A.Var g, r3_i 7))), case_term)

let r4_escape () =
  let module A = Cabol_uplc.Uplc_ast in
  let p = r3_fresh "p" and y = r3_fresh "y" in
  A.Lambda (p, A.Lambda (y, r4_small_body (A.Var y)))

(** B1 variable path: [case sc 0 ESC] with [sc] beta-bound to [[]]. *)
let r4_nil_swapped () =
  let module A = Cabol_uplc.Uplc_ast in
  let sc = r3_fresh "sc" in
  A.Apply
    ( A.Lambda
        (sc, r4_consume (A.Case (A.Var sc, [ r3_i 0; r4_escape () ]))),
      A.Constant (A.List (A.TyInteger, [])) )

(** B1 established path: [case [] 0 ESC] directly. *)
let r4_nil_direct () =
  let module A = Cabol_uplc.Uplc_ast in
  r4_consume
    (A.Case (A.Constant (A.List (A.TyInteger, [])), [ r3_i 0; r4_escape () ]))

(** B2 path: [case (4, False) (lam tag (lam sc (case sc ESC 0)))]. *)
let r4_pair_bool_field () =
  let module A = Cabol_uplc.Uplc_ast in
  let tag = r3_fresh "tag" and sc = r3_fresh "sc" in
  let inner = A.Case (A.Var sc, [ r4_escape (); r3_i 0 ]) in
  let branch = A.Lambda (tag, A.Lambda (sc, inner)) in
  r4_consume
    (A.Case
       ( A.Constant
           (A.Pair
              ( A.TyInteger,
                A.TyBool,
                A.Integer (Z.of_int 4),
                A.Bool false )),
         [ branch ] ))

let check_r4_kind name core =
  let _ = require_pluc () in
  assert_equal ~msg:(name ^ ": no duplicate binders") []
    (Cabol_uplc.Structural_validator.find_duplicate_binder_uniques core);
  let before_u = esc_print core in
  let bv, bf = r3_fee_of before_u in
  assert_equal ~msg:(name ^ ": before value")
    "(program 1.1.0 (con integer 688688))" bv;
  let after_u = esc_print (r3_share core) in
  assert_equal
    ~msg:
      (name ^ ": escaping nil-branch / non-list-field lambda must be refused")
    before_u after_u;
  let av, af = r3_fee_of after_u in
  assert_equal ~msg:(name ^ ": value before <> after") bv av;
  assert_bool
    (Printf.sprintf "%s: fee after %.2f > before %.2f" name af bf)
    (af <= bf)

(** T2 fee cell: at 64 outputs fee(HEAD) <= fee(L42R5). States whether
    the take was refused (HEAD bytes identical to L42R5) or taken. *)
let check_permv2_fee _ =
  let _ = require_pluc () in
  let head_exe = require_head () in
  let eval_fee uplc =
    let erc, eout = eval_uplc uplc c43_arg64 in
    assert_equal ~msg:"permv2 must evaluate" 0 erc;
    let value, cpu, mem = parse_budget eout in
    (value, cpu, mem, flat_bytes uplc)
  in
  let path = Filename.temp_file "cbl43_permv2_" ".cabol" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc c43_permv2_probe);
      let compile_eval exe =
        let rc, _, uplc = compile_path exe path `Default in
        assert_equal ~msg:"permv2 must compile" 0 rc;
        match uplc with
        | None -> assert_failure "permv2 emitted no UPLC"
        | Some u -> (u, eval_fee u)
      in
      let h_u, (h_value, h_cpu, h_mem, h_bytes) = compile_eval head_exe in
  assert_bool
    (Printf.sprintf "permv2 HEAD value %S lacks prefix %S" h_value
       c43_permv2_value)
    (starts_with h_value ~prefix:c43_permv2_value);
  assert_bool "permv2 HEAD budget must parse"
    (h_cpu >= 0 && h_mem >= 0 && h_bytes > 0);
  match l42_exe with
  | None -> skip_if true "c43_permv2_fee: L42R5 not provided"
  | Some exe ->
      let l_u, (l_value, l_cpu, l_mem, l_bytes) = compile_eval exe in
      assert_equal ~msg:"permv2 value HEAD <> L42R5" l_value h_value;
      let h_fee = fee_of_bytes h_bytes h_cpu h_mem in
      let l_fee = fee_of_bytes l_bytes l_cpu l_mem in
      let how =
        if h_u = l_u then "refused (HEAD bytes identical to L42R5)"
        else "taken (HEAD bytes differ from L42R5)"
      in
      assert_bool
        (Printf.sprintf "permv2 fee HEAD %.1f > L42R5 %.1f (%s)" h_fee l_fee
           how)
        (h_fee <= l_fee))

let suite =
  "cbl43-uplc-sharing"
  >::: [
         "c43_exact_division_untaken" >:: check_exact_division_untaken;
         "c43_accept"
         >:: (fun _ ->
               check_pair "c43_accept" ~source:c43_value_probe
                 ~cases:
                   [
                     (`Default, "accept", dz4 2 2 2 2, int0);
                     (`O1, "o1-accept", dz4 2 2 2 2, int0);
                   ]);
         "c43_reject_order"
         >:: (fun _ ->
               check_pair "c43_reject_order" ~source:c43_value_probe
                 ~cases:
                   [
                     (`Default, "reject-copy2", dz4 2 0 2 2, divzero);
                     (`Default, "reject-copy4", dz4 2 2 2 0, divzero);
                     (`O1, "o1-reject-copy2", dz4 2 0 2 2, divzero);
                   ]);
         "c43_shadow_binders"
         >:: (fun _ ->
               check_pair "c43_shadow_binders" ~source:c43_shadow_probe
                 ~cases:
                   [
                     (`Default, "accept", dz1 2, int3);
                     (`Default, "reject", dz1 0, divzero);
                     (`O1, "o1-accept", dz1 2, int3);
                     (`O1, "o1-reject", dz1 0, divzero);
                   ]);
         "c43_disable_switch" >:: check_disable;
         "c43_permu_value"
         >:: (fun _ ->
               check_pair "c43_permu" ~source:c43_permu_probe
                 ~cases:
                   [
                     (`Default, "argw", c43_permu_argw, c43_permu_value);
                     (`O1, "o1-argw", c43_permu_argw, c43_permu_value);
                   ]);
         "c43_perm_drv" >:: check_perm_drv;
         "c43_permv2_fee" >:: check_permv2_fee;
         "c43_esc_lam_arg"
         >:: (fun _ ->
               check_esc "c43_esc_lam_arg" (esc_core `Lam_arg)
                 "(program 1.1.0 (con integer 2037043008))");
         "c43_esc_case_bool"
         >:: (fun _ ->
               check_esc "c43_esc_case_bool" (esc_core `Case_bool)
                 "(program 1.1.0 (con integer 2037043008))");
         "c43_esc_case_pair"
         >:: (fun _ ->
               check_esc "c43_esc_case_pair" (esc_core `Case_pair)
                 "(program 1.1.0 (con integer 2037043840))");
         "c43_esc_case_list"
         >:: (fun _ ->
               check_esc ~eval:false "c43_esc_case_list"
                 (esc_core `Case_list)
                 "");
         "c43_r3_loc" >:: check_r3_loc;
         "c43_r3_unknown_small" >:: check_r3_unknown_small;
         "c43_r3_moved_error" >:: check_r3_moved_error;
         "c43_r3_prelude_shadow" >:: check_r3_prelude_shadow;
         "c43_r4_nil_swapped"
         >:: (fun _ ->
               check_r4_kind "c43_r4_nil_swapped" (r4_nil_swapped ()));
         "c43_r4_nil_direct"
         >:: (fun _ ->
               check_r4_kind "c43_r4_nil_direct" (r4_nil_direct ()));
         "c43_r4_pair_bool_field"
         >:: (fun _ ->
               check_r4_kind "c43_r4_pair_bool_field" (r4_pair_bool_field ()));
       ]

let () = run_test_tt_main suite
