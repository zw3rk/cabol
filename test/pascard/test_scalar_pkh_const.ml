(* OX — typed PaymentKeyHash scalar constants (WO-OX-PASCARD-SCALAR-PKH-CONST).

   const ben: PaymentKeyHash = "<56-hex>";
   require Context.Tx.SignedBy(ben);

   Value (decoded bytes), not the constant name, drives the artifact and
   signer behavior. FAM-2 (user decision 2026-11-03): undeclared short
   labels refuse with located [PASC-P5-E028] — no UTF-8 teaching atom
   remains in key-hash slots. Unbound hex-shaped idents (56 or
   near-width 54–58) are a located error.

   Lane 88 r22: every older-route spelling below retires at the product
   route — one retirement cell per old spelling (single located
   [PASC-SURFACE-RETIRED] at 1:1, no artifact). Declarable-const
   behaviors keep their assertions on locked twins
   ([PaymentKeyHash('...')] consts spelling frozen keys):

   - valid/renamed/nibble consts compile + eval identically.
   - bare undeclared names: flat [PASC-P5-E028] → locked [PASC-EP-E008]
     (single-quoted name; the flat declare-const/PAS-08 guidance has no
     locked equivalent).
   - letter-start hex idents: flat [PASC-P5-E005] → locked [PASC-EP-E008].
   - duplicate consts: flat [PASC-P5-E001] → locked [PASC-EP-E013]
     (single diagnostic, no related-declaration note).
   - Lovelace type kw: flat [PASC-P5-E005] → locked [PASC-EP-E005]
     (unknown-const-type law; integer initializer on the twin).
   - malformed quoted hex: flat [PASC-P5-E005] → locked [PASC-EP-E002].
   - Integer/Boolean type kws, quoted key initializers, bare/int/extra
     initializers: the locked const grammar only admits
     [PaymentKeyHash('...')] and integer shapes — measured refusals
     ([PASC-EP-E002]/[PASC-EP-E013]) with the refusing class kept.
   - FLAG (no locked spelling): quoted key consts compiling, bounded
     sets and [CountUnique], case-arm datatypes, unused-const map site
     pins, FC03 membership aggregates, const/param name collision
     (the locked context parameter is fixed to [ctx]). *)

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
module CPt = Cabol_common.Check_policy
module Env = Cabol_pascard.Flagship_envelope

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

(* Locked twins: [PaymentKeyHash('...')] consts spelling frozen keys.
   Lane 88 r13 (ADDENDUM 8(1), audit): the signer gate carries the
   Spending cast. *)
let locked_program ~const_lines ~signer =
  Printf.sprintf
    {|program ScalarPkhConst;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
%svar
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, %s));
  accept
end.|}
    const_lines signer

let locked_valid_source =
  locked_program
    ~const_lines:
      (Printf.sprintf "const\n  ben: PaymentKeyHash =\n    PaymentKeyHash('%s');\n"
         ben_hex)
    ~signer:"ben"

let locked_renamed_source =
  locked_program
    ~const_lines:
      (Printf.sprintf "const\n  alice: PaymentKeyHash =\n    PaymentKeyHash('%s');\n"
         ben_hex)
    ~signer:"alice"

let locked_alt_source =
  locked_program
    ~const_lines:
      (Printf.sprintf "const\n  ben: PaymentKeyHash =\n    PaymentKeyHash('%s');\n"
         alt_hex)
    ~signer:"ben"

let locked_bare_accept =
  {|program BareAccept;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  accept
end.|}

let locked_bare_accept_unused_const =
  Printf.sprintf
    {|program BareAccept;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  unused: PaymentKeyHash =
    PaymentKeyHash('%s');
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

(* The retired exact-refusal helper (code + complete spans + stable
   message) belonged to the retired const grammar; the locked twins pin
   code + line. *)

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

(* Self-contained substring check (no forward references): the file's
   [contains] is defined later. *)
let retire_contains hay needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length hay
    && (String.sub hay i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let retire_cli_path () =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when p <> "" && Sys.file_exists p -> p
  | _ ->
      let rec loop directory =
        if Sys.file_exists (Filename.concat directory "dune-project") then
          directory
        else
          let parent = Filename.dirname directory in
          if parent = directory then
            failwith
              "PASCARD_PUBLIC_CLI unset and project root not found — run \
               via @test/pascard/runtest"
          else loop parent
      in
      let root = loop (Filename.dirname Sys.executable_name) in
      let candidate =
        Filename.concat root "_build/default/src/pascard/pascard_main.exe"
      in
      if Sys.file_exists candidate then candidate
      else
        failwith
          "PASCARD_PUBLIC_CLI unset and pascard_main.exe not built — run \
           via @test/pascard/runtest"

(* Lane 88 r22: [assert_cli_retired] is back — every older-route source
   refuses at the product CLI with the single located 1:1 retirement
   diagnostic naming the locked surface, and emits no artifact. *)
let retired_code = "PASC-SURFACE-RETIRED"

let assert_cli_retired ~label src =
  let cli = retire_cli_path () in
  let src_path = Filename.temp_file "scalar_retired" ".pascard" in
  let oc = open_out_bin src_path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc src);
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let uplc_path = Filename.temp_file "scalar_retired" ".uplc" in
      (try Sys.remove uplc_path with Sys_error _ -> ());
      let map_path = uplc_path ^ ".map" in
      (try Sys.remove map_path with Sys_error _ -> ());
      let out_path = Filename.temp_file "scalar_retired" ".out" in
      let status =
        Sys.command
          (Printf.sprintf "%s compile %s -o %s >%s 2>&1" (Filename.quote cli)
             (Filename.quote src_path) (Filename.quote uplc_path)
             (Filename.quote out_path))
      in
      let log =
        let ic = open_in_bin out_path in
        Fun.protect
          ~finally:(fun () -> close_in_noerr ic)
          (fun () -> really_input_string ic (in_channel_length ic))
      in
      (try Sys.remove out_path with Sys_error _ -> ());
      let no_uplc = not (Sys.file_exists uplc_path) in
      (try Sys.remove uplc_path with Sys_error _ -> ());
      let no_map = not (Sys.file_exists map_path) in
      (try Sys.remove map_path with Sys_error _ -> ());
      assert_bool (label ^ ": must refuse") (status <> 0);
      assert_bool (label ^ ": no artifact, got: " ^ log) (no_uplc && no_map);
      assert_bool
        (label ^ ": must carry [" ^ retired_code ^ "], got: " ^ log)
        (retire_contains log ("[" ^ retired_code ^ "]"));
      assert_bool
        (label ^ ": located at 1:1, got: " ^ log)
        (retire_contains log ":1:1:");
      assert_bool
        (label ^ ": names the locked surface, got: " ^ log)
        (retire_contains log "locked surface"))

(* Lane 88 r22: [out] is a retired older-route outcome — no artifacts
   and exactly the single located 1:1 retirement diagnostic naming the
   locked surface. *)
let check_retired_outcome ~label out =
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error diagnostic")
    ~printer:string_of_int 1 (List.length errors);
  let diag = List.hd errors in
  assert_equal ~msg:(label ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) retired_code diag.Cabol_backend.Diagnostic.code;
  (match diag.Cabol_backend.Diagnostic.primary with
  | None -> assert_failure (label ^ ": retirement diagnostic unlocated")
  | Some loc ->
      assert_equal ~msg:(label ^ ": primary line") 1
        loc.Cabol_backend.Diagnostic.line_start;
      assert_equal ~msg:(label ^ ": primary column") 1
        loc.Cabol_backend.Diagnostic.col_start);
  assert_bool
    (label ^ ": names the locked surface, got: "
    ^ diag.Cabol_backend.Diagnostic.message)
    (retire_contains diag.Cabol_backend.Diagnostic.message "locked surface")

(* Lane 88 r22: [src] is an older-route program. It must refuse at
   [Pascard.compile_source] with the single retirement diagnostic. *)
let assert_source_retires ~label src =
  check_retired_outcome ~label (Cabol_pascard.Pascard.compile_source src)

(* Lane 88 r22: [src] is an older-route program. It must refuse at
   [Pascard.compile_source_with] with the single retirement diagnostic. *)
let assert_source_retires_at ~level ~label src =
  check_retired_outcome ~label
    (Cabol_pascard.Pascard.compile_source_with ~requested_optimization:level
       src)

let test_valid_scalar_const_binds _ =
  (* Lane 88 r22: the older spelling retires at the product route
     (was admits-with-verdicts while disarmed); the verdicts keep on
     the locked twin. *)
  assert_source_retires ~label:"older valid scalar const" valid_source;
  let arts = assert_compile_ok "valid scalar const" locked_valid_source in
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
  (* Lane 88 r22: both older spellings retire (were admits-with-verdicts
     while disarmed — each hex accepted only its own key); the nibble
     battery keeps on the locked twins. *)
  assert_source_retires ~label:"older ben hex" valid_source;
  assert_source_retires ~label:"older alt hex" alt_source;
  let a = assert_compile_ok "ben hex" locked_valid_source in
  let b = assert_compile_ok "alt hex" locked_alt_source in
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
  (* Lane 88 r22: both older spellings retire (were admits with same
     UPLC while disarmed); the rename battery keeps on the locked
     twins. *)
  assert_source_retires ~label:"older ben name" valid_source;
  assert_source_retires ~label:"older alice name" renamed_source;
  let a = assert_compile_ok "ben name" locked_valid_source in
  let b = assert_compile_ok "alice name" locked_renamed_source in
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
  (* Lane 88 r22: both older spellings retire (were admits with same
     UPLC while disarmed); the unused-const invariant keeps on the
     locked twins. *)
  assert_source_retires ~label:"older bare accept" bare_accept;
  assert_source_retires ~label:"older bare accept + unused scalar"
    bare_accept_unused_const;
  let bare = assert_compile_ok "bare accept" locked_bare_accept in
  let unused =
    assert_compile_ok "bare accept + unused scalar"
      locked_bare_accept_unused_const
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
  (* FLAG (FAM-1, no locked spelling): the purpose-gate site pins
     (z-binders at accept lines, O3 purpose-site count 286) name
     teaching-route fragments. The locked twin keeps per-level
     compilation, O3-reproduces-default, map validation above, and the
     bare = unused UPLC/residual invariant. *)
  let validate_map ~label ~map ~generated_text =
    match
      Source_map.validate_generated_text
        ~empty_policy:Source_map.Require_nonempty ~generated_text map
    with
    | Error err ->
        assert_failure (label ^ ": " ^ Source_map.error_to_string err)
    | Ok _ -> ()
  in
  List.iter
    (fun level ->
      let lvl_bare =
        assert_compile_ok_at level "bare accept" locked_bare_accept
      in
      let lvl_unused =
        assert_compile_ok_at level "bare accept + unused scalar"
          locked_bare_accept_unused_const
      in
      (match lvl_bare.Arts.source_map_v3 with
      | None -> assert_failure "bare accept-all missing source map"
      | Some m ->
          validate_map ~label:"bare map" ~map:m
            ~generated_text:lvl_bare.Arts.uplc_text);
      (match lvl_unused.Arts.source_map_v3 with
      | None -> assert_failure "unused accept-all missing source map"
      | Some m ->
          validate_map ~label:"unused map" ~map:m
            ~generated_text:lvl_unused.Arts.uplc_text);
      (match level with
      | OL.O0 | OL.O1 | OL.O2 -> ()
      | OL.O3 ->
          assert_equal ~msg:"bare route explicit O3 reproduces default"
            bare.Arts.uplc_text lvl_bare.Arts.uplc_text;
          assert_equal ~msg:"unused route explicit O3 reproduces default"
            unused.Arts.uplc_text lvl_unused.Arts.uplc_text))
    [ OL.O0; OL.O1; OL.O2; OL.O3 ];
  assert_bool "bare accept still succeeds"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data unused (spending ~signatories:[])));
  let malformed = U.I Z.zero in
  assert_equal ~msg:"unused must not change malformed-context outcome"
    (Eval.is_unit_success (Eval.evaluate_validator_with_data bare malformed))
    (Eval.is_unit_success (Eval.evaluate_validator_with_data unused malformed))

(** + Undeclared short labels refuse (FAM-2, user decision 2026-11-03):
    [SignedBy(bne)] with [bne] undeclared is located [PASC-P5-E028],
    not a teaching atom. This is a user-requested behaviour change. *)
let test_residual_undeclared_bare_name_refuses _ =
  let src = program ~const_lines:"" ~signer:"bne" in
  (* Lane 88 r22: the older spelling retires (was precise E028 at 5:31
     while disarmed). *)
  assert_cli_retired ~label:"undeclared bne older route" src;
  (* Locked twin: bare undeclared name refuses [PASC-EP-E008] naming the
     identifier in single quotes (measured via the product CLI before
     conversion). The flat declare-const/PAS-08 guidance has no locked
     equivalent. *)
  let locked =
    locked_program
      ~const_lines:""
      ~signer:"bne"
  in
  assert_located_refusal ~label:"undeclared bne" ~code:"PASC-EP-E008" ~line:10
    locked;
  let out = Cabol_pascard.Pascard.compile_source locked in
  let matching =
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error
        && String.equal d.Cabol_backend.Diagnostic.code "PASC-EP-E008")
      out.Cabol_backend.Compile.diagnostics
  in
  match matching with
  | [] -> assert_failure "undeclared bne: missing PASC-EP-E008"
  | diag :: _ ->
      assert_bool "undeclared bne: names the identifier"
        (contains diag.Cabol_backend.Diagnostic.message "'bne'")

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

let locked_signed_by_ident ident =
  Printf.sprintf
    {|program ScalarPkhConst;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(SignedBy(ctx.TxInfo, %s));
  accept
end.|}
    ident

let test_hex_shaped_bare_name_refused _ =
  assert_equal ~msg:"56-hex ident width" 56 (String.length hex56_ident);
  assert_equal ~msg:"55-hex ident width" 55 (String.length hex55_ident);
  (* Locked twins: letter-start hex runs lex as idents, so the refusal is
     [PASC-EP-E008] at line 6 (measured via the product CLI before
     conversion; flat [PASC-P5-E005] → locked [PASC-EP-E008]). *)
  (* Lane 88 r22: both older spellings retire (were precise E005 at
     4:31 while disarmed). *)
  assert_cli_retired ~label:"56-hex ident older route"
    (signed_by_ident hex56_ident);
  assert_cli_retired ~label:"55-hex ident older route"
    (signed_by_ident hex55_ident);
  assert_located_refusal ~label:"56-hex ident" ~code:"PASC-EP-E008" ~line:6
    (locked_signed_by_ident hex56_ident);
  assert_located_refusal ~label:"55-hex ident" ~code:"PASC-EP-E008" ~line:6
    (locked_signed_by_ident hex55_ident)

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

(* FLAG (FAM-1, no locked spelling): unquoted hex-shaped set members.
   The locked surface has no bounded sets or [CountUnique]; the refusal
   class has no locked spelling. Lane 88 r22: the three older-route
   spellings retire. *)
let test_hex_shaped_set_member_no_locked_spelling_flagged _ =
  assert_equal ~msg:"56-hex ident width" 56 (String.length hex56_ident);
  assert_equal ~msg:"55-hex ident width" 55 (String.length hex55_ident);
  assert_equal ~msg:"57-hex ident width" 57 (String.length hex57_ident);
  (* Lane 88 r22: every older spelling retires (were precise E005 at
     4:40 while disarmed). *)
  List.iter
    (fun (label, ident) ->
      assert_cli_retired ~label:(label ^ " older route")
        (set_member_program ident))
    [
      ("56-hex set member", hex56_ident);
      ("55-hex set member", hex55_ident);
      ("57-hex set member", hex57_ident);
    ]

(* FLAG (FAM-1, no locked spelling): short labels in set(...). The
   locked surface has no bounded sets; the refusal class has no locked
   spelling. Lane 88 r22: both older-route spellings retire. *)
let test_set_short_labels_no_locked_spelling_flagged _ =
  (* Lane 88 r22: both older spellings retire (were precise E028 at
     4:40 while disarmed). *)
  List.iter
    (fun label ->
      assert_cli_retired
        ~label:("set(" ^ label ^ ") older route")
        (set_member_program label))
    [ "bne"; "ben" ]

(** + Quoted 56-hex set members still decode to 28 bytes. *)
let test_quoted_56_hex_set_member_decodes _ =
  assert_equal ~msg:"quoted set hex width" 56 (String.length quoted_set_hex);
  let src = set_member_program (Printf.sprintf "\"%s\"" quoted_set_hex) in
  let value = typed_first_set_member ~label:"quoted-set-hex" src in
  assert_equal ~msg:"quoted set member is 28 bytes" 28 (String.length value);
  assert_bool "quoted set member is not the hex spelling"
    (value <> quoted_set_hex);
  (* FLAG (FAM-1, no locked spelling): the set compile/eval below. The
     parse equivalence (28-byte decode) is kept above; bounded sets have
     no locked spelling. Lane 88 r22: the older-route spelling retires. *)
  assert_source_retires ~label:"older quoted 56-hex set member" src

(** + A declared PaymentKeyHash constant still decodes to 28 bytes. *)
let test_declared_bne_const_accepted _ =
  let src =
    program
      ~const_lines:
        (Printf.sprintf "const bne: PaymentKeyHash = \"%s\";" ben_hex)
      ~signer:"bne"
  in
  (* Lane 88 r22: the older bne spelling retires (was admits with
     the decoded-28-bytes verdicts while disarmed). *)
  assert_source_retires ~label:"older declared bne const" src;
  let arts =
    assert_compile_ok "declared bne const"
      (locked_program
         ~const_lines:
           (Printf.sprintf
              "const\n  bne: PaymentKeyHash =\n    PaymentKeyHash('%s');\n"
              ben_hex)
         ~signer:"bne")
  in
  let bne = Bytes.to_string ben_bytes in
  assert_bool "declared bne accepts decoded 28-byte signer"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts (spending ~signatories:[ bne ])));
  assert_bool "declared bne rejects UTF-8 spelling of the name"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts
          (spending ~signatories:[ "bne" ])))

(* FLAG (FAM-1, no locked spelling): set as signer. The locked surface
   has no bounded sets or [CountUnique]; the refusal class has no locked
   spelling. Lane 88 r22: the older-route spelling retires. *)
let test_set_const_name_no_locked_spelling_flagged _ =
  (* Lane 88 r22: the older spelling retires (was precise E005 at
     6:31 while disarmed). *)
  assert_cli_retired ~label:"set as signer older route"
    {|program SetAsSigner;
params Context
type AuthorizerSet = set of PaymentKeyHash max 1;
const Authorizers: AuthorizerSet = set("070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3");
begin
  require Context.Tx.SignedBy(Authorizers);
  accept
end.|}

(* Locked twin: duplicate const refuses [PASC-EP-E013] at the repeat
   declaration (measured via the product CLI before conversion; flat
   [PASC-P5-E001] → locked [PASC-EP-E013]). The locked route reports the
   repeat once with no related-declaration note. *)
let locked_duplicate_scalar_const =
  Printf.sprintf
    {|program DupScalar;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash =
    PaymentKeyHash('%s');
  ben: PaymentKeyHash =
    PaymentKeyHash('%s');
begin
  require(SignedBy(ctx.TxInfo, ben));
  accept
end.|}
    ben_hex ben_hex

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
  (* Lane 88 r22: the older spelling retires (was precise E001 at
     4:1 while disarmed). *)
  assert_cli_retired ~label:"duplicate scalar older route" src;
  assert_located_refusal ~label:"duplicate scalar" ~code:"PASC-EP-E013" ~line:8
    locked_duplicate_scalar_const

(* FLAG (FAM-1, no locked spelling): scalar/set name collision. The
   locked surface has no bounded sets; the collision class has no locked
   spelling. Lane 88 r22: the older-route spelling retires. *)
let test_scalar_set_name_collision_no_locked_spelling_flagged _ =
  (* Lane 88 r22: the older spelling retires (was precise E001 at
     5:1 while disarmed). *)
  assert_cli_retired ~label:"scalar/set name clash older route"
    (Printf.sprintf
       {|program ScalarSetClash;
params Context
type AuthorizerSet = set of PaymentKeyHash max 1;
const ben: PaymentKeyHash = "%s";
const ben: AuthorizerSet = set("%s");
begin
  accept
end.|}
       ben_hex ben_hex)

(* FLAG (FAM-1, no locked spelling): const/param name collision. The
   locked context parameter is fixed to [ctx], so a [const Context]
   declaration cannot collide on the locked route (verified: the locked
   twin compiles). Lane 88 r22: the older-route spelling retires. *)
let test_scalar_param_name_collision_no_locked_spelling_flagged _ =
  (* Lane 88 r22: the older spelling retires (was precise E001 at
     3:1 while disarmed). *)
  assert_cli_retired ~label:"const/param clash older route"
    (Printf.sprintf
       {|program ParamClash;
params Context
const Context: PaymentKeyHash = "%s";
begin
  accept
end.|}
       ben_hex)

(* Locked twin: the Lovelace type kw is unknown on the locked route
   ([PASC-EP-E005] listing the admittable const types, measured via the
   product CLI before conversion). The twin uses an integer initializer
   so the refusal names the type law, as the older route did. *)
let locked_wrong_type_lovelace =
  {|program WrongType;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: Lovelace = 5;
begin
  accept
end.|}

let test_wrong_const_type_lovelace _ =
  (* Lane 88 r22: the older spelling retires (was precise E005 at 3:23
     while disarmed). *)
  assert_cli_retired ~label:"wrong type older route"
    (Printf.sprintf
       {|program WrongType;
params Context
const ben: Lovelace = "%s";
begin
  require Context.Tx.SignedBy(ben);
  accept
end.|}
       ben_hex);
  assert_located_refusal ~label:"wrong type" ~code:"PASC-EP-E005" ~line:6
    locked_wrong_type_lovelace

(* FLAG (FAM-1, no locked spelling): Integer type-kw scalar const. The
   locked const grammar only admits [PaymentKeyHash('...')] (an integer
   shape refuses with [PASC-EP-E005]), so a compiling integer const has
   no locked spelling. Lane 88 r22: the older-route spelling retires. *)
let test_integer_type_kw_no_locked_spelling_flagged _ =
  assert_source_retires ~label:"older Integer type kw"
    {|program IntTypeKw;
params Context
const n: Integer = 1;
begin
  accept
end.|}

(* Locked twin: the Boolean type kw refuses at the const value parse
   ([PASC-EP-E002], measured via the product CLI before conversion;
   flat [PASC-P5-E004] → locked [PASC-EP-E002]). *)
let locked_boolean_type_kw =
  {|program BoolTypeKw;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  flag: Boolean = true;
begin
  accept
end.|}

let test_boolean_type_kw_reaches_e004 _ =
  (* Lane 88 r22: the older spelling retires (was precise E004 at 3:23
     while disarmed). *)
  assert_cli_retired ~label:"Boolean type kw older route"
    {|program BoolTypeKw;
params Context
const flag: Boolean = true;
begin
  accept
end.|};
  assert_located_refusal ~label:"Boolean type kw" ~code:"PASC-EP-E002" ~line:6
    locked_boolean_type_kw

(* Locked twin: an unquoted hex initializer splits at the lexer
   (integer token + ident), so the refusal is the parse error
   [PASC-EP-E002] at line 6 (measured via the product CLI before
   conversion; flat [PASC-P5-E005] → locked [PASC-EP-E002]). *)
let locked_unquoted_pkh_initializer =
  Printf.sprintf
    {|program UnquotedPkh;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash = %s;
begin
  accept
end.|}
    ben_hex

let test_unquoted_pkh_initializer_rejected _ =
  (* Lane 88 r22: the older spelling retires (was precise E005 at 3:29
     while disarmed). *)
  assert_cli_retired ~label:"unquoted pkh init older route"
    (Printf.sprintf
       {|program UnquotedPkh;
params Context
const ben: PaymentKeyHash = %s;
begin
  require Context.Tx.SignedBy(ben);
  accept
end.|}
       ben_hex);
  assert_located_refusal ~label:"unquoted pkh init" ~code:"PASC-EP-E002"
    ~line:6 locked_unquoted_pkh_initializer

(* Locked twin: a bare ident initializer is not a constant value
   ([PASC-EP-E002] at line 6, measured via the product CLI before
   conversion; flat [PASC-P5-E005] → locked [PASC-EP-E002]). *)
let locked_bare_ident_initializer =
  {|program BareIdentInit;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash = other;
begin
  accept
end.|}

let test_bare_ident_initializer_rejected _ =
  (* Lane 88 r22: the older spelling retires (was precise E005 at 3:29
     while disarmed). *)
  assert_cli_retired ~label:"bare ident init older route"
    {|program BareIdentInit;
params Context
const ben: PaymentKeyHash = other;
begin
  accept
end.|};
  assert_located_refusal ~label:"bare ident init" ~code:"PASC-EP-E002" ~line:6
    locked_bare_ident_initializer

(** Locked negatives: integer init, Boolean init, and extra trailing tokens
    refuse at the const grammar (measured codes/lines; the flat exact
    spans and messages belong to the retired const grammar). *)
let locked_pkh_int_init =
  {|program PkhIntInit;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash = 1;
begin
  accept
end.|}

let test_pkh_integer_initializer_rejected _ =
  (* Lane 88 r22: the older spelling retires (was precise E005 at 3:29
     while disarmed). *)
  assert_cli_retired ~label:"pkh integer init older route"
    {|program PkhIntInit;
params Context
const ben: PaymentKeyHash = 1;
begin
  accept
end.|};
  (* An integer is the wrong kind for a PaymentKeyHash const. *)
  assert_located_refusal ~label:"pkh integer init" ~code:"PASC-EP-E013"
    ~line:6 locked_pkh_int_init

let locked_pkh_bool_init =
  {|program PkhBoolInit;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash = true;
begin
  accept
end.|}

let test_pkh_boolean_initializer_rejected _ =
  (* Lane 88 r22: the older spelling retires (was precise E010 at 3:29
     while disarmed). *)
  assert_cli_retired ~label:"pkh Boolean init older route"
    {|program PkhBoolInit;
params Context
const ben: PaymentKeyHash = true;
begin
  accept
end.|};
  assert_located_refusal ~label:"pkh Boolean init" ~code:"PASC-EP-E002"
    ~line:6 locked_pkh_bool_init

let locked_pkh_extra_token =
  Printf.sprintf
    {|program PkhExtraTok;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const ben: PaymentKeyHash = '%s' trailing;
begin
  accept
end.|}
    ben_hex

let test_pkh_initializer_extra_token_rejected _ =
  (* Lane 88 r22: the older spelling retires (was precise E010 at 3:88
     while disarmed). *)
  assert_cli_retired ~label:"pkh init extra token older route"
    (Printf.sprintf
       {|program PkhExtraTok;
params Context
const ben: PaymentKeyHash = "%s" trailing;
begin
  accept
end.|}
       ben_hex);
  assert_located_refusal ~label:"pkh init extra token" ~code:"PASC-EP-E002"
    ~line:5 locked_pkh_extra_token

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
  (* FLAG (FAM-1, no locked spelling): the threshold-2 set below. The
     parse/opacity pins above are kept; bounded sets and [CountUnique]
     have no locked spelling. Lane 88 r22: the older-route spelling
     retires. *)
  assert_source_retires ~label:"older opaque pkh set" set_src;
  let upper = Bytes.to_string upper_a_bytes in
  let lower = Bytes.to_string lower_a_bytes in
  (* Scalar route: each exact signer authorizes only its own SignedBy.
     Locked twins keep the opacity verdicts (exact 28-byte keys). *)
  (* Lane 88 r13 (ADDENDUM 8(1), audit): the scalar gate carries the
     Spending cast. *)
  let locked_scalar hex =
    Printf.sprintf
      {|program OpaqueScalar;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  key: PaymentKeyHash =
    PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, key));
  accept
end.|}
      hex
  in
  let scalar_upper_old =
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
  let scalar_lower_old =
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
  (* Lane 88 r22: both older spellings retire (were admits keeping
     the opacity verdicts while disarmed); the opacity battery keeps on
     the locked twins. *)
  assert_source_retires ~label:"older scalar upper" scalar_upper_old;
  assert_source_retires ~label:"older scalar lower" scalar_lower_old;
  let au = assert_compile_ok "scalar upper" (locked_scalar upper_a_hex) in
  let al = assert_compile_ok "scalar lower" (locked_scalar lower_a_hex) in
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

(* Locked twins: malformed quoted hex refuses at the const grammar
   ([PASC-EP-E002] at line 6, measured via the product CLI before
   conversion; flat [PASC-P5-E005] → locked [PASC-EP-E002]). *)
let locked_malformed_hex bad =
  Printf.sprintf
    {|program BadHex;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash = '%s';
begin
  require(SignedBy(ctx.TxInfo, ben));
  accept
end.|}
    bad

let test_malformed_hex_length_at_literal _ =
  let bad = String.make 55 '0' in
  (* Lane 88 r22: the older spelling retires (was precise E005 at 3:29
     while disarmed). *)
  assert_cli_retired ~label:"pkh wrong length older route"
    (Printf.sprintf
       {|program BadLen;
params Context
const ben: PaymentKeyHash = "%s";
begin
  require Context.Tx.SignedBy(ben);
  accept
end.|}
       bad);
  assert_located_refusal ~label:"pkh wrong length" ~code:"PASC-EP-E002" ~line:6
    (locked_malformed_hex bad)

let test_malformed_hex_nonhex_at_literal _ =
  let bad = String.make 55 '0' ^ "g" in
  (* Lane 88 r22: the older spelling retires (was precise E005 at 3:29
     while disarmed). *)
  assert_cli_retired ~label:"pkh nonhex older route"
    (Printf.sprintf
       {|program BadHex;
params Context
const ben: PaymentKeyHash = "%s";
begin
  require Context.Tx.SignedBy(ben);
  accept
end.|}
       bad);
  assert_located_refusal ~label:"pkh nonhex" ~code:"PASC-EP-E002" ~line:6
    (locked_malformed_hex bad)

(* FLAG (FAM-1, no locked spelling): bounded-set const. The locked
   surface has no bounded sets or [CountUnique]; the behavior has no
   locked spelling. Lane 88 r22: the older-route spelling retires. *)
let test_bounded_set_const_no_locked_spelling_flagged _ =
  assert_source_retires ~label:"older bounded-set const"
    {|program StillSet;
params Context
type AuthorizerSet = set of PaymentKeyHash max 3;
const Authorizers: AuthorizerSet = set("070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3", "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15", "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb");
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;
  accept
end.|}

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

(* Locked twins: integer-tag dispatch (Claim=0/Cancel=1) carrying the
   same resolved scalar operands. The datatype-arm case syntax has no
   locked spelling; the operand-resolution behavior is kept (each twin
   compiles to the residual route with a real source map). *)
(* Lane 88 r13 (ADDENDUM 8(1), audit): the case arms carry the
   Spending cast at the entry. *)
let locked_fc05_scalar_source ~claim ~cancel =
  Printf.sprintf
    {|program VaultClaimCancelV2;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash =
    PaymentKeyHash('%s');
  cust: PaymentKeyHash =
    PaymentKeyHash('070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    0:
      require(SignedBy(ctx.TxInfo, %s));
      accept;
    1:
      require(SignedBy(ctx.TxInfo, %s));
      accept;
  end
end.|}
    ben_hex claim cancel

let test_fc05_scalar_const_claim_cancel_operands _ =
  (* Lane 88 r22: the older FC05 spelling retires (was admits with a
     real source map while disarmed); the map battery keeps on the
     locked twins. *)
  assert_source_retires ~label:"older FC05 scalar PKH operands" fc05_scalar_source;
  List.iter
    (fun (label, claim, cancel) ->
      let arts =
        assert_compile_ok label (locked_fc05_scalar_source ~claim ~cancel)
      in
      assert_equal ~msg:(label ^ ": residual mode") (Some Arts.Residual)
        arts.Arts.residual_mode;
      match arts.Arts.source_map_v3 with
      | None -> assert_failure (label ^ ": must emit a real source map")
      | Some map ->
          assert_bool (label ^ ": source map non-empty") (String.length map > 0))
    [
      ("FC05 claim ben / cancel cust", "ben", "cust");
      ("FC05 claim cust / cancel ben", "cust", "ben");
      ("FC05 both claim-shaped", "ben", "ben");
    ]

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
  (* FLAG (FAM-1, no locked spelling): the set compile/UPLC/eval below.
     The parse equivalence is kept above; bounded sets and [CountUnique]
     have no locked spelling. Lane 88 r22: both older-route spellings
     retire. *)
  assert_source_retires ~label:"older set(ben)" set_ben;
  assert_source_retires ~label:"older set(quoted hex)" set_hex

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
  (* FLAG (FAM-1, no locked spelling): the related-declaration note.
     Lane 88 r22: the older-route spelling retires (was precise E001
     at 4:1 while disarmed); the locked twin (shared with the duplicate
     test) reports the repeat once with no note. *)
  assert_cli_retired ~label:"duplicate scalar older route (note)" src;
  assert_located_refusal ~label:"duplicate scalar (note twin)"
    ~code:"PASC-EP-E013" ~line:8 locked_duplicate_scalar_const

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
  (* FLAG (FAM-1, no locked spelling): the FC03 unused-const route
     invariant. The locked surface has no bounded sets or [CountUnique]
     (the enrolled locked threshold example spells 2-of-3 with and/or
     legs instead); the route class has no locked spelling. Lane 88
     r22: both older-route spellings retire. *)
  assert_source_retires ~label:"older FC03 base" base;
  assert_source_retires ~label:"older FC03 + unused scalar" with_unused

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

(** Lane 88 r22 (twin 3/15): the CountUnique 2-of-3 threshold twin.
    The older route counted distinct authorized signers with a bounded
    walk (at most 8 signatories scanned per authorized key) and now
    retires at the product route; the locked forward spelling is the
    and/or-of-SignedBy composition over three declared key consts (the
    enrolled shape the FC03 note points at; bounded set types stay
    retired — locked has no set types). The battery proves
    verdict-for-verdict agreement of the two locked artifacts (default
    and -O1), including the 9-signatory edge: matches at scan
    positions 9+ are invisible to the bounded walk. *)

let thr_k1_hex =
  "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let thr_k2_hex =
  "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
let thr_k3_hex =
  "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"

let thr_decode hex =
  let n = String.length hex in
  Bytes.init (n / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2)))
  |> Bytes.to_string

let thr_k1 = thr_decode thr_k1_hex
let thr_k2 = thr_decode thr_k2_hex
let thr_k3 = thr_decode thr_k3_hex
let thr_junk i = Printf.sprintf "junk-%023d" i

let fc03_old_source =
  Printf.sprintf
    {|program CanonicalThresholdV2;
params Context
type AuthorizerSet = set of PaymentKeyHash max 3;
const Authorizers: AuthorizerSet = set("%s", "%s", "%s");
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;
  accept
end.|}
    thr_k1_hex thr_k2_hex thr_k3_hex

(** ADDENDUM 6(3): the threshold leg requires the Spending purpose cast. *)
let locked_threshold_source =
  Printf.sprintf
    {|program Threshold2of3;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  a: PaymentKeyHash = PaymentKeyHash('%s');
  b: PaymentKeyHash = PaymentKeyHash('%s');
  c: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(CountUniqueAtLeast(ctx.TxInfo, 8, 2, a, b, c));
  accept
end.|}
    thr_k1_hex thr_k2_hex thr_k3_hex

let thr_artifact_of ~label outcome =
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts
    when not
           (Cabol_backend.Diagnostic.has_error
              outcome.Cabol_backend.Compile.diagnostics) ->
      arts
  | _ ->
      assert_failure
        (label ^ ": did not compile: "
        ^ String.concat "\n"
            (List.map Cabol_backend.Diagnostic.to_string
               outcome.Cabol_backend.Compile.diagnostics))

let thr_ledger_off_policy () =
  match CPt.add_unchecked CPt.empty_cli "ledger-context" with
  | Error message -> assert_failure message
  | Ok cli -> CPt.merge ~cli ~source:[]

(* Lane 88 r22: the older threshold twin retires at the product route
   (default and -O1 alike), so the agreement battery below proves the
   verdicts of the locked artifacts the product route actually ships. *)
let compile_old_thr ~opt src =
  match opt with
  | None -> assert_source_retires ~label:"older threshold twin" src
  | Some level -> assert_source_retires_at ~level ~label:"older threshold twin" src

let compile_new_thr ~opt ~ledger src =
  let check_policy =
    if ledger then CPt.all_on else thr_ledger_off_policy ()
  in
  thr_artifact_of
    ~label:("locked threshold twin" ^ if ledger then " on" else " off")
    (match opt with
    | None -> Cabol_pascard.Pascard.compile_source ~check_policy src
    | Some level ->
        Cabol_pascard.Pascard.compile_source_with ~requested_optimization:level
          ~check_policy src)

let rec thr_render_data = function
  | U.Constr (tag, fields) ->
      Printf.sprintf "Constr %s [%s]" (Z.to_string tag)
        (String.concat ", " (List.map thr_render_data fields))
  | U.I n -> Printf.sprintf "I %s" (Z.to_string n)
  | U.B bytes ->
      let buf = Buffer.create 8 in
      Bytes.iter
        (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
        bytes;
      "B #" ^ Buffer.contents buf
  | U.DataList ds ->
      Printf.sprintf "List [%s]"
        (String.concat ", " (List.map thr_render_data ds))
  | U.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat ", "
           (List.map
              (fun (k, v) ->
                Printf.sprintf "(%s, %s)" (thr_render_data k)
                  (thr_render_data v))
              pairs))

let thr_arg_of_data d = Printf.sprintf "(con data (%s))" (thr_render_data d)

let thr_cost_of ~label arts ctx =
  match Env.cost_with_data ~data:(thr_arg_of_data ctx) arts.Arts.uplc_text with
  | Env.Measured_cost { cpu; memory } -> (cpu, memory)
  | Env.Uncosted reason ->
      assert_failure (label ^ ": uncosted: " ^ reason)

let run_fc03_threshold_twin ~label ~opt =
  (* Lane 88 r22: the older twin retires at the product route; the
     battery below agrees the two locked twins. *)
  compile_old_thr ~opt fc03_old_source;
  let off_arts = compile_new_thr ~opt ~ledger:false locked_threshold_source in
  let on_arts = compile_new_thr ~opt ~ledger:true locked_threshold_source in
  let check ~what wants ctx =
    let off_ev = Eval.evaluate_validator_with_data off_arts ctx in
    let on_ev = Eval.evaluate_validator_with_data on_arts ctx in
    let verdict ev =
      if Eval.is_unit_success ev then `Accept
      else if Eval.is_failure ev then `Reject
      else
        assert_failure
          (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
    in
    assert_equal ~msg:("twin-off/" ^ what) wants (verdict off_ev);
    assert_equal ~msg:("twin-on/" ^ what) wants (verdict on_ev)
  in
  let j i = thr_junk i in
  (* The 9-signatory edge: matches at scan positions 9+ were invisible
     to the retired bounded walk. Both rows assert raw agreement — the
     battery decides whether the edge bites. *)
  let nine_k1_7_k2_8 =
    [ j 1; j 2; j 3; j 4; j 5; j 6; j 7; thr_k1; thr_k2 ]
  in
  let ten_idx_8_9 =
    [ j 1; j 2; j 3; j 4; j 5; j 6; j 7; j 8; thr_k1; thr_k2 ]
  in
  List.iter
    (fun (name, wants, signatories) ->
      check ~what:name wants (spending ~signatories))
    [
      ("two-present", `Accept, [ thr_k1; thr_k2 ]);
      ("three-present", `Accept, [ thr_k1; thr_k2; thr_k3 ]);
      ("one-present", `Reject, [ thr_k1 ]);
      ("none", `Reject, []);
      ("extra-junk", `Accept, [ thr_k1; thr_k2; j 1; j 2 ]);
      ("early-pair-nine-total", `Accept, [ thr_k1; thr_k2; j 1; j 2; j 3; j 4; j 5 ]);
      ("dup-single", `Reject, [ thr_k1; thr_k1 ]);
      ("nine-k1idx7-k2idx8", `Reject, nine_k1_7_k2_8);
      ("ten-idx8-9", `Reject, ten_idx_8_9);
    ];
  (* Malformed-context rows (290 style): both locked twins validate
     the ScriptContext/TxInfo shape before the walk, so every
     misshapen context rejects on both artifacts. Rejection
     kind is check by construction on both sides (every walk and
     validation reject is an error term, never a builtin fault),
     so Eval-level verdict agreement pins it. *)
  let good_ctx = spending ~signatories:[ thr_k1; thr_k2 ] in
  let bad_outer_tag =
    match good_ctx with
    | U.Constr (_, fields) -> U.Constr (Z.of_int 99, fields)
    | d -> d
  in
  let short_txinfo =
    match good_ctx with
    | U.Constr (tag, _txinfo :: rest) ->
        U.Constr (tag, U.Constr (Z.zero, []) :: rest)
    | d -> d
  in
  List.iter
    (fun (name, ctx) -> check ~what:name `Reject ctx)
    [
      ("non-constr-context", U.I Z.zero);
      ("bad-outer-tag", bad_outer_tag);
      ("short-txinfo", short_txinfo);
    ];
  (* Lane 88 r12 (BL-1/B2), kept on the locked twins in r22: precise
     TxInfo envelope and ScriptInfo purpose/arity rows (the twin
     carries the Spending cast the retired threshold route defaulted
     to; the score walk checks the TxInfo tag itself and faults a
     short TxInfo, so every TxInfo mutant rejects on both artifacts;
     wrong-purpose ScriptInfo rejects on both artifacts; malformed
     ScriptInfo arity rejects on the checked artifact and accepts
     ledger-off; a non-Constr ScriptInfo faults both artifacts). The
     retired older route rejected every row below. *)
  let check3 ~what ~off ~on ctx =
    let show = function `Accept -> "accept" | `Reject -> "reject" in
    let verdict ev =
      if Eval.is_unit_success ev then `Accept
      else if Eval.is_failure ev then `Reject
      else
        assert_failure
          (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
    in
    assert_equal ~msg:("twin-off/" ^ what) ~printer:show off
      (verdict (Eval.evaluate_validator_with_data off_arts ctx));
    assert_equal ~msg:("twin-on/" ^ what) ~printer:show on
      (verdict (Eval.evaluate_validator_with_data on_arts ctx))
  in
  let txinfo_fields ctx =
    match ctx with
    | U.Constr (_, U.Constr (_, fields) :: _) -> fields
    | _ -> assert_failure "thr: TxInfo not Constr"
  in
  let with_txinfo tx ctx =
    match ctx with
    | U.Constr (sc_tag, _ :: sc_rest) -> U.Constr (sc_tag, tx :: sc_rest)
    | _ -> assert_failure "thr: ScriptContext not Constr"
  in
  let si_fields ctx =
    match ctx with
    | U.Constr (_, [ _; _; U.Constr (_, fields) ]) -> fields
    | _ -> assert_failure "thr: ScriptInfo not Constr"
  in
  let with_si si ctx =
    match ctx with
    | U.Constr (sc_tag, [ tx; rd; _ ]) -> U.Constr (sc_tag, [ tx; rd; si ])
    | _ -> assert_failure "thr: ScriptContext not Constr"
  in
  let drop_last fs =
    match List.rev fs with _ :: rest -> List.rev rest | [] -> []
  in
  let tfields = txinfo_fields good_ctx in
  let sfields = si_fields good_ctx in
  let tx tag fs =
    with_txinfo (U.Constr (Z.of_int tag, fs)) good_ctx
  in
  let si tag fs = with_si (U.Constr (Z.of_int tag, fs)) good_ctx in
  let policy28 = U.B (Bytes.make 28 'p') in
  let cred28 = U.Constr (Z.zero, [ U.B (Bytes.make 28 'q') ]) in
  List.iter
    (fun (name, off, on, ctx) -> check3 ~what:name ~off ~on ctx)
    [
      ("txinfo-tag1", `Reject, `Reject, tx 1 tfields);
      ("txinfo-arity15", `Reject, `Reject, tx 0 (drop_last tfields));
      ( "txinfo-arity17",
        `Reject,
        `Reject,
        tx 0 (tfields @ [ U.I Z.zero ]) );
      ( "txinfo-int",
        `Reject,
        `Reject,
        with_txinfo (U.I (Z.of_int 7)) good_ctx );
      ("si-minting", `Reject, `Reject, si 0 [ policy28 ]);
      ("si-rewarding", `Reject, `Reject, si 2 [ cred28 ]);
      ( "si-certifying",
        `Reject,
        `Reject,
        si 3
          [
            U.I Z.zero;
            U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]);
          ] );
      ( "si-voting",
        `Reject,
        `Reject,
        si 4 [ U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]) ] );
      ( "si-proposing",
        `Reject,
        `Reject,
        si 5 [ U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]) ] );
      ( "si-arity-plus1",
        `Accept,
        `Reject,
        si 1 (sfields @ [ U.I Z.zero ]) );
      ( "si-arity-minus1",
        `Accept,
        `Reject,
        si 1 (drop_last sfields) );
      ( "si-int",
        `Reject,
        `Reject,
        with_si (U.I (Z.of_int 7)) good_ctx );
    ];
  (* Cost report on the accept path (pluc emits no cost line for
     error-term failures, so reject paths are verdict-agreement
     only). Lane 88 r22: the retired older artifact no longer ships,
     so only the locked twins report costs. *)
  let accept_ctx = spending ~signatories:[ thr_k1; thr_k2 ] in
  let off_cost = thr_cost_of ~label:"twin-off/accept" off_arts accept_ctx in
  let on_cost = thr_cost_of ~label:"twin-on/accept" on_arts accept_ctx in
  Printf.printf "thr-twin uplc %s: off_len=%d on_len=%d\n%!" label
    (String.length off_arts.Arts.uplc_text)
    (String.length on_arts.Arts.uplc_text);
  (* UPLC sizes are reported alongside costs: the sizes track which
     -O1 unrolling fired. *)
  let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
  Printf.printf "thr-twin cost %s accept: off=%s on=%s\n%!" label
    (show off_cost) (show on_cost)

let test_fc03_threshold_twin _ = run_fc03_threshold_twin ~label:"default" ~opt:None

let test_fc03_threshold_twin_o1 _ =
  run_fc03_threshold_twin ~label:"-O1" ~opt:(Some OL.O1)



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
         "RESIDUAL undeclared bare name refuses E028 (FAM-2)"
         >:: test_residual_undeclared_bare_name_refuses;
         "hex-shaped bare name refused" >:: test_hex_shaped_bare_name_refused;
         "hex-shaped set member refused"
         >:: test_hex_shaped_set_member_no_locked_spelling_flagged;
         "set(bne)/set(ben) refuse E028 (FAM-2)"
         >:: test_set_short_labels_no_locked_spelling_flagged;
         "quoted 56-hex set member decodes 28 bytes"
         >:: test_quoted_56_hex_set_member_decodes;
         "declared bne const accepts decoded 28 bytes"
         >:: test_declared_bne_const_accepted;
         "set const name is wrong signer type"
         >:: test_set_const_name_no_locked_spelling_flagged;
         "duplicate scalar const" >:: test_duplicate_scalar_const;
         "scalar/set name collision has no locked spelling (FLAG)" >:: test_scalar_set_name_collision_no_locked_spelling_flagged;
         "scalar/param name collision has no locked spelling (FLAG)" >:: test_scalar_param_name_collision_no_locked_spelling_flagged;
         "wrong const type Lovelace" >:: test_wrong_const_type_lovelace;
         "Integer type kw has no locked spelling (FLAG)" >:: test_integer_type_kw_no_locked_spelling_flagged;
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
         "bounded-set const has no locked spelling (FLAG)" >:: test_bounded_set_const_no_locked_spelling_flagged;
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
         "FC03 2-of-3 threshold twin agrees (twin 3)" >:: test_fc03_threshold_twin;
         "FC03 2-of-3 threshold twin agrees at -O1 (twin 3)"
         >:: test_fc03_threshold_twin_o1;
       ]

let () = run_test_tt_main suite
