(* External installed-library client for OX-H11.
   Build this test-owned fixture against [cabol.cardalog] after
   [dune build @install]. It pins the pre-H11 public
   [Bounded_auth_plan.error] record and [Bounded_auth_cps.error] alias. *)

module Plan = Cabol_cardalog.Bounded_auth_plan
module Cps = Cabol_cardalog.Bounded_auth_cps
module Syntax = Cabol_cardalog.Syntax
module Tooling = Cabol_cardalog.Cardalog_tooling

let (_ : Plan.error -> string) = Plan.format_error
let (_ : Plan.error -> string) = Plan.string_of_error
let (_ : Cps.error -> string) = Cps.format_error

let span : Syntax.span =
  {
    start_pos = { filename = "ox_h11_api_client.clog"; line = 1; column = 1 };
    end_pos = { filename = "ox_h11_api_client.clog"; line = 1; column = 2 };
  }

let sample_plan_error : Plan.error =
  { code = "CLOG-LC2-E-SHAPE"; span; message = "installed-client pin" }

let sample_cps_error : Cps.error = sample_plan_error

let (_ : ?filename:string -> string -> (Plan.candidate, Plan.error) result) =
  Plan.build

let (_ : Plan.candidate -> (Cps.compiled, Cps.error) result) = Cps.compile

let (_ :
      ?filename:string -> string -> (Plan.candidate, Plan.structured_error) result) =
  Plan.build_structured

let (_ : Plan.structured_error -> Plan.error) = Plan.error_of_structured

let (_ :
      input_file:string -> output_file:string ->
      (Tooling.compile_artifact, Tooling.compile_failure) result) =
  Tooling.compile_public_structured

let () =
  assert (String.equal sample_plan_error.code "CLOG-LC2-E-SHAPE");
  assert (String.equal sample_cps_error.message "installed-client pin");
  assert (sample_plan_error.span.start_pos.line = 1);
  let ({ code; span = pinned_span; message } : Plan.error) = sample_plan_error in
  assert (String.length code > 0);
  assert (String.length message > 0);
  assert (pinned_span.start_pos.line = 1);
  print_endline "ox_h11_bounded_auth install client ok"
