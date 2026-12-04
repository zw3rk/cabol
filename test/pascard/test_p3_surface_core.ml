open OUnit2

module S = Cabol_pascard.Surface_ast
module E = Cabol_pascard.Flagship_envelope
module Smoke = Cabol_pascard.Pascard

(* Lane 88 r22 DO(2): the Surface_resolve legs (mixed-case, duplicates,
   scoped constructors, parallel determinism) went with the deleted
   product module. The Surface_ast span pin above and the product-route
   retirement pins below are unchanged. *)

let position ?(offset = 0) line column = { S.offset; line; column }

let span ?(filename = "surface.pas") line column width =
  {
    S.filename;
    start_pos = position ~offset:0 line column;
    end_pos = position ~offset:width line (column + width);
  }

let contains ~needle haystack =
  let needle_length = String.length needle in
  let haystack_length = String.length haystack in
  let rec search index =
    if index + needle_length > haystack_length then false
    else if String.sub haystack index needle_length = needle then true
    else search (index + 1)
  in
  needle_length = 0 || search 0


let artifact_of_outcome label outcome =
  assert_bool (label ^ ": no error diagnostics")
    (not
       (Cabol_backend.Diagnostic.has_error
          outcome.Cabol_backend.Compile.diagnostics));
  match outcome.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None -> assert_failure (label ^ ": no artifact")

let compile_v1_source ?config ?purpose src =
  Pascard_legacy_regression.Pascard_legacy.compile_source_v1 ?config ?purpose src

let assert_public_v2_rejects label source =
  let outcome = Smoke.compile_source source in
  assert_equal ~msg:(label ^ ": no public artifacts") None
    outcome.Cabol_backend.Compile.artifacts;
  assert_bool (label ^ ": public v2 rejection")
    (Cabol_backend.Diagnostic.has_error outcome.Cabol_backend.Compile.diagnostics)

(** Lane 88 r22: every non-locked source retires at the product route
    with the single located retirement diagnostic and no artifact. *)
let retire_code = "PASC-SURFACE-RETIRED"

let retire_message =
  "older PasCard surface is not supported; write the locked surface \
   instead: `uses PlutusV3;` with `plutus v3;`, typed `params`, and entry \
   casts - see examples/pascard/README.md for the supported shape"

let assert_public_retires ~label source =
  let outcome = Smoke.compile_source source in
  assert_equal ~msg:(label ^ ": retired source produces no artifact") None
    outcome.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error)
      outcome.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error diagnostic")
    ~printer:string_of_int 1 (List.length errors);
  let d = List.hd errors in
  assert_equal ~msg:(label ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) retire_code
    d.Cabol_backend.Diagnostic.code;
  assert_equal ~msg:(label ^ ": the retirement message")
    ~printer:(fun s -> s) retire_message
    d.Cabol_backend.Diagnostic.message;
  match d.Cabol_backend.Diagnostic.primary with
  | None -> assert_failure (label ^ ": retire diagnostic unlocated")
  | Some loc ->
      assert_equal ~msg:(label ^ ": primary line") ~printer:string_of_int 1
        loc.Cabol_backend.Diagnostic.line_start;
      assert_equal ~msg:(label ^ ": primary col start")
        ~printer:string_of_int 1 loc.Cabol_backend.Diagnostic.col_start;
      assert_equal ~msg:(label ^ ": primary col end") ~printer:string_of_int
        2 loc.Cabol_backend.Diagnostic.col_end

let test_public_fc01_typed_artifact_identity _ =
  (* Lane 88 r22: the canonical FC01 source is not the locked surface,
     so the public route retires it with the single retirement
     diagnostic and no artifact. The internal canonical route is deleted
     (r22 dedicated deletion lane): nothing compiles that source — the
     parity below is gone by design (lane 88 r26). *)
  assert_public_retires ~label:"FC01" E.fc01_source

let test_public_fc01_same_artifact_differential _ =
  (* Lane 88 r22: the public route retires the canonical FC01 source.
     The accept/reject differential now lives on the locked route. *)
  assert_public_retires ~label:"public FC01 differential" E.fc01_source

let test_public_fc01_typed_authority_fail_closed _ =
  (* FAM-2: the reordered twin declares ben as the frozen credential, so
     its plan still matches the canonical FC01 plan. *)
  let reordered =
    "program CanonicalClaimV2;\n"
    ^ "params Context\n"
    ^ "const ben: PaymentKeyHash = \"82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b\";\n"
    ^ "begin\n"
    ^ "  require Context.Validity.StartsAtOrAfter(1000);\n"
    ^ "  require Context.Tx.SignedBy(ben);\n"
    ^ "  require Context.Tx.ValuePaidToAtLeast(ben, 40);\n"
    ^ "  accept\n"
    ^ "end.\n"
  in
  (* Lane 88 r22: both the reordered twin and the changed-payment
     variant retire at the public route. Plan comparison and evaluation
     now live on the locked route. *)
  assert_public_retires ~label:"public reordered FC01" reordered;
  let changed_source =
    Str.global_replace (Str.regexp_string "(ben, 40)") "(ben, 41)" reordered
  in
  assert_public_retires ~label:"changed FC01 payment" changed_source

let test_public_fc03_typed_artifact_identity_and_differential _ =
  (* Lane 88 r22: the canonical FC03 source is not the locked surface,
     so the public route retires it with the single retirement
     diagnostic and no artifact. *)
  assert_public_retires ~label:"FC03" E.fc03_source

let test_public_fc03_typed_authority_fail_closed _ =
  let near_miss =
    "program CanonicalThreshold;;\n"
    ^ "begin\n"
    ^ "  require Context.Tx.SignerCountAtLeast(2, a1, a2, a3);\n"
    ^ "  accept\n"
    ^ "end.\n"
  in
  let outcome = Smoke.compile_source near_miss in
  assert_equal ~msg:"doubled-header FC03 rejected by v2 surface" None
    outcome.Cabol_backend.Compile.artifacts;
  assert_bool "doubled-header FC03 has located error"
    (Cabol_backend.Diagnostic.has_error outcome.Cabol_backend.Compile.diagnostics)

let test_public_fc03_same_name_non_candidates _ =
  let assert_public_rejects label source =
    assert_public_v2_rejects (label ^ " public") source
  in
  assert_public_rejects "Wirth scalar CanonicalThreshold"
    ("program CanonicalThreshold;\n"
     ^ "begin\n"
     ^ "  require (1 = 1);\n"
     ^ "  accept\n"
     ^ "end.\n");
  assert_public_rejects "line-form CanonicalThreshold"
    ("program CanonicalThreshold\n"
     ^ "require-eq 1 1\n"
     ^ "accept\n");
  assert_public_rejects "legacy FC01 alias"
    ("program LegacyClaim\n"
     ^ "require-tx-signed-by ben\n"
     ^ "require-tx-lower-bound 1000\n"
     ^ "require-tx-value-paid-to ben 40\n"
     ^ "accept\n")

let test_public_line_form_canonical_claim_non_regression _ =
  let source =
    "program CanonicalClaim\n"
    ^ "require-tx-signed-by ben\n"
    ^ "require-tx-lower-bound 1000\n"
    ^ "require-tx-value-paid-to ben 40\n"
    ^ "accept\n"
  in
  assert_public_v2_rejects "line-form CanonicalClaim public" source;
  ignore
    (artifact_of_outcome "line-form CanonicalClaim internal v1"
       (compile_v1_source source))

let test_public_wirth_scalar_canonical_claim_non_regression _ =
  let source =
    "program CanonicalClaim;\n"
    ^ "begin\n"
    ^ "  require (1 = 1);\n"
    ^ "  accept\n"
    ^ "end.\n"
  in
  assert_public_v2_rejects "Wirth scalar CanonicalClaim public" source;
  ignore
    (artifact_of_outcome "Wirth scalar CanonicalClaim internal v1"
       (compile_v1_source source))

let test_exact_spans_and_z _ =
  let filename = "examples/p3.pas" in
  let source_span = span ~filename 4 9 4 in
  let e = S.Integer_literal { value = Z.of_string "12345678901234567890"; span = source_span } in
  assert_equal filename source_span.filename;
  assert_equal 4 source_span.start_pos.line;
  assert_equal 9 source_span.start_pos.column;
  assert_equal 4 source_span.end_pos.line;
  assert_equal 13 source_span.end_pos.column;
  assert_equal (Z.of_string "12345678901234567890")
    (match e with S.Integer_literal { value; _ } -> value | _ -> Z.zero)


let test_public_flagship_parallel_determinism _ =
  (* Lane 88 r22: the public route retires the canonical flagship
     sources, so parallel compilation stays deterministic by reporting
     the identical single retirement diagnostic with no artifact on
     every worker. *)
  let retire_signature ~label outcome =
    (match outcome.Cabol_backend.Compile.artifacts with
    | None -> ()
    | Some _ ->
        assert_failure (label ^ ": retired source produced an artifact"));
    String.concat " | "
      (List.map Cabol_backend.Diagnostic.to_string
         outcome.Cabol_backend.Compile.diagnostics)
  in
  let check_baseline ~label baseline =
    assert_bool (label ^ ": baseline carries the retirement diagnostic")
      (contains ~needle:retire_code baseline);
    assert_bool (label ^ ": baseline names the locked surface")
      (contains ~needle:"locked surface" baseline)
  in
  let fc01_baseline = retire_signature ~label:"FC01 sequential baseline"
      (Smoke.compile_source E.fc01_source) in
  check_baseline ~label:"FC01 sequential baseline" fc01_baseline;
  let fc03_baseline = retire_signature ~label:"FC03 sequential baseline"
      (Smoke.compile_source E.fc03_source) in
  check_baseline ~label:"FC03 sequential baseline" fc03_baseline;
  let jobs =
    Array.init 32 (fun slot ->
        let kind, index, source =
          if slot < 16 then "FC01", slot + 1, E.fc01_source
          else "FC03", slot - 15, E.fc03_source
        in
        (kind, index,
         Domain.spawn (fun () ->
             try Ok (Smoke.compile_source source)
             with exn -> Error (Printexc.to_string exn))))
  in
  let joined =
    Array.to_list jobs
    |> List.map (fun (kind, index, domain) ->
           let result =
             try Domain.join domain
             with exn -> Error (Printexc.to_string exn)
           in
           (kind, index, result))
  in
  let failures = ref [] in
  List.iter
    (fun (kind, index, result) ->
      let label = Printf.sprintf "%s worker %d" kind index in
      match result with
      | Error message -> failures := (label ^ ": " ^ message) :: !failures
      | Ok outcome -> (
          match
            (try Ok (retire_signature ~label outcome)
             with exn -> Error (Printexc.to_string exn))
          with
          | Error message -> failures := (label ^ ": " ^ message) :: !failures
          | Ok signature ->
              let baseline = if kind = "FC01" then fc01_baseline else fc03_baseline in
              if not (String.equal baseline signature) then
                failures :=
                  (label ^ ": retirement signature mismatch") :: !failures))
    joined;
  match List.rev !failures with
  | [] -> ()
  | failures -> assert_failure (String.concat "\n" failures)

(* Lane 88 r22 pass-2: the Surface_bridge / Canonical_v2 legs went with
   the retired route (bridge error shapes, V2.parse shapes, V2.pretty
   round-trips). Lane 88 r22 DO(2): the Surface_resolve legs went with
   the deleted product module. The product-route retirement pins above
   are unchanged. *)

let suite =
  "p3-surface-core"
  >::: [
         "exact spans and Z" >:: test_exact_spans_and_z;
         "public flagship parallel determinism" >:: test_public_flagship_parallel_determinism;
         "public FC01 typed artifact identity" >:: test_public_fc01_typed_artifact_identity;
         "public FC01 same-artifact differential" >:: test_public_fc01_same_artifact_differential;
         "public FC01 typed authority fail-closed" >:: test_public_fc01_typed_authority_fail_closed;
         "public FC03 typed artifact identity and differential"
         >:: test_public_fc03_typed_artifact_identity_and_differential;
         "public FC03 typed authority fail-closed"
         >:: test_public_fc03_typed_authority_fail_closed;
         "public FC03 same-name non-candidates"
         >:: test_public_fc03_same_name_non_candidates;
         "public line-form CanonicalClaim non-regression"
         >:: test_public_line_form_canonical_claim_non_regression;
         "public Wirth scalar CanonicalClaim non-regression"
         >:: test_public_wirth_scalar_canonical_claim_non_regression;
       ]

let () = run_test_tt_main suite
