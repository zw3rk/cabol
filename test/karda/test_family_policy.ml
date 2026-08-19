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
   signed: authorized in tx.signatories\n\
   flags: int' signed\n\
   count: +/ flags\n\
   ok: count >= 1\n\
   require[\"x\"] ok\n"

let signer_and_validity =
  "authorized: [\"ben\"]\n\
   signed: authorized in tx.signatories\n\
   flags: int' signed\n\
   count: +/ flags\n\
   signer_ok: count >= 1\n\
   unlocked: tx.validity.from >= 1000\n\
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
       signed: authorized in tx.signatories\n\
       flags: int' signed\n\
       count: +/ flags\n\
       signer_ok: count >= 2\n\
       unlocked: tx.validity.from >= 1000\n\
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
        signed: authorized in tx.signatories\n\
        flags: int' signed\n\
        count: +/ flags\n\
        signer_ok: count >= 1\n\
        other: tx.validity.to >= 5\n\
        ok: signer_ok & other\n\
        require[\"x\"] ok\n");
  (* No signer leg at all is also not the family shape. *)
  assert_equal None
    (legs_of "unlocked: tx.validity.from >= 1000\nrequire[\"x\"] unlocked\n")

let suite =
  "karda_family_policy"
  >::: [
         "reads through the binding chain" >:: test_reads_through_the_binding_chain;
         "signer only has no deadline" >:: test_signer_only_has_no_deadline;
         "threshold is carried" >:: test_threshold_is_carried;
         "unrecognised conjunct rejects" >:: test_unrecognised_conjunct_rejects;
       ]

let () = run_test_tt_main suite
