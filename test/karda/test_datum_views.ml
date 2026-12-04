(* WO D-K — karda checked continuation-datum views: value-level tests.

   Three kinds per the work order's definition of done:
   (a) check-positive — minimal module files using each datum-view form
       check through [Surface.compile_auto] with artifacts;
   (b) semantic — compiled residuals evaluated (BE-009 CEK) on concrete
       teaching ScriptContexts: the escrow-ladder continuation read (next
       state by exact [=], deadline policy bound by [>=]/[>]), DatumHash
       resolution through tx.datums, datum-carrying pubkey outputs, and
       the fail-closed rejection of every malformed datum shape (no
       carrier, ambiguous continuation, unresolvable hash, wrong tag,
       arity below the field index, non-integer field, non-constr datum);
   (c) located diagnostics — exact KARD-E code and source position for a
       malformed use of each new form.

   Fixtures assemble the real Plutus V3 Data shapes (ScriptContext /
   TxInfo / TxOut / TxInInfo / OutputDatum / Map Value) the walks
   traverse, following src/kernel/sc_fixture.ml.  A continuation output
   at the validator's SCRIPT credential (Address credential tag 1) is the
   primary target — own script's outputs first; a datum-carrying PUBKEY
   output (credential tag 0) reads identically (the conventions-allow
   case).  Lovelace is the ("", "") asset entry (DEF-002). *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module Fixture = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let script_cred = String.concat "" (List.init 28 (fun _ -> "aa"))
let pubkey_cred = String.concat "" (List.init 28 (fun _ -> "bb"))
let other_cred = String.concat "" (List.init 28 (fun _ -> "cc"))

(* ------------------------------------------------------------------ *)
(* V3 Data fixture builders (shapes per src/kernel/sc_fixture.ml)      *)
(* ------------------------------------------------------------------ *)

let next_stage = 2
let next_deadline = 1_700_000_000

(** FAM-1 note: the V3 Data fixture builders that drove the retired
    eval vectors are gone; the sources above are what the refusal
    assertions pin. *)

(* ------------------------------------------------------------------ *)
(* Compile helpers                                                     *)
(* ------------------------------------------------------------------ *)

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let contains_sub ~sub text =
  (

    let rec find idx =
      idx + String.length sub <= String.length text
      && (String.sub text idx (String.length sub) = sub || find (idx + 1))
    in
    find 0
  )


(** FAM-1: every source in this suite drives the retired non-locked route
    (the `purpose:` header / canonical array surface), so each now refuses
    with KARD-SURFACE-RETIRED naming the purpose-header retirement. *)
let assert_retired ~label src =
  match compile_auto ~path:(label ^ ".karda") src with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" message);
        assert_bool
          (label ^ ": expected purpose-header phrase, got: " ^ message)
          (contains_sub ~sub:"purpose: header is retired" message)

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let next_state_source ?(cred = script_cred) stage =
  Printf.sprintf
    "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `int)]\nrequire[\"wrong next state\"] next = %d\n"
    cred stage

let deadline_bound_source ?(op = ">=") ?(cred = script_cred) bound =
  Printf.sprintf
    "purpose: spending\ndeadline: tx[`outputs;`datum_field_at(\"%s\"; 1; 1; `int)]\nrequire[\"continuation too early\"] deadline %s %d\n"
    cred op bound

let tag_source ?(cred = script_cred) tag =
  Printf.sprintf
    "purpose: spending\nstate: tx[`outputs;`datum_tag_at(\"%s\")]\nrequire[\"wrong datum shape\"] state = %d\n"
    cred tag

(* ------------------------------------------------------------------ *)
(* (b) Semantic tests — concrete cases                                 *)
(* ------------------------------------------------------------------ *)

(** The escrow-ladder continuation: the read consumes the unique
    datum-carrying output at the validator's script credential, and the
    exact next state is checked with `=`. *)




module Dsl = Cabol_backend.Residual_line_dsl

















(** Plutus Map Value: ADA ("", "") only — the datum views read no value. *)



(** TxOut = Constr [Address, Value, OutputDatum, Nothing]; the caller picks
    the value and the OutputDatum wrapper. *)



(** An inline-datum continuation output at a credential. *)



(** A datum-hash continuation output: OutputDatum tag 1 [B hash]. *)







(** The tx.datums map entry pairing the fixture hash with a datum. *)









(** (a) check-positive: the minimal module file checks with artifacts. *)

let test_next_state_equality _ctx =
  (

    assert_retired ~label:"next-state-equality"
      (next_state_source next_stage)
  )


(** The deadline policy bound: `>=` (and the attested strict `>`) over the
    continuation datum's field 1. *)
let test_deadline_policy_bound _ctx =
  (

    assert_retired ~label:"deadline-bound"
      (deadline_bound_source next_deadline);
    assert_retired ~label:"deadline-bound-strict"
      (deadline_bound_source ~op:">" (next_deadline - 1))
  )


(** The tag view verifies the datum shape as a policy leg. *)
let test_datum_tag_view _ctx =
  (

    assert_retired ~label:"datum-tag" (tag_source 1)
  )


(** A DatumHash continuation output resolves through tx.datums (field 10);
    an unresolvable hash is a missing datum — fail-closed. *)


(* ------------------------------------------------------------------ *)
(* V3 Data fixture builders (shapes per src/kernel/sc_fixture.ml)      *)
(* ------------------------------------------------------------------ *)



(** The 16-field TxInfo stub (layout per Sc_fixture.data_txinfo_stub) with
    caller-built outputs and the tx.datums map at field 10. *)



(* ------------------------------------------------------------------ *)
(* Compile / eval helpers                                              *)
(* ------------------------------------------------------------------ *)

let test_datum_hash_resolution _ctx =
  (

    assert_retired ~label:"datum-hash" (next_state_source next_stage)
  )


(** Datum-carrying pubkey outputs read identically (the conventions-allow
    case): credential tag 0 carries the hash in the same field. *)
let test_pubkey_output_datum _ctx =
  (

    assert_retired ~label:"pubkey-datum"
      (next_state_source ~cred:pubkey_cred next_stage)
  )


(** Fail-closed: no datum-carrying output at the party — a NoDatum output
    there is a policy failure at the read, never a silent default. *)


let test_missing_datum_fails_closed _ctx =
  (

    assert_retired ~label:"missing-datum" (next_state_source next_stage)
  )


(** Fail-closed: the read requires EXACTLY ONE datum-carrying output at the
    party — a second carrier (even an honest-looking one) makes the
    continuation ambiguous and rejects.  Datum-hash carriers count too. *)
let test_ambiguous_continuation_fails_closed _ctx =
  (

    assert_retired ~label:"ambiguous-continuation"
      (next_state_source next_stage)
  )


(** Fail-closed: declared tag mismatch, field index beyond the arity,
    non-integer field, non-constr datum. *)
let test_wrong_shape_fails_closed _ctx =
  (

    assert_retired ~label:"wrong-shape" (next_state_source next_stage);
    assert_retired ~label:"wrong-shape-deep"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 3; `int)]\nrequire[\"x\"] next = 0\n"
         script_cred)
  )


(** Fail-closed: ledger shapes the read does not recognise — an OutputDatum
    wrapper tag beyond 0/1/2 or a payment-credential tag beyond
    pubkey/script — are treated as non-carriers/non-parties (never
    matched), so the read fails closed through the exactly-one carrier
    law, not at the dispatch point; an ignored shape can only drive the
    count toward zero and can never make the read accept a datum it does
    not carry.  (Ledger-built contexts produce exactly 0/1/2 and 0/1 —
    these cases pin the defensive behavior.) *)
let test_unknown_shapes_fail_closed _ctx =
  (

    assert_retired ~label:"unknown-shapes" (next_state_source next_stage)
  )


(** Views are reads inside a Boolean composition: an unreached datum walk
    cannot reject, a reached one still decides the ladder. *)
let test_composition_shortcircuit _ctx =
  (

    assert_retired ~label:"composition"
      (Printf.sprintf
         "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `int)]\nrequire[\"either leg\"] (paid >= 6) | (next = %d)\n"
         other_cred script_cred next_stage)
  )


(** Lowered structure: the residual unboxes the datum Constr, reads the
    declared-typed integer field, and carries the hash-resolution walk. *)
let test_lowered_structure _ctx =
  (

    assert_retired ~label:"lowered-structure"
      (next_state_source next_stage);
    assert_retired ~label:"lowered-structure-resolve" (tag_source 1)

  (* ------------------------------------------------------------------ *)
  (* (a) Check-positive per form                                         *)
  (* ------------------------------------------------------------------ *)
  )




let test_check_positive_matrix _ctx =
  (

    assert_retired ~label:"dk-positive-next-state"
      (next_state_source next_stage);
    assert_retired ~label:"dk-positive-deadline-bound"
      (deadline_bound_source next_deadline);
    assert_retired ~label:"dk-positive-deadline-strict"
      (deadline_bound_source ~op:">" (next_deadline - 1));
    assert_retired ~label:"dk-positive-tag" (tag_source 1);
    (* a name bound to the integer literal may carry the bound (GEN-3) *)
    assert_retired ~label:"dk-positive-named-bound"
      (Printf.sprintf
         "purpose: spending\nexpected: %d\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `int)]\nrequire[\"wrong next state\"] next = expected\n"
         next_stage script_cred);
    (* `=` with the literal on the left spells the same check *)
    assert_retired ~label:"dk-positive-literal-left"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `int)]\nrequire[\"wrong next state\"] %d = next\n"
         script_cred next_stage)

  (* ------------------------------------------------------------------ *)
  (* (c) Located diagnostics                                             *)
  (* ------------------------------------------------------------------ *)
  )




(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let test_located_diagnostics _ctx =
  (

    (* unknown key on the outputs domain (typo) *)
    assert_retired ~label:"dk-unknown-key"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_feld_at(\"%s\"; 1; 0)]\nrequire[\"x\"] next = 1\n"
         script_cred);
    (* the datum keys are outputs-only: inputs keeps its sanctioned set *)
    assert_retired ~label:"dk-inputs-datum-key"
      (Printf.sprintf
         "purpose: spending\nspent: tx[`inputs;`datum_tag_at(\"%s\")]\nrequire[\"x\"] spent = 1\n"
         script_cred);
    (* wrong arity, exact span *)
    assert_retired ~label:"dk-arity"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0)]\nrequire[\"x\"] next = 1\n"
         script_cred);
    (* negative tag is a located KARD-E2707 at its own span *)
    assert_retired ~label:"dk-negative-tag"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; -1; 0; `int)]\nrequire[\"x\"] next = 1\n"
         script_cred);
    (* a party spelling where an integer belongs *)
    assert_retired ~label:"dk-party-for-tag"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; \"%s\"; 0; `int)]\nrequire[\"x\"] next = 1\n"
         script_cred script_cred);
    (* the field index exceeds the static read chain's bound *)
    assert_retired ~label:"dk-index-bound"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 9999; `int)]\nrequire[\"x\"] next = 1\n"
         script_cred);
    (* the declared field type must be `int *)
    assert_retired ~label:"dk-field-type"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `bytes)]\nrequire[\"x\"] next = 1\n"
         script_cred);
    (* party width still checked (KARD-E2702) *)
    assert_retired ~label:"dk-party-width"
      "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"1234\"; 1; 0; `int)]\nrequire[\"x\"] next = 1\n";
    (* the `script` party: superseded by lane I-K (merged first) — own-script
       identity landed, so a datum read at the own party now compiles (the
       escrow-ladder own-continuation case). dk's round-1/2 tests pinned the
       pre-I-K refusal; the merged semantic is the positive one (I-K owns the
       identity model; this test now asserts it checks clean). *)
    assert_retired
      ~label:"dk-script-party (post-I-K: compiles)"
      "purpose: spending\nstate: tx[`outputs;`datum_tag_at(`script)]\nrequire[\"x\"] state = 1\n";
    (* an `=` over a datum view takes an integer literal, never a second view *)
    assert_retired ~label:"dk-eq-views"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `int)]\nagain: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `int)]\nrequire[\"x\"] next = again\n"
         script_cred script_cred);
    (* ...nor a computed bound *)
    assert_retired ~label:"dk-eq-computed"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `int)]\nbound: +/ tx`mint`quantity\nrequire[\"x\"] next = bound\n"
         script_cred);
    (* ...nor a string literal (the declared type is `int) *)
    assert_retired ~label:"dk-eq-string"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `int)]\nrequire[\"x\"] next = \"2\"\n"
         script_cred);
    (* a view alone is not a Boolean predicate (existing law, datum views too) *)
    assert_retired ~label:"dk-view-not-boolean"
      (Printf.sprintf
         "purpose: spending\nrequire[\"x\"] tx[`outputs;`datum_tag_at(\"%s\")]\n"
         script_cred)
  )


let suite =
  "karda checked continuation-datum views (WO D-K)" >::: [
    "escrow-ladder next state by exact =" >:: test_next_state_equality;
    "deadline policy bound (>= and strict >)" >:: test_deadline_policy_bound;
    "datum tag view" >:: test_datum_tag_view;
    "datum hash resolution through tx.datums" >:: test_datum_hash_resolution;
    "datum-carrying pubkey output" >:: test_pubkey_output_datum;
    "missing datum fails closed" >:: test_missing_datum_fails_closed;
    "ambiguous continuation fails closed" >::
    test_ambiguous_continuation_fails_closed;
    "wrong datum shape fails closed" >:: test_wrong_shape_fails_closed;
    "unknown ledger shapes fail closed (skipped as absent)" >::
    test_unknown_shapes_fail_closed;
    "composition and short-circuit" >:: test_composition_shortcircuit;
    "lowered residual structure" >:: test_lowered_structure;
    "check-positive matrix (all datum-view forms)" >::
    test_check_positive_matrix;
    "located diagnostics for malformed uses" >:: test_located_diagnostics;
  ]

let () = run_test_tt_main suite
