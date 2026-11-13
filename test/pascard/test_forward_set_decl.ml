(* FAM-1/LD-P2: the [set of] surface is retired. A Named set const may
   still appear before its [type … = set of …] header at the surface
   bridge (Action / unknown Named set(...) refuse there with exact
   PASC-P5-E004), but the product route retires every [set of] source
   with PASC-SURFACE-RETIRED. The forward threshold shape is the enrolled
   locked FC03 port: explicit typed consts combined with boolean logic. *)

open OUnit2

module B = Cabol_pascard.Surface_bridge
module S = Cabol_pascard.Surface_ast
module V2 = Cabol_pascard.Canonical_v2

let pkh28_hex = "41" ^ String.make 54 '0'
let pkh_a = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let pkh_b = "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
let pkh_c = "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"

let forward_set_source =
  Printf.sprintf
    {|program ForwardAuthorizerSet;
params Context
const Authorizers: AuthorizerSet = set("%s", "%s", "%s");
type AuthorizerSet = set of PaymentKeyHash max 3;
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;
  accept
end.|}
    pkh_a pkh_b pkh_c

let forward_action_as_set_source =
  Printf.sprintf
    {|program ForwardActionNotSet;
params Context
const c: RecoveryAction = set("%s");
type RecoveryAction = (Claim, Cancel);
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

let resolve_repo_path rel =
  let from_cwd = Filename.concat (Sys.getcwd ()) rel in
  if Sys.file_exists from_cwd then from_cwd
  else
    Filename.concat
      (Filename.dirname Sys.argv.(0))
      (Filename.concat "../../../../" rel)

let fc03_locked_port =
  "examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard"

let retire_code = "PASC-SURFACE-RETIRED"

let assert_compile_retired ~label src =
  let out =
    try Cabol_pascard.Pascard.compile_source src
    with exn ->
      assert_failure
        (label ^ ": unexpected exception " ^ Printexc.to_string exn)
  in
  assert_equal ~msg:(label ^ ": retired artifacts=None") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one retire error") 1
    (List.length errors);
  let diag = List.hd errors in
  assert_equal ~msg:(label ^ ": retire code") retire_code
    diag.Cabol_backend.Diagnostic.code;
  (match diag.Cabol_backend.Diagnostic.primary with
  | None -> assert_failure (label ^ ": retire diagnostic has no span")
  | Some loc ->
      assert_equal ~msg:(label ^ ": retire start line") 1
        loc.Cabol_backend.Diagnostic.line_start;
      assert_equal ~msg:(label ^ ": retire start column") 1
        loc.Cabol_backend.Diagnostic.col_start)

let assert_locked_threshold_compiles ~label =
  let out =
    try Cabol_pascard.Pascard.compile_file (resolve_repo_path fc03_locked_port)
    with exn ->
      assert_failure
        (label ^ ": unexpected exception " ^ Printexc.to_string exn)
  in
  assert_bool (label ^ ": locked threshold has no error")
    (not
       (Cabol_backend.Diagnostic.has_error out.Cabol_backend.Compile.diagnostics));
  match out.Cabol_backend.Compile.artifacts with
  | None -> assert_failure (label ^ ": locked threshold expected artifacts")
  | Some _ -> ()

let const_c_type_prefix = "const c: "

let type_token_columns ~prefix type_name =
  let col_start = String.length prefix + 1 in
  let col_end = col_start + String.length type_name in
  (col_start, col_end)

let expected_e004_message type_name =
  Printf.sprintf
    "constant type %s is not PaymentKeyHash or a declared bounded set"
    type_name

let assert_bridge_e004 ~label ~prefix ~type_name ~line err =
  let col_start, col_end = type_token_columns ~prefix type_name in
  let expected_msg = expected_e004_message type_name in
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



let contains_substring hay needle =
  try
    ignore (Str.search_forward (Str.regexp_string needle) hay 0);
    true
  with Not_found -> false

let test_forward_set_parse_pretty_resolve_compile _ =
  let filename = "forward-authorizer-set.pascard" in
  (match B.of_v2_bridged ~filename forward_set_source with
  | Error err ->
      assert_failure
        ("forward set bridge: " ^ B.error_to_string err)
  | Ok bridged ->
      assert_equal ~msg:"one set decl" 1 (List.length bridged.B.program.S.sets);
      assert_equal ~msg:"one set const" 1
        (List.length bridged.B.program.S.constants);
      (match bridged.B.set_expr_spans with
      | [ (name, span) ] ->
          assert_equal ~msg:"sidecar const name" "Authorizers" name;
          assert_equal ~msg:"sidecar set(...) start line" 3
            span.S.start_pos.S.line;
          assert_bool "sidecar set(...) starts at set token"
            (span.S.start_pos.S.column < span.S.end_pos.S.column)
      | _ -> assert_failure "expected exactly one set(...) sidecar span");
      let pretty = V2.pretty bridged.B.program in
      assert_bool "pretty keeps set(" (contains_substring pretty "set(");
      assert_bool "pretty keeps AuthorizerSet type"
        (contains_substring pretty "type AuthorizerSet = set of"));
  (match V2.parse ~filename forward_set_source with
  | Error err ->
      assert_failure ("forward set resolve: " ^ B.error_to_string err)
  | Ok parsed ->
      assert_equal ~msg:"typed set constants" 1
        (List.length parsed.V2.typed.Cabol_pascard.Pascore.constants));
  (* The retired [set of] source is refused at the product route; the
     forward threshold shape is the locked FC03 port. *)
  assert_compile_retired ~label:"forward set" forward_set_source;
  assert_locked_threshold_compiles ~label:"forward set"

let test_forward_action_still_e004 _ =
  let label = "forward RecoveryAction as set" in
  let filename = "forward-action-not-set.pascard" in
  (match B.of_v2_string ~filename forward_action_as_set_source with
  | Ok program ->
      assert_failure
        (Printf.sprintf "%s: SURFACE_OK; pretty=%S" label (V2.pretty program))
  | Error err ->
      assert_bridge_e004 ~label ~prefix:const_c_type_prefix
        ~type_name:"RecoveryAction" ~line:3 err);
  (* Retired at the product route; the bridge diagnostic is unchanged. *)
  assert_compile_retired ~label forward_action_as_set_source

let test_unknown_named_still_e004 _ =
  let label = "FutureNominal as set" in
  let filename = "unknown-named-not-set.pascard" in
  (match B.of_v2_string ~filename unknown_named_as_set_source with
  | Ok program ->
      assert_failure
        (Printf.sprintf "%s: SURFACE_OK; pretty=%S" label (V2.pretty program))
  | Error err ->
      assert_bridge_e004 ~label ~prefix:const_c_type_prefix
        ~type_name:"FutureNominal" ~line:3 err);
  (* Retired at the product route; the bridge diagnostic is unchanged. *)
  assert_compile_retired ~label unknown_named_as_set_source

let suite =
  "pascard-forward-set-decl"
  >::: [
         "forward AuthorizerSet parse/pretty/resolve/compile"
         >:: test_forward_set_parse_pretty_resolve_compile;
         "forward RecoveryAction as set still E004"
         >:: test_forward_action_still_e004;
         "unknown FutureNominal as set still E004"
         >:: test_unknown_named_still_e004;
       ]

let () = run_test_tt_main suite
