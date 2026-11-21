(** L39 — single-route self-test, now a plain lane-suite member.

    One parse / one check / one owned lower, for FC01, FC03, FC05, the
    family fallback, and the located-for-output entries. Runs the checks
    directly on every gate; the old [-linkall] + env handshake is gone.

    It reads cabol.karda's private CMIs (Compile_stage_probe,
    Semantic_specialization, Fc01_live_core) through the in-tree include
    path into the library objs dir — the PAS M27 pattern
    (cf. pascard_main binding the private Product_compile seam). Installed
    consumers cannot resolve those CMIs; the modules stay sealed out of the
    installed cabol.karda interface. *)

open Cabol_backend
open Cabol_karda

let fc01_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let fc05_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   custodian_signed: datum`custodian in tx`signatories\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: beneficiary_signed & unlocked & paid_enough\n\
   claim_action: redeemer`action = \"CLAIM\"\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"

let fc03_source =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 2\n\
   require[\"not enough signatories\"] enough"

(** Canonical syntax that cannot be a vector program either: owned flagship
    routes must keep the first Canonical_parse error without Vector_parse or a
    recovery reparse. *)
let owned_canonical_syntax_error_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = !!!\n\
   require[\"broken\"] matches"

let pkh name = Cabol_kernel.Types.Pub_key_hash.of_string name

(** FAM-1 note: the artifact/event-shape assertions that drove the
    retired routes are gone with them. *)

(* Coarse FC01 false positive: eight bindings and distinctive projections, but
   claim_ok is not paid_enough & unlocked, so exact recognition declines. *)
let coarse_false_positive_fc01_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough\n\
   require[\"vesting claim failed\"] claim_ok"

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

(** FAM-1: every source below drives a retired non-locked route. The
    [compile_located*] entries return the refusal as a diagnostic outcome;
    the [compile_auto]/[compile_expected_route] entries raise it. *)
let assert_retired_outcome ~label ~phrase outcome =
  match outcome.Compile.artifacts with
  | Some _ -> failwith (label ^ ": retired route must not compile")
  | None -> (
      match outcome.Compile.diagnostics with
      | [] -> failwith (label ^ ": expected a retirement diagnostic")
      | diagnostic :: _ ->
          let text = Diagnostic.to_string diagnostic in
          if not (includes text "KARD-SURFACE-RETIRED") then
            failwith (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ text);
          if not (includes text phrase) then
            failwith
              (label ^ ": expected retired phrase, got: " ^ text))

let assert_retired_raise ~label ~phrase f =
  match (try Ok (f ()) with Invalid_argument message -> Error message) with
  | Ok _ -> failwith (label ^ ": retired route must not compile")
  | Error message ->
      if not (includes message "KARD-SURFACE-RETIRED") then
        failwith
          (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message);
      if not (includes message phrase) then
        failwith (label ^ ": expected retired phrase, got: " ^ message)

let refuse_message outcome_or_exn =
  match outcome_or_exn with
  | Error msg -> msg
  | Ok outcome ->
      failwith
        (Printf.sprintf
           "coarse false-positive: expected fallback refusal, got artifacts=%b \
            diagnostics=%s"
           (Option.is_some outcome.Compile.artifacts)
           (String.concat "; "
              (List.map Diagnostic.to_string outcome.diagnostics)))

let check_coarse_false_positive_fc01 () =
  if !Surface.retirement_enabled then (

    let program =
      match Syntax.parse coarse_false_positive_fc01_source with
      | Ok program -> program
      | Error parse -> failwith parse.Syntax.message
    in
    (match Semantic_specialization.classify_coarse program with
     | Some Semantic_specialization.Fc01 -> ()
     | other ->
         failwith
           (Printf.sprintf
              "coarse false-positive: expected classify_coarse Fc01, got %s"
              (match other with
               | None -> "None"
               | Some Semantic_specialization.Fc03 -> "Fc03"
               | Some Semantic_specialization.Fc05 -> "Fc05"
               | Some Semantic_specialization.Fc01 -> "Fc01")));
    (match Semantic_specialization.classify program with
     | None -> ()
     | Some route ->
         failwith
           (Printf.sprintf
              "coarse false-positive: expected exact classify None, got %s"
              (match route with
               | Semantic_specialization.Fc01 -> "Fc01"
               | Semantic_specialization.Fc03 -> "Fc03"
               | Semantic_specialization.Fc05 -> "Fc05")));
    let specialization =
      { Fc01_live.beneficiary = pkh "single-route-coarse-fp-ben";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    let with_spec =
      try
        Ok
          (Surface.compile_auto ~path:"single-route-coarse-fp.karda"
             ~fc01_specialization:specialization coarse_false_positive_fc01_source)
      with Invalid_argument message -> Error message
    in
    let without_spec =
      try
        Ok
          (Surface.compile_auto ~path:"single-route-coarse-fp.karda"
             coarse_false_positive_fc01_source)
      with Invalid_argument message -> Error message
    in
    let with_msg = refuse_message with_spec in
    let without_msg = refuse_message without_spec in
    (* The coarse route is retired: both spellings refuse with
       KARD-SURFACE-RETIRED on the canonical array route. *)
    if not (includes with_msg "KARD-SURFACE-RETIRED") then
      failwith
        (Printf.sprintf
           "coarse false-positive with specialization: expected \
            KARD-SURFACE-RETIRED, got %S"
           with_msg);
    if not (includes with_msg "retired canonical array route") then
      failwith
        (Printf.sprintf
           "coarse false-positive with specialization: expected canonical \
            array phrase, got %S"
           with_msg);
    if with_msg <> without_msg then
      failwith
        (Printf.sprintf
           "coarse false-positive: enrolled specialization changed fallback \
            refusal (with=%S without=%S)"
           with_msg without_msg)
  ) else (

    let program =
      match Syntax.parse coarse_false_positive_fc01_source with
      | Ok program -> program
      | Error parse -> failwith parse.Syntax.message
    in
    (match Semantic_specialization.classify_coarse program with
     | Some Semantic_specialization.Fc01 -> ()
     | other ->
         failwith
           (Printf.sprintf
              "coarse false-positive: expected classify_coarse Fc01, got %s"
              (match other with
               | None -> "None"
               | Some Semantic_specialization.Fc03 -> "Fc03"
               | Some Semantic_specialization.Fc05 -> "Fc05"
               | Some Semantic_specialization.Fc01 -> "Fc01")));
    (match Semantic_specialization.classify program with
     | None -> ()
     | Some route ->
         failwith
           (Printf.sprintf
              "coarse false-positive: expected exact classify None, got %s"
              (match route with
               | Semantic_specialization.Fc01 -> "Fc01"
               | Semantic_specialization.Fc03 -> "Fc03"
               | Semantic_specialization.Fc05 -> "Fc05")));
    let specialization =
      { Fc01_live.beneficiary = pkh "single-route-coarse-fp-ben";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    let with_spec =
      try
        Ok
          (Surface.compile_auto ~path:"single-route-coarse-fp.karda"
             ~fc01_specialization:specialization coarse_false_positive_fc01_source)
      with Invalid_argument message -> Error message
    in
    let without_spec =
      try
        Ok
          (Surface.compile_auto ~path:"single-route-coarse-fp.karda"
             coarse_false_positive_fc01_source)
      with Invalid_argument message -> Error message
    in
    let with_msg = refuse_message with_spec in
    let without_msg = refuse_message without_spec in
    (* Fallback after exact decline is the pre-existing default-schema / route
       result — here unknown datum.beneficiary under the default schema — not an
       FC01-owned live refusal. *)
    if not (includes with_msg "KARD-E2001") then
      failwith
        (Printf.sprintf
           "coarse false-positive with specialization: expected fallback \
            KARD-E2001, got %S"
           with_msg);
    if includes with_msg "KARD-E24" then
      failwith
        (Printf.sprintf
           "coarse false-positive with specialization: FC01-owned refusal \
            leaked (%S); fallback must be preserved"
           with_msg);
    if with_msg <> without_msg then
      failwith
        (Printf.sprintf
           "coarse false-positive: enrolled specialization changed fallback \
            refusal (with=%S without=%S)"
           with_msg without_msg)
  )


(** Helpers for the older-route OFF branches below (main's verbatim bodies).
    The batch transplanter only restores helpers needed by main's test
    bodies, so these two — needed only by wrapped helpers' OFF branches —
    are restored here by hand, verbatim from main. *)
let require_artifacts_no_errors ~label outcome =
  match outcome.Compile.artifacts with
  | None ->
      let detail =
        match outcome.diagnostics with
        | [] -> "no diagnostics"
        | diagnostics ->
            String.concat "; "
              (List.map Diagnostic.to_string diagnostics)
      in
      failwith
        (Printf.sprintf
           "single-route %s: compile_auto produced no artifacts (%s)" label
           detail)
  | Some _ ->
      let errors =
        List.filter
          (fun diagnostic ->
            match diagnostic.Diagnostic.severity with
            | Diagnostic.Error -> true
            | _ -> false)
          outcome.diagnostics
      in
      if errors <> [] then
        failwith
          (Printf.sprintf
             "single-route %s: compile_auto returned error diagnostics: %s"
             label
             (String.concat "; " (List.map Diagnostic.to_string errors)))

let require_exact_sequence ~label ~expected actual =
  if actual <> expected then
    failwith
      (Printf.sprintf
         "single-route %s: expected events [%s] but got [%s]" label
         (Compile_stage_probe.string_of_events expected)
         (Compile_stage_probe.string_of_events actual))


let check_fc01 () =
  if !Surface.retirement_enabled then (

    let specialization =
      { Fc01_live.beneficiary = pkh "single-route-fc01-ben";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    assert_retired_raise ~label:"FC01" ~phrase:"retired canonical array route"
      (fun () ->
        Surface.compile_auto ~path:"single-route-fc01.karda"
          ~fc01_specialization:specialization fc01_source)
  ) else (

    let specialization =
      { Fc01_live.beneficiary = pkh "single-route-fc01-ben";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    let expected =
      [ Compile_stage_probe.Canonical_parse;
        Compile_stage_probe.Check;
        Compile_stage_probe.Lower_fc01 ]
    in
    let events, outcome =
      Compile_stage_probe.with_capture (fun () ->
          Surface.compile_auto ~path:"single-route-fc01.karda"
            ~fc01_specialization:specialization fc01_source)
    in
    require_artifacts_no_errors ~label:"FC01" outcome;
    require_exact_sequence ~label:"FC01" ~expected events
  )


let check_fc05 () =
  if !Surface.retirement_enabled then (

    let specialization =
      { Fc05_live.beneficiary = pkh "single-route-fc05-ben";
        custodian = pkh "single-route-fc05-cus";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    assert_retired_raise ~label:"FC05" ~phrase:"retired canonical array route"
      (fun () ->
        Surface.compile_auto ~path:"single-route-fc05.karda"
          ~fc05_specialization:specialization fc05_source)
  ) else (

    let specialization =
      { Fc05_live.beneficiary = pkh "single-route-fc05-ben";
        custodian = pkh "single-route-fc05-cus";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    let expected =
      [ Compile_stage_probe.Canonical_parse;
        Compile_stage_probe.Check;
        Compile_stage_probe.Lower_fc05 ]
    in
    let events, outcome =
      Compile_stage_probe.with_capture (fun () ->
          Surface.compile_auto ~path:"single-route-fc05.karda"
            ~fc05_specialization:specialization fc05_source)
    in
    require_artifacts_no_errors ~label:"FC05" outcome;
    require_exact_sequence ~label:"FC05" ~expected events
  )


let check_fc03 () =
  if !Surface.retirement_enabled then (

    assert_retired_raise ~label:"FC03" ~phrase:"retired canonical array route"
      (fun () -> Surface.compile_auto ~path:"single-route-fc03.karda" fc03_source)
  ) else (

    let expected =
      [ Compile_stage_probe.Canonical_parse;
        Compile_stage_probe.Check;
        Compile_stage_probe.Lower_fc03 ]
    in
    let events, outcome =
      Compile_stage_probe.with_capture (fun () ->
          Surface.compile_auto ~path:"single-route-fc03.karda" fc03_source)
    in
    require_artifacts_no_errors ~label:"FC03" outcome;
    require_exact_sequence ~label:"FC03" ~expected events
  )


(** Expected-route ownership must preserve the first canonical parse error:
    no Vector_parse retry and no Canonical_parse recovery. *)
let check_owned_canonical_syntax_error () =
  if !Surface.retirement_enabled then (

    let specialization =
      { Fc01_live.beneficiary = pkh "single-route-syntax-ben";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    assert_retired_raise ~label:"owned-canonical-syntax-error"
      ~phrase:"not the locked module form" (fun () ->
        Surface.compile_expected_route ~expected_route:`Fc01
          ~path:"single-route-owned-syntax.karda"
          ~fc01_specialization:specialization owned_canonical_syntax_error_source)
  ) else (

    let specialization =
      { Fc01_live.beneficiary = pkh "single-route-syntax-ben";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    let expected = [ Compile_stage_probe.Canonical_parse ] in
    let events, refused =
      Compile_stage_probe.with_capture (fun () ->
          try
            ignore
              (Surface.compile_expected_route ~expected_route:`Fc01
                 ~path:"single-route-owned-syntax.karda"
                 ~fc01_specialization:specialization
                 owned_canonical_syntax_error_source);
            None
          with Invalid_argument message -> Some message)
    in
    (match refused with
     | None ->
         failwith
           "owned canonical syntax error: expected Invalid_argument refusal"
     | Some message ->
         if not (includes message "KARD-E2000") then
           failwith
             (Printf.sprintf
                "owned canonical syntax error: expected KARD-E2000, got %S"
                message);
         if includes message "vector" then
           failwith
             (Printf.sprintf
                "owned canonical syntax error: vector diagnostic leaked (%S)"
                message));
    require_exact_sequence ~label:"owned-canonical-syntax-error" ~expected events
  )


(** The vector fallback is retired: the legacy vector source now refuses
    on the retired residual-vector route (datalog-style legs). *)
let check_unowned_vector_still_retried () =
  if !Surface.retirement_enabled then (

    let vector_source = "ASSERT \"owner\" IN SIGNERS\n" in
    let vector_path = "single-route-vector.karda" in
    let fc01 =
      { Fc01_live.beneficiary = pkh "single-route-vector-fc01";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    let fc05 =
      { Fc05_live.beneficiary = pkh "single-route-vector-ben";
        custodian = pkh "single-route-vector-cus";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    let compile_vector ~label ?fc01_specialization ?fc05_specialization () =
      assert_retired_raise ~label ~phrase:"retired residual-vector route"
        (fun () ->
          Surface.compile_auto ~path:vector_path ?fc01_specialization
            ?fc05_specialization vector_source)
    in
    compile_vector ~label:"unowned-vector" ();
    compile_vector ~label:"unowned-vector-fc01-spec" ~fc01_specialization:fc01 ();
    compile_vector ~label:"unowned-vector-fc05-spec" ~fc05_specialization:fc05 ()
  ) else (

    let vector_source = "ASSERT \"owner\" IN SIGNERS\n" in
    let vector_path = "single-route-vector.karda" in
    let fc01 =
      { Fc01_live.beneficiary = pkh "single-route-vector-fc01";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    let fc05 =
      { Fc05_live.beneficiary = pkh "single-route-vector-ben";
        custodian = pkh "single-route-vector-cus";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    let compile_vector ~label ?fc01_specialization ?fc05_specialization () =
      let events, outcome =
        Compile_stage_probe.with_capture (fun () ->
            Surface.compile_auto ~path:vector_path ?fc01_specialization
              ?fc05_specialization vector_source)
      in
      require_artifacts_no_errors ~label outcome;
      require_exact_sequence ~label
        ~expected:
          [ Compile_stage_probe.Canonical_parse; Compile_stage_probe.Vector_parse ]
        events;
      match outcome.Compile.artifacts with
      | Some artifact -> artifact
      | None -> failwith (label ^ ": missing artifacts after success check")
    in
    let baseline = compile_vector ~label:"unowned-vector" () in
    let with_fc01 =
      compile_vector ~label:"unowned-vector-fc01-spec"
        ~fc01_specialization:fc01 ()
    in
    let with_fc05 =
      compile_vector ~label:"unowned-vector-fc05-spec"
        ~fc05_specialization:fc05 ()
    in
    let require_identical_fallback ~label (other : Backend_artifacts.t) =
      if not (String.equal baseline.Backend_artifacts.uplc_text
                other.Backend_artifacts.uplc_text)
      then
        failwith (label ^ ": uplc_text diverged from unspecialized vector fallback");
      if not
           (String.equal baseline.Backend_artifacts.build_fingerprint
              other.Backend_artifacts.build_fingerprint)
      then
        failwith
          (label ^ ": build_fingerprint diverged from unspecialized vector fallback");
      if baseline.Backend_artifacts.uplc_compact_text
         <> other.Backend_artifacts.uplc_compact_text
      then
        failwith
          (label
           ^ ": uplc_compact_text diverged from unspecialized vector fallback");
      if baseline.Backend_artifacts.source_map_v3
         <> other.Backend_artifacts.source_map_v3
      then
        failwith
          (label ^ ": source_map_v3 diverged from unspecialized vector fallback");
      if baseline.Backend_artifacts.residual_mode
         <> other.Backend_artifacts.residual_mode
      then
        failwith
          (label ^ ": residual_mode diverged from unspecialized vector fallback")
    in
    require_identical_fallback ~label:"unowned-vector-fc01-spec" with_fc01;
    require_identical_fallback ~label:"unowned-vector-fc05-spec" with_fc05
  )


(** Additive {!Surface.compile_expected_route} library seam: one
    parse/check/lower for an explicit Expected route. CLI [--flagship]
    compile uses {!Surface.compile_auto} (GEN-8); this probe stays on the
    library Expected entry. Black-box CLI exit/stdout/artifact evidence
    lives in the source-truth suite, not here. *)
let check_flagship_orchestration_seam () =
  if !Surface.retirement_enabled then (

    let specialization =
      { Fc05_live.beneficiary = pkh "single-route-flagship-ben";
        custodian = pkh "single-route-flagship-cus";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    assert_retired_raise ~label:"flagship-orchestration"
      ~phrase:"retired canonical array route" (fun () ->
        Surface.compile_expected_route ~expected_route:`Fc05
          ~path:"single-route-flagship.karda"
          ~fc05_specialization:specialization fc05_source)

  (* Surface's hinted/owned path must pass the original checked program into
     lower_checked after using normalize_checked only as recognition proof.
     Feeding the normalized result would make source_checked lose source aliases. *)
  ) else (

    let specialization =
      { Fc05_live.beneficiary = pkh "single-route-flagship-ben";
        custodian = pkh "single-route-flagship-cus";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    let expected =
      [ Compile_stage_probe.Canonical_parse;
        Compile_stage_probe.Check;
        Compile_stage_probe.Lower_fc05 ]
    in
    let events, outcome =
      Compile_stage_probe.with_capture (fun () ->
          Surface.compile_expected_route ~expected_route:`Fc05
            ~path:"single-route-flagship.karda"
            ~fc05_specialization:specialization fc05_source)
    in
    require_artifacts_no_errors ~label:"flagship-orchestration" outcome;
    require_exact_sequence ~label:"flagship-orchestration" ~expected events

  (* Surface's hinted/owned path must pass the original checked program into
     lower_checked after using normalize_checked only as recognition proof.
     Feeding the normalized result would make source_checked lose source aliases. *)
  )

let aliased_fc01_source =
  "out_creds: credential' tx`outputs`address\n\
   beneficiary_matches: out_creds = datum`beneficiary\n\
   matching_values: tx`outputs`value where beneficiary_matches\n\
   value_sum: +/ matching_values\n\
   sum_lovelace: lovelace' value_sum\n\
   amount_reached: sum_lovelace >= datum`amount\n\
   deadline_reached: tx`validity`from >= datum`deadline\n\
   claim_predicate: amount_reached & deadline_reached\n\
   require[\"renamed claim message\"] claim_predicate"

let checked_binding_names checked =
  List.filter_map
    (function
      | Typed.Checked_binding binding ->
          Some binding.Typed.source_binding.Syntax.node.Syntax.name.Syntax.node
      | Typed.Checked_require _
      | Typed.Checked_require_always_accept _
      | Typed.Checked_params _ -> None)
    checked

let check_source_checked_provenance () =
  let specialization : Fc01_live_core.specialization =
    { beneficiary = pkh "single-route-provenance-ben";
      minimum = Z.of_int 5;
      deadline = Z.of_int 10 }
  in
  let program =
    match Syntax.parse aliased_fc01_source with
    | Ok program -> program
    | Error parse -> failwith parse.Syntax.message
  in
  let schema =
    match
      Typed.fc01_scalar_schema ~guard_id:"karda-public-fc01"
        ~source:"tx.outputs length" ()
    with
    | Ok schema -> schema
    | Error schema ->
        failwith (Printf.sprintf "%s: %s" schema.Typed.code schema.message)
  in
  let checked =
    match Typed.check_program ~schema program with
    | Ok checked -> checked
    | Error error ->
        failwith (Printf.sprintf "%s: %s" error.Typed.code error.message)
  in
  (match
     Semantic_specialization.normalize_checked Semantic_specialization.Fc01
       checked
   with
   | None ->
       failwith
         "source-checked provenance: expected normalize_checked Some (proof)"
   | Some normalized ->
       let source_names = checked_binding_names checked in
       let normalized_names = checked_binding_names normalized in
       if source_names = normalized_names then
         failwith
           "source-checked provenance: expected source aliases to differ from \
            canonical normalized names";
       (match
          Fc01_live_core.lower_checked ~path:"single-route-provenance.karda"
            ~guard_id:"karda-public-fc01" ~specialization
            ~source:aliased_fc01_source program checked
        with
        | Error error ->
            failwith
              (Printf.sprintf "source-checked provenance lower: %s: %s"
                 error.Typed.code error.message)
        | Ok plan ->
            let retained = checked_binding_names (Fc01_live_core.checked_program plan) in
            if retained <> source_names then
              failwith
                (Printf.sprintf
                   "source-checked provenance: expected source aliases [%s] \
                    but checked_program retained [%s]"
                   (String.concat "; " source_names)
                   (String.concat "; " retained));
            (* Counterexample: passing normalized would overwrite source_checked. *)
            (match
               Fc01_live_core.lower_checked ~path:"single-route-provenance.karda"
                 ~guard_id:"karda-public-fc01" ~specialization
                 ~source:aliased_fc01_source program normalized
             with
             | Error _ -> ()
             | Ok wrong ->
                 let lost =
                   checked_binding_names (Fc01_live_core.checked_program wrong)
                 in
                 if lost = source_names then
                   failwith
                     "source-checked provenance: passing normalized unexpectedly \
                      retained source aliases";
                 if lost <> normalized_names then
                   failwith
                     (Printf.sprintf
                        "source-checked provenance counterexample: expected \
                         canonical names [%s] after passing normalized, got [%s]"
                        (String.concat "; " normalized_names)
                        (String.concat "; " lost)))))


(** R3: exact {!Surface.compile_located_for_output} on FC00 always-accept must
    prepare once — one Canonical_parse, one family Check, one Lower_family. *)
let fc00_always_accept_source = "require_always_accept[\"always accept\"]\n"

let check_fc00_located_for_output () =
  if !Surface.retirement_enabled then (

    let outcome =
      Surface.compile_located_for_output ~path:"single-route-fc00.karda"
        ~output_file:"single-route-fc00.uplc" fc00_always_accept_source
    in
    assert_retired_outcome ~label:"FC00-located-for-output"
      ~phrase:"retired canonical array route" outcome
  ) else (

    let expected =
      [ Compile_stage_probe.Canonical_parse;
        Compile_stage_probe.Check;
        Compile_stage_probe.Lower_family ]
    in
    let events, outcome =
      Compile_stage_probe.with_capture (fun () ->
          Surface.compile_located_for_output ~path:"single-route-fc00.karda"
            ~output_file:"single-route-fc00.uplc" fc00_always_accept_source)
    in
    require_artifacts_no_errors ~label:"FC00-located-for-output" outcome;
    require_exact_sequence ~label:"FC00-located-for-output" ~expected events
  )


(** Optional R3 coverage: located FC01 specialization path when enrolled. *)
let check_fc01_located_for_output () =
  if !Surface.retirement_enabled then (

    let specialization =
      { Fc01_live.beneficiary = pkh "single-route-fc01-located-ben";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    let outcome =
      Surface.compile_located_for_output ~path:"single-route-fc01-located.karda"
        ~output_file:"single-route-fc01-located.uplc"
        ~fc01_specialization:specialization fc01_source
    in
    assert_retired_outcome ~label:"FC01-located-for-output"
      ~phrase:"retired canonical array route" outcome
  ) else (

    let specialization =
      { Fc01_live.beneficiary = pkh "single-route-fc01-located-ben";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    let expected =
      [ Compile_stage_probe.Canonical_parse;
        Compile_stage_probe.Check;
        Compile_stage_probe.Lower_fc01 ]
    in
    let events, outcome =
      Compile_stage_probe.with_capture (fun () ->
          Surface.compile_located_for_output ~path:"single-route-fc01-located.karda"
            ~output_file:"single-route-fc01-located.uplc"
            ~fc01_specialization:specialization fc01_source)
    in
    require_artifacts_no_errors ~label:"FC01-located-for-output" outcome;
    require_exact_sequence ~label:"FC01-located-for-output" ~expected events
  )


let () =
  check_fc00_located_for_output ();
  check_fc01_located_for_output ();
  check_fc01 ();
  check_fc03 ();
  check_fc05 ();
  check_owned_canonical_syntax_error ();
  check_unowned_vector_still_retried ();
  check_flagship_orchestration_seam ();
  check_coarse_false_positive_fc01 ();
  check_source_checked_provenance ();
  print_endline "single-route internal self-test passed"
