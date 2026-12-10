(** Deterministic mock of [Compile.compile_from_cps] for caller tests. *)

open Cabol_cps

let string_of_opt_level (o : Cabol_common.Optimization_level.t) : string =
  Cabol_common.Optimization_level.to_string o

(** Synthetic UPLC program (unit constant). Not evaluated; shape only. *)
let fake_uplc_program () : Cabol_uplc.Uplc_ast.program =
  Cabol_uplc.Uplc_ast.mk_program ~version:(1, 1, 0)
    (Cabol_uplc.Uplc_ast.Constant Cabol_uplc.Uplc_ast.Unit)

let fake_uplc_text ~(config : Backend_config.t) ~(input : Backend_input.t) :
    string =
  (* Deterministic, human-readable stand-in — not valid full Plutus text. *)
  Printf.sprintf
    "(mock-uplc version 1.1.0 program=%S lang=%S/%S opt=%s seed=%S)"
    input.program.name config.language_id config.language_version
    (string_of_opt_level config.optimization)
    config.deterministic_seed

let fake_fingerprint ~(config : Backend_config.t) ~(input : Backend_input.t)
    ~(uplc_text : string) : string =
  (* Stable composition of inputs; not a cryptographic hash. *)
  Printf.sprintf "mock-fp:%s|%s|%s|%s|%d"
    input.program.name
    (string_of_opt_level config.optimization)
    config.deterministic_seed config.compiler_version (String.length uplc_text)

let success_artifacts ~(config : Backend_config.t) ~(input : Backend_input.t) :
    Backend_artifacts.t =
  let uplc_text = fake_uplc_text ~config ~input in
  {
    uplc_program = fake_uplc_program ();
    uplc_text;
    uplc_compact_text = Some uplc_text;
    source_map_v3 =
      (if config.emit_source_map then
         Some
           (Printf.sprintf
              {|{"version":3,"file":"%s.uplc","sources":[],"mappings":"","mock":true}|}
              input.program.name)
       else None);
    structural_report =
      { pre_opt_ok = true; post_opt_ok = true; messages = [ "mock: ok" ] };
    build_fingerprint = fake_fingerprint ~config ~input ~uplc_text;
    residual_mode = config.residual_mode;
    (* Mock runs no optimizer; stamp the requested level. *)
    effective_optimization = config.optimization;
    (* The mock never applies script parameters. *)
    script_params_info = None;
  }

(** Collect [TSelect] field names (same walk shape as [Compile]). *)
let collect_tselect_fields (p : Cps_ast.program) : string list =
  let rec go acc t =
    match t with
    | Cps_ast.TLocated (_, term) -> go acc term
    | Cps_ast.TSelect (inner, field) -> go (field :: acc) inner
    | TValue _ | TVar _ | TError _ -> acc
    | THalt e -> go acc e
    | TLet (_, e1, e2) | TLetCont (_, _, e1, e2) -> go (go acc e1) e2
    | TApp (f, args) -> List.fold_left go (go acc f) args
    | TContApp (_, args) | TPrimApp (_, args, _) -> List.fold_left go acc args
    | TConstr (_, fields) -> List.fold_left go acc fields
    | TCase (s, branches) -> List.fold_left go (go acc s) branches
    | TIf (c, th, el) -> go (go (go acc c) th) el
  in
  List.rev (go [] p.body)

let compile_from_cps (config : Backend_config.t) (input : Backend_input.t) :
    Compile.compile_outcome =
  let language_id =
    match input.language_id with "" -> None | id -> Some id
  in
  match input.field_strategy with
  | Backend_input.No_fields -> (
      let fields = collect_tselect_fields input.program in
      match fields with
      | _ :: _ as fs ->
          let diags =
            List.map (fun field -> Compile.error_be_e010 ?language_id ~field ()) fs
          in
          { Compile.artifacts = None; diagnostics = diags }
      | [] ->
          {
            artifacts = Some (success_artifacts ~config ~input);
            diagnostics =
              [
                Diagnostic.warning ~code:"BE-MOCK"
                  ~message:
                    "mock backend: synthetic success (not real UPLC codegen)"
                  ~origin:Diagnostic.Backend ?language_id ();
              ];
          })
  | Cabol_fields _ ->
      {
        artifacts = Some (success_artifacts ~config ~input);
        diagnostics =
          [
            Diagnostic.warning ~code:"BE-MOCK"
              ~message:"mock backend: synthetic success (not real UPLC codegen)"
              ~origin:Diagnostic.Backend ?language_id ();
          ];
      }
