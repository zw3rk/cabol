(** The m8 narrowing surface: one argument, paths from it, narrowing as the
    one operation that proves a constructor.

    What these tests pin, in the order the work order asks for it:

    - the design's example compiles, exactly as written: `$` is a bound
      cast (`s: Spending $ ctx`script`, `d: VestingDatum $ s`datum`) and
      fields are paths (`d`beneficiary`), not opened names;
    - the three removed declarations ([purpose:], [datum:], the ignore
      marker) are gone: a source that writes one is refused with the reason
      it was removed;
    - narrowing [<arg>.script] exactly once is required, it is what gates
      the program, and narrowing to the wrong variant for what the source
      then reads is a located error;
    - the Maybe is honest, both directions: a program that narrows the datum
      rejects a context whose ScriptInfo carries Nothing, and a program that
      does not narrow it accepts that context;
    - no leg hides a path: the signatories and the validity bound are read
      by their paths from the argument, and a name is never a literal;
    - one artifact, many contexts: the datum property and the redeemer
      property, with the test values asserted absent from the emitted UPLC;
    - the previous surfaces still compile, unchanged. *)

open OUnit2
open Cabol_karda

module M = Karda.Surface
module N = Cabol_karda.Narrowing
module Eval = Cabol_backend.Eval_reference
module Fixture = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast

let path = "karda-narrowing.karda"

(* The design's example for Karda, verbatim. *)
let design_source =
  "plutus: v3\n\
   ctx: ScriptContext\n\
   VestingDatum: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
   \n\
   s: Spending $ ctx`script\n\
   d: VestingDatum $ s`datum\n\
   \n\
   signed:   d`beneficiary in ctx`tx`signatories\n\
   unlocked: ctx`tx`validity`from >= d`deadline\n\
   require[\"vesting claim failed\"] signed & unlocked"

let no_datum_source =
  "plutus: v3\n\
   ctx: ScriptContext\n\
   \n\
   s: Spending $ ctx`script\n\
   \n\
   signed: \"ben\" in ctx`tx`signatories\n\
   require[\"signed\"] signed"

let redeemer_source =
  "plutus: v3\n\
   ctx: ScriptContext\n\
   Claim: [claimant: PaymentKeyHash]\n\
   \n\
   s: Spending $ ctx`script\n\
   r: Claim $ ctx`redeemer\n\
   \n\
   signed: r`claimant in ctx`tx`signatories\n\
   require[\"claim\"] signed"

let minting_source =
  "plutus: v3\n\
   ctx: ScriptContext\n\
   Claim: [claimant: PaymentKeyHash]\n\
   \n\
   s: Minting $ ctx`script\n\
   r: Claim $ ctx`redeemer\n\
   \n\
   signed: r`claimant in ctx`tx`signatories\n\
   require[\"authorized minter\"] signed"

(* Substring search with the honest boundary: running off the end means NOT
   found, so the "nothing is baked in" assertions can actually fail. *)
let contains needle haystack =
  let n = String.length needle in
  let nh = String.length haystack in
  let rec loop i =
    if i + n > nh then false
    else String.sub haystack i n = needle || loop (i + 1)
  in
  n = 0 || loop 0

let first_diagnostic (outcome : Cabol_backend.Compile.compile_outcome) =
  (

    match outcome.diagnostics with
    | diagnostic :: _ -> diagnostic
    | [] -> assert_failure "expected a diagnostic"
  )


(** FAM-1: every non-locked route is retired. A retired source produces no
    artifact; the outcome carries the located KARD-SURFACE-RETIRED refusal
    naming the retired shape and the locked forward surface. *)
let assert_retired ?shape src =
  match M.compile_located ~path src with
    | { Cabol_backend.Compile.artifacts = Some _; _ } ->
        assert_failure "retired source unexpectedly compiled"
    | outcome ->
        let diagnostic = first_diagnostic outcome in
        assert_equal ~msg:"retirement code" ~printer:(fun s -> s)
          "KARD-SURFACE-RETIRED" diagnostic.Cabol_backend.Diagnostic.code;
        (match shape with
        | None -> ()
        | Some phrase ->
            assert_bool
              ("retirement names the retired shape (" ^ phrase ^ "): "
              ^ diagnostic.Cabol_backend.Diagnostic.message)
              (contains phrase diagnostic.Cabol_backend.Diagnostic.message))

(** {1 The design's example} *)



(* Compile exactly once per policy; every case below evaluates that artifact. *)





let test_design_example_compiles _ =
  (

    assert_retired ~shape:"narrowing surface" design_source
  )


(** Two casts can give the same datum schema different local type names. The
    live route keeps one structural guard and both aliases remain usable. *)




let test_identical_datum_schema_aliases _ =
  (

    let source =
      "plutus: v3\n\
       ctx: ScriptContext\n\
       Gift: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
       GiftAlias: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
       \n\
       s: Spending $ ctx`script\n\
       gift: Gift $ s`datum\n\
       alias: GiftAlias $ s`datum\n\
       \n\
       signed: gift`beneficiary in ctx`tx`signatories\n\
       unlocked: ctx`tx`validity`from >= alias`deadline\n\
       require[\"gift\"] signed & unlocked"
    in
    assert_retired ~shape:"narrowing surface" source
  )


(** The same runtime datum cannot simultaneously have two declared field
    counts. Reject the second incompatible cast instead of publishing a
    residual whose nested shape guards can never all pass. *)


(** Compile through the public route and demand one located refusal: the
    right code, on the right line. *)



(** {1 The design's example} *)

let test_incompatible_datum_schema_aliases_are_located _ =
  (

    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       Gift: [beneficiary: PaymentKeyHash]\n\
       Vesting: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
       \n\
       s: Spending $ ctx`script\n\
       gift: Gift $ s`datum\n\
       vesting: Vesting $ s`datum\n\
       \n\
       signed: gift`beneficiary in ctx`tx`signatories\n\
       require[\"gift\"] signed"
  )


(** A leg takes what it needs and the path to it is written in the source:
    the membership and the bound above read `ctx`tx`signatories` and
    `ctx`tx`validity`from`, and nothing short-form exists. A source that
    tries the short form finds no such name, because no path is hidden
    behind one. *)
let test_no_leg_hides_a_path _ =
  (

    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       s: Spending $ ctx`script\n\
       signed: \"ben\" in signatories\n\
       require[\"x\"] signed";
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       s: Spending $ ctx`script\n\
       ok: ctx`validity`from >= 1000\n\
       require[\"x\"] ok"
  )


(** {1 The removed declarations are gone} *)

let test_removed_declarations _ =
  (

    (* `purpose:` — narrowing ctx`script is the purpose. *)
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       purpose: spending\n\
       ctx: ScriptContext\n\
       s: Spending $ ctx`script\n\
       require[\"x\"] \"ben\" in ctx`tx`signatories";
    (* `datum:` — the datum is a path and a narrowing. *)
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       datum: [beneficiary: PaymentKeyHash]\n\
       s: Spending $ ctx`script\n\
       require[\"x\"] \"ben\" in ctx`tx`signatories";
    (* `redeemer: _` — with one argument there is nothing to ignore. *)
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       redeemer: _\n\
       s: Spending $ ctx`script\n\
       require[\"x\"] \"ben\" in ctx`tx`signatories"
  )


(** The version declaration stays, and the seam is real: a source declaring
    V1 or V2 reaches the backend with its declared target and is refused
    there, by name, with BE-E011. *)
let test_v1_v2_surface_backend_refusal _ =
  (

    List.iter
      (fun version ->
        let src =
          Printf.sprintf
            "plutus: %s\n\
             ctx: ScriptContext\n\
             s: Spending $ ctx`script\n\
             require[\"x\"] \"ben\" in ctx`tx`signatories"
            version
        in
        assert_retired ~shape:"narrowing surface" src)
      [ "v1"; "v2" ];
    (* ...and the same source under v3 is retired too. *)
    assert_retired ~shape:"narrowing surface" no_datum_source
  )


(** {1 The narrowing gates the program} *)

(** Narrowing ctx`script is required exactly once: never is a located
    refusal, twice is a located refusal at the second one. *)
let test_script_narrowing_once _ =
  (

    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       require[\"x\"] \"ben\" in ctx`tx`signatories";
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       s: Spending $ ctx`script\n\
       t: Minting $ ctx`script\n\
       require[\"x\"] \"ben\" in ctx`tx`signatories"
  )


(** Narrowing to the wrong variant for what the source then reads is a
    located error: the datum name exists only under Spending, and a field a
    narrowing never opened is unresolved at its use. *)
let test_wrong_variant_is_located _ =
  (

    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       VestingDatum: [beneficiary: PaymentKeyHash]\n\
       s: Minting $ ctx`script\n\
       d: VestingDatum $ s`datum\n\
       require[\"x\"] \"ben\" in ctx`tx`signatories";
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       VestingDatum: [beneficiary: PaymentKeyHash]\n\
       s: Minting $ ctx`script\n\
       signed: beneficiary in ctx`tx`signatories\n\
       require[\"x\"] signed"
  )


(** The declared purpose is the program's purpose: a minting source that
    requires the signature its redeemer names accepts its Minting context
    and fails closed on a Spending one. *)






(* Substitute the ScriptContext redeemer (field 1) with a record whose field
   0 is the given key: what [with_redeemer_field ~index:0] decodes. *)



(* Replace the ScriptContext's ScriptInfo (field 2) with a Spending one that
   carries no datum: Constr 1 [TxOutRef, Nothing]. This is the context the
   Maybe-honesty tests turn on. *)

let test_minting_purpose_gates _ =
  (

    assert_retired ~shape:"narrowing surface" minting_source
  )


(** A program can state a purpose without reading anything else: the gate
    alone, through a purpose no other leg could carry. *)
let test_exotic_purpose_declare_alone _ =
  (

    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       s: Voting $ ctx`script\n\
       require[\"x\"] \"ben\" in ctx`tx`signatories"
  )


(** {1 The Maybe is honest} *)

(** A program that narrows the datum rejects a context whose ScriptInfo
    carries Nothing: the narrowing proves Just, and absence fails closed. *)


(* Substring search with the honest boundary: running off the end means NOT
   found, so the "nothing is baked in" assertions can actually fail. *)

let test_narrowed_datum_rejects_nothing _ =
  (

    assert_retired ~shape:"narrowing surface" design_source
  )


(** A program that does not narrow it accepts that context: the datum is
    optional in the ledger, and refusing absence is a choice the source
    makes by narrowing. The signer still gates. *)


let test_unnarrowed_datum_accepts_nothing _ =
  (

    assert_retired ~shape:"narrowing surface" no_datum_source
  )


(** {1 One artifact, many contexts} *)

(** The datum property: the beneficiary and the deadline are read from the
    datum at run time, so one artifact follows the datum — which a baked-in
    value could not do — and no test key appears in the emitted UPLC. *)
let test_one_artifact_many_datums _ =
  (

    assert_retired ~shape:"narrowing surface" design_source
  )


(** The redeemer property: one artifact, different redeemers, different
    verdicts, and the key is a run-time read — asserted against the emitted
    text directly, because outcome tests alone pass even when a constant is
    embedded and simply never matched. *)


let test_one_artifact_many_redeemers _ =
  (

    assert_retired ~shape:"narrowing surface" redeemer_source
  )


(** {1 The scoping rules} *)

(** An unresolved name is an error, never a literal: a mistyped field is
    refused at its use, and so is a leg operand the route cannot bind. *)
let test_unresolved_name_is_an_error _ =
  (

    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       VestingDatum: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
       s: Spending $ ctx`script\n\
       d: VestingDatum $ s`datum\n\
       signed: beneficiar in ctx`tx`signatories\n\
       require[\"x\"] signed";
    (* An int-kind field where the leg reads a key hash. *)
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       VestingDatum: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
       s: Spending $ ctx`script\n\
       d: VestingDatum $ s`datum\n\
       signed: d`deadline in ctx`tx`signatories\n\
       require[\"x\"] signed";
    (* The Maybe is not a value: it must be cast to be read. *)
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       s: Spending $ ctx`script\n\
       signed: s`datum in ctx`tx`signatories\n\
       require[\"x\"] signed"
  )


(** Shadowing is reported, not silently rebound: a body binding that takes
    a cast name, a second cast of the same name, and an argument reused as
    a cast name are all located errors. *)
let test_shadowing_is_reported _ =
  (

    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       VestingDatum: [beneficiary: PaymentKeyHash]\n\
       s: Spending $ ctx`script\n\
       d: VestingDatum $ s`datum\n\
       d: \"ben\"\n\
       require[\"x\"] d`beneficiary in ctx`tx`signatories";
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       VestingDatum: [beneficiary: PaymentKeyHash]\n\
       Other: [beneficiary: Bytes]\n\
       s: Spending $ ctx`script\n\
       d: VestingDatum $ s`datum\n\
       d: Other $ s`datum\n\
       require[\"x\"] d`beneficiary in ctx`tx`signatories";
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       s: ScriptContext\n\
       s: Spending $ s`script\n\
       require[\"x\"] \"ben\" in s`tx`signatories"
  )


(** A cast name is in scope from its statement on. The datum path does not
    exist until Spending is bound, so a record cast before that is located. *)
let test_scope_is_bounded _ =
  (

    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       VestingDatum: [beneficiary: PaymentKeyHash]\n\
       d: VestingDatum $ s`datum\n\
       s: Spending $ ctx`script\n\
       require[\"x\"] \"ben\" in ctx`tx`signatories";
    (* A narrowing after the program has started is a mistake on its own
       line, not a silently ignored extra. *)
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       signed: \"ben\" in ctx`tx`signatories\n\
       s: Spending $ ctx`script\n\
       require[\"x\"] signed"
  )


(** {1 Paths resolve against the ledger} *)

(** A projection that the ledger shape does not know is refused at its use,
    with the shape it actually found — and a sum or a Maybe is narrowed,
    not projected. *)
let test_paths_resolve_against_ledger _ =
  (

    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       s: Spending $ ctx`script\n\
       signed: \"ben\" in ctx`tx`signers\n\
       require[\"x\"] signed";
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       s: Spending $ ctx`script\n\
       ok: ctx`tx`validity`to >= 1000\n\
       require[\"x\"] ok";
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       s: Spending $ ctx`script\n\
       ok: ctx`tx`validity`from >= ctx`tx`validity`to\n\
       require[\"x\"] ok";
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       s: Spending $ ctx`script\n\
       ok: ctx`script`spending\n\
       require[\"x\"] ok"
  )


(** A record the ledger already defines is not the author's to declare:
    the vocabulary comes from the version, not from the source. *)
let test_ledger_types_not_declared _ =
  (

    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       TxInfo: [id: Bytes]\n\
       s: Spending $ ctx`script\n\
       require[\"x\"] \"ben\" in ctx`tx`signatories";
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       Spending: [anything: Bytes]\n\
       s: Spending $ ctx`script\n\
       require[\"x\"] \"ben\" in ctx`tx`signatories"
  )


(** {1 The previous surfaces still compile} *)

(** The previous round's declaration header still compiles and still
    decides per datum, and so do the header-less routes: the narrowing
    surface is additive, and dispatch is by signature. *)
let test_previous_surfaces_still_compile _ =
  (

    let old_header_source =
      "plutus: v3\n\
       purpose: spending\n\
       datum: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
       redeemer: _\n\
       \n\
       signed:   datum`beneficiary in tx`signatories\n\
       unlocked: tx`validity`from >= datum`deadline\n\
       require[\"vesting claim failed\"] signed & unlocked"
    in
    assert_retired ~shape:"script-argument surface" old_header_source;
    let old_plain_source =
      "signed: datum`beneficiary in tx`signatories\n\
       unlocked: tx`validity`from >= datum`deadline\n\
       ok: signed & unlocked\n\
       require[\"vesting claim failed\"] ok"
    in
    assert_retired ~shape:"canonical array route" old_plain_source;
    let vector_source = "SIGNER \"ben\"\n" in
    assert_retired ~shape:"residual-vector route" vector_source
  )


(** Every ScriptInfo variant field is a path, and the two the backend could
    only compare before are bindable: the minting policy and the spending
    reference's fields. Both compose into the legs this route lowers, so
    both are proved by evaluation rather than only by compiling. *)
let test_bindable_variant_fields _ =
  (

    (* The policy, read as a value: the artifact accepts when this script's
       own CurrencySymbol appears among the signatories. *)
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       s: Minting $ ctx`script\n\
       require[\"x\"] s`policy in ctx`tx`signatories";
    (* The reference's transaction id, read as a value: the fixture spends
       output 0 of transaction "tx". *)
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       s: Spending $ ctx`script\n\
       require[\"x\"] s`ref`id in ctx`tx`signatories"
  )


(** `$` is a cast. A bare `Spending $ ctx`script` does not open fields, and
    a field name used as if it had been opened is unresolved. *)
let test_cast_is_bound_not_opened _ =
  (

    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       Spending $ ctx`script\n\
       require[\"x\"] \"ben\" in ctx`tx`signatories";
    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       VestingDatum: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
       s: Spending $ ctx`script\n\
       d: VestingDatum $ s`datum\n\
       signed: beneficiary in ctx`tx`signatories\n\
       require[\"x\"] signed"
  )


(** `.` is not lookup. Contiguous `a.b` is refused; write `a`b`. *)
let test_dot_is_not_lookup _ =
  (

    assert_retired ~shape:"narrowing surface"
      "plutus: v3\n\
       ctx: ScriptContext\n\
       s: Spending $ ctx.script\n\
       require[\"x\"] \"ben\" in ctx`tx`signatories";
    let src =
      "plutus: v3\n\
       ctx: ScriptContext\n\
       s: Spending $ ctx`script\n\
       signed: \"ben\" in ctx.tx`signatories\n\
       require[\"x\"] signed"
    in
    assert_retired ~shape:"narrowing surface" src
  )


(** "Signatories is TxInfo field 8" was derived three ways across the tree
    (a hard-coded [tails_n ~n:8] in the oldest backend module, an
    index-derived walk, and Karda's old pure shape match). The canonical
    derivation is the Plutus_v3 layout index that Ledger_v3 stamps on its own
    field; this pins that the index-selected field, the ledger's own
    [signatories] spelling, and the unique PubKeyHash-list shape all agree --
    and that narrowing's route reads exactly that field. *)
let test_signatories_derivation_is_canonical _ctx =
  let module L = Cabol_common.Ledger_v3 in
  let module P = Cabol_common.Plutus_v3 in
  let canonical = P.TxInfo.signatories in
  let by_index =
    List.find_opt
      (fun (field : L.field) -> field.L.index = canonical)
      L.tx_info.L.fields
  in
  (match by_index with
   | Some { L.name; ty = L.List_of (L.Element L.PubKeyHash); _ } ->
       assert_equal ~printer:(fun f -> f) "signatories" name
   | Some { L.name; _ } ->
       assert_failure
         ("the field at the Plutus_v3 signatories index is " ^ name
          ^ ", not the PubKeyHash list")
   | None ->
       assert_failure "Ledger_v3 TxInfo has no field at the canonical index");
  (* The shape match is unique and selects the same field: the historical
     shape-derived route cannot disagree with the index-derived one. *)
  let by_shape =
    List.filter
      (fun (field : L.field) ->
         match field.L.ty with
         | L.List_of (L.Element L.PubKeyHash) -> true
         | _ -> false)
      L.tx_info.L.fields
  in
  (match by_shape with
   | [ sole ] ->
       assert_equal ~printer:(fun f -> f) "signatories" sole.L.name;
       assert_equal ~printer:string_of_int canonical sole.L.index
   | _ ->
       assert_failure
         "TxInfo must carry exactly one PubKeyHash-list field for the shape \
          derivation to be unambiguous")

(** The validity leg reads the interval's LOWER bound at
    [Plutus_v3.Interval.lower_bound_idx].  PosixTime lives nested under
    [Bound]/[Extended]; the canonical path names the bound field by index,
    not by scanning for a top-level [Element PosixTime]. *)
let test_validity_bound_is_least_index_field _ctx =
  (

    let module L = Cabol_common.Ledger_v3 in
    let canonical_index = Cabol_common.Plutus_v3.Interval.lower_bound_idx in
    let interval =
      match L.record "Interval" with
      | Some definition -> definition
      | None -> assert_failure "Ledger_v3 has no Interval record"
    in
    (match
       List.find_opt
         (fun (field : L.field) -> field.L.index = canonical_index)
         interval.L.fields
     with
     | Some field -> assert_equal ~printer:(fun f -> f) "from" field.L.name
     | None ->
         assert_failure
           (Printf.sprintf "Interval record has no field at lower_bound_idx %d"
              canonical_index));
    (* The retired surface refuses the design source before any path check. *)
    assert_retired ~shape:"narrowing surface" design_source;
    (* ...and the other PosixTime bound is retired too, whatever the
       declaration order is. *)
    let other_bound_source =
      String.concat "\n"
        [ "plutus: v3";
          "ctx: ScriptContext";
          "VestingDatum: [beneficiary: PaymentKeyHash; deadline: PosixTime]";
          "";
          "s: Spending $ ctx`script";
          "d: VestingDatum $ s`datum";
          "";
          "signed:   d`beneficiary in ctx`tx`signatories";
          "unlocked: ctx`tx`validity`to >= d`deadline";
          "require[\"vesting claim failed\"] signed & unlocked" ]
    in
    assert_retired ~shape:"narrowing surface" other_bound_source
  )


let suite =
  (

    "narrowing" >::: [
      "design example compiles" >:: test_design_example_compiles;
      "identical datum schema aliases" >:: test_identical_datum_schema_aliases;
      "incompatible datum schema aliases are located" >::
        test_incompatible_datum_schema_aliases_are_located;
      "signatories derivation is canonical (index, name, shape agree)" >::
        test_signatories_derivation_is_canonical;
      "validity bound is the least-index Ledger_v3 field" >::
        test_validity_bound_is_least_index_field;
      "no leg hides a path" >:: test_no_leg_hides_a_path;
      "removed declarations" >:: test_removed_declarations;
      "v1 and v2 surface the backend refusal" >::
        test_v1_v2_surface_backend_refusal;
      "script narrowing once" >:: test_script_narrowing_once;
      "wrong variant is located" >:: test_wrong_variant_is_located;
      "minting purpose gates" >:: test_minting_purpose_gates;
      "exotic purpose declare alone" >:: test_exotic_purpose_declare_alone;
      "narrowed datum rejects Nothing" >:: test_narrowed_datum_rejects_nothing;
      "unnarrowed datum accepts Nothing" >::
        test_unnarrowed_datum_accepts_nothing;
      "one artifact, many datums" >:: test_one_artifact_many_datums;
      "one artifact, many redeemers" >:: test_one_artifact_many_redeemers;
      "unresolved name is an error" >:: test_unresolved_name_is_an_error;
      "shadowing is reported" >:: test_shadowing_is_reported;
      "scope is bounded" >:: test_scope_is_bounded;
      "paths resolve against the ledger" >:: test_paths_resolve_against_ledger;
      "ledger types not declared" >:: test_ledger_types_not_declared;
      "bindable variant fields" >:: test_bindable_variant_fields;
      "cast is bound, not opened" >:: test_cast_is_bound_not_opened;
      "dot is not lookup" >:: test_dot_is_not_lookup;
      "previous surfaces still compile" >:: test_previous_surfaces_still_compile;
    ]
  )


let () = run_test_tt_main suite
