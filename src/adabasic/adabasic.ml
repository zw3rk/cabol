(** AdaBasic frontend facade: source → [Basic_parse] → [Basic_check] →
    [Basic_lower] → [Cabol_backend.Cardano_ir.program] →
    [Cardano_ir_lower.compile] (UPLC + Source Map v3). One lowering path;
    there are no per-contract recognizers. *)

module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic

let language_id = "adabasic"
let language_version = "0.2.0"

let parse = Basic_parse.parse

let check ~filename source =
  match parse ~filename source with
  | Error ds -> Error ds
  | Ok c -> Basic_check.build ~filename c

(** Validator names declared by the contract, in source order. *)
let validators (g : Basic_check.genv) =
  List.map (fun (v : Basic_check.validator) -> v.vname) g.validators

(** Select a validator: the named one, or the only one. *)
let select (g : Basic_check.genv) ?validator () =
  match (validator, g.validators) with
  | Some n, vs -> (
      match
        List.find_opt
          (fun (v : Basic_check.validator) ->
            Basic_ast.norm v.vname = Basic_ast.norm n)
          vs
      with
      | Some v -> Ok v
      | None ->
          Error
            [ D.error ~code:"ABAS-E2501"
                ~message:
                  (Printf.sprintf "no VALIDATOR named '%s' (declared: %s)" n
                     (String.concat ", " (validators g)))
                ~primary:(List.hd g.validators).vloc ~origin:D.Resolver
                ~language_id () ])
  | None, [ v ] -> Ok v
  | None, vs ->
      Error
        [ D.error ~code:"ABAS-E2502"
            ~message:
              (Printf.sprintf
                 "the contract declares %d validators (%s); choose one with \
                  --validator NAME" (List.length vs)
                 (String.concat ", " (validators g)))
            ~primary:(List.hd vs).vloc ~origin:D.Resolver ~language_id () ]

(** Lower the (selected) validator to the shared compositional IR. *)
let to_program ?validator ~filename source : (IR.program, D.t list) result =
  match check ~filename source with
  | Error ds -> Error ds
  | Ok g -> (
      match select g ?validator () with
      | Error ds -> Error ds
      | Ok v -> Basic_lower.lower_validator g v)

(** Source directives ([PRAGMA SUPPRESS …]) carried by a checked
    environment, for merging with the command line. *)
let checks_of_genv (g : Basic_check.genv) =
  g.Basic_check.checks

(** Merge command-line classes with source directives. Returns the
    merged policy (for reporting/annotation) and the policy to hand
    the backend: [Some] only when a class flag was named or a class is
    off, so an unflagged compile keeps the backend's default preamble
    bytes (CardaLog/Karda parity). [--checked] beats source and
    [--unchecked] via [Check_policy.merge]. *)
let resolve_check_policy ~cli ~source =
  let policy = Cabol_common.Check_policy.merge ~cli ~source in
  let cabol_checks =
    if
      Cabol_common.Check_policy.cli_requested cli
      || policy.Cabol_common.Check_policy.suppressed <> []
    then Some policy
    else None
  in
  (policy, cabol_checks)

(** Key the D2 bit off the effective level, as the CABOL/CardaLog/Karda
    routes do: [merge] never sets it, the backend drops the D2-eligible
    kind probes only at O3. *)
let cabol_checks_for_level requested_optimization cabol_checks =
  Option.map
    (Cabol_common.Check_policy.with_d2_for_level
       (Option.value requested_optimization
          ~default:(Cabol_backend.Backend_config.default ()).optimization))
    cabol_checks

(** Compile end to end. [params] supplies valued [PARAMETER]s
    (SUB-PARAM-1). [?cabol_checks] is the run-time check-class policy
    forwarded to [Cardano_ir_lower.compile] (the FAM-2 length policy
    stays the source's [OPTION LENIENT], independent of it). With no
    [?cabol_checks], the source's [PRAGMA SUPPRESS] directives are
    resolved (and reported) here; an explicit value is trusted as-is
    (the CLI already merged and reported). *)
let compile ?requested_optimization ?params ?debug_labels ?validator
    ?config ?cabol_checks ~filename source :
    (Cabol_backend.Compile.compile_outcome, D.t list) result =
  match check ~filename source with
  | Error ds -> Error ds
  | Ok g -> (
      match select g ?validator () with
      | Error ds -> Error ds
      | Ok v -> (
          match Basic_lower.lower_validator g v with
          | Error ds -> Error ds
          | Ok prog ->
              let cabol_checks =
                match cabol_checks with
                | Some _ as supplied -> supplied
                | None ->
                    let policy, resolved =
                      resolve_check_policy
                        ~cli:Cabol_common.Check_policy.empty_cli
                        ~source:(checks_of_genv g)
                    in
                    Cabol_common.Check_policy.report policy;
                    resolved
              in
              let cabol_checks =
                cabol_checks_for_level requested_optimization cabol_checks
              in
              Cabol_backend.Cardano_ir_lower.compile ?requested_optimization
                ?params ?debug_labels ?cabol_checks
                (Option.value config
                   ~default:(Cabol_backend.Backend_config.default ()))
                prog))
