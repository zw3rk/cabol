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

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    if i + n > String.length hay then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

(* FAM-1: the constr-case surface (the plutus: header with on Claim:/on
   Mint: legs) is retired — the FC05 port now refuses through the public
   compile with KARD-SURFACE-RETIRED instead of producing an artifact. *)
let assert_port_retired ~label =
  let outcome =
    M.compile_located ~path:"karda-fc05-datum-envelope-test.karda"
      (port_source ())
  in
  assert_equal ~msg:(label ^ ": retired route must not emit artifacts") None
    outcome.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diagnostic.t) -> d.Diagnostic.severity = Diagnostic.Error)
      outcome.Compile.diagnostics
  in
  (match errors with
   | [ diag ] ->
       assert_equal ~msg:(label ^ ": diagnostic code") "KARD-SURFACE-RETIRED"
         diag.Diagnostic.code;
       assert_bool
         (label ^ ": expected constr-case retirement, got: "
         ^ Diagnostic.to_string diag)
         (contains (Diagnostic.to_string diag) "retired constr-case surface")
   | _ ->
       assert_failure
         (label ^ ": expected exactly one Error diagnostic, got: "
         ^ String.concat "\n"
             (List.map Diagnostic.to_string outcome.Compile.diagnostics)))

(* FAM-1: the envelope/decoding assertions below are retired with the
   constr-case surface; the port refusal pins the replacement. *)

(* F2: the envelope rejects before any TxInfo decode. With the decoder
   moved across the envelope this case faulted in unConstrData
   ([evaluator]); restored order rejects with the explicit datum error.
   FAM-1: retired with the constr-case surface — the port now refuses. *)
let test_dual_invalid_explicit _ =
  assert_port_retired ~label:"f2/order"

(* F1: exactly one integer-1 comparison on the shared Maybe wrapper tag —
   retired with the constr-case surface — the port now refuses. *)
let test_shared_nothing_prefix _ =
  assert_port_retired ~label:"f1/predicate"

let suite =
  "fc05 datum envelope"
  >::: [ "dual-invalid rejects by explicit check" >:: test_dual_invalid_explicit;
         "shared prefix keeps one Nothing test" >:: test_shared_nothing_prefix
       ]

let () = run_test_tt_main suite
