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
  if !Surface.retirement_enabled then (

    let rec find idx =
      idx + String.length sub <= String.length text
      && (String.sub text idx (String.length sub) = sub || find (idx + 1))
    in
    find 0
  ) else (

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
  if !Surface.retirement_enabled then
    match compile_auto ~path:(label ^ ".karda") src with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" message);
        assert_bool
          (label ^ ": expected purpose-header phrase, got: " ^ message)
          (contains_sub ~sub:"purpose: header is retired" message)
  else
    (* Retirement OFF: the older route runs as on main — it compiles, or
       refuses with its legacy diagnostic, but never retires. *)
    (match compile_auto ~path:(label ^ ".karda") src with
    | Ok _ -> ()
    | Error message ->
        assert_bool
          (label
         ^ ": older route must refuse with its legacy diagnostic (not retirement) with retirement OFF, got: "
          ^ message)
          (not (contains_sub ~sub:"KARD-SURFACE-RETIRED" message)))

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
let constr tag fields = U.Constr (Z.of_int tag, fields)

let b s = U.B (Bytes.of_string s)

module Dsl = Cabol_backend.Residual_line_dsl

let fb (s : string) : U.data =
  if s = "" then b "" else U.B (Option.get (Dsl.decode_hex s))

let i n = U.I (Z.of_int n)

let dlist xs = U.DataList xs

let nothing = constr P.Maybe.nothing_tag []

let no_output_datum = constr P.OutputDatum.no_datum_tag []

let ladder_datum ?(tag = 1) ?(stage = next_stage) ?(deadline = next_deadline)
    ?(fields = None) () =
  let field_values =
    match fields with Some values -> values | None -> [ i stage; i deadline ]
  in
  constr tag field_values

let ledger_address cred tag = constr 0 [ constr tag [ fb cred ]; nothing ]

let pubkey_address cred = ledger_address cred 0

(** Plutus Map Value: ADA ("", "") only — the datum views read no value. *)

let value_map lovelace = U.Map [ (fb "", U.Map [ (fb "", i lovelace) ]) ]

(** TxOut = Constr [Address, Value, OutputDatum, Nothing]; the caller picks
    the value and the OutputDatum wrapper. *)

let txout_at address value output_datum =
  constr P.TxOut.constr_tag [ address; value; output_datum; nothing ]

(** An inline-datum continuation output at a credential. *)

let continuation_out ?(cred = script_cred) ?(cred_tag = 1) ?(value = value_map 5) datum =
  txout_at (ledger_address cred cred_tag) value
    (constr P.OutputDatum.inline_datum_tag [ datum ])

(** A datum-hash continuation output: OutputDatum tag 1 [B hash]. *)

let txinfo ~(outputs : U.data) ?(datums : U.data option = None) () =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  constr P.TxInfo.constr_tag
    [ (* 0 inputs *)
      dlist
        [ constr 0
            [ constr 0 [ b "in_tx"; i 0 ];
              txout_at (pubkey_address other_cred) (value_map 1) no_output_datum ] ];
      (* 1 ref inputs *) empty_list;
      (* 2 outputs *) outputs;
      (* 3 fee *) i 0;
      (* 4 mint *) empty_map;
      (* 5 certs *) empty_list;
      (* 6 wdrl *) empty_map;
      (* 7 valid range *) constr 2 [ i 0; i 0 ];
      (* 8 signatories *) dlist [];
      (* 9 redeemers *) empty_map;
      (* 10 datums *) (match datums with Some m -> m | None -> empty_map);
      (* 11 tx id *) b "synthetic-current-tx";
      (* 12 votes *) empty_map;
      (* 13 proposals *) empty_list;
      (* 14 treasury *) nothing;
      (* 15 donation *) nothing ]

let script_context txinfo_data =
  let spending_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ b "in_tx"; i 0 ]; nothing ]
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; i 0; spending_info ]

let spending_ctx ?(datums : U.data option = None) ~(outputs : U.data list) () =
  script_context (txinfo ~outputs:(dlist outputs) ~datums ())

(** The tx.datums map entry pairing the fixture hash with a datum. *)

let artifacts_of ~label = function
  | Error message ->
      assert_failure (label ^ ": compile_auto refused: " ^ message)
  | Ok (outcome : Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some arts ->
          assert_bool (label ^ ": no Error diagnostics")
            (not (Diagnostic.has_error outcome.diagnostics));
          arts
      | None ->
          assert_failure
            (label ^ ": no artifacts: "
            ^ String.concat "; "
                (List.map Diagnostic.to_string outcome.diagnostics)))

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

let assert_accept ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected accept, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)

let assert_reject ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected reject, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_failure outcome)

(** (a) check-positive: the minimal module file checks with artifacts. *)

let test_next_state_equality _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"next-state-equality"
      (next_state_source next_stage)
  ) else (

    let label = "next-state-equality" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"dk.karda" (next_state_source next_stage))
    in
    let ctx_with datum = spending_ctx ~outputs:[ continuation_out datum ] () in
    (* the declared next state accepts *)
    assert_accept ~label:(label ^ "-exact") arts (ctx_with (ladder_datum ()));
    (* a stale stage (1, not 2) rejects — the wrong next state cannot pass *)
    assert_reject ~label:(label ^ "-stale") arts
      (ctx_with (ladder_datum ~stage:1 ()));
    (* an over-advanced stage (3) also rejects: `=` is exact, not `>=` *)
    assert_reject ~label:(label ^ "-skipped") arts
      (ctx_with (ladder_datum ~stage:3 ()));
    (* the same continuation at a DIFFERENT credential is not the read's party *)
    assert_reject ~label:(label ^ "-foreign") arts
      (spending_ctx ~outputs:[ continuation_out ~cred:other_cred (ladder_datum ()) ] ())
  )


(** The deadline policy bound: `>=` (and the attested strict `>`) over the
    continuation datum's field 1. *)
let test_deadline_policy_bound _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"deadline-bound"
      (deadline_bound_source next_deadline);
    assert_retired ~label:"deadline-bound-strict"
      (deadline_bound_source ~op:">" (next_deadline - 1))
  ) else (

    let label = "deadline-bound" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"dk.karda" (deadline_bound_source next_deadline))
    in
    let ctx_with datum = spending_ctx ~outputs:[ continuation_out datum ] () in
    assert_accept ~label:(label ^ "-at-bound") arts (ctx_with (ladder_datum ()));
    assert_accept ~label:(label ^ "-later") arts
      (ctx_with (ladder_datum ~deadline:(next_deadline + 1) ()));
    assert_reject ~label:(label ^ "-early") arts
      (ctx_with (ladder_datum ~deadline:(next_deadline - 1) ()));
    (* the attested strict-after spelling (KRD-16) over the same field *)
    let strict_arts =
      artifacts_of ~label:"-strict-src"
        (compile_auto ~path:"dk2.karda"
           (deadline_bound_source ~op:">" (next_deadline - 1)))
    in
    assert_accept ~label:(label ^ "-strict-after") strict_arts
      (ctx_with (ladder_datum ()));
    assert_reject ~label:(label ^ "-strict-at") strict_arts
      (ctx_with (ladder_datum ~deadline:(next_deadline - 1) ()))
  )


(** The tag view verifies the datum shape as a policy leg. *)
let test_datum_tag_view _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"datum-tag" (tag_source 1)
  ) else (

    let label = "datum-tag" in
    let arts = artifacts_of ~label (compile_auto ~path:"dk.karda" (tag_source 1)) in
    let ctx_with datum = spending_ctx ~outputs:[ continuation_out datum ] () in
    assert_accept ~label:(label ^ "-tag-1") arts (ctx_with (ladder_datum ()));
    assert_reject ~label:(label ^ "-tag-2") arts
      (ctx_with (ladder_datum ~tag:2 ()))
  )


(** A DatumHash continuation output resolves through tx.datums (field 10);
    an unresolvable hash is a missing datum — fail-closed. *)
let datum_hash_hex = String.concat "" (List.init 32 (fun _ -> "dd"))

(* ------------------------------------------------------------------ *)
(* V3 Data fixture builders (shapes per src/kernel/sc_fixture.ml)      *)
(* ------------------------------------------------------------------ *)

let hash_continuation_out ?(cred = script_cred) ?(cred_tag = 1) ?(value = value_map 5) () =
  txout_at (ledger_address cred cred_tag) value
    (constr P.OutputDatum.datum_hash_tag [ fb datum_hash_hex ])

(** The 16-field TxInfo stub (layout per Sc_fixture.data_txinfo_stub) with
    caller-built outputs and the tx.datums map at field 10. *)

let datums_map datum = U.Map [ (fb datum_hash_hex, datum) ]

(* ------------------------------------------------------------------ *)
(* Compile / eval helpers                                              *)
(* ------------------------------------------------------------------ *)

let test_datum_hash_resolution _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"datum-hash" (next_state_source next_stage)
  ) else (

    let label = "datum-hash" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"dk.karda" (next_state_source next_stage))
    in
    assert_accept ~label:(label ^ "-resolved") arts
      (spending_ctx
         ~datums:(Some (datums_map (ladder_datum ())))
         ~outputs:[ hash_continuation_out () ]
         ());
    assert_reject ~label:(label ^ "-unresolvable") arts
      (spending_ctx ~outputs:[ hash_continuation_out () ] ());
    assert_reject ~label:(label ^ "-wrong-entry") arts
      (spending_ctx
         ~datums:(Some (datums_map (ladder_datum ~stage:7 ())))
         ~outputs:[ hash_continuation_out () ]
         ())
  )


(** Datum-carrying pubkey outputs read identically (the conventions-allow
    case): credential tag 0 carries the hash in the same field. *)
let test_pubkey_output_datum _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"pubkey-datum"
      (next_state_source ~cred:pubkey_cred next_stage)
  ) else (

    let label = "pubkey-datum" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"dk.karda"
           (next_state_source ~cred:pubkey_cred next_stage))
    in
    let ctx_with datum =
      spending_ctx
        ~outputs:[ continuation_out ~cred:pubkey_cred ~cred_tag:0 datum ]
        ()
    in
    assert_accept ~label:(label ^ "-inline") arts (ctx_with (ladder_datum ()));
    assert_reject ~label:(label ^ "-stale") arts
      (ctx_with (ladder_datum ~stage:1 ()))
  )


(** Fail-closed: no datum-carrying output at the party — a NoDatum output
    there is a policy failure at the read, never a silent default. *)
let script_address cred = ledger_address cred 1

let test_missing_datum_fails_closed _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"missing-datum" (next_state_source next_stage)
  ) else (

    let label = "missing-datum" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"dk.karda" (next_state_source next_stage))
    in
    (* a datum-less output at the credential (the ordinary change shape) *)
    assert_reject ~label:(label ^ "-no-datum-output") arts
      (spending_ctx
         ~outputs:[ txout_at (script_address script_cred) (value_map 1) no_output_datum ]
         ());
    (* no output at the credential at all *)
    assert_reject ~label:(label ^ "-no-output") arts
      (spending_ctx
         ~outputs:[ txout_at (script_address other_cred) (value_map 1) no_output_datum ]
         ());
    (* empty outputs list *)
    assert_reject ~label:(label ^ "-empty-outputs") arts
      (spending_ctx ~outputs:[] ())
  )


(** Fail-closed: the read requires EXACTLY ONE datum-carrying output at the
    party — a second carrier (even an honest-looking one) makes the
    continuation ambiguous and rejects.  Datum-hash carriers count too. *)
let test_ambiguous_continuation_fails_closed _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"ambiguous-continuation"
      (next_state_source next_stage)
  ) else (

    let label = "ambiguous-continuation" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"dk.karda" (next_state_source next_stage))
    in
    (* two honest carriers *)
    assert_reject ~label:(label ^ "-two-inline") arts
      (spending_ctx
         ~outputs:[ continuation_out (ladder_datum ()); continuation_out (ladder_datum ()) ]
         ());
    (* one honest carrier + one datum-less change output accepts (only
       datum-carrying outputs count) *)
    assert_accept ~label:(label ^ "-one-plus-change") arts
      (spending_ctx
         ~outputs:[
           continuation_out (ladder_datum ());
           txout_at (script_address script_cred) (value_map 1) no_output_datum;
         ]
         ());
    (* an inline carrier plus a hash carrier is ambiguous as well *)
    assert_reject ~label:(label ^ "-inline-plus-hash") arts
      (spending_ctx
         ~datums:(Some (datums_map (ladder_datum ())))
         ~outputs:[ continuation_out (ladder_datum ()); hash_continuation_out () ]
         ())
  )


(** Fail-closed: declared tag mismatch, field index beyond the arity,
    non-integer field, non-constr datum. *)
let test_wrong_shape_fails_closed _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"wrong-shape" (next_state_source next_stage);
    assert_retired ~label:"wrong-shape-deep"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 3; `int)]\nrequire[\"x\"] next = 0\n"
         script_cred)
  ) else (

    let label = "wrong-shape" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"dk.karda" (next_state_source next_stage))
    in
    let rejected datum name =
      assert_reject ~label:(label ^ "-" ^ name) arts
        (spending_ctx ~outputs:[ continuation_out datum ] ())
    in
    (* the read declares tag 1; a tag-2 datum is a policy failure at the read *)
    rejected (ladder_datum ~tag:2 ~fields:(Some [ i next_stage; i next_deadline ]) ())
      "tag-mismatch";
    (* the datum has two fields; field index 3 is beyond the arity *)
    let arts_deep =
      artifacts_of ~label:"-deep-src"
        (compile_auto ~path:"dk3.karda"
           (Printf.sprintf
              "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 3; `int)]\nrequire[\"x\"] next = 0\n"
              script_cred))
    in
    assert_reject ~label:(label ^ "-beyond-arity") arts_deep
      (spending_ctx ~outputs:[ continuation_out (ladder_datum ()) ] ());
    (* the declared-typed field holds a bytestring, not an integer *)
    rejected (ladder_datum ~fields:(Some [ b "not-an-integer"; i next_deadline ]) ())
      "non-integer-field";
    (* the datum is not a Constr at all (a bare integer) *)
    rejected (U.I (Z.of_int next_stage)) "non-constr-datum"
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
  if !Surface.retirement_enabled then (

    assert_retired ~label:"unknown-shapes" (next_state_source next_stage)
  ) else (

    let label = "unknown-shapes" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"dk.karda" (next_state_source next_stage))
    in
    let datum = ladder_datum () in
    (* an unknown OutputDatum wrapper tag (3) at the party is not a carrier:
       the count is zero and the read fails closed as a missing datum *)
    assert_reject ~label:(label ^ "-wrapper-tag-3") arts
      (spending_ctx
         ~outputs:[
           txout_at (script_address script_cred) (value_map 5) (constr 3 [ i 9 ]);
         ]
         ());
    (* an unknown payment-credential tag (2) is never a party match, even
       when the output carries an inline datum *)
    assert_reject ~label:(label ^ "-credential-tag-2") arts
      (spending_ctx
         ~outputs:[
           txout_at (ledger_address script_cred 2) (value_map 5)
             (constr P.OutputDatum.inline_datum_tag [ datum ]);
         ]
         ());
    (* the discriminator: an unknown wrapper shape at the party is SKIPPED as
       absent (counted 0), not read-fatal at the dispatch — the honest
       carrier keeps the count at exactly one and the read succeeds *)
    assert_accept ~label:(label ^ "-skipped-not-fatal") arts
      (spending_ctx
         ~outputs:[
           continuation_out datum;
           txout_at (script_address script_cred) (value_map 1) (constr 3 []);
         ]
         ())
  )


(** Views are reads inside a Boolean composition: an unreached datum walk
    cannot reject, a reached one still decides the ladder. *)
let test_composition_shortcircuit _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"composition"
      (Printf.sprintf
         "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `int)]\nrequire[\"either leg\"] (paid >= 6) | (next = %d)\n"
         other_cred script_cred next_stage)
  ) else (

    let label = "composition" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"dk.karda"
           (Printf.sprintf
              "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `int)]\nrequire[\"either leg\"] (paid >= 6) | (next = %d)\n"
              other_cred script_cred next_stage))
    in
    (* the left leg alone satisfies: the continuation ledger is never walked
       (the read is a pull, not a fold) *)
    assert_accept ~label:(label ^ "-left-only") arts
      (spending_ctx
         ~outputs:[ txout_at (pubkey_address other_cred) (value_map 7) no_output_datum ]
         ());
    (* left false: the datum walk runs and the honest continuation saves it *)
    assert_accept ~label:(label ^ "-datum-leg") arts
      (spending_ctx ~outputs:[ continuation_out (ladder_datum ()) ] ());
    (* left false, no continuation: reject *)
    assert_reject ~label:(label ^ "-both-false") arts
      (spending_ctx ~outputs:[] ())
  )


(** Lowered structure: the residual unboxes the datum Constr, reads the
    declared-typed integer field, and carries the hash-resolution walk. *)
let test_lowered_structure _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"lowered-structure"
      (next_state_source next_stage);
    assert_retired ~label:"lowered-structure-resolve" (tag_source 1)

  (* ------------------------------------------------------------------ *)
  (* (a) Check-positive per form                                         *)
  (* ------------------------------------------------------------------ *)
  ) else (

    let label = "lowered-structure" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"dk.karda" (next_state_source next_stage))
    in
    assert_bool (label ^ ": residual stamp")
      (arts.Backend_artifacts.residual_mode = Some Backend_artifacts.Residual);
    assert_bool (label ^ ": unboxes the datum constr (unConstrData)")
      (contains_sub ~sub:"unConstrData" arts.Backend_artifacts.uplc_text);
    assert_bool (label ^ ": reads the declared integer field (unIData)")
      (contains_sub ~sub:"unIData" arts.Backend_artifacts.uplc_text);
    assert_bool (label ^ ": compares the exact next state (equalsInteger)")
      (contains_sub ~sub:"equalsInteger" arts.Backend_artifacts.uplc_text);
    let resolve_arts =
      artifacts_of ~label:"-resolve-src"
        (compile_auto ~path:"dk2.karda" (tag_source 1))
    in
    (* the read always carries the hash-resolution walk (the count and the
       first-datum walker dispatch on the wrapper tag) *)
    assert_bool (label ^ ": walks the datums map (unMapData)")
      (contains_sub ~sub:"unMapData" resolve_arts.Backend_artifacts.uplc_text);
    assert_bool (label ^ ": matches the datum hash (equalsData)")
      (contains_sub ~sub:"equalsData" resolve_arts.Backend_artifacts.uplc_text)

  (* ------------------------------------------------------------------ *)
  (* (a) Check-positive per form                                         *)
  (* ------------------------------------------------------------------ *)
  )


let assert_check_positive ~label src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Error message ->
      assert_failure (label ^ ": expected check-positive, refused: " ^ message)
  | Ok outcome ->
      assert_bool (label ^ ": artifacts present")
        (Option.is_some outcome.Compile.artifacts)

let test_check_positive_matrix _ctx =
  if !Surface.retirement_enabled then (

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
  ) else (

    assert_check_positive ~label:"dk-positive-next-state"
      (next_state_source next_stage);
    assert_check_positive ~label:"dk-positive-deadline-bound"
      (deadline_bound_source next_deadline);
    assert_check_positive ~label:"dk-positive-deadline-strict"
      (deadline_bound_source ~op:">" (next_deadline - 1));
    assert_check_positive ~label:"dk-positive-tag" (tag_source 1);
    (* a name bound to the integer literal may carry the bound (GEN-3) *)
    assert_check_positive ~label:"dk-positive-named-bound"
      (Printf.sprintf
         "purpose: spending\nexpected: %d\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `int)]\nrequire[\"wrong next state\"] next = expected\n"
         next_stage script_cred);
    (* `=` with the literal on the left spells the same check *)
    assert_check_positive ~label:"dk-positive-literal-left"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `int)]\nrequire[\"wrong next state\"] %d = next\n"
         script_cred next_stage)

  (* ------------------------------------------------------------------ *)
  (* (c) Located diagnostics                                             *)
  (* ------------------------------------------------------------------ *)
  )


let assert_refusal ~label ~code ~contains src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok _ -> assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      assert_bool
        (label ^ ": expected " ^ contains ^ " in: " ^ message)
        (contains_sub ~sub:contains message)

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let test_located_diagnostics _ctx =
  if !Surface.retirement_enabled then (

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
  ) else (

    (* unknown key on the outputs domain (typo) *)
    assert_refusal ~label:"dk-unknown-key" ~code:"KARD-E2700"
      ~contains:"`datum_tag_at`, `datum_field_at`"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_feld_at(\"%s\"; 1; 0)]\nrequire[\"x\"] next = 1\n"
         script_cred);
    (* the datum keys are outputs-only: inputs keeps its sanctioned set *)
    assert_refusal ~label:"dk-inputs-datum-key" ~code:"KARD-E2700"
      ~contains:"unknown checked-view key `datum_tag_at` for `inputs`"
      (Printf.sprintf
         "purpose: spending\nspent: tx[`inputs;`datum_tag_at(\"%s\")]\nrequire[\"x\"] spent = 1\n"
         script_cred);
    (* wrong arity, exact span *)
    assert_refusal ~label:"dk-arity" ~code:"KARD-E2701"
      ~contains:
        "line 2, column 20-line 2, column 34: checked view `outputs;datum_field_at \
         takes 4 arguments, got 3"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0)]\nrequire[\"x\"] next = 1\n"
         script_cred);
    (* negative tag is a located KARD-E2707 at its own span *)
    assert_refusal ~label:"dk-negative-tag" ~code:"KARD-E2707"
      ~contains:
        "line 2, column 95-line 2, column 97: checked-view datum tag must be a \
         non-negative integer literal, got -1"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; -1; 0; `int)]\nrequire[\"x\"] next = 1\n"
         script_cred);
    (* a party spelling where an integer belongs *)
    assert_refusal ~label:"dk-party-for-tag" ~code:"KARD-E2707"
      ~contains:
        "checked-view datum tag must be an integer literal, not a party or hex string"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; \"%s\"; 0; `int)]\nrequire[\"x\"] next = 1\n"
         script_cred script_cred);
    (* the field index exceeds the static read chain's bound *)
    assert_refusal ~label:"dk-index-bound" ~code:"KARD-E2707"
      ~contains:"field index must be between 0 and 1024"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 9999; `int)]\nrequire[\"x\"] next = 1\n"
         script_cred);
    (* the declared field type must be `int *)
    assert_refusal ~label:"dk-field-type" ~code:"KARD-E2708"
      ~contains:
        "line 2, column 102-line 2, column 107: checked-view datum field type must \
         be `int"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `bytes)]\nrequire[\"x\"] next = 1\n"
         script_cred);
    (* party width still checked (KARD-E2702) *)
    assert_refusal ~label:"dk-party-width" ~code:"KARD-E2702"
      ~contains:
        "checked-view party credential must be exactly 56 hexadecimal characters"
      "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"1234\"; 1; 0; `int)]\nrequire[\"x\"] next = 1\n";
    (* the `script` party: superseded by lane I-K (merged first) — own-script
       identity landed, so a datum read at the own party now compiles (the
       escrow-ladder own-continuation case). dk's round-1/2 tests pinned the
       pre-I-K refusal; the merged semantic is the positive one (I-K owns the
       identity model; this test now asserts it checks clean). *)
    assert_check_positive
      ~label:"dk-script-party (post-I-K: compiles)"
      "purpose: spending\nstate: tx[`outputs;`datum_tag_at(`script)]\nrequire[\"x\"] state = 1\n";
    (* an `=` over a datum view takes an integer literal, never a second view *)
    assert_refusal ~label:"dk-eq-views" ~code:"KARD-E2704"
      ~contains:"the bound must be an integer literal"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `int)]\nagain: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `int)]\nrequire[\"x\"] next = again\n"
         script_cred script_cred);
    (* ...nor a computed bound *)
    assert_refusal ~label:"dk-eq-computed" ~code:"KARD-E2704"
      ~contains:"the bound must be an integer literal"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `int)]\nbound: +/ tx`mint`quantity\nrequire[\"x\"] next = bound\n"
         script_cred);
    (* ...nor a string literal (the declared type is `int) *)
    assert_refusal ~label:"dk-eq-string" ~code:"KARD-E2704"
      ~contains:"the bound must be an integer literal"
      (Printf.sprintf
         "purpose: spending\nnext: tx[`outputs;`datum_field_at(\"%s\"; 1; 0; `int)]\nrequire[\"x\"] next = \"2\"\n"
         script_cred);
    (* a view alone is not a Boolean predicate (existing law, datum views too) *)
    assert_refusal ~label:"dk-view-not-boolean" ~code:"KARD-E2206"
      ~contains:"scalar Boolean"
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
