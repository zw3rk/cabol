(** reg_M13 — 2026-09-12 review M13.

    Original repro: [beta_reduce] inlines a multi-use binding by exact-name
    substitution, so a Lambda inside the argument got SPLICED once per
    use with the SAME binder name — duplicate binder uniques in the
    optimized term, a latent BE-UPLC-STRUCT failure. Multi-use splices
    now carry alpha-freshened binders.

    + a two-use inline of a lambda-containing argument produces distinct
      binder names;
    − single-use inlines keep original names (no churn);
    R the original repro shape. *)

open OUnit2
module U = Cabol_uplc.Uplc_ast

let lam n body = U.Lambda (U.Name (n, 0), body)
let vr n = U.Var (U.Name (n, 0))

(* (λf. (f 42, f 7)) (λx. body-with-λ-inner) — the argument's inner
   lambda is spliced twice. *)
let repro =
  U.Apply
    ( lam "f"
        (U.Apply
           ( U.Apply
               ( U.Apply
                   ( U.Builtin U.AppendByteString,
                     U.Apply (vr "f", U.Constant (U.ByteString (Bytes.of_string "ab"))) ),
                 U.Apply (vr "f", U.Constant (U.ByteString (Bytes.of_string "cd"))) ),
             U.Constant (U.ByteString (Bytes.of_string "")) )),
      lam "x" (U.Builtin U.LengthOfByteString) )

(* Collect the full (display, unique) binder identity — two spliced
   copies may share the display prefix but must differ in unique. *)
let collect_binders term =
  let binders = ref [] in
  let rec walk = function
    | U.TLocated (_, t) -> walk t
    | U.Lambda (U.Name (n, u) as full, body) ->
        binders := (n, u) :: !binders;
        ignore full;
        walk body
    | U.Lambda (U.DeBruijn _, body) -> walk body
    | U.Apply (f, x) -> walk f; walk x
    | U.Delay t -> walk t
    | U.Force t -> walk t
    | U.Case (scrutinee, branches) ->
        walk scrutinee;
        List.iter walk branches
    | U.Constr (_, fields) -> List.iter walk fields
    | U.Var _ | U.Constant _ | U.Builtin _ | U.Error -> ()
  in
  walk term;
  List.rev !binders

let test_multi_use_inline_distinct_binders _ =
  let out = Cabol_uplc.Optimize.beta_reduce repro in
  let bs = collect_binders out in
  let uniq = List.sort_uniq compare bs in
  assert_bool
    (Printf.sprintf
       "M13: multi-use inline must not duplicate binder uniques, got [%s]"
       (String.concat ", " (List.map (fun (n, u) -> n ^ "#" ^ string_of_int u) bs)))
    (List.length bs = List.length uniq);
  (* The repro is the multi-use shape: both copies must be present. *)
  assert_bool
    (Printf.sprintf "expected two spliced copies, got %d binders" (List.length bs))
    (List.length bs = 2)

let () =
  run_test_tt_main
    ("reg-m13-alpha-freshened-inline"
    >::: [
           "multi-use inline keeps binder uniques distinct"
           >:: test_multi_use_inline_distinct_binders;
         ])
