(** L39 — single-route self-test, now a plain lane-suite member.

    One parse / one check / one owned lower, for FC01, FC03, FC05, the
    family fallback, and the located-for-output entries. Runs the checks
    directly on every gate; the old [-linkall] + env handshake is gone.

    It reads cabol.karda's private CMIs (Compile_stage_probe,
    Semantic_specialization) through the in-tree include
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
  (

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
  )


(** Helpers for the older-route OFF branches below (main's verbatim bodies).
    The batch transplanter only restores helpers needed by main's test
    bodies, so these two — needed only by wrapped helpers' OFF branches —
    are restored here by hand, verbatim from main. *)





let check_fc01 () =
  (

    let specialization =
      { Fc01_live.beneficiary = pkh "single-route-fc01-ben";
        minimum = Z.of_int 5;
        deadline = Z.of_int 10 }
    in
    assert_retired_raise ~label:"FC01" ~phrase:"retired canonical array route"
      (fun () ->
        Surface.compile_auto ~path:"single-route-fc01.karda"
          ~fc01_specialization:specialization fc01_source)
  )


let check_fc05 () =
  (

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
  )


let check_fc03 () =
  (

    assert_retired_raise ~label:"FC03" ~phrase:"retired canonical array route"
      (fun () -> Surface.compile_auto ~path:"single-route-fc03.karda" fc03_source)
  )


(** Expected-route ownership must preserve the first canonical parse error:
    no Vector_parse retry and no Canonical_parse recovery. *)
let check_owned_canonical_syntax_error () =
  (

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
  )


(** The vector fallback is retired: the legacy vector source now refuses
    on the retired residual-vector route (datalog-style legs). *)
let check_unowned_vector_still_retried () =
  (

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
  )


(** Additive {!Surface.compile_expected_route} library seam: one
    parse/check/lower for an explicit Expected route. CLI [--flagship]
    compile uses {!Surface.compile_auto} (GEN-8); this probe stays on the
    library Expected entry. Black-box CLI exit/stdout/artifact evidence
    lives in the source-truth suite, not here. *)
let check_flagship_orchestration_seam () =
  (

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

(** FAM-1: the retired Fc01 lowerer's source-checked provenance assertions are
    gone with the route ([Fc01_live_core] deleted). The aliased FC01 shape
    still pins retirement: the Expected FC01 entry raises the located
    KARD-SURFACE-RETIRED and writes no artifact. *)
let check_source_checked_provenance () =
  let specialization =
    { Fc01_live.beneficiary = pkh "single-route-provenance-ben";
      minimum = Z.of_int 5;
      deadline = Z.of_int 10 }
  in
  assert_retired_raise ~label:"source-checked-provenance"
    ~phrase:"retired canonical array route" (fun () ->
      Surface.compile_expected_route ~expected_route:`Fc01
        ~path:"single-route-provenance.karda"
        ~fc01_specialization:specialization aliased_fc01_source)


(** R3: exact {!Surface.compile_located_for_output} on FC00 always-accept must
    prepare once — one Canonical_parse, one family Check, one Lower_family. *)
let fc00_always_accept_source = "require_always_accept[\"always accept\"]\n"

let check_fc00_located_for_output () =
  (

    let outcome =
      Surface.compile_located_for_output ~path:"single-route-fc00.karda"
        ~output_file:"single-route-fc00.uplc" fc00_always_accept_source
    in
    assert_retired_outcome ~label:"FC00-located-for-output"
      ~phrase:"retired canonical array route" outcome
  )


(** Optional R3 coverage: located FC01 specialization path when enrolled. *)
let check_fc01_located_for_output () =
  (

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
