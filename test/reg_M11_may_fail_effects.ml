(** reg_M11 — 2026-09-12 review M11.

    Original repro: the O3 dead-binding pass treated only [TError] as an
    effect, so an unused binding whose RHS was a MAY-FAIL primop (divide
    by zero, indexByteString out of range, decodeUtf8 on invalid UTF-8,
    Un*Data shape mismatch, ...) was silently dropped — erasing the very
    fault the program must raise. May-fail primops are effects now.

    + a dead binding holding a division by zero survives O3 (the fault
      is preserved) while a dead binding holding a total op is still
      dropped;
    − repositioning is refused too: a may-fail RHS is not single-use
      inlined into a conditional;
    R the original repro shape (unused fallible TLet under O3). *)

open OUnit2
open Cabol_cps.Cps_ast

let term_of op args body =
  TLetCont ("k_after", [ "r" ], body, TPrimApp (op, args, "k_after"))

let contains_div term =
  let rec walk = function
    | TLocated (_, t) -> walk t
    | TPrimApp (PDiv, _, _) -> true
    | TLet (_, t1, t2) | TLetCont (_, _, t1, t2) -> walk t1 || walk t2
    | TIf (c, t, e) -> walk c || walk t || walk e
    | TSelect (t, _) | THalt t -> walk t
    | TApp (f, args) -> walk f || List.exists walk args
    | TContApp (_, args) -> List.exists walk args
    | TPrimApp (_, args, _) -> List.exists walk args
    | TConstr (_, fields) -> List.exists walk fields
    | TCase (s, branches) -> walk s || List.exists walk branches
    | TValue _ | TVar _ | TError _ -> false
  in
  walk term

let optimize term = Cabol_cps.Optimize.optimize_term term

let test_dead_div_by_zero_survives _ =
  (* let x = 1 / 0 (continuation-passing) in <x unused> *)
  let term =
    term_of PDiv [ TValue (VInteger Z.one); TValue (VInteger Z.zero) ] (THalt (TValue VUnit))
  in
  let out = optimize term in
  assert_bool
    "M11: the dead division binding must survive O3 — its fault is the \
     program's observable behavior"
    (contains_div out)

let test_dead_total_binding_still_dropped _ =
  (* let x = 1 + 1 in unit — total and unused: safe to drop *)
  let term =
    term_of PAdd [ TValue (VInteger Z.one); TValue (VInteger Z.one) ] (THalt (TValue VUnit))
  in
  let out = optimize term in
  assert_bool "dead total binding should still be eliminated"
    (not (contains_div out));
  (match out with
   | TLet _ -> assert_failure "total dead binding must be dropped"
   | _ -> ())

let test_may_fail_not_inlined_into_conditional _ =
  (* let x = 1 / 0 in if c then use x else unit — inlining would move the
     fault inside the branch (or away from it): refused. *)
  let term =
    TLet
      ( "x",
        TPrimApp (PDiv, [ TValue (VInteger Z.one); TValue (VInteger Z.zero) ], "k_after"),
        TLetCont
          ( "k_after",
            [ "r" ],
            TIf
              ( TValue (VBool true),
                THalt (TVar "r"),
                THalt (TValue VUnit) ),
            THalt (TValue VUnit) ) )
  in
  let out = optimize term in
  assert_bool
    "M11: may-fail RHS must not be inlined into a conditional position"
    (match out with
     | TLet ("x", TPrimApp (PDiv, _, _), _) -> true
     | _ -> false)

let () =
  run_test_tt_main
    ("reg-m11-may-fail-primops-are-effects"
    >::: [
           "dead div-by-zero survives O3" >:: test_dead_div_by_zero_survives;
           "dead total binding still dropped"
           >:: test_dead_total_binding_still_dropped;
           "may-fail RHS not inlined into a conditional"
           >:: test_may_fail_not_inlined_into_conditional;
         ])
