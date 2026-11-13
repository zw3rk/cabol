(* Named types that are not declared bounded sets must not be classified as
   set constants at the surface bridge. Action types and unknown/future
   nominal names refuse with exactly one located PASC-P5-E004 on the named
   type token — no SURFACE_OK and no pretty rewrite-as-scalar. Public
   compile pins the same code/message/span with artifacts=None. *)

open OUnit2

module B = Cabol_pascard.Surface_bridge
module S = Cabol_pascard.Surface_ast
module V2 = Cabol_pascard.Canonical_v2

let pkh28_hex = "41" ^ String.make 54 '0'

(** Fixed [const c: <Type>] prefix; type token starts at column 10. *)
let const_type_prefix = "const c: "

let type_token_columns type_name =
  let col_start = String.length const_type_prefix + 1 in
  let col_end = col_start + String.length type_name in
  (col_start, col_end)

let expected_message type_name =
  Printf.sprintf
    "constant type %s is not PaymentKeyHash or a declared bounded set"
    type_name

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

let assert_bridge_e004 ~label ~type_name ~line err =
  let col_start, col_end = type_token_columns type_name in
  let expected_msg = expected_message type_name in
  match err with
  | B.Parse_error { message; _ } ->
      assert_failure
        (label ^ ": expected Diagnostics, got Parse_error: " ^ message)
  | B.Diagnostics [] -> assert_failure (label ^ ": empty Diagnostics")
  | B.Diagnostics (diag :: rest) ->
      assert_equal ~msg:(label ^ ": exactly one diagnostic") 0
        (List.length rest);
      assert_equal ~msg:(label ^ ": bridge code") "PASC-P5-E004" diag.S.code;
      assert_equal ~msg:(label ^ ": bridge message") expected_msg
        diag.S.message;
      let p = diag.S.primary in
      assert_equal ~msg:(label ^ ": bridge start line") line
        p.S.start_pos.S.line;
      assert_equal ~msg:(label ^ ": bridge end line") line p.S.end_pos.S.line;
      assert_equal ~msg:(label ^ ": bridge start column") col_start
        p.S.start_pos.S.column;
      assert_equal ~msg:(label ^ ": bridge end column") col_end
        p.S.end_pos.S.column

let assert_compile_e004 ~label ~type_name ~line src =
  let col_start, col_end = type_token_columns type_name in
  let expected_msg = expected_message type_name in
  let out =
    try Cabol_pascard.Pascard.compile_source src
    with exn ->
      assert_failure
        (label ^ ": unexpected exception " ^ Printexc.to_string exn)
  in
  assert_equal ~msg:(label ^ ": artifacts=None") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one compile error") 1
    (List.length errors);
  let diag = List.hd errors in
  assert_equal ~msg:(label ^ ": compile code") "PASC-P5-E004"
    diag.Cabol_backend.Diagnostic.code;
  assert_equal ~msg:(label ^ ": compile message") expected_msg
    diag.Cabol_backend.Diagnostic.message;
  match diag.Cabol_backend.Diagnostic.primary with
  | None -> assert_failure (label ^ ": missing primary span")
  | Some loc ->
      assert_equal ~msg:(label ^ ": compile start line") line
        loc.Cabol_backend.Diagnostic.line_start;
      assert_equal ~msg:(label ^ ": compile end line") line
        loc.Cabol_backend.Diagnostic.line_end;
      assert_equal ~msg:(label ^ ": compile start column") col_start
        loc.Cabol_backend.Diagnostic.col_start;
      assert_equal ~msg:(label ^ ": compile end column") col_end
        loc.Cabol_backend.Diagnostic.col_end

let assert_named_not_set_refusal ~label ~filename ~type_name ~line src =
  (match B.of_v2_string ~filename src with
  | Ok program ->
      let pretty = V2.pretty program in
      assert_failure
        (Printf.sprintf
           "%s: SURFACE_OK (named non-set must refuse at bridge); pretty=%S"
           label pretty)
  | Error err -> assert_bridge_e004 ~label ~type_name ~line err);
  assert_compile_e004 ~label ~type_name ~line src

let test_action_type_not_bounded_set _ =
  assert_named_not_set_refusal ~label:"RecoveryAction as set"
    ~filename:"named-not-set-action.pascard" ~type_name:"RecoveryAction"
    ~line:4 action_typed_as_set_source

let test_unknown_named_not_bounded_set _ =
  assert_named_not_set_refusal ~label:"FutureNominal as set"
    ~filename:"named-not-set-unknown.pascard" ~type_name:"FutureNominal"
    ~line:3 unknown_named_as_set_source

let suite =
  "pascard-named-not-set"
  >::: [
         "action type cannot be set constant" >:: test_action_type_not_bounded_set;
         "unknown named type cannot be set constant"
         >:: test_unknown_named_not_bounded_set;
       ]

let () = run_test_tt_main suite
