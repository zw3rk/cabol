(* OX — typed PaymentKeyHash scalar constants (WO-OX-PASCARD-SCALAR-PKH-CONST).

   const ben: PaymentKeyHash = "<56-hex>";
   require Context.Tx.SignedBy(ben);

   Value (decoded bytes), not the constant name, drives the artifact and
   signer behavior. Undeclared short labels remain teaching UTF-8 atoms.
   Unbound hex-shaped idents (56 or near-width 54–58) are a located error. *)

open OUnit2

module V2 = Cabol_pascard.Canonical_v2
module P = Cabol_pascard.Pascore
module S = Cabol_pascard.Surface_ast
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fx = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module Source_map = Cabol_backend.Source_map_v3
module OL = Cabol_common.Optimization_level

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

let assert_compile_ok_at level label src =
  let out =
    Cabol_pascard.Pascard.compile_source_with ~requested_optimization:level src
  in
  assert_bool
    (label ^ " " ^ OL.to_string level ^ ": no error")
    (not
       (Cabol_backend.Diagnostic.has_error
          out.Cabol_backend.Compile.diagnostics));
  match out.Cabol_backend.Compile.artifacts with
  | Some arts -> arts
  | None -> assert_failure (label ^ " " ^ OL.to_string level ^ ": no artifact")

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

(** Third xhigh rejection: pin code, complete start/end line/column, stable
    message, no success route, and no UPLC/map artifacts. *)
let assert_exact_refusal ~label ~code ~start_line ~start_column ~end_line
    ~end_column ~message src =
  let out = Cabol_pascard.Pascard.compile_source src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  assert_bool (label ^ ": no success route stamp")
    (not
       (List.exists
          (fun (d : Cabol_backend.Diagnostic.t) ->
            d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Info
            &&
            let m = d.Cabol_backend.Diagnostic.message in
            let rec find i =
              i + 6 <= String.length m
              && (String.sub m i 6 = "stamp=" || find (i + 1))
            in
            find 0)
          out.Cabol_backend.Compile.diagnostics));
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
      assert_equal ~msg:(label ^ ": stable message") message
        diag.Cabol_backend.Diagnostic.message;
      match diag.Cabol_backend.Diagnostic.primary with
      | None -> assert_failure (label ^ ": diagnostic missing primary span")
      | Some loc ->
          assert_equal ~msg:(label ^ ": start line") start_line
            loc.Cabol_backend.Diagnostic.line_start;
          assert_equal ~msg:(label ^ ": end line") end_line
            loc.Cabol_backend.Diagnostic.line_end;
          assert_equal ~msg:(label ^ ": start column") start_column
            loc.Cabol_backend.Diagnostic.col_start;
          assert_equal ~msg:(label ^ ": end column") end_column
            loc.Cabol_backend.Diagnostic.col_end)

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
  assert_equal ~msg:"unused scalar must pin residual mode"
    bare.Arts.residual_mode unused.Arts.residual_mode;
  assert_equal ~msg:"unused scalar residual mode is Residual"
    (Some Arts.Residual) unused.Arts.residual_mode;
  (* Accept-all teaching route emits a real source map under law 7. Bare vs
     unused-const ACCEPT lines differ by one source line, so maps must not
     be required byte-identical. Omitted-purpose routes map the purpose gate
     to the fallback ACCEPT span — validate each map against its UPLC and
     pin a purpose-gate binder at that span. *)
  let bare_map =
    match bare.Arts.source_map_v3 with
    | Some m -> m
    | None -> assert_failure "bare accept-all missing source map"
  in
  let unused_map =
    match unused.Arts.source_map_v3 with
    | Some m -> m
    | None -> assert_failure "unused accept-all missing source map"
  in
  (match
     Source_map.validate_generated_text ~empty_policy:Source_map.Require_nonempty
       ~generated_text:bare.Arts.uplc_text bare_map
   with
  | Error err ->
      assert_failure
        ("bare map validate: " ^ Source_map.error_to_string err)
  | Ok _ -> ());
  (match
     Source_map.validate_generated_text ~empty_policy:Source_map.Require_nonempty
       ~generated_text:unused.Arts.uplc_text unused_map
   with
  | Error err ->
      assert_failure
        ("unused map validate: " ^ Source_map.error_to_string err)
  | Ok _ -> ());
  let purpose_gate_at ~label ~map ~line1 ~col1 =
    match Source_map.decode ~empty_policy:Source_map.Require_nonempty map with
    | Error err ->
        assert_failure (label ^ ": decode: " ^ Source_map.error_to_string err)
    | Ok decoded ->
        let line0 = line1 - 1 in
        let is_gate_name name =
          String.length name >= 2
          && name.[0] = 'z'
          && String.for_all
               (fun c -> c >= '0' && c <= '9')
               (String.sub name 1 (String.length name - 1))
        in
        let hit =
          List.exists
            (fun (m : Source_map.named_mapping) ->
              is_gate_name m.Source_map.name
              && m.Source_map.original_line = line0
              && m.Source_map.original_column = col1)
            decoded.Source_map.named_mappings
        in
        assert_bool
          (Printf.sprintf "%s: purpose-gate mapping at L%dC%d" label line1 col1)
          hit
  in
  let count_gate_at ~label ~map ~line0 =
    match Source_map.decode ~empty_policy:Source_map.Require_nonempty map with
    | Error err ->
        assert_failure
          (label ^ ": decode: " ^ Source_map.error_to_string err)
    | Ok decoded ->
        List.length
          (List.filter
             (fun (m : Source_map.named_mapping) ->
               m.Source_map.original_line = line0
               && m.Source_map.original_column = 3)
             decoded.Source_map.named_mappings)
  in
  (* bare: accept on line 4; unused const inserts a line → accept on line 5.
     Both are `  accept` → column 3.
     lane 33 beta2 (2026-10-26): single-use redex inlined at O3; intent asserted by position/count; positions and decode counts verified unchanged against CABOL_DEBUG_UPLC_DISABLE=beta2.
     Lane 48r2 (null-proven tag gate pool 24->32 + S3 canonical payload
     gate, whose binders O3 renames into the z scheme): purpose-site
     z-mappings 75 -> 209 at O3, bare and unused alike (the unused-const
     invariant is the equality). Positions still verified.
     Lane 48r3 (N1 kind guards + B2 TxInfo envelope + B3 always-payload):
     purpose-site z-mappings 209 -> 319 at O3, bare and unused alike. *)
  List.iter
    (fun level ->
      let lvl_bare = assert_compile_ok_at level "bare accept" bare_accept in
      let lvl_unused =
        assert_compile_ok_at level "bare accept + unused scalar"
          bare_accept_unused_const
      in
      let lvl_bare_map =
        match lvl_bare.Arts.source_map_v3 with
        | Some m -> m
        | None -> assert_failure "bare accept-all missing source map"
      in
      let lvl_unused_map =
        match lvl_unused.Arts.source_map_v3 with
        | Some m -> m
        | None -> assert_failure "unused accept-all missing source map"
      in
      match level with
      | OL.O0 | OL.O1 | OL.O2 ->
          purpose_gate_at ~label:"bare" ~map:lvl_bare_map ~line1:4 ~col1:3;
          purpose_gate_at ~label:"unused" ~map:lvl_unused_map ~line1:5 ~col1:3
      | OL.O3 ->
          assert_equal ~msg:"bare route explicit O3 reproduces default"
            bare.Arts.uplc_text lvl_bare.Arts.uplc_text;
          assert_equal ~msg:"unused route explicit O3 reproduces default"
            unused.Arts.uplc_text lvl_unused.Arts.uplc_text;
          assert_equal ~msg:"bare purpose site still maps at O3"
            ~printer:string_of_int 319
            (count_gate_at ~label:"bare" ~map:lvl_bare_map ~line0:3);
          assert_equal ~msg:"unused purpose site still maps at O3"
            ~printer:string_of_int 319
            (count_gate_at ~label:"unused" ~map:lvl_unused_map ~line0:4))
    [ OL.O0; OL.O1; OL.O2; OL.O3 ];
  assert_bool "bare accept still succeeds"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data unused (spending ~signatories:[])));
  let malformed = U.I Z.zero in
  assert_equal ~msg:"unused must not change malformed-context outcome"
    (Eval.is_unit_success (Eval.evaluate_validator_with_data bare malformed))
    (Eval.is_unit_success (Eval.evaluate_validator_with_data unused malformed))

(** + Undeclared short labels remain teaching UTF-8 atoms. *)
let test_residual_undeclared_bare_name_still_teaching _ =
  let src = program ~const_lines:"" ~signer:"bne" in
  let arts = assert_compile_ok "teaching bne" src in
  (match V2.parse ~filename:"teaching-bne.pascard" src with
   | Error error ->
       assert_failure
         ("parse: " ^ Cabol_pascard.Surface_bridge.error_to_string error)
   | Ok parsed -> (
       match parsed.V2.typed.P.body with
       | P.V2_require (P.V2_signed_by { signer; _ }, _) :: _ -> (
           match signer with
           | P.Bytes_lit (value, _) ->
               assert_equal ~msg:"teaching atom is UTF-8 bne" "bne" value
           | P.Bytes_datum _ | P.Bytes_redeemer_field _ ->
               (* R-P (2026-10-03) added Bytes_redeemer_field; this
                  teaching-atom program must still resolve to Bytes_lit. *)
               assert_failure "expected Bytes_lit teaching atom, not Datum"
           | P.Bytes_output_datum_field _ ->
               (* D-P (2026-10-03) added Bytes_output_datum_field; this
                  teaching-atom program must still resolve to Bytes_lit. *)
               assert_failure "expected Bytes_lit teaching atom, not Datum"
           | P.Bytes_own_hash _ ->
               (* I-P (2026-10-03) added Bytes_own_hash; this teaching-atom
                  program must still resolve to Bytes_lit. *)
               assert_failure "expected Bytes_lit teaching atom, not OwnHash"
           | P.Bytes_reward_cred _ ->
               (* XR (2026-10-03) added Bytes_reward_cred; this teaching-atom
                  program must still resolve to Bytes_lit. *)
               assert_failure "expected Bytes_lit teaching atom, not RewardCred")
       | _ -> assert_failure "expected SignedBy require"));
  assert_bool "teaching bne accepts UTF-8 signatory"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts (spending ~signatories:[ "bne" ])));
  assert_bool "teaching bne rejects other signatory"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts
          (spending ~signatories:[ "other" ])))

(** − Unbound hex-shaped PKH idents (exact 56 or near-width 54–58) refuse.
    The lexer emits IDENT for hexdigit+ runs that are not pure digits, so
    these unquoted spellings reach resolve. *)
let hex56_ident =
  "deadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeef"

let hex55_ident =
  "deadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbee"

let hex57_ident =
  "deadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefa"

let quoted_set_hex =
  "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let signed_by_ident ident =
  Printf.sprintf
    {|program ScalarPkhConst;
params Context
begin
  require Context.Tx.SignedBy(%s);
  accept
end.|}
    ident

let test_hex_shaped_bare_name_refused _ =
  assert_equal ~msg:"56-hex ident width" 56 (String.length hex56_ident);
  assert_equal ~msg:"55-hex ident width" 55 (String.length hex55_ident);
  assert_located_refusal ~label:"56-hex ident" ~code:"PASC-P5-E005" ~line:4
    (signed_by_ident hex56_ident);
  assert_located_refusal ~label:"55-hex ident" ~code:"PASC-P5-E005" ~line:4
    (signed_by_ident hex55_ident)

let set_member_program member =
  Printf.sprintf
    {|program HexSetMember;
params Context
type AuthorizerSet = set of PaymentKeyHash max 3;
const Authorizers: AuthorizerSet = set(%s);
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 1;
  accept
end.|}
    member

let typed_first_set_member ~label src =
  match V2.parse ~filename:(label ^ ".pascard") src with
  | Error error ->
      assert_failure
        (label ^ " parse: "
        ^ Cabol_pascard.Surface_bridge.error_to_string error)
  | Ok parsed -> (
      match parsed.V2.typed.P.constants with
      | [ set_value ] ->
          assert_equal ~msg:(label ^ ": one member") 1
            (List.length set_value.P.elements);
          (List.hd set_value.P.elements).P.value
      | _ -> assert_failure (label ^ ": expected one bounded-set constant"))

(** − Unquoted hex-shaped set members (exact 56, and 55/57 IDENT widths the
    lexer admits) refuse as PASC-P5-E005 and emit no artifact. *)
let test_hex_shaped_set_member_refused _ =
  assert_equal ~msg:"56-hex ident width" 56 (String.length hex56_ident);
  assert_equal ~msg:"55-hex ident width" 55 (String.length hex55_ident);
  assert_equal ~msg:"57-hex ident width" 57 (String.length hex57_ident);
  List.iter
    (fun (label, ident) ->
      let src = set_member_program ident in
      assert_located_refusal ~label ~code:"PASC-P5-E005" ~line:4 src;
      let out = Cabol_pascard.Pascard.compile_source src in
      let matching =
        List.filter
          (fun (d : Cabol_backend.Diagnostic.t) ->
            d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error
            && String.equal d.Cabol_backend.Diagnostic.code "PASC-P5-E005")
          out.Cabol_backend.Compile.diagnostics
      in
      match matching with
      | [] -> assert_failure (label ^ ": missing PASC-P5-E005")
      | diag :: _ ->
          assert_bool (label ^ ": hex-shaped refuse message")
            (contains diag.Cabol_backend.Diagnostic.message "hexadecimal"))
    [
      ("56-hex set member", hex56_ident);
      ("55-hex set member", hex55_ident);
      ("57-hex set member", hex57_ident);
    ]

(** + Teaching short labels in set(...) remain UTF-8 atoms. *)
let test_set_teaching_short_labels _ =
  List.iter
    (fun label ->
      let src = set_member_program label in
      let value = typed_first_set_member ~label:("set-" ^ label) src in
      assert_equal ~msg:("set(" ^ label ^ ") is UTF-8 teaching") label value;
      let arts = assert_compile_ok ("set(" ^ label ^ ") teaching") src in
      assert_bool ("set(" ^ label ^ ") accepts UTF-8 signatory")
        (Eval.is_unit_success
           (Eval.evaluate_validator_with_data arts
              (spending ~signatories:[ label ])));
      assert_bool ("set(" ^ label ^ ") rejects other signatory")
        (Eval.is_failure
           (Eval.evaluate_validator_with_data arts
              (spending ~signatories:[ "other" ]))))
    [ "bne"; "ben" ]

(** + Quoted 56-hex set members still decode to 28 bytes. *)
let test_quoted_56_hex_set_member_decodes _ =
  assert_equal ~msg:"quoted set hex width" 56 (String.length quoted_set_hex);
  let src = set_member_program (Printf.sprintf "\"%s\"" quoted_set_hex) in
  let value = typed_first_set_member ~label:"quoted-set-hex" src in
  assert_equal ~msg:"quoted set member is 28 bytes" 28 (String.length value);
  assert_bool "quoted set member is not the hex spelling"
    (value <> quoted_set_hex);
  let arts = assert_compile_ok "quoted 56-hex set member" src in
  assert_bool "quoted set member accepts decoded 28-byte signer"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts (spending ~signatories:[ value ])));
  assert_bool "quoted set member rejects UTF-8 hex spelling"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts
          (spending ~signatories:[ quoted_set_hex ])))

(** + A declared PaymentKeyHash constant still decodes to 28 bytes. *)
let test_declared_bne_const_accepted _ =
  let src =
    program
      ~const_lines:
        (Printf.sprintf "const bne: PaymentKeyHash = \"%s\";" ben_hex)
      ~signer:"bne"
  in
  let arts = assert_compile_ok "declared bne const" src in
  let bne = Bytes.to_string ben_bytes in
  assert_bool "declared bne accepts decoded 28-byte signer"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts (spending ~signatories:[ bne ])));
  assert_bool "declared bne rejects UTF-8 spelling of the name"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts
          (spending ~signatories:[ "bne" ])))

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
  (* GEN-3 admits Lovelace as an integer-like scalar const; a quoted hex
     initializer is still the wrong shape. *)
  assert_located_refusal ~label:"wrong type" ~code:"PASC-P5-E005" ~line:3 src

let test_integer_type_kw_is_scalar_const _ =
  let src =
    {|program IntTypeKw;
params Context
const n: Integer = 1;
begin
  accept
end.|}
  in
  (* GEN-3: Integer (and PosixTime/Lovelace) consts are scalar aliases. *)
  ignore (assert_compile_ok "Integer type kw scalar const" src)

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

(** Exact PaymentKeyHash scalar negatives retained from the second xhigh
    rejection: integer init, Boolean init, and extra trailing tokens.
    Third rejection strengthens to complete spans + stable messages. *)
let test_pkh_integer_initializer_rejected _ =
  let src =
    {|program PkhIntInit;
params Context
const ben: PaymentKeyHash = 1;
begin
  accept
end.|}
  in
  (* Offending token is the integer [1] on the const line. *)
  assert_exact_refusal ~label:"pkh integer init" ~code:"PASC-P5-E005"
    ~start_line:3 ~start_column:29 ~end_line:3 ~end_column:30
    ~message:"PaymentKeyHash constant requires a quoted 56-hex literal" src

let test_pkh_boolean_initializer_rejected _ =
  let src =
    {|program PkhBoolInit;
params Context
const ben: PaymentKeyHash = true;
begin
  accept
end.|}
  in
  (* Offending token is [true]. *)
  assert_exact_refusal ~label:"pkh Boolean init" ~code:"PASC-P5-E010"
    ~start_line:3 ~start_column:29 ~end_line:3 ~end_column:33
    ~message:"expected an identifier" src

let test_pkh_initializer_extra_token_rejected _ =
  let src =
    Printf.sprintf
      {|program PkhExtraTok;
params Context
const ben: PaymentKeyHash = "%s" trailing;
begin
  accept
end.|}
      ben_hex
  in
  (* Offending token is [trailing] after the quoted initializer. *)
  assert_exact_refusal ~label:"pkh init extra token" ~code:"PASC-P5-E010"
    ~start_line:3 ~start_column:88 ~end_line:3 ~end_column:96
    ~message:"expected ';'" src

(** Third xhigh rejection: decoded PKH bytes are opaque — never identifier
    case-folded. Distinct 28-byte keys whose first bytes are 0x41 and 0x61
    must remain distinct in scalars and in set(upper, lower). *)
let upper_a_hex =
  "41000000000000000000000000000000000000000000000000000000"

let lower_a_hex =
  "61000000000000000000000000000000000000000000000000000000"

let mid_b_hex =
  "42000000000000000000000000000000000000000000000000000000"

let pkh_bytes hex =
  let n = String.length hex in
  Bytes.init (n / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2)))

let upper_a_bytes = pkh_bytes upper_a_hex
let lower_a_bytes = pkh_bytes lower_a_hex

let test_decoded_pkh_bytes_not_identifier_case_folded _ =
  assert_bool "fixture first bytes are 0x41 and 0x61"
    (Bytes.get upper_a_bytes 0 = Char.chr 0x41
     && Bytes.get lower_a_bytes 0 = Char.chr 0x61);
  assert_bool "fixtures are distinct byte strings"
    (not (Bytes.equal upper_a_bytes lower_a_bytes));
  let set_src =
    Printf.sprintf
      {|program OpaquePkhCase;
params Context
type AuthorizerSet = set of PaymentKeyHash max 2;
const upper: PaymentKeyHash = "%s";
const lower: PaymentKeyHash = "%s";
const Authorizers: AuthorizerSet = set(upper, lower);
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;
  accept
end.|}
      upper_a_hex lower_a_hex
  in
  (match V2.parse ~filename:"opaque-pkh-case.pascard" set_src with
   | Error error ->
       assert_failure
         ("opaque pkh parse: " ^ Cabol_pascard.Surface_bridge.error_to_string error)
   | Ok parsed ->
       (match parsed.V2.typed.P.pkh_constants with
        | scalars when List.length scalars = 2 ->
            let values = List.map (fun (c : P.pkh_constant) -> c.P.value) scalars in
            assert_bool "both scalars decode to 28 bytes"
              (List.for_all (fun v -> String.length v = 28) values);
            assert_bool "scalar constants retain distinct decoded bytes"
              (match values with
               | [ a; b ] -> not (String.equal a b)
               | _ -> false);
            let firsts =
              List.map (fun v -> Char.code v.[0]) values |> List.sort compare
            in
            assert_equal ~msg:"both 0x41 and 0x61 first bytes present"
              [ 0x41; 0x61 ] firsts
        | _ -> assert_failure "expected two PaymentKeyHash scalar constants");
       (match parsed.V2.typed.P.constants with
        | [ set_value ] ->
            assert_equal ~msg:"set(upper, lower) cardinality stays two" 2
              (List.length set_value.P.elements);
            let firsts =
              List.map
                (fun (m : P.set_member) -> Char.code m.P.value.[0])
                set_value.P.elements
              |> List.sort compare
            in
            assert_equal ~msg:"set members keep 0x41 and 0x61 first bytes"
              [ 0x41; 0x61 ] firsts
        | _ -> assert_failure "expected one Authorizers set constant"));
  let arts = assert_compile_ok "opaque pkh set" set_src in
  let upper = Bytes.to_string upper_a_bytes in
  let lower = Bytes.to_string lower_a_bytes in
  let fc03 ~signatories =
    Fx.to_script_context_data ~signatories ~validity_lower:1000
      (Fx.Spending
         { tx_id = "opaque-pkh";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = 1000;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "" })
  in
  assert_bool "threshold-2 accepts both exact signers"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts
          (fc03 ~signatories:[ upper; lower ])));
  assert_bool "upper alone is insufficient for threshold 2"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (fc03 ~signatories:[ upper ])));
  assert_bool "lower alone is insufficient for threshold 2"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (fc03 ~signatories:[ lower ])));
  assert_bool "case-folded upper (0x61-only alias) does not authorize both"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts
          (fc03 ~signatories:[ lower; lower ])));
  (* Scalar route: each exact signer authorizes only its own SignedBy. *)
  let scalar_upper =
    Printf.sprintf
      {|program OpaqueUpper;
params Context
const upper: PaymentKeyHash = "%s";
begin
  require Context.Tx.SignedBy(upper);
  accept
end.|}
      upper_a_hex
  in
  let scalar_lower =
    Printf.sprintf
      {|program OpaqueLower;
params Context
const lower: PaymentKeyHash = "%s";
begin
  require Context.Tx.SignedBy(lower);
  accept
end.|}
      lower_a_hex
  in
  let au = assert_compile_ok "scalar upper" scalar_upper in
  let al = assert_compile_ok "scalar lower" scalar_lower in
  assert_bool "upper scalar accepts exact 0x41 signer"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data au (spending ~signatories:[ upper ])));
  assert_bool "upper scalar rejects 0x61 signer"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data au (spending ~signatories:[ lower ])));
  assert_bool "lower scalar accepts exact 0x61 signer"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data al (spending ~signatories:[ lower ])));
  assert_bool "lower scalar rejects 0x41 signer"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data al (spending ~signatories:[ upper ])))

let encoded_stable_name text =
  let buffer = Buffer.create (String.length text * 3) in
  String.iter (fun c -> Printf.bprintf buffer "x%02x" (Char.code c)) text;
  Buffer.contents buffer

(** Every [pascard.v2.fc03.membership] mapping, regardless of source path. *)
let fc03_membership_mappings map =
  match Source_map.decode ~empty_policy:Source_map.Require_nonempty map with
  | Error error -> assert_failure (Source_map.error_to_string error)
  | Ok decoded ->
      let want = encoded_stable_name "pascard.v2.fc03.membership" in
      List.filter
        (fun (mapping : Source_map.named_mapping) ->
          match String.split_on_char '_' mapping.name with
          | [ "a4g"; _scope; encoded_site; _role; _index ]
            when String.equal encoded_site want ->
              true
          | _ -> false)
        decoded.named_mappings

(** Fourth xhigh rejection: approved aggregate-map contract. Collect every
    [fc03.membership] mapping (no source pre-filter), require nonempty exact
    filename provenance, then assert the complete (line,column) set is exactly
    the aggregate [set(...)] start. Reject declaration and member-token
    columns. Public [v2_const_decl.elements] remains [expr list]. *)
let assert_fc03_membership_aggregate_only ~filename map ~aggregate_span
    ~decl_span ~member_spans =
  let mappings = fc03_membership_mappings map in
  assert_bool "fc03.membership mappings nonempty" (mappings <> []);
  List.iter
    (fun (mapping : Source_map.named_mapping) ->
      assert_equal
        ~msg:"fc03.membership mapping source must equal exact filename"
        ~printer:Fun.id filename mapping.source)
    mappings;
  let sites =
    List.map
      (fun (mapping : Source_map.named_mapping) ->
        (mapping.original_line, mapping.original_column))
      mappings
    |> List.sort_uniq compare
  in
  let aggregate_site =
    ( aggregate_span.S.start_pos.line - 1,
      aggregate_span.S.start_pos.column )
  in
  assert_equal
    ~msg:"fc03.membership original-site set must be exactly aggregate set(...)"
    ~printer:(fun pairs ->
      String.concat "; "
        (List.map (fun (l, c) -> Printf.sprintf "%d:%d" l c) pairs))
    [ aggregate_site ] sites;
  List.iter
    (fun (sp : S.span) ->
      let site = (sp.S.start_pos.line - 1, sp.S.start_pos.column) in
      assert_bool
        "fc03.membership must not use a member-token column"
        (not (List.mem site sites)))
    member_spans;
  let decl_site =
    (decl_span.S.start_pos.line - 1, decl_span.S.start_pos.column)
  in
  assert_bool "fc03.membership must not use the declaration start"
    (not (List.mem decl_site sites));
  assert_bool "aggregate set(...) differs from declaration start"
    (aggregate_site <> decl_site)

let test_fc03_three_member_membership_maps_aggregate_set_expr _ =
  let filename = "maps/three-member-membership.pascard" in
  let src =
    Printf.sprintf
      {|program ThreeMemberMap;
params Context
type AuthorizerSet = set of PaymentKeyHash max 3;
const a: PaymentKeyHash = "%s";
const b: PaymentKeyHash = "%s";
const c: PaymentKeyHash = "%s";
const Authorizers: AuthorizerSet = set(a, b, c);
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 1;
  accept
end.|}
      upper_a_hex mid_b_hex lower_a_hex
  in
  let arts =
    match
      V2.compile_source ~filename ~output_file:"maps/three-member-membership.uplc"
        src
    with
    | outcome
      when not
             (Cabol_backend.Diagnostic.has_error
                outcome.Cabol_backend.Compile.diagnostics) -> (
        match outcome.Cabol_backend.Compile.artifacts with
        | Some a -> a
        | None -> assert_failure "three-member map: no artifact")
    | outcome ->
        assert_failure
          ("three-member map compile: "
          ^ String.concat "; "
              (List.map Cabol_backend.Diagnostic.to_string
                 outcome.Cabol_backend.Compile.diagnostics))
  in
  match arts.Arts.source_map_v3 with
  | None -> assert_failure "three-member map missing"
  | Some map -> (
      match V2.parse ~filename src with
      | Error error ->
          assert_failure (Cabol_pascard.Surface_bridge.error_to_string error)
      | Ok parsed -> (
          let decl_span, member_spans =
            match List.rev parsed.V2.surface.S.constants with
            | { S.elements = members; span; typ = S.Named _; _ } :: _ ->
                span, List.map S.span_of_expr members
            | _ -> assert_failure "expected set(a, b, c) constant"
          in
          assert_equal ~msg:"three distinct member tokens" 3
            (List.length member_spans);
          let columns =
            List.map (fun (sp : S.span) -> sp.S.start_pos.column) member_spans
          in
          assert_bool "member columns are pairwise distinct"
            (List.length (List.sort_uniq compare columns) = 3);
          let aggregate_span =
            match parsed.V2.typed.P.constants with
            | [ set_value ] ->
                assert_equal ~msg:"typed cardinality three" 3
                  (List.length set_value.P.elements);
                set_value.P.span
            | _ -> assert_failure "expected one Authorizers set"
          in
          let first = List.hd member_spans in
          assert_bool
            "aggregate set(...) span starts before the first member token"
            (aggregate_span.S.start_pos.column < first.S.start_pos.column);
          assert_fc03_membership_aggregate_only ~filename map ~aggregate_span
            ~decl_span ~member_spans))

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

(** Review-repair: FC05 Claim/Cancel PKH operands must accept resolved scalar
    constants (decoded 28-byte values), not reject them via valid_identifier. *)
let fc05_scalar_source =
  Printf.sprintf
    {|program VaultClaimCancelV2;
params Context
type RecoveryAction = (Claim, Cancel);
const ben: PaymentKeyHash = "%s";
const cust: PaymentKeyHash = "%s";
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Tx.SignedBy(ben);
    require Context.Validity.StartsAtOrAfter(1000);
    require Context.Tx.ValuePaidToAtLeast(ben, 1);
    accept
  end;
  Cancel: begin
    require Context.Tx.SignedBy(cust);
    accept
  end
  end
end.|}
    ben_hex
    "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let test_fc05_scalar_const_claim_cancel_operands _ =
  let arts = assert_compile_ok "FC05 scalar PKH operands" fc05_scalar_source in
  assert_equal ~msg:"FC05 scalar residual mode" (Some Arts.Residual)
    arts.Arts.residual_mode;
  match arts.Arts.source_map_v3 with
  | None -> assert_failure "FC05 residual route must emit a real source map"
  | Some map -> assert_bool "FC05 source map non-empty" (String.length map > 0)

(** Review-repair: set(ben) must resolve the scalar like set("<hex>"). *)
let test_set_member_scalar_matches_quoted_hex _ =
  let set_ben =
    Printf.sprintf
      {|program StillSet;
params Context
type AuthorizerSet = set of PaymentKeyHash max 1;
const ben: PaymentKeyHash = "%s";
const Authorizers: AuthorizerSet = set(ben);
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 1;
  accept
end.|}
      ben_hex
  in
  let set_hex =
    Printf.sprintf
      {|program StillSet;
params Context
type AuthorizerSet = set of PaymentKeyHash max 1;
const Authorizers: AuthorizerSet = set("%s");
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 1;
  accept
end.|}
      ben_hex
  in
  (match V2.parse ~filename:"set-ben.pascard" set_ben with
   | Error error ->
       assert_failure
         ("set(ben) parse: " ^ Cabol_pascard.Surface_bridge.error_to_string error)
   | Ok parsed -> (
       match parsed.V2.typed.P.constants with
       | [ set_value ] ->
           assert_equal ~msg:"set(ben) member length is decoded PKH"
             28
             (String.length (List.hd set_value.P.elements).P.value);
           assert_bool "set(ben) member is not the teaching spelling"
             ((List.hd set_value.P.elements).P.value <> "ben")
       | _ -> assert_failure "expected one bounded-set constant"));
  let a = assert_compile_ok "set(ben)" set_ben in
  let b = assert_compile_ok "set(quoted hex)" set_hex in
  assert_equal ~msg:"set(ben) matches set(hex) pretty UPLC" a.Arts.uplc_text
    b.Arts.uplc_text;
  let ben = Bytes.to_string ben_bytes in
  assert_bool "set(ben) accepts configured member"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data a (spending ~signatories:[ ben ])));
  assert_bool "set(ben) rejects missing member"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data a (spending ~signatories:[])))

(** Review-repair: typed Bytes_lit must carry the scalar reference/use span. *)
let test_scalar_reference_use_span_in_typed_core _ =
  match V2.parse ~filename:"scalar-span.pascard" valid_source with
  | Error error ->
      assert_failure
        ("parse: " ^ Cabol_pascard.Surface_bridge.error_to_string error)
  | Ok parsed -> (
      match parsed.V2.typed.P.body with
      | P.V2_require
          (P.V2_signed_by { signer; span = pred_span; _ }, _)
        :: _ -> (
          match signer with
          | P.Bytes_lit (value, use_span) ->
              assert_equal ~msg:"resolved value length" 28 (String.length value);
              assert_equal ~msg:"use span line" pred_span.S.start_pos.line
                use_span.S.start_pos.line;
              assert_bool
                "use span is the ben token, not the enclosing require"
                (use_span.S.start_pos.column > pred_span.S.start_pos.column);
              assert_bool "use span ends after its start"
                (use_span.S.end_pos.column > use_span.S.start_pos.column)
          | P.Bytes_datum _ | P.Bytes_redeemer_field _ ->
              (* R-P (2026-10-03) added Bytes_redeemer_field to the operand
                 type; this literal-const program must still resolve to
                 Bytes_lit, so the new variant keeps the same refusal. *)
              assert_failure "expected Bytes_lit for scalar SignedBy(ben)"
          | P.Bytes_own_hash _ ->
              (* I-P (2026-10-03) added Bytes_own_hash to the operand type;
                 this literal-const program must still resolve to Bytes_lit. *)
              assert_failure "expected Bytes_lit for scalar SignedBy(ben)"
          | P.Bytes_output_datum_field _ ->
              (* D-P (2026-10-03) added Bytes_output_datum_field to the
                 operand type; this literal-const program must still resolve
                 to Bytes_lit, so the new variant keeps the same refusal. *)
              assert_failure "expected Bytes_lit for scalar SignedBy(ben)"
          | P.Bytes_reward_cred _ ->
              (* XR (2026-10-03) added Bytes_reward_cred to the operand type;
                 this literal-const program must still resolve to Bytes_lit,
                 so the new variant keeps the same refusal. *)
              assert_failure "expected Bytes_lit for scalar SignedBy(ben)")
      | _ -> assert_failure "expected SignedBy require shape")

(** Review-repair: public duplicate diagnostic keeps related declaration note. *)
let test_duplicate_scalar_const_public_related_note _ =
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
  let out = Cabol_pascard.Pascard.compile_source src in
  assert_equal ~msg:"duplicate: no artifacts" None
    out.Cabol_backend.Compile.artifacts;
  let matching =
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error
        && String.equal d.Cabol_backend.Diagnostic.code "PASC-P5-E001")
      out.Cabol_backend.Compile.diagnostics
  in
  match matching with
  | [] -> assert_failure "missing PASC-P5-E001"
  | diag :: _ ->
      (match diag.Cabol_backend.Diagnostic.primary with
       | None -> assert_failure "duplicate missing primary"
       | Some loc ->
           assert_equal ~msg:"duplicate primary line" 4 loc.line_start;
           assert_equal ~msg:"duplicate primary col" 1 loc.col_start);
      (* Full related declaration span: filename + start and end. *)
      assert_equal ~msg:"duplicate related declaration note"
        [ "related <input>:3:1-3:88" ] diag.Cabol_backend.Diagnostic.notes

(** Review-repair: unused const on a map-emitting residual route. *)
let test_unused_scalar_on_fc03_map_route_invariant _ =
  let base =
    {|program CanonicalThresholdV2;
params Context
type AuthorizerSet = set of PaymentKeyHash max 3;

const Authorizers: AuthorizerSet = set("070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3", "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15", "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb");
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;
  accept
end.|}
  in
  let with_unused =
    Printf.sprintf
      {|program CanonicalThresholdV2;
params Context
type AuthorizerSet = set of PaymentKeyHash max 3;
const unused: PaymentKeyHash = "%s";
const Authorizers: AuthorizerSet = set("070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3", "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15", "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb");
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;
  accept
end.|}
      ben_hex
  in
  let a = assert_compile_ok "FC03 base" base in
  let b = assert_compile_ok "FC03 + unused scalar" with_unused in
  assert_equal ~msg:"FC03 unused pins residual mode" a.Arts.residual_mode
    b.Arts.residual_mode;
  assert_equal ~msg:"FC03 residual mode" (Some Arts.Residual)
    a.Arts.residual_mode;
  assert_equal ~msg:"FC03 unused preserves pretty UPLC" a.Arts.uplc_text
    b.Arts.uplc_text;
  (match a.Arts.source_map_v3, b.Arts.source_map_v3 with
   | None, _ | _, None ->
       assert_failure "FC03 residual route must emit a real source map"
   | Some sa, Some sb ->
       assert_bool "FC03 base map non-empty" (String.length sa > 0);
       assert_equal ~msg:"FC03 unused preserves source map" sa sb);
  let malformed = U.I Z.zero in
  assert_bool "FC03 rejects malformed context"
    (Eval.is_failure (Eval.evaluate_validator_with_data a malformed));
  assert_equal ~msg:"FC03 unused preserves malformed-context rejection"
    (Eval.is_failure (Eval.evaluate_validator_with_data a malformed))
    (Eval.is_failure (Eval.evaluate_validator_with_data b malformed))

(** Fourth xhigh rejection: one-member FC03 membership maps the aggregate
    [set(...)] expression only — not the declaration and not the member token. *)
let test_fc03_one_member_membership_maps_aggregate_set_expr _ =
  let filename = "maps/scalar-set-membership.pascard" in
  let src =
    Printf.sprintf
      {|program ScalarSetMembershipMap;
params Context
type AuthorizerSet = set of PaymentKeyHash max 1;
const ben: PaymentKeyHash = "%s";
const Authorizers: AuthorizerSet = set(ben);
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 1;
  accept
end.|}
      ben_hex
  in
  let arts =
    match
      V2.compile_source ~filename ~output_file:"maps/scalar-set-membership.uplc"
        src
    with
    | outcome
      when not
             (Cabol_backend.Diagnostic.has_error
                outcome.Cabol_backend.Compile.diagnostics) -> (
        match outcome.Cabol_backend.Compile.artifacts with
        | Some a -> a
        | None -> assert_failure "FC03 scalar-set map: no artifact")
    | outcome ->
        assert_failure
          ("FC03 scalar-set map compile: "
          ^ String.concat "; "
              (List.map Cabol_backend.Diagnostic.to_string
                 outcome.Cabol_backend.Compile.diagnostics))
  in
  match arts.Arts.source_map_v3 with
  | None -> assert_failure "FC03 scalar-set map missing"
  | Some map -> (
      match V2.parse ~filename src with
      | Error error ->
          assert_failure (Cabol_pascard.Surface_bridge.error_to_string error)
      | Ok parsed -> (
          let decl_span, member_span =
            match parsed.V2.surface.S.constants with
            | [ _; { S.elements = [ member ]; span; typ = S.Named _; _ } ] ->
                span, S.span_of_expr member
            | _ ->
                assert_failure
                  "expected scalar + set(ben) constant declarations"
          in
          let aggregate_span =
            match parsed.V2.typed.P.constants with
            | [ set_value ] -> set_value.P.span
            | _ -> assert_failure "expected one Authorizers set"
          in
          assert_bool "set(...) span starts before the member token"
            (aggregate_span.S.start_pos.column < member_span.S.start_pos.column);
          assert_fc03_membership_aggregate_only ~filename map ~aggregate_span
            ~decl_span ~member_spans:[ member_span ]))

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
         "hex-shaped bare name refused" >:: test_hex_shaped_bare_name_refused;
         "hex-shaped set member refused"
         >:: test_hex_shaped_set_member_refused;
         "set(bne)/set(ben) still teaching"
         >:: test_set_teaching_short_labels;
         "quoted 56-hex set member decodes 28 bytes"
         >:: test_quoted_56_hex_set_member_decodes;
         "declared bne const accepts decoded 28 bytes"
         >:: test_declared_bne_const_accepted;
         "set const name is wrong signer type"
         >:: test_set_const_name_is_wrong_signer_type;
         "duplicate scalar const" >:: test_duplicate_scalar_const;
         "scalar/set name collision" >:: test_scalar_set_name_collision;
         "scalar/param name collision" >:: test_scalar_param_name_collision;
         "wrong const type Lovelace" >:: test_wrong_const_type_lovelace;
         "Integer type kw is a scalar const" >:: test_integer_type_kw_is_scalar_const;
         "Boolean type kw reaches E004" >:: test_boolean_type_kw_reaches_e004;
         "unquoted pkh initializer rejected"
         >:: test_unquoted_pkh_initializer_rejected;
         "bare ident initializer rejected"
         >:: test_bare_ident_initializer_rejected;
         "pkh integer initializer rejected"
         >:: test_pkh_integer_initializer_rejected;
         "pkh Boolean initializer rejected"
         >:: test_pkh_boolean_initializer_rejected;
         "pkh initializer extra token rejected"
         >:: test_pkh_initializer_extra_token_rejected;
         "decoded PKH bytes not identifier case-folded"
         >:: test_decoded_pkh_bytes_not_identifier_case_folded;
         "FC03 three-member membership maps aggregate set(...)"
         >:: test_fc03_three_member_membership_maps_aggregate_set_expr;
         "malformed hex length at literal"
         >:: test_malformed_hex_length_at_literal;
         "malformed hex nonhex at literal"
         >:: test_malformed_hex_nonhex_at_literal;
         "bounded-set const unchanged" >:: test_bounded_set_const_unchanged;
         "FC05 scalar const Claim/Cancel operands"
         >:: test_fc05_scalar_const_claim_cancel_operands;
         "set(ben) matches set(quoted hex)"
         >:: test_set_member_scalar_matches_quoted_hex;
         "scalar reference use span in typed core"
         >:: test_scalar_reference_use_span_in_typed_core;
         "duplicate scalar public related note"
         >:: test_duplicate_scalar_const_public_related_note;
         "unused scalar on FC03 map route invariant"
         >:: test_unused_scalar_on_fc03_map_route_invariant;
         "FC03 one-member membership maps aggregate set(...)"
         >:: test_fc03_one_member_membership_maps_aggregate_set_expr;
       ]

let () = run_test_tt_main suite
