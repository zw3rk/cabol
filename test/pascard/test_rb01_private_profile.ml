open OUnit2

module E = Cabol_backend.Enrolled_sc_fragment
module F = Cabol_backend.Residual_sc_fragment
module Core = Rb01_private_core.Teaching

(* The installed FC00 test owns the observable nine-signatory/nine-output
   controls. This private compiled seam characterizes its otherwise
   unobservable selection of the sealed profile without adding a public API. *)
let test_fc00_accepts_sealed_configuration_without_dummy_walk _ =
  let span = Core.synthetic_span ~line:3 ~column:1 in
  let build ?bounds () =
    match
      Core.build_fragment_legs ?bounds
        ~purpose:Cabol_kernel.Script_context.Spending
        ~accept_span:span ~purpose_span:span []
    with
    | Ok fragment -> F.term fragment
    | Error diagnostics ->
        assert_failure
          (String.concat "; " (List.map Cabol_backend.Diagnostic.to_string diagnostics))
  in
  let configured = build ~bounds:E.bounds () in
  let compatibility = build () in
  assert_bool "sealed configuration introduces no FC00 ledger walk"
    (Cabol_cps.Cps_ast.semantic_equal configured compatibility)


let test_source_occurrences_enter_cps_before_codegen _ =
  let source = "program CpsOrigins;\nparams Context\npurpose spending\nconst owner: PaymentKeyHash = \"abababababababababababababababababababababababababababab\";\nbegin\n  require Context.Tx.SignedBy(owner);\n    require Context.Validity.StartsAtOrAfter(1000);\n  accept\nend.\n" in
  let filename = "b05/private-cps.pascard" in
  let parsed = match Cabol_pascard.Canonical_v2.parse ~filename source with
    | Ok parsed -> parsed | Error _ -> assert_failure "private CPS source fixture" in
  let legs = match Core.extract_legs parsed.typed.body with
    | Ok legs -> legs | Error _ -> assert_failure "private CPS source legs" in
  let accept_span = Core.accept_span_of_body parsed.typed.body in
  let purpose_span = Core.purpose_span_of_source ~filename ~source ~accept_span in
  let raw = match Core.build_fragment_legs ~bounds:E.bounds
    ~purpose:Cabol_kernel.Script_context.Spending ~accept_span ~purpose_span legs with
    | Ok fragment -> F.term fragment
    | Error _ -> assert_failure "private CPS source fragment" in
  let located = Rb01_private_core.Datum_bound_core.with_context_origins
    ~context_var:"ctx" ~filename ~source raw in
  let module C = Cabol_cps.Cps_ast in
  let module A = Cabol_common.Ast in
  let rec uses origin = function
    | C.TLocated (at, body) -> uses (Some at) body
    | C.TVar "ctx" -> Option.to_list origin
    | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) -> uses origin value @ uses origin body
    | C.TApp (f, args) -> uses origin f @ List.concat_map (uses origin) args
    | C.TContApp (_, args) | C.TPrimApp (_, args, _) -> List.concat_map (uses origin) args
    | C.TIf (c,t,f) -> uses origin c @ uses origin t @ uses origin f
    | C.TSelect (value, _) | C.THalt value -> uses origin value
    | C.TVar _ | C.TValue _ | C.TError _ -> []
  in
  assert_bool "CPS annotation cannot change term semantics" (C.semantic_equal raw located);
  let coordinates = uses None located |> List.filter_map (fun at ->
    if at.A.line_start = 6 || at.line_start = 7 then Some (at.line_start,at.col_start,at.col_end) else None) in
  assert_equal ~msg:"CPS retains occurrence identities before codegen"
    ~printer:(fun xs -> String.concat "," (List.map (fun (line,start,stop) -> Printf.sprintf "%d:%d-%d" line start stop) xs))
    (* Continuation bodies precede their calls in the CPS tree. *)
    [7,13,20;6,11,18] coordinates

let () =
  run_test_tt_main
    ("rb01-private-profile"
     >::: [ "FC00 selects sealed bounds without a dummy walk"
            >:: test_fc00_accepts_sealed_configuration_without_dummy_walk;
           "B05 exact occurrences enter CPS before codegen"
            >:: test_source_occurrences_enter_cps_before_codegen ])
