(* OX — typed PaymentKeyHash scalar constants (WO-OX-PASCARD-SCALAR-PKH-CONST).

   const ben: PaymentKeyHash = "<56-hex>";
   require Context.Tx.SignedBy(ben);

   Value (decoded bytes), not the constant name, drives the artifact and
   signer behavior. Undeclared bare atoms remain the legacy teaching
   literal — approval-gated residual, not full lexical-binding closure. *)

open OUnit2

module V2 = Cabol_pascard.Canonical_v2
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fx = Cabol_kernel.Sc_fixture

let ben_hex =
  "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let alt_hex =
  (* one nibble differed from [ben_hex] at the last hex digit *)
  "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0c"

let ben_bytes =
  let n = String.length ben_hex in
  Bytes.init (n / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub ben_hex (2 * i) 2)))

let alt_bytes =
  let n = String.length alt_hex in
  Bytes.init (n / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub alt_hex (2 * i) 2)))

let program ~const_lines ~signer =
  Printf.sprintf
    {|program ScalarPkhConst;
params Context
%s
begin
  require Context.Tx.SignedBy(%s);
  accept
end.|}
    const_lines signer

let valid_source =
  program
    ~const_lines:
      (Printf.sprintf "const ben: PaymentKeyHash = \"%s\";" ben_hex)
    ~signer:"ben"

let renamed_source =
  program
    ~const_lines:
      (Printf.sprintf "const alice: PaymentKeyHash = \"%s\";" ben_hex)
    ~signer:"alice"

let alt_source =
  program
    ~const_lines:
      (Printf.sprintf "const ben: PaymentKeyHash = \"%s\";" alt_hex)
    ~signer:"ben"

let bare_accept =
  {|program BareAccept;
params Context
begin
  accept
end.|}

let bare_accept_unused_const =
  Printf.sprintf
    {|program BareAccept;
params Context
const unused: PaymentKeyHash = "%s";
begin
  accept
end.|}
    ben_hex

let assert_compile_ok label src =
  let out = Cabol_pascard.Pascard.compile_source src in
  assert_bool (label ^ ": no error")
    (not
       (Cabol_backend.Diagnostic.has_error
          out.Cabol_backend.Compile.diagnostics));
  match out.Cabol_backend.Compile.artifacts with
  | Some arts -> arts
  | None -> assert_failure (label ^ ": no artifact")

let assert_located_refusal ~label ~code ~line src =
  let out = Cabol_pascard.Pascard.compile_source src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let matching =
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error
        && String.equal d.Cabol_backend.Diagnostic.code code)
      out.Cabol_backend.Compile.diagnostics
  in
  match matching with
  | [] ->
      assert_failure
        (label ^ ": missing " ^ code ^ " among "
        ^ String.concat "; "
            (List.map Cabol_backend.Diagnostic.to_string
               out.Cabol_backend.Compile.diagnostics))
  | diag :: _ -> (
      match diag.Cabol_backend.Diagnostic.primary with
      | None -> assert_failure (label ^ ": diagnostic missing primary span")
      | Some loc ->
          assert_equal ~msg:(label ^ ": primary line") line
            loc.Cabol_backend.Diagnostic.line_start)

let spending ~signatories =
  Fx.to_script_context_data ~signatories ~validity_lower:1000
    (Fx.Spending
       { tx_id = "scalar-pkh";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 1000;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "" })

let test_valid_scalar_const_binds _ =
  let arts = assert_compile_ok "valid scalar const" valid_source in
  let ben = Bytes.to_string ben_bytes in
  assert_bool "ben signed accepts"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts (spending ~signatories:[ ben ])));
  assert_bool "missing signer rejects"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (spending ~signatories:[])));
  assert_bool "wrong signer rejects"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts
          (spending ~signatories:[ "other" ])))

let contains hay needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length hay
    && (String.sub hay i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let test_pretty_roundtrip_keeps_quotes _ =
  match V2.parse ~filename:"scalar.pascard" valid_source with
  | Error error ->
      assert_failure
        ("parse: " ^ Cabol_pascard.Surface_bridge.error_to_string error)
  | Ok value ->
      let formatted = V2.pretty value.V2.surface in
      assert_bool "pretty keeps quoted initializer"
        (contains formatted
           (Printf.sprintf "PaymentKeyHash = \"%s\"" ben_hex));
      assert_bool "pretty does not emit bare hex after ="
        (not
           (contains formatted
              (Printf.sprintf "PaymentKeyHash = %s;" ben_hex)));
      (match V2.parse ~filename:"scalar-pretty.pascard" formatted with
       | Error error ->
           assert_failure
             ("pretty reparse: "
             ^ Cabol_pascard.Surface_bridge.error_to_string error)
       | Ok again ->
           assert_bool "parse→pretty→parse semantic identity"
             (Cabol_pascard.Pascore.equal_v2_semantic value.V2.typed
                again.V2.typed);
           let again_pretty = V2.pretty again.V2.surface in
           assert_equal ~msg:"pretty idempotence" formatted again_pretty)

let test_source_nibble_changes_artifact_and_behavior _ =
  let a = assert_compile_ok "ben hex" valid_source in
  let b = assert_compile_ok "alt hex" alt_source in
  assert_bool "one-nibble change alters pretty UPLC"
    (a.Arts.uplc_text <> b.Arts.uplc_text);
  assert_bool "one-nibble change alters compact UPLC"
    (a.Arts.uplc_compact_text <> b.Arts.uplc_compact_text
    || (a.Arts.uplc_compact_text = None && b.Arts.uplc_compact_text = None
        && a.Arts.uplc_text <> b.Arts.uplc_text));
  let ben = Bytes.to_string ben_bytes in
  let alt = Bytes.to_string alt_bytes in
  assert_bool "original accepts ben"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data a (spending ~signatories:[ ben ])));
  assert_bool "original rejects alt"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data a (spending ~signatories:[ alt ])));
  assert_bool "alt accepts alt"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data b (spending ~signatories:[ alt ])));
  assert_bool "alt rejects ben"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data b (spending ~signatories:[ ben ])))

let test_rename_preserves_artifact_and_behavior _ =
  let a = assert_compile_ok "ben name" valid_source in
  let b = assert_compile_ok "alice name" renamed_source in
  assert_equal ~msg:"rename preserves pretty UPLC" a.Arts.uplc_text
    b.Arts.uplc_text;
  assert_equal ~msg:"rename preserves compact UPLC" a.Arts.uplc_compact_text
    b.Arts.uplc_compact_text;
  (match a.Arts.source_map_v3, b.Arts.source_map_v3 with
   | Some sa, Some sb ->
       (* Source-map locations may mention the binder spelling; artifact
          bytes/behavior must still match. Pin UPLC equality above. *)
       ignore (sa, sb)
   | _ -> ());
  let ben = Bytes.to_string ben_bytes in
  assert_bool "renamed still accepts configured hash"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data b (spending ~signatories:[ ben ])))

let test_unused_scalar_const_route_invariant _ =
  let bare = assert_compile_ok "bare accept" bare_accept in
  let unused =
    assert_compile_ok "bare accept + unused scalar" bare_accept_unused_const
  in
  assert_equal ~msg:"unused scalar must not change pretty UPLC"
    bare.Arts.uplc_text unused.Arts.uplc_text;
  assert_equal ~msg:"unused scalar must not change compact UPLC"
    bare.Arts.uplc_compact_text unused.Arts.uplc_compact_text;
  assert_equal ~msg:"unused scalar must not change source map"
    bare.Arts.source_map_v3 unused.Arts.source_map_v3;
  assert_bool "bare accept still succeeds"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data unused (spending ~signatories:[])))

(** Residual (approval-gated): undeclared bare atoms remain teaching
    PaymentKeyHash literals. Not full lexical-binding closure. *)
let test_residual_undeclared_bare_name_still_teaching _ =
  ignore
    (assert_compile_ok "teaching bne"
       (program ~const_lines:"" ~signer:"bne"))

let test_set_const_name_is_wrong_signer_type _ =
  let src =
    {|program SetAsSigner;
params Context
type AuthorizerSet = set of PaymentKeyHash max 1;
const Authorizers: AuthorizerSet = set("070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3");
begin
  require Context.Tx.SignedBy(Authorizers);
  accept
end.|}
  in
  assert_located_refusal ~label:"set as signer" ~code:"PASC-P5-E005" ~line:6 src

let test_duplicate_scalar_const _ =
  let src =
    Printf.sprintf
      {|program DupScalar;
params Context
const ben: PaymentKeyHash = "%s";
const ben: PaymentKeyHash = "%s";
begin
  require Context.Tx.SignedBy(ben);
  accept
end.|}
      ben_hex ben_hex
  in
  assert_located_refusal ~label:"duplicate scalar" ~code:"PASC-P5-E001" ~line:4
    src

let test_scalar_set_name_collision _ =
  let src =
    Printf.sprintf
      {|program ScalarSetClash;
params Context
type AuthorizerSet = set of PaymentKeyHash max 1;
const ben: PaymentKeyHash = "%s";
const ben: AuthorizerSet = set("%s");
begin
  accept
end.|}
      ben_hex ben_hex
  in
  assert_located_refusal ~label:"scalar/set name clash" ~code:"PASC-P5-E001"
    ~line:5 src

let test_scalar_param_name_collision _ =
  let src =
    Printf.sprintf
      {|program ParamClash;
params Context
const Context: PaymentKeyHash = "%s";
begin
  accept
end.|}
      ben_hex
  in
  assert_located_refusal ~label:"const/param clash" ~code:"PASC-P5-E001"
    ~line:3 src

let test_wrong_const_type_lovelace _ =
  let src =
    Printf.sprintf
      {|program WrongType;
params Context
const ben: Lovelace = "%s";
begin
  require Context.Tx.SignedBy(ben);
  accept
end.|}
      ben_hex
  in
  assert_located_refusal ~label:"wrong type" ~code:"PASC-P5-E004" ~line:3 src

let test_integer_type_kw_reaches_e004 _ =
  let src =
    {|program IntTypeKw;
params Context
const n: Integer = 1;
begin
  accept
end.|}
  in
  assert_located_refusal ~label:"Integer type kw" ~code:"PASC-P5-E004" ~line:3
    src

let test_boolean_type_kw_reaches_e004 _ =
  let src =
    {|program BoolTypeKw;
params Context
const flag: Boolean = true;
begin
  accept
end.|}
  in
  assert_located_refusal ~label:"Boolean type kw" ~code:"PASC-P5-E004" ~line:3
    src

let test_unquoted_pkh_initializer_rejected _ =
  let src =
    Printf.sprintf
      {|program UnquotedPkh;
params Context
const ben: PaymentKeyHash = %s;
begin
  require Context.Tx.SignedBy(ben);
  accept
end.|}
      ben_hex
  in
  assert_located_refusal ~label:"unquoted pkh init" ~code:"PASC-P5-E005"
    ~line:3 src

let test_bare_ident_initializer_rejected _ =
  let src =
    {|program BareIdentInit;
params Context
const ben: PaymentKeyHash = other;
begin
  accept
end.|}
  in
  assert_located_refusal ~label:"bare ident init" ~code:"PASC-P5-E005" ~line:3
    src

let test_malformed_hex_length_at_literal _ =
  let bad = String.make 55 '0' in
  let src =
    Printf.sprintf
      {|program BadLen;
params Context
const ben: PaymentKeyHash = "%s";
begin
  require Context.Tx.SignedBy(ben);
  accept
end.|}
      bad
  in
  assert_located_refusal ~label:"pkh wrong length" ~code:"PASC-P5-E005" ~line:3
    src

let test_malformed_hex_nonhex_at_literal _ =
  let bad = String.make 55 '0' ^ "g" in
  let src =
    Printf.sprintf
      {|program BadHex;
params Context
const ben: PaymentKeyHash = "%s";
begin
  require Context.Tx.SignedBy(ben);
  accept
end.|}
      bad
  in
  assert_located_refusal ~label:"pkh nonhex" ~code:"PASC-P5-E005" ~line:3 src

let test_bounded_set_const_unchanged _ =
  let src =
    {|program StillSet;
params Context
type AuthorizerSet = set of PaymentKeyHash max 3;
const Authorizers: AuthorizerSet = set("070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3", "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15", "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb");
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;
  accept
end.|}
  in
  ignore (assert_compile_ok "bounded-set const" src)

let suite =
  "pascard-scalar-pkh-const"
  >::: [
         "valid scalar const binds" >:: test_valid_scalar_const_binds;
         "pretty roundtrip keeps quotes"
         >:: test_pretty_roundtrip_keeps_quotes;
         "source nibble changes artifact/behavior"
         >:: test_source_nibble_changes_artifact_and_behavior;
         "rename preserves artifact/behavior"
         >:: test_rename_preserves_artifact_and_behavior;
         "unused scalar const route invariant"
         >:: test_unused_scalar_const_route_invariant;
         "RESIDUAL undeclared bare name still teaching"
         >:: test_residual_undeclared_bare_name_still_teaching;
         "set const name is wrong signer type"
         >:: test_set_const_name_is_wrong_signer_type;
         "duplicate scalar const" >:: test_duplicate_scalar_const;
         "scalar/set name collision" >:: test_scalar_set_name_collision;
         "scalar/param name collision" >:: test_scalar_param_name_collision;
         "wrong const type Lovelace" >:: test_wrong_const_type_lovelace;
         "Integer type kw reaches E004" >:: test_integer_type_kw_reaches_e004;
         "Boolean type kw reaches E004" >:: test_boolean_type_kw_reaches_e004;
         "unquoted pkh initializer rejected"
         >:: test_unquoted_pkh_initializer_rejected;
         "bare ident initializer rejected"
         >:: test_bare_ident_initializer_rejected;
         "malformed hex length at literal"
         >:: test_malformed_hex_length_at_literal;
         "malformed hex nonhex at literal"
         >:: test_malformed_hex_nonhex_at_literal;
         "bounded-set const unchanged" >:: test_bounded_set_const_unchanged;
       ]

let () = run_test_tt_main suite
