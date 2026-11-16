(* Forward set-type declarations remain base-compatible: a Named set const
   may appear before its [type … = set of …] header. Action / unknown Named
   set(...) still refuse at the public bridge with exact PASC-P5-E004.
   FAM-1 retirement (lane 88 r9): canonical-shaped sources retire at the
   product route, so public compile pins located 1:1 [PASC-SURFACE-RETIRED]
   naming the canonical v2 surface with no artifact instead of the old
   per-construct codes. *)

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

(* FAM-1 retirement (lane 88 r9): a canonical-shaped source retires at
   the product route with located 1:1 [PASC-SURFACE-RETIRED] naming the
   canonical v2 surface and the locked form, and no artifact — the old
   per-construct refusal never runs. *)
let assert_compile_retired ~label src =
  let out =
    try Cabol_pascard.Pascard.compile_source src
    with exn ->
      assert_failure
        (label ^ ": unexpected exception " ^ Printexc.to_string exn)
  in
  assert_equal ~msg:(label ^ ": artifacts=None") None
    out.Cabol_backend.Compile.artifacts;
  assert_bool (label ^ ": compile reports an error")
    (Cabol_backend.Diagnostic.has_error out.Cabol_backend.Compile.diagnostics);
  let codes =
    List.map
      (fun (d : Cabol_backend.Diagnostic.t) -> d.Cabol_backend.Diagnostic.code)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_bool
    (label ^ ": compile carries PASC-SURFACE-RETIRED, got: "
    ^ String.concat ", " codes)
    (List.mem "PASC-SURFACE-RETIRED" codes);
  (match
     List.find_opt
       (fun (d : Cabol_backend.Diagnostic.t) ->
         d.Cabol_backend.Diagnostic.code = "PASC-SURFACE-RETIRED")
       out.Cabol_backend.Compile.diagnostics
   with
  | None -> assert_failure (label ^ ": retire diagnostic missing")
  | Some diag -> (
      (match diag.Cabol_backend.Diagnostic.primary with
      | None -> assert_failure (label ^ ": retire diagnostic unlocated")
      | Some loc ->
          assert_equal ~msg:(label ^ ": retire start line") 1
            loc.Cabol_backend.Diagnostic.line_start;
          assert_equal ~msg:(label ^ ": retire start column") 1
            loc.Cabol_backend.Diagnostic.col_start);
      let msg = diag.Cabol_backend.Diagnostic.message in
      assert_bool (label ^ ": names the canonical v2 surface")
        (contains_substring msg "canonical v2 surface is retired");
      assert_bool (label ^ ": names the locked form")
        (contains_substring msg "locked surface")))

(* r10 item 4: the source parses nowhere, so the product route reports
   the precise PASC-P5-E004 (never the retired diagnostic). *)
let assert_compile_e004 ~label src =
  let out =
    try Cabol_pascard.Pascard.compile_source src
    with exn ->
      assert_failure
        (label ^ ": unexpected exception " ^ Printexc.to_string exn)
  in
  assert_equal ~msg:(label ^ ": artifacts=None") None
    out.Cabol_backend.Compile.artifacts;
  let codes =
    List.map
      (fun (d : Cabol_backend.Diagnostic.t) -> d.Cabol_backend.Diagnostic.code)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_bool
    (label ^ ": compile carries PASC-P5-E004, got: " ^ String.concat ", " codes)
    (List.mem "PASC-P5-E004" codes)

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
  (* FAM-1 retirement: the canonical-shaped positive retires at the
     product route (bridge legs above still pin the surface shape). *)
  assert_compile_retired ~label:"forward set compile" forward_set_source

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
  (* r10 item 4: public compile reports the precise E004 (the source
     parses nowhere) instead of retiring. *)
  assert_compile_e004 ~label forward_action_as_set_source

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
  (* r10 item 4: public compile reports the precise E004 (the source
     parses nowhere) instead of retiring. *)
  assert_compile_e004 ~label unknown_named_as_set_source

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
