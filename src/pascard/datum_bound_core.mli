(** Private located/config/source datum-bound core (not installed).

    Public {!Datum_bound.compile} stays the baseline nullary-plan signature;
    teaching routes that need exact sites and real maps call this module. *)

open Cabol_backend

module F = Residual_sc_fragment

type sites = {
  beneficiary_field : F.site;
  deadline_field : F.site;
  signer : F.site;
  validity : F.site;
  accept : F.site;
  purpose : F.site;
}

val compile :
  ?config:Backend_config.t ->
  ?filename:string ->
  ?output_file:string ->
  ?source:string ->
  ?sites:sites ->
  ?program_span:Surface_ast.span ->
  beneficiary:(string * int) option ->
  deadline:(string * int) option ->
  unit ->
  Compile.compile_outcome
