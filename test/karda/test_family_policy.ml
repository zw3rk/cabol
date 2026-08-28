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

let test_signer_validity_and_paid _ =
  match legs_of fc05_claim_port with
  | None -> assert_failure "signer + validity + paid should be recognised"
  | Some legs ->
      assert_equal ~printer:(String.concat ",") [ "ben" ] legs.FP.authorized;
      assert_equal ~printer:(function None -> "none" | Some d -> string_of_int d)
        (Some 1000) legs.FP.deadline;
      assert_equal
        ~printer:(function None -> "none" | Some (a, n) -> a ^ "," ^ string_of_int n)
        (Some ("ben", 40)) legs.FP.paid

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
      assert_bool "beneficiary leg" legs.FP.beneficiary;
      assert_bool "datum deadline leg" legs.FP.deadline_datum;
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
      assert_bool "beneficiary leg" legs.FP.beneficiary;
      assert_bool "no datum deadline leg" (not legs.FP.deadline_datum);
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
         "datum bound legs" >:: test_datum_bound_legs;
         "datum bound literal deadline" >:: test_datum_bound_literal_deadline;
         "datum bound mixing refused" >:: test_datum_bound_mixing_refused;
         "always accept solo" >:: test_always_accept_solo;
         "always accept refuses neighbours" >::
           test_always_accept_refuses_neighbours;
       ]

let () = run_test_tt_main suite
