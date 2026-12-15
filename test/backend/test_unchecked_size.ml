(** [--unchecked] is a size optimization: its Flat size must never
    exceed the default checked build of the same program, at [-O0]
    or [-O3]. The subject is a spending validator whose datum is
    decoded and whose owner field is signer-checked (the signer fold
    is the [signer_fold_unchecked] fast path under an unchecked
    policy). Checked output must be byte-identical whether or not an
    unchecked compile ran before it (no ambient threshold state). *)

open OUnit2
open Cir_test_support

module CP = Cabol_common.Check_policy
module Level = Cabol_common.Optimization_level

let t_datum =
  IR.TRecord
    {
      name = "Datum";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("owner", IR.THash28); ("amount", IR.TInt) ];
    }

let signed_fold target =
  IR.EFold
    ( {
        fold_coll = IR.TxSignatories;
        fold_acc_ty = IR.TBool;
        fold_acc_init = ebool false;
        fold_acc = "acc";
        fold_elem = "sg";
        fold_index = "idx";
        fold_pred = None;
        fold_body = ebinop IR.Or (evar "acc") (ebinop IR.Eq (evar "sg") target);
      },
      fresh_sp () )

let program =
  {
    IR.prog_name = "unchecked-size";
    purpose = Some SC.Spending;
    script_params = [];
    check_policy = IR.Strict_lengths;
    source_path = "unchecked-size.cabol";
    fns = [];
    body =
      elet "d" t_datum (IR.EDatum (t_datum, fresh_sp ()))
        (req
           (ebinop IR.And
              (signed_fold (eproject (evar "d") 0))
              (ebinop IR.Gt (eproject (evar "d") 1) (eint 0)))
           eunit);
  }

let unchecked_policy =
  let p =
    CP.merge ~cli:{ CP.empty_cli with unchecked = CP.all } ~source:[]
  in
  CP.with_d2_for_level Level.O3 p

let flat_bytes (out : CC.compile_outcome) =
  match out.CC.artifacts with
  | None -> assert_failure "compile produced no artifacts"
  | Some a -> (
      match
        Cabol_uplc.Flat_encode.encode_program
          a.Cabol_backend.Backend_artifacts.uplc_program.version
          a.Cabol_backend.Backend_artifacts.uplc_program.term
      with
      | None -> assert_failure "term does not encode"
      | Some bs -> Bytes.length bs)

let compile_checked level =
  match
    Lower.compile ~requested_optimization:level (BC.default ()) program
  with
  | Ok out -> (flat_bytes out, out)
  | Error _ -> assert_failure "checked compile failed"

let compile_unchecked level =
  match
    Lower.compile ~requested_optimization:level
      ~cabol_checks:(CP.with_d2_for_level level unchecked_policy)
      (BC.default ()) program
  with
  | Ok out -> flat_bytes out
  | Error _ -> assert_failure "unchecked compile failed"

let test_unchecked_never_larger level _ =
  let checked, _ = compile_checked level in
  let unchecked = compile_unchecked level in
  assert_bool
    (Printf.sprintf "unchecked (%d) <= checked (%d) at %s" unchecked checked
       (Level.to_string level))
    (unchecked <= checked)

let test_checked_byte_identical _ =
  let _, first = compile_checked Level.O3 in
  ignore (compile_unchecked Level.O3);
  ignore (compile_unchecked Level.O0);
  let _, second = compile_checked Level.O3 in
  let text_of o =
    match o.CC.artifacts with
    | Some a -> a.Cabol_backend.Backend_artifacts.uplc_text
    | None -> assert_failure "compile produced no artifacts"
  in
  assert_equal ~msg:"checked bytes unchanged by unchecked compiles"
    (text_of first) (text_of second)

(* A subset policy is a semantic opt-out, not the size optimization:
   its named classes stay elided even when the organic term is larger,
   so it must never be replaced by the checked artifact. *)
let test_subset_policy_keeps_elision level _ =
  let text_of o =
    match o.CC.artifacts with
    | Some a -> a.Cabol_backend.Backend_artifacts.uplc_text
    | None -> assert_failure "compile produced no artifacts"
  in
  let _, checked = compile_checked level in
  let subset =
    CP.merge ~cli:{ CP.empty_cli with unchecked = [ CP.Field_kinds ] } ~source:[]
  in
  match
    Lower.compile ~requested_optimization:level
      ~cabol_checks:(CP.with_d2_for_level level subset) (BC.default ()) program
  with
  | Ok out ->
      assert_bool "subset unchecked differs from checked"
        (text_of out <> text_of checked)
  | Error _ -> assert_failure "subset compile failed"

let () =
  run_test_tt_main
    ("unchecked size"
     >::: [ "O0 unchecked <= checked" >:: test_unchecked_never_larger Level.O0;
            "O3 unchecked <= checked" >:: test_unchecked_never_larger Level.O3;
            "checked byte-identical" >:: test_checked_byte_identical;
            "O0 subset keeps elision"
            >:: test_subset_policy_keeps_elision Level.O0;
            "O3 subset keeps elision"
            >:: test_subset_policy_keeps_elision Level.O3 ])
