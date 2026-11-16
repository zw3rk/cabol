open OUnit2
module FP = Cabol_karda.Family_policy
module Syntax = Cabol_karda.Syntax

let parse src =
  match Syntax.parse src with
  | Ok program -> program
  | Error error ->
      assert_failure ("parse: " ^ Syntax.string_of_parse_error error)

let legs_of src = FP.recognise (parse src)

let signer_only =
  "authorized: [\"ben\"]\n\
   signed: authorized in tx`signatories\n\
   flags: int' signed\n\
   count: +/ flags\n\
   ok: count >= 1\n\
   require[\"x\"] ok\n"

let signer_and_validity =
  "authorized: [\"ben\"]\n\
   signed: authorized in tx`signatories\n\
   flags: int' signed\n\
   count: +/ flags\n\
   signer_ok: count >= 1\n\
   unlocked: tx`validity`from >= 1000\n\
   ok: signer_ok & unlocked\n\
   require[\"claim\"] ok\n"

(** The legs must be read through the binding chain, not off one inlined
    expression. A canonical port names every intermediate -- [flags: int'
    signed], [count: +/ flags] -- so a matcher that expects the inlined shape
    recognises nothing at all, which is exactly what the first version did. *)
let test_reads_through_the_binding_chain _ =
  match legs_of signer_and_validity with
  | None -> assert_failure "signer + validity should be recognised"
  | Some legs ->
      assert_equal ~printer:(String.concat ",") [ "ben" ] legs.FP.authorized;
      assert_equal ~printer:string_of_int 1 legs.FP.threshold;
      assert_equal ~printer:(function None -> "none" | Some d -> string_of_int d)
        (Some 1000) legs.FP.deadline

let test_signer_only_has_no_deadline _ =
  match legs_of signer_only with
  | None -> assert_failure "signer only should be recognised"
  | Some legs ->
      assert_equal ~printer:string_of_int 1 legs.FP.threshold;
      assert_equal None legs.FP.deadline

let test_threshold_is_carried _ =
  match
    legs_of
      "authorized: [\"a1\"; \"a2\"; \"a3\"]\n\
       signed: authorized in tx`signatories\n\
       flags: int' signed\n\
       count: +/ flags\n\
       signer_ok: count >= 2\n\
       unlocked: tx`validity`from >= 1000\n\
       ok: signer_ok & unlocked\n\
       require[\"x\"] ok\n"
  with
  | None -> assert_failure "2-of-3 + validity should be recognised"
  | Some legs ->
      assert_equal ~printer:(String.concat ",") [ "a1"; "a2"; "a3" ]
        legs.FP.authorized;
      assert_equal ~printer:string_of_int 2 legs.FP.threshold

(** Fails closed. A conjunct the recogniser does not understand rejects the
    whole program rather than being dropped -- compiling a policy we only
    partly understood is how a source ends up meaning less than it says. *)
let test_unrecognised_conjunct_rejects _ =
  assert_equal None
    (legs_of
       "authorized: [\"ben\"]\n\
        signed: authorized in tx`signatories\n\
        flags: int' signed\n\
        count: +/ flags\n\
        signer_ok: count >= 1\n\
        other: tx`validity`to >= 5\n\
        ok: signer_ok & other\n\
        require[\"x\"] ok\n");
  (* No signer leg at all is also not the family shape. *)
  assert_equal None
    (legs_of
       "authorized: [\"ben\"]\n\
        signed: authorized in tx`signatories\n\
        flags: int' signed\n\
        count: +/ flags\n\
        signer_ok: count >= 1\n\
        other: tx`validity`to >= 5\n\
        ok: signer_ok & other\n\
        require[\"x\"] ok\n")

(** Validity-only micro-policy: no signer leg, just a lower bound. *)
let test_validity_only _ =
  match
    legs_of "unlocked: tx`validity`from >= 1000\nrequire[\"x\"] unlocked\n"
  with
  | None -> assert_failure "validity-only should be recognised"
  | Some legs ->
      assert_equal ~printer:(String.concat ",") [] legs.FP.authorized;
      assert_equal ~printer:(function None -> "none" | Some d -> string_of_int d)
        (Some 1000) legs.FP.deadline;
      assert_equal None legs.FP.paid

let paid_only =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = \"ben\"\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   ok: paid_lovelace >= 40\n\
   require[\"x\"] ok\n"

let test_paid_only _ =
  match legs_of paid_only with
  | None -> assert_failure "paid-only should be recognised"
  | Some legs ->
      assert_equal ~printer:(String.concat ",") [] legs.FP.authorized;
      assert_equal None legs.FP.deadline;
      assert_equal
        ~printer:(function None -> "none" | Some (a, n) -> a ^ "," ^ string_of_int n)
        (Some ("ben", 40)) legs.FP.paid

let fc05_claim_port =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = \"ben\"\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_ok: paid_lovelace >= 40\n\
   authorized: [\"ben\"]\n\
   signed: authorized in tx`signatories\n\
   flags: int' signed\n\
   count: +/ flags\n\
   signer_ok: count >= 1\n\
   unlocked: tx`validity`from >= 1000\n\
   ok: signer_ok & unlocked & paid_ok\n\
   require[\"claim\"] ok\n"

let printer_paid = function
  | None -> "none"
  | Some (a, n) -> a ^ "," ^ string_of_int n

let test_signer_validity_and_paid _ =
  match legs_of fc05_claim_port with
  | None -> assert_failure "signer + validity + paid should be recognised"
  | Some legs ->
      assert_equal ~printer:(String.concat ",") [ "ben" ] legs.FP.authorized;
      assert_equal ~printer:(function None -> "none" | Some d -> string_of_int d)
        (Some 1000) legs.FP.deadline;
      assert_equal ~printer:printer_paid (Some ("ben", 40)) legs.FP.paid

(** Shared paid-fold bindings. [suffix] distinguishes a decoy fold from the
    required one so both can sit in one program. *)
let paid_fold_bindings ~suffix ~addr ~need ~threshold_name =
  let n s = s ^ suffix in
  Printf.sprintf
    "%s: credential' tx`outputs`address\n\
     %s: %s = \"%s\"\n\
     %s: tx`outputs`value where %s\n\
     %s: +/ %s\n\
     %s: lovelace' %s\n\
     %s: %s >= %d\n"
    (n "credentials") (n "matches") (n "credentials") addr (n "selected")
    (n "matches") (n "paid") (n "selected") (n "paid_lovelace") (n "paid")
    threshold_name (n "paid_lovelace") need

(** − decoy complete fold [paid_lovelace >= 1] is declared first, but the
    require names [paid_ok] ([paid_lovelace2 >= 40]). The selected conjunct
    must win; scanning env for the first complete fold would bind 1. *)
let decoy_then_required_paid =
  paid_fold_bindings ~suffix:"" ~addr:"ben" ~need:1 ~threshold_name:"decoy"
  ^ paid_fold_bindings ~suffix:"2" ~addr:"ben" ~need:40 ~threshold_name:"paid_ok"
  ^ "require[\"x\"] paid_ok\n"

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

(* FAM-1: the canonical array route is retired — Surface.compile_located
   now reports KARD-SURFACE-RETIRED with no artifacts instead of compiling
   the paid fold. *)
let assert_retired_located ~label src =
  let out = Cabol_karda.Surface.compile_located ~path:label src in
  assert_equal ~msg:(label ^ ": retired route must not emit artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  (match errors with
   | [ diag ] ->
       assert_equal ~msg:(label ^ ": diagnostic code") "KARD-SURFACE-RETIRED"
         diag.Cabol_backend.Diagnostic.code;
       assert_bool
         (label ^ ": expected canonical-array retirement, got: "
         ^ Cabol_backend.Diagnostic.to_string diag)
         (contains_sub ~sub:"retired canonical array route"
            (Cabol_backend.Diagnostic.to_string diag))
   | _ ->
       assert_failure
         (label ^ ": expected exactly one Error, got "
         ^ string_of_int (List.length errors) ^ ": "
         ^ String.concat "; "
             (List.map Cabol_backend.Diagnostic.to_string
                out.Cabol_backend.Compile.diagnostics)))

let compile_arts ~label src =
  let out = Cabol_karda.Surface.compile_located ~path:label src in
  match out.Cabol_backend.Compile.artifacts with
  | Some a -> a
  | None ->
      assert_failure
        (label ^ ": compile failed: "
        ^ String.concat "; "
            (List.map Cabol_backend.Diagnostic.to_string
               out.Cabol_backend.Compile.diagnostics))

let spending_paid ~output_addrs =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[]
    ~output_addrs
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let test_decoy_paid_fold_does_not_win _ =
  if !Cabol_karda.Surface.retirement_enabled then (

    match legs_of decoy_then_required_paid with
    | None -> assert_failure "require paid_ok should still recognise the paid fold"
    | Some legs ->
        assert_equal ~printer:printer_paid (Some ("ben", 40)) legs.FP.paid;
        (* FAM-1: the selected paid_ok conjunct now refuses through the
           retired canonical array route. *)
        assert_retired_located ~label:"decoy-paid-fold" decoy_then_required_paid
  ) else (

    match legs_of decoy_then_required_paid with
    | None -> assert_failure "require paid_ok should still recognise the paid fold"
    | Some legs ->
        assert_equal ~printer:printer_paid (Some ("ben", 40)) legs.FP.paid;
        let arts =
          compile_arts ~label:"decoy-paid-fold" decoy_then_required_paid
        in
        let eval addrs =
          Cabol_backend.Eval_reference.evaluate_validator_with_data arts
            (spending_paid ~output_addrs:addrs)
        in
        assert_bool "1 lovelace to the decoy address must not satisfy need=40"
          (Cabol_backend.Eval_reference.is_failure (eval [ ("ben", 1) ]));
        assert_bool "40 lovelace to ben satisfies the selected paid_ok conjunct"
          (Cabol_backend.Eval_reference.is_unit_success (eval [ ("ben", 40) ]))
  )


(** + signer_ok is declared BEFORE paid_ok. A scan that aborts at the first
    non-paid Greater_equal would drop the paid fold; the require names both. *)
let signer_ok_before_paid_ok =
  "authorized: [\"ben\"]\n\
   signed: authorized in tx`signatories\n\
   flags: int' signed\n\
   count: +/ flags\n\
   signer_ok: count >= 1\n"
  ^ paid_fold_bindings ~suffix:"" ~addr:"ben" ~need:40 ~threshold_name:"paid_ok"
  ^ "ok: signer_ok & paid_ok\n\
     require[\"claim\"] ok\n"

let test_signer_ok_declared_before_paid_ok _ =
  match legs_of signer_ok_before_paid_ok with
  | None ->
      assert_failure
        "signer_ok declared before paid_ok must still recognise paid (ben, 40)"
  | Some legs ->
      assert_equal ~printer:(String.concat ",") [ "ben" ] legs.FP.authorized;
      assert_equal ~printer:string_of_int 1 legs.FP.threshold;
      assert_equal ~printer:printer_paid (Some ("ben", 40)) legs.FP.paid

(** Two complete paid folds both selected by the require: refuse rather than
    picking the first. *)
let two_selected_paid_folds =
  paid_fold_bindings ~suffix:"" ~addr:"ben" ~need:1 ~threshold_name:"decoy"
  ^ paid_fold_bindings ~suffix:"2" ~addr:"ben" ~need:40 ~threshold_name:"paid_ok"
  ^ "ok: decoy & paid_ok\n\
     require[\"x\"] ok\n"

let test_two_selected_paid_folds_refuse _ =
  assert_equal None (legs_of two_selected_paid_folds)

(** The datum-bound vesting shape: the beneficiary and the deadline are
    read from the datum instead of written into the source. *)
let test_datum_bound_legs _ =
  match
    legs_of
      "signed: datum`beneficiary in tx`signatories\n\
       unlocked: tx`validity`from >= datum`deadline\n\
       ok: signed & unlocked\n\
       require[\"vesting claim failed\"] ok\n"
  with
  | None -> assert_failure "datum-bound vesting should be recognised"
  | Some legs ->
      assert_equal ~printer:(function None -> "none" | Some s -> s)
        (Some "beneficiary") legs.FP.signer_datum_field;
      assert_equal ~printer:(function None -> "none" | Some s -> s)
        (Some "deadline") legs.FP.validity_datum_field;
      assert_equal ~printer:(String.concat ",") [ "beneficiary"; "deadline" ]
        legs.FP.datum_fields;
      assert_equal ~printer:(String.concat ",") [] legs.FP.authorized;
      assert_equal None legs.FP.deadline

(** A literal deadline beside the datum beneficiary is the same route with
    one constant operand. *)
let test_datum_bound_literal_deadline _ =
  match
    legs_of
      "signed: datum`beneficiary in tx`signatories\n\
       unlocked: tx`validity`from >= 1000\n\
       ok: signed & unlocked\n\
       require[\"x\"] ok\n"
  with
  | None -> assert_failure "datum beneficiary + literal deadline should be recognised"
  | Some legs ->
      assert_equal ~printer:(function None -> "none" | Some s -> s)
        (Some "beneficiary") legs.FP.signer_datum_field;
      assert_equal None legs.FP.validity_datum_field;
      assert_equal ~printer:(function None -> "none" | Some d -> string_of_int d)
        (Some 1000) legs.FP.deadline

(** Mixing forms fails closed: a literal authorized set beside the datum
    beneficiary, or two deadline bounds, is a different program than either
    leg alone, and refusing beats picking one. *)
let test_datum_bound_mixing_refused _ =
  assert_equal None
    (legs_of
       "authorized: [\"ben\"]\n\
        signed: authorized in tx`signatories\n\
        bound: datum`beneficiary in tx`signatories\n\
        ok: signed & bound\n\
        require[\"x\"] ok\n");
  assert_equal None
    (legs_of
       "signed: datum`beneficiary in tx`signatories\n\
        early: tx`validity`from >= 1000\n\
        late: tx`validity`from >= datum`deadline\n\
        ok: signed & early & late\n\
        require[\"x\"] ok\n")

(** The enrolled always-accept policy is recognised as its own leg, but only
    when the policy statement is the WHOLE program: dead code beside "no
    condition" is a different program than "no condition". *)
let test_always_accept_solo _ =
  match legs_of "require_always_accept[\"always accept\"]\n" with
  | None -> assert_failure "the enrolled always-accept policy should be recognised"
  | Some legs ->
      assert_bool "always leg" legs.FP.always;
      assert_equal ~printer:(String.concat ",") [] legs.FP.authorized;
      assert_equal None legs.FP.deadline;
      assert_equal None legs.FP.paid

let test_always_accept_refuses_neighbours _ =
  (* A binding before the policy is dead code; the second policy statement
     is a double policy. Both fall out of the family shape so the lowering
     reports them at the statement instead of silently dropping them. *)
  assert_equal None
    (legs_of
       "authorized: [\"ben\"]\nrequire_always_accept[\"always accept\"]\n");
  assert_equal None
    (legs_of
       "require_always_accept[\"always accept\"]\n\
        require_always_accept[\"again\"]\n");
  (* Ordinary legs stay themselves: the always flag never leaks into any
     other recognised shape. *)
  match legs_of signer_only with
  | None -> assert_failure "signer only should still be recognised"
  | Some legs -> assert_bool "signer only is not always-accept" (not legs.FP.always)

(** {1 The FC05 two-arm action dispatch} *)

let fc05_dispatch_port =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = \"ben\"\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_ok: paid_lovelace >= 40\n\
   claim_authorized: [\"ben\"]\n\
   claim_signed: claim_authorized in tx`signatories\n\
   claim_flags: int' claim_signed\n\
   claim_count: +/ claim_flags\n\
   claim_signer_ok: claim_count >= 1\n\
   unlocked: tx`validity`from >= 1000\n\
   claim_ok: claim_signer_ok & unlocked & paid_ok\n\
   claim_action: redeemer`action = \"CLAIM\"\n\
   claim_branch: claim_action & claim_ok\n\
   cancel_authorized: [\"cust\"]\n\
   cancel_signed: cancel_authorized in tx`signatories\n\
   cancel_flags: int' cancel_signed\n\
   cancel_count: +/ cancel_flags\n\
   cancel_signer_ok: cancel_count >= 1\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   cancel_branch: cancel_action & cancel_signer_ok\n\
   authorized: claim_branch | cancel_branch\n\
   require[\"vault action unauthorized\"] authorized\n"

let test_dispatch_recognised _ =
  match legs_of fc05_dispatch_port with
  | None -> assert_failure "the FC05 dispatch should be recognised"
  | Some legs -> (
      match legs.FP.dispatch with
      | None -> assert_failure "dispatch legs should carry the two arms"
      | Some (claim, cancel) ->
          assert_equal ~printer:(fun s -> s) "CLAIM" claim.FP.tag;
          assert_equal ~printer:(fun s -> s) "CANCEL" cancel.FP.tag;
          assert_equal ~printer:(String.concat ",") [ "ben" ]
            claim.FP.authorized;
          assert_equal ~printer:string_of_int 1 claim.FP.threshold;
          assert_equal
            ~printer:(function None -> "none" | Some d -> string_of_int d)
            (Some 1000) claim.FP.deadline;
          assert_equal
            ~printer:
              (function None -> "none" | Some (a, n) -> a ^ "," ^ string_of_int n)
            (Some ("ben", 40)) claim.FP.paid;
          assert_equal ~printer:(String.concat ",") [ "cust" ]
            cancel.FP.authorized;
          assert_equal ~printer:string_of_int 1 cancel.FP.threshold;
          assert_equal None cancel.FP.deadline;
          assert_equal None cancel.FP.paid;
          (* The arms own their legs: every top-level field stays empty, so
             the dispatched shape cannot be half-captured by the plain
             lowerings. *)
          assert_equal ~printer:(String.concat ",") [] legs.FP.authorized;
          assert_equal None legs.FP.deadline;
          assert_equal None legs.FP.paid;
          assert_bool "not always-accept" (not legs.FP.always))

(** The selector literals travel as stated — including an association the
    lowering will refuse — so the refusal is located at the selector the
    source wrote rather than the recogniser guessing the intent. *)
let test_dispatch_carries_the_stated_tags _ =
  let with_cancel_tag tag =
    String.concat "\n"
      [ "claim_authorized: [\"ben\"]";
        "claim_signed: claim_authorized in tx`signatories";
        "claim_flags: int' claim_signed";
        "claim_count: +/ claim_flags";
        "claim_ok: claim_count >= 1";
        "claim_action: redeemer`action = \"CLAIM\"";
        "claim_branch: claim_action & claim_ok";
        "cancel_authorized: [\"cust\"]";
        "cancel_signed: cancel_authorized in tx`signatories";
        "cancel_flags: int' cancel_signed";
        "cancel_count: +/ cancel_flags";
        "cancel_ok: cancel_count >= 1";
        "cancel_action: redeemer`action = \"" ^ tag ^ "\"";
        "cancel_branch: cancel_action & cancel_ok";
        "authorized: claim_branch | cancel_branch";
        "require[\"x\"] authorized" ]
  in
  (match legs_of (with_cancel_tag "REFUND") with
   | None -> assert_failure "a two-arm dispatch with any tags is recognised"
   | Some legs -> (
       match legs.FP.dispatch with
       | Some (claim, cancel) ->
           assert_equal ~printer:(fun s -> s) "CLAIM" claim.FP.tag;
           assert_equal ~printer:(fun s -> s) "REFUND" cancel.FP.tag
       | None -> assert_failure "dispatch legs expected"));
  (* Same tag twice cannot select two different guards. *)
  assert_equal None (legs_of (with_cancel_tag "CLAIM"))

(** Fails closed: an arm the recogniser only partly understands rejects the
    whole dispatch rather than being lowered with a leg dropped. *)
let dispatch_source ~claim_guard ~cancel_guard =
  String.concat "\n"
    ([ "claim_authorized: [\"ben\"]";
       "claim_signed: claim_authorized in tx`signatories";
       "claim_flags: int' claim_signed";
       "claim_count: +/ claim_flags";
       "unlocked: tx`validity`from >= 1000" ]
     @ claim_guard
     @ [ "claim_action: redeemer`action = \"CLAIM\"";
         "claim_branch: claim_action & claim_ok";
         "cancel_authorized: [\"cust\"]";
         "cancel_signed: cancel_authorized in tx`signatories";
         "cancel_flags: int' cancel_signed";
         "cancel_count: +/ cancel_flags" ]
     @ cancel_guard
     @ [ "cancel_action: redeemer`action = \"CANCEL\"";
         "cancel_branch: cancel_action & cancel_ok";
         "authorized: claim_branch | cancel_branch";
         "require[\"x\"] authorized" ])

let test_dispatch_unrecognised_arms_reject _ =
  let ok_claim = [ "claim_signer_ok: claim_count >= 1"; "claim_ok: claim_signer_ok & unlocked" ] in
  let ok_cancel = [ "cancel_ok: cancel_count >= 1" ] in
  (* Sanity: the well-formed two-arm source IS recognised. *)
  (match legs_of (dispatch_source ~claim_guard:ok_claim ~cancel_guard:ok_cancel) with
   | Some legs -> assert_bool "dispatch expected" (legs.FP.dispatch <> None)
   | None -> assert_failure "the well-formed dispatch should be recognised");
  let refuse ~claim_guard ~cancel_guard =
    assert_equal None
      (legs_of (dispatch_source ~claim_guard ~cancel_guard))
  in
  (* A 0-of-1 threshold in an arm is a no-condition arm stated as a count —
     the exact surrogate the enrolled policies refuse. *)
  refuse
    ~claim_guard:[ "claim_signer_ok: claim_count >= 0"; "claim_ok: claim_signer_ok & unlocked" ]
    ~cancel_guard:ok_cancel;
  refuse ~claim_guard:ok_claim ~cancel_guard:[ "cancel_ok: cancel_count >= 0" ];
  (* A validity bound in the cancel arm: the frozen cancel is the custodian's
     signature alone, so the extra leg refuses rather than silently drops. *)
  refuse
    ~claim_guard:ok_claim
    ~cancel_guard:
      [ "cancel_signer_ok: cancel_count >= 1";
        "cancel_late: tx`validity`from >= 1000";
        "cancel_ok: cancel_signer_ok & cancel_late" ];
  (* An unrecognised conjunct in the claim arm rejects the whole dispatch. *)
  refuse
    ~claim_guard:
      [ "claim_signer_ok: claim_count >= 1";
        "claim_other: tx`validity`to >= 5";
        "claim_ok: claim_signer_ok & claim_other" ]
    ~cancel_guard:ok_cancel

(** Undispatched shapes never grow a dispatch leg. *)
let test_dispatch_never_leaks _ =
  match legs_of signer_and_validity with
  | None -> assert_failure "signer + validity should still be recognised"
  | Some legs ->
      assert_bool "plain shape has no dispatch" (legs.FP.dispatch = None);
      assert_bool "plain shape is not always-accept" (not legs.FP.always)

let suite =
  "karda_family_policy"
  >::: [
         "reads through the binding chain" >:: test_reads_through_the_binding_chain;
         "signer only has no deadline" >:: test_signer_only_has_no_deadline;
         "threshold is carried" >:: test_threshold_is_carried;
         "unrecognised conjunct rejects" >:: test_unrecognised_conjunct_rejects;
         "validity only" >:: test_validity_only;
         "paid only" >:: test_paid_only;
         "signer validity and paid" >:: test_signer_validity_and_paid;
         "decoy paid fold does not win" >:: test_decoy_paid_fold_does_not_win;
         "signer_ok declared before paid_ok"
         >:: test_signer_ok_declared_before_paid_ok;
         "two selected paid folds refuse"
         >:: test_two_selected_paid_folds_refuse;
         "datum bound legs" >:: test_datum_bound_legs;
         "datum bound literal deadline" >:: test_datum_bound_literal_deadline;
         "datum bound mixing refused" >:: test_datum_bound_mixing_refused;
         "always accept solo" >:: test_always_accept_solo;
         "always accept refuses neighbours" >::
           test_always_accept_refuses_neighbours;
         "dispatch recognised" >:: test_dispatch_recognised;
         "dispatch carries the stated tags" >:: test_dispatch_carries_the_stated_tags;
         "dispatch unrecognised arms reject" >::
           test_dispatch_unrecognised_arms_reject;
         "dispatch never leaks" >:: test_dispatch_never_leaks;
       ]

let () = run_test_tt_main suite
