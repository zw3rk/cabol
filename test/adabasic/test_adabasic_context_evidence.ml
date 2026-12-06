(* Cost review round 1 (F3): the public CONTEXT route must retain nested
   field, redeemer and business-leg sites in the shipped source map.

   This compiles a datum + redeemer-match + legs source through the
   shipped public entry and asserts every nested site maps: each declared
   field's binder by exact generated name at its declaration line, plus a
   business-leg line and the redeemer-match line.

   Note: this route test pins end-to-end presence, not the F3
   discrimination itself — the backend map writer backfills names missing
   from the explicit inventory from CPS binding spans (compile.ml), so the
   shipped map looked complete even while the fragment inventory dropped
   the callback's evidence. The discriminating regressions live next to
   the helpers in test/backend/test_residual_sc_fragment.ml, where
   [to_source_map_locs] is observed directly: they fail on the old
   dummy-downstream wiring and pass with the callback downstream. *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Compile = Cabol_backend.Compile
module Diagnostic = Cabol_backend.Diagnostic
module Arts = Cabol_backend.Backend_artifacts
module Source_map = Cabol_backend.Source_map_v3_reader

let source_lines =
  [ "CONTRACT CtxEvidence";
    "TARGET Cardano.PlutusV3";
    "TYPE Claim AS CONSTR 0 ()";
    "TYPE Cancel AS CONSTR 1 ()";
    "TYPE VaultDatum AS RECORD";
    "  beneficiary AS PaymentKeyHash";
    "  custodian AS PaymentKeyHash";
    "  deadline AS PosixTime";
    "  minimum AS Lovelace";
    "END TYPE";
    "VALIDATOR Vault SPENDING";
    "CONTEXT Ctx AS SCRIPTCONTEXT";
    "WITH Ctx.SCRIPT AS SPENDING";
    "  WITH DATUM AS VaultDatum";
    "    MATCH Ctx.REDEEMER";
    "      WHEN AS Claim";
    "        REQUIRE TRANSACTION_SIGNED_BY(beneficiary)";
    "        REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(deadline)";
    "        REQUIRE VALUE_PAID_TO_AT_LEAST(beneficiary, minimum)";
    "        ACCEPT";
    "      WHEN AS Cancel";
    "        REQUIRE TRANSACTION_SIGNED_BY(custodian)";
    "        ACCEPT";
    "      WHEN OTHER";
    "        REJECT \"unknown vault action\"";
    "    END MATCH";
    "  END WITH";
    "END WITH";
    "END VALIDATOR";
    "END CONTRACT" ]

let source = String.concat "\n" source_lines ^ "\n"

let contains haystack needle =
  let n = String.length needle in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length haystack
      && (String.sub haystack i n = needle || loop (i + 1))
    in
    loop 0

(* Source Map v3 lines are 0-based; physical source lines are 1-based. *)
let map_line_of_substring needle =
  let rec loop index = function
    | [] -> assert_failure ("source has no line containing: " ^ needle)
    | line :: _ when contains line needle -> index
    | _ :: rest -> loop (index + 1) rest
  in
  loop 0 source_lines

let encoded_name text =
  let b = Buffer.create (String.length text * 3) in
  String.iter
    (fun c -> Buffer.add_string b (Printf.sprintf "x%02x" (Char.code c)))
    text;
  Buffer.contents b

(* The CONTEXT route scopes the validator as [adabasic-context-<name>]; the
   field binders are [datum_field_value] at the field index under the
   [datum-<field>] site, and the shared field-list binder is
   [datum_scope_datum_fields] under [datum-constr]. *)
let scope = "adabasic-context-vault"

let binder ~site ~role ~index =
  Printf.sprintf "a4g_%s_%s_%s_%d" (encoded_name scope) (encoded_name site)
    (encoded_name role) index

let field_binder field index =
  binder ~site:("datum-" ^ field) ~role:"datum_field_value" ~index

let envelope_binder =
  binder ~site:"datum-constr" ~role:"datum_scope_datum_fields" ~index:0

let compile_public () =
  let output_file = Filename.temp_file "context-evidence" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove output_file with Sys_error _ -> ())
    (fun () ->
      let outcome =
        Canonical.compile_source_for_output_with
          ~output_file ~filename:"context-evidence.abas" source
      in
      let diagnostics =
        String.concat "; "
          (List.map Diagnostic.to_string outcome.Compile.diagnostics)
      in
      assert_bool ("public compile has error diagnostics: " ^ diagnostics)
        (not (Diagnostic.has_error outcome.Compile.diagnostics));
      match outcome.Compile.artifacts with
      | None -> assert_failure "public compile produced no artifact"
      | Some artifacts -> artifacts)

let decode_of (artifacts : Arts.t) =
  match artifacts.Arts.source_map_v3 with
  | None -> assert_failure "artifact ships no Source Map v3"
  | Some json -> (
      match Source_map.decode ~empty_policy:Require_nonempty json with
      | Error error ->
          assert_failure ("shipped source map does not decode: " ^ error.message)
      | Ok decoded -> decoded)

let mappings_named name (decoded : Source_map.decoded) =
  List.filter
    (fun (mapping : Source_map.named_mapping) ->
      String.equal mapping.name name)
    decoded.Source_map.named_mappings

let mappings_at_line line (decoded : Source_map.decoded) =
  List.filter
    (fun (mapping : Source_map.named_mapping) ->
      mapping.original_line = line)
    decoded.Source_map.named_mappings

let test_nested_sites_survive _ =
  let decoded = decode_of (compile_public ()) in
  (* Every declared field's binder maps by exact generated name at its own
     declaration line. These binders lived only in the callback's evidence,
     so the old dummy-downstream wiring dropped every one of them. *)
  List.iter
    (fun (field, index, declaration) ->
      let expected = field_binder field index in
      let line = map_line_of_substring declaration in
      let found = mappings_named expected decoded in
      assert_bool
        (Printf.sprintf "field binder %s maps at declaration line %d" expected
           line)
        (List.exists
           (fun (mapping : Source_map.named_mapping) ->
             mapping.original_line = line)
           found))
    [ ("beneficiary", 0, "beneficiary AS PaymentKeyHash");
      ("custodian", 1, "custodian AS PaymentKeyHash");
      ("deadline", 2, "deadline AS PosixTime");
      ("minimum", 3, "minimum AS Lovelace") ];
  (* The shared envelope binder still maps: the wrapper ran once. *)
  assert_bool "shared envelope binder maps"
    (mappings_named envelope_binder decoded <> []);
  (* A business-leg line and the redeemer-match line map: the legs and the
     dispatch lived in the same dropped callback. *)
  assert_bool "business-leg line maps"
    (mappings_at_line
       (map_line_of_substring "TRANSACTION_SIGNED_BY(beneficiary)")
       decoded
    <> []);
  assert_bool "redeemer-match line maps"
    (mappings_at_line (map_line_of_substring "MATCH Ctx.REDEEMER") decoded
    <> [])

let suite =
  "adabasic-context-evidence"
  >::: [ "nested field, redeemer and business-leg sites survive"
         >:: test_nested_sites_survive ]

let () = run_test_tt_main suite
