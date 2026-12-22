(** Inline unit/property-test blocks: normalized spec plus the thirteen
    authentic surface syntaxes.

    A test block is textually extracted before compilation (and
    removed), so compiled output is byte-identical with or without
    the blocks. Each surface keeps its own idiom:

    - CABOL: [TEST DIVISION.] with [UNIT-TEST "..."] /
      [PROPERTY "..." FORALL ...], closed by [END TEST DIVISION.].
    - PasCard: [test '...' begin ... end;] /
      [property '...' (...) begin ... end;].
    - AdaBasic: [TEST "..." ... END TEST] /
      [PROPERTY "..." FORALL ... END PROPERTY].
    - CardaLog: [test(Name) :- ... .] /
      [property(Name, [Vars]) :- ... .] with [set/2] and [expect/1,2,3].
    - Karda: [/test[...]] and [/prop[...]] with [set[field;v]] and
      [expect[...]] segments.
    - Annotation frontends share the core vocabulary in their line
      comments: SPADA/CardaQL [-- @test '...'], Forthano [\ @test '...'],
      LamAda [; @test '...'], LinAda [// @test '...'],
      AdaTalk [" @test '...' "], Obj-uplC [// @test '...'] (closed by
      [@end]); uplC uses [#pragma test] directives.

    All thirteen share one core vocabulary for assignments and
    expectations: [SET <field> = <lit>], [EXPECT ACCEPT|REJECT],
    [EXPECT BUDGET <= cpu] / [(cpu, mem)]. Fields name the generated
    Plutus V3 context: [redeemer], [deadline], [beneficiary],
    [signatory], [signatories], [lovelace], [fee],
    [validity-lower], [validity-upper], [validity], [value]; the
    treasury-shaped contexts add [pot], [fee-target], [seller] and
    [redeemer-tag]. *)

type lang =
  | Caboll
  | Pascard
  | Adabasic
  | Cardalog
  | Karda
  | Cardaql
  | Uplc_c
  | Spada
  | Forthano
  | Lamada
  | Linada
  | Adatalk
  | Obj_uplc

val lang_of_extension : string -> lang option
(** [.cabol] / [.pascard] / [.abas] / [.clog] / [.karda]. *)

val lang_name : lang -> string

type expectation =
  | Accept
  | Reject
  | Budget of int option * int option  (** cpu bound, mem bound *)

type literal =
  | LInt of int
  | LBytes of bytes
  | LList of literal list
  | LValue of Plutus_gen.value_map
  | LValidity of Plutus_gen.validity_range

type var_kind =
  | KInt of int * int
  | KHash28
  | KBytes of int * int
  | KValue
  | KValidity
  | KList of var_kind * int * int

type test_case =
  | Unit of {
      name : string;
      assigns : (string * literal) list;
      expect : expectation;
    }
  | Property of {
      name : string;
      vars : (string * var_kind) list;
      assigns : (string * literal) list;
      expect : expectation;
    }

type spec = { cases : test_case list }

val empty : spec

val has_tests : spec -> bool

val extract : lang -> string -> (string * spec, string) result
(** [(stripped_source, spec)] or an error message. With no test
    blocks the source is returned unchanged. *)

val known_field : string -> bool

val pp_literal : literal -> string

val pp_assignments : lang -> (string * literal) list -> string list
(** Minimal counterexample lines in the source language's own
    syntax. *)

(** One #pragma test payload after preprocessing. *)
val parse_uplc_pragma : string -> (test_case, string) result
