(* External installed-library client for OX-H12.
   Build this test-owned fixture against [cabol.cardalog] after
   [dune build @install]. It pins optional [?max_outputs] on the
   exported Relcore outputs-sum path. Omitted max_outputs compiles.
   A negative bound is still CLOG-E2831. Limit removal, 2026-10-14. *)

module Rel = Cabol_cardalog.Relcore
module Compile = Cabol_backend.Compile
module Diag = Cabol_backend.Diagnostic

let has_code out code =
  List.exists (fun d -> String.equal d.Diag.code code) out.Compile.diagnostics

let () =
  let omitted =
    Rel.compile_residual_sc_outputs_sum ~name:"ox-h12-install-omit" ~threshold:10
      ()
  in
  assert (Option.is_some omitted.Compile.artifacts);
  assert (not (has_code omitted "CLOG-E2830"));
  let negative =
    Rel.compile_residual_sc_outputs_sum ~name:"ox-h12-install-neg" ~threshold:10
      ~max_outputs:(-1) ()
  in
  assert (Option.is_none negative.Compile.artifacts);
  assert (has_code negative "CLOG-E2831");
  let bounded =
    Rel.compile_residual_sc_outputs_sum ~name:"ox-h12-install-ok" ~threshold:10
      ~max_outputs:8 ()
  in
  assert (Option.is_some bounded.Compile.artifacts);
  let _eval : Compile.compile_outcome * Cabol_backend.Eval_reference.t =
    Rel.eval_residual_sc_outputs_sum ~name:"ox-h12-install-eval" ~threshold:10
      ~max_outputs:8
      (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
      ~output_lovelaces:[ 6; 4 ]
  in
  print_endline "ox_h12 relcore install client ok"
