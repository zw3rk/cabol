(** FC07 public route (FAM-1 retired): the narrowing source below no longer
    compiles — [Surface.compile_located] reports the located
    KARD-SURFACE-RETIRED refusal naming the retired narrowing surface. *)

open OUnit2
open Cabol_karda
open Cabol_backend

module U = Cabol_uplc.Uplc_ast

(** The exact typed Karda route for the frozen FC07 policy. The record
    declaration is the on-chain schema: ordinary Karda records use Constr 0
    and declaration order fixes their field positions. *)
let source =
  "plutus: v3\n\
   ctx: ScriptContext\n\
   GiftDatum: [beneficiary: PaymentKeyHash]\n\
   \n\
   s: Spending $ ctx`script\n\
   d: GiftDatum $ s`datum\n\
   \n\
   signed: d`beneficiary in ctx`tx`signatories\n\
   require[\"gift failed\"] signed\n"

let contains_sub ~sub text =
  let n = String.length sub in
  let rec loop i =
    i + n <= String.length text
    && (String.sub text i n = sub || loop (i + 1))
  in
  n = 0 || loop 0

(* FAM-1: the narrowing source is retired — compile_located reports the
   located KARD-SURFACE-RETIRED refusal with no artifacts. *)
let assert_retired_narrowing () =
  let outcome = Karda.Surface.compile_located ~path:"fc07-gift.karda" source in
  assert_equal ~msg:"retired route must not emit artifacts" None
    outcome.Compile.artifacts;
  match outcome.Compile.diagnostics with
  | [ d ] ->
      assert_equal ~msg:"diagnostic code" "KARD-SURFACE-RETIRED" d.Diagnostic.code;
      assert_bool
        ("expected retired narrowing surface, got: "
        ^ Diagnostic.to_string d)
        (contains_sub ~sub:"retired narrowing surface"
           (Diagnostic.to_string d))
  | ds ->
      assert_failure
        ("expected exactly one retired diagnostic, got: "
        ^ String.concat "; " (List.map Diagnostic.to_string ds))



(** The exact typed Karda route for the frozen FC07 policy. The record
    declaration is the on-chain schema: ordinary Karda records use Constr 0
    and declaration order fixes their field positions. *)















let test_same_artifact_exact_shape_purpose_and_max8 _ =
  (

    (* FAM-1: the narrowing GiftDatum source retires before any datum
       shape/purpose/MAX8 evaluation runs. *)
    assert_retired_narrowing ()
  )


let () =
  run_test_tt_main
    ("FC07 exact datum shape"
    >::: [ "same public artifact" >:: test_same_artifact_exact_shape_purpose_and_max8 ])
