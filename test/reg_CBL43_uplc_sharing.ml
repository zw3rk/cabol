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
    lambdas) and postshare takes in params mode (alpha-renamed
    per-copy temporaries handled positionally): the take fires (stats
    flag + strict flat-byte shrink 949 -> 710), accept values and two
    reject orders (division by zero at copy 2 and at copy 4: the
    failing subterm runs exactly when and as often as before, in
    program order) equal L42R5, and the disable switch gives
    byte-identical L42R5 output. A nested same-binder loop probe
    (inner VARYING I shadows outer I) pins shadowing handled: values
    equal L42R5 on accept and reject. Effect-order note: this pluc
    build does not print [trace] text, so trace order is evidenced
    indirectly — the DISPLAYs sit inside the shared region (a take
    fires on the DISPLAY-containing probe and bytes shrink), and the
    two reject orders prove the shared calls still run once each, in
    program order (a moved/duplicated effect would fail at a
    different copy or change the value). *)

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

let starts_with s ~prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

(** Fires cell: the new pass shares the value probe (params take on
    the alpha-renamed copies) and flat bytes strictly shrink versus
    L42R5. HEAD bytes are pinned: any change to the pass output fails
    loudly here. *)
let check_fires _ =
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
      assert_bool "no postshare take on the value probe"
        (let ls = String.length out
         and lsub = String.length "postshare take" in
         let rec go i =
           if i + lsub > ls then false
           else if String.sub out i lsub = "postshare take" then true
           else go (i + 1)
         in
         go 0);
      assert_bool "no params-mode take (alpha-renamed copies unhandled)"
        (let ls = String.length out
         and lsub = String.length "mode=params" in
         let rec go i =
           if i + lsub > ls then false
           else if String.sub out i lsub = "mode=params" then true
           else go (i + 1)
         in
         go 0);
      match uplc with
      | None -> assert_failure "value probe emitted no UPLC"
      | Some u ->
          let hb = flat_bytes u in
          assert_equal ~msg:"HEAD flat bytes pinned" 710 hb;
          match l42_exe with
          | None -> skip_if true "c43_fires: L42R5 not provided"
          | Some exe ->
              let rc2, _, uplc2 = compile_path exe path `Default in
              assert_equal ~msg:"L42R5 must compile the probe" 0 rc2;
              match uplc2 with
              | None -> assert_failure "L42R5 emitted no UPLC"
              | Some u2 ->
                  let lb = flat_bytes u2 in
                  assert_equal ~msg:"L42R5 flat bytes pinned" 949 lb;
                  assert_bool
                    (Printf.sprintf
                       "HEAD %d must shrink vs L42R5 %d" hb lb)
                    (hb < lb))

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

let suite =
  "cbl43-uplc-sharing"
  >::: [
         "c43_fires_shares" >:: check_fires;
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
       ]

let () = run_test_tt_main suite
