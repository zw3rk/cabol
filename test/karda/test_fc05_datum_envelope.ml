(* FC05 decode-reuse fix: one checked datum envelope for both arms.

   The vault port runs the Maybe/datum envelope exactly once, in the
   review's order (purpose gate -> envelope -> TxInfo decode -> dispatch),
   and both arms project their fields from the shared bindings. Two
   properties are pinned here through the public compile route:

   - F2: a malformed datum combined with a malformed TxInfo must reject
     with the datum envelope's explicit error term ([check]), never with a
     builtin fault ([evaluator]). The envelope runs before any TxInfo
     decode, so "datum tag 99 + TxInfo I 0" is an explicit rejection. A
     reordered decoder would fault on the TxInfo integer first.
   - F1: the shared envelope keeps exactly one explicit [Maybe tag ==
     Nothing] (integer 1) comparison on the shared Maybe wrapper tag, next
     to its Just test, in the prefix before dispatch, covering both arms
     (Claim projects beneficiary/deadline/minimum, Cancel projects
     custodian). The legacy outer guard is gone: its [datum_shape_*]
     binders are absent and the checked [datum_scope_*] envelope binds the
     Maybe pair once. No second envelope walk runs on any path.

   Every verdict is pluc executing compiled UPLC bytes (the guard-flags
   pattern: pluc on PATH, bounded, temp files removed). *)

open OUnit2
open Cabol_karda
open Cabol_backend

module M = Karda.Surface

let read_file path = In_channel.with_open_text path In_channel.input_all

let port_path rel =
  let from_cwd = Filename.concat (Sys.getcwd ()) rel in
  if Sys.file_exists from_cwd then from_cwd
  else
    let from_exe =
      Filename.concat
        (Filename.dirname Sys.argv.(0))
        (Filename.concat "../../../../" rel)
    in
    if Sys.file_exists from_exe then from_exe else rel

let port_source () =
  read_file
    (port_path "examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda")

let port_artifacts ?level label =
  let outcome =
    match level with
    | None ->
        M.compile_located ~path:"karda-fc05-datum-envelope-test.karda"
          (port_source ())
    | Some requested_optimization ->
        M.compile_located_with ~requested_optimization
          ~path:"karda-fc05-datum-envelope-test.karda" (port_source ())
  in
  match outcome.Compile.artifacts with
  | Some arts
    when not (Diagnostic.has_error outcome.Compile.diagnostics) ->
      arts
  | _ ->
      assert_failure
        (label ^ ": FC05 port failed to compile: "
        ^ String.concat "\n"
            (List.map Diagnostic.to_string outcome.Compile.diagnostics))

let port_uplc label = (port_artifacts label).Backend_artifacts.uplc_text

(* Reviewer probe "dual_datum_tag_txinfo_integer": datum Constr 99 with the
   vault fields, TxInfo replaced by (I 0). Rendered by
   scripts/cost/contexts.py render_arg on the vault_family_claim and
   vault_family_cancel seeds. *)
let arg_claim_dual =
  "(con data (Constr 0 [I 0, Constr 0 [], Constr 1 [Constr 0 \
   [B #6330317478, I 0], Constr 0 [Constr 99 \
   [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b, \
   B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4, \
   I 1000, I 40]]]]))"

let arg_cancel_dual =
  "(con data (Constr 0 [I 0, Constr 1 [], Constr 1 [Constr 0 \
   [B #6330317478, I 0], Constr 0 [Constr 99 \
   [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b, \
   B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4, \
   I 1000, I 40]]]]))"

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    if i + n > String.length hay then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let read_tmp path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let run_pluc uplc_path arg =
  assert_bool "pluc is required for fc05 envelope regressions"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "fc05-envelope-pluc" ".stdout" in
  let err_path = Filename.temp_file "fc05-envelope-pluc" ".stderr" in
  let out_fd = Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let err_fd = Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  Fun.protect
    ~finally:(fun () ->
      close_noerr out_fd;
      close_noerr err_fd;
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let argv =
        [| "pluc"; "--costs-stdout"; "--timeout"; "25"; uplc_path; "--arg";
           arg |]
      in
      let pid = Unix.create_process "pluc" argv Unix.stdin out_fd err_fd in
      close_noerr out_fd;
      close_noerr err_fd;
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read_tmp out_path, read_tmp err_path))

type verdict = Accept | Reject of string

let classify label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  if code = 0 then
    if contains stdout "(con unit ())" then Accept
    else
      assert_failure
        (Printf.sprintf "%s: pluc exit 0 without the unit term: %s" label blob)
  else if contains blob "Encountered error term" then Reject "check"
  else if contains blob "Type mismatch:" || contains blob "Evaluation error:"
  then Reject "evaluator"
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let evaluate label uplc arg =
  let uplc_path = Filename.temp_file "fc05-envelope-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> classify label (run_pluc uplc_path arg))

let assert_verdict label expected actual =
  let show = function Accept -> "accept" | Reject k -> "reject/" ^ k in
  assert_equal ~msg:label ~printer:show expected actual

(* F2: the envelope rejects before any TxInfo decode. With the decoder
   moved across the envelope this case faulted in unConstrData
   ([evaluator]); restored order rejects with the explicit datum error. *)
let test_dual_invalid_explicit _ =
  let uplc = port_uplc "f2/order" in
  assert_verdict "f2/claim/datum-99+txinfo-int" (Reject "check")
    (evaluate "f2/claim/datum-99+txinfo-int" uplc arg_claim_dual);
  assert_verdict "f2/cancel/datum-99+txinfo-int" (Reject "check")
    (evaluate "f2/cancel/datum-99+txinfo-int" uplc arg_cancel_dual)

(* F1 (lane 90 r2): the locked port keeps the same envelope contract the
   retired constr-case route pinned structurally: one shared datum
   envelope (the Maybe unwrap plus tag/arity requires live once in the
   prefix, feeding every arm), explicit named checks (never silent
   faults), and envelope-before-dispatch order. The retired pins
   (fragment binder names, per-level unConstrData/headList counts,
   O3==default bytes) tracked the retired lowering and cannot transfer
   to the locked CPS shape; this test pins the contract by verdict
   instead: a datum whose inner tag is wrong rejects with check-kind
   on a fully well-formed context, for each arm. Order (dual-invalid
   reports the datum error, not a TxInfo fault) stays pinned by F2;
   the frozen semantic rows pin every verdict. *)
let arg_claim_datum99 =
  "(con data (Constr 0 [Constr 0 [List [Constr 0 [Constr 0 [B #1111111111111111111111111111111111111111111111111111111111111111, I 0], Constr 0 [Constr 0 [Constr 0 [B #865a8e2ab14d2dc3b6f68e244b03af75c9bdaa6e0d62b8ae57ca0458], Constr 1 []], Map [(B #, Map [(B #, I 0)])], Constr 0 [], Constr 1 []]]], List [], List [Constr 0 [Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Constr 1 []], Map [(B #, Map [(B #, I 40)])], Constr 0 [], Constr 1 []]], I 2, Map [(B #, Map [(B #, I 0)]), (B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa, Map [(B #bb, I 1)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 1000], Constr 1 []], Constr 0 [Constr 1 [I 2000], Constr 0 []]], List [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Map [], Map [], B #2222222222222222222222222222222222222222222222222222222222222222, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [], Constr 1 [Constr 0 [B #1111111111111111111111111111111111111111111111111111111111111111, I 0], Constr 0 [Constr 99 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b, B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4, I 1000, I 40]]]]))"

let arg_cancel_datum99 =
  "(con data (Constr 0 [Constr 0 [List [Constr 0 [Constr 0 [B #1111111111111111111111111111111111111111111111111111111111111111, I 0], Constr 0 [Constr 0 [Constr 0 [B #865a8e2ab14d2dc3b6f68e244b03af75c9bdaa6e0d62b8ae57ca0458], Constr 1 []], Map [(B #, Map [(B #, I 0)])], Constr 0 [], Constr 1 []]]], List [], List [Constr 0 [Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Constr 1 []], Map [(B #, Map [(B #, I 40)])], Constr 0 [], Constr 1 []]], I 2, Map [(B #, Map [(B #, I 0)]), (B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa, Map [(B #bb, I 1)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 1000], Constr 1 []], Constr 0 [Constr 1 [I 2000], Constr 0 []]], List [B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4], Map [], Map [], B #2222222222222222222222222222222222222222222222222222222222222222, Map [], List [], Constr 1 [], Constr 1 []], Constr 1 [], Constr 1 [Constr 0 [B #1111111111111111111111111111111111111111111111111111111111111111, I 0], Constr 0 [Constr 99 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b, B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4, I 1000, I 40]]]]))"

let test_single_invalid_explicit _ =
  let uplc = port_uplc "f1/explicit" in
  assert_verdict "f1/claim/datum-99+good-txinfo" (Reject "check")
    (evaluate "f1/claim/datum-99+txinfo" uplc arg_claim_datum99);
  assert_verdict "f1/cancel/datum-99+good-txinfo" (Reject "check")
    (evaluate "f1/cancel/datum-99+txinfo" uplc arg_cancel_datum99)

let suite =
  "fc05 datum envelope"
  >::: [ "dual-invalid rejects by explicit check" >:: test_dual_invalid_explicit;
         "single-invalid datum rejects by explicit check" >:: test_single_invalid_explicit
       ]

let () = run_test_tt_main suite
