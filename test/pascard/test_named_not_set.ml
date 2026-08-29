(* Named types that are not declared bounded sets must not be classified as
   set constants at the surface bridge. Action types and unknown/future
   nominal names refuse with one located diagnostic — no SURFACE_OK and no
   pretty rewrite-as-scalar. Compile stays artifact-free with the same
   stable refusal family. *)

open OUnit2

module B = Cabol_pascard.Surface_bridge
module S = Cabol_pascard.Surface_ast
module V2 = Cabol_pascard.Canonical_v2

let pkh28_hex = "41" ^ String.make 54 '0'

let action_typed_as_set_source =
  Printf.sprintf
    {|program NamedNotSet;
params Context
type RecoveryAction = (Claim, Cancel);
const c: RecoveryAction = set("%s");
begin
  accept
end.|}
    pkh28_hex

let unknown_named_as_set_source =
  Printf.sprintf
    {|program UnknownNamedNotSet;
params Context
const c: FutureNominal = set("%s");
begin
  accept
end.|}
    pkh28_hex

let assert_one_stable_diag ~label = function
  | B.Parse_error { message; _ } ->
      assert_failure (label ^ ": expected Diagnostics, got Parse_error: " ^ message)
  | B.Diagnostics [] -> assert_failure (label ^ ": empty Diagnostics")
  | B.Diagnostics (diag :: rest) ->
      assert_equal ~msg:(label ^ ": exactly one diagnostic") 0 (List.length rest);
      assert_bool (label ^ ": stable refusal code")
        (diag.S.code = "PASC-P5-E004" || diag.S.code = "PASC-P5-E010");
      assert_bool (label ^ ": located on a real line")
        (diag.S.primary.S.start_pos.S.line >= 1);
      diag

let assert_named_not_set_refusal ~label ~filename src =
  (match B.of_v2_string ~filename src with
  | Ok program ->
      let pretty = V2.pretty program in
      assert_failure
        (Printf.sprintf
           "%s: SURFACE_OK (named non-set must refuse at bridge); pretty=%S"
           label pretty)
  | Error err -> ignore (assert_one_stable_diag ~label err));
  let out =
    try Cabol_pascard.Pascard.compile_source src
    with exn ->
      assert_failure
        (label ^ ": unexpected exception " ^ Printexc.to_string exn)
  in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_bool (label ^ ": at least one compile error") (errors <> []);
  assert_equal ~msg:(label ^ ": exactly one compile error") 1
    (List.length errors);
  let diag = List.hd errors in
  assert_bool (label ^ ": compile stable refusal code")
    (diag.Cabol_backend.Diagnostic.code = "PASC-P5-E004"
    || diag.Cabol_backend.Diagnostic.code = "PASC-P5-E010");
  match diag.Cabol_backend.Diagnostic.primary with
  | None -> assert_failure (label ^ ": missing primary span")
  | Some loc ->
      assert_bool (label ^ ": compile located on a real line")
        (loc.Cabol_backend.Diagnostic.line_start >= 1)

let test_action_type_not_bounded_set _ =
  assert_named_not_set_refusal ~label:"RecoveryAction as set"
    ~filename:"named-not-set-action.pascard" action_typed_as_set_source

let test_unknown_named_not_bounded_set _ =
  assert_named_not_set_refusal ~label:"FutureNominal as set"
    ~filename:"named-not-set-unknown.pascard" unknown_named_as_set_source

let suite =
  "pascard-named-not-set"
  >::: [
         "action type cannot be set constant" >:: test_action_type_not_bounded_set;
         "unknown named type cannot be set constant"
         >:: test_unknown_named_not_bounded_set;
       ]

let () = run_test_tt_main suite
