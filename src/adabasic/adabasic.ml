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

(** Compile end to end. [params] supplies valued [PARAMETER]s (SUB-PARAM-1). *)
let compile ?requested_optimization ?params ?debug_labels ?validator ~filename
    source :
    (Cabol_backend.Compile.compile_outcome, D.t list) result =
  match to_program ?validator ~filename source with
  | Error ds -> Error ds
  | Ok prog ->
      Cabol_backend.Cardano_ir_lower.compile ?requested_optimization ?params
        ?debug_labels (Cabol_backend.Backend_config.default ()) prog
