(** Configuration for [Compile.compile_from_cps]. *)

type target =
  | Cardano_uplc_v1
  | Cardano_uplc_v2
  | Cardano_uplc_v3

let string_of_target = function
  | Cardano_uplc_v1 -> "Plutus V1"
  | Cardano_uplc_v2 -> "Plutus V2"
  | Cardano_uplc_v3 -> "Plutus V3"

type script_param = {
  sp_name : string;
  sp_data : Cabol_uplc.Uplc_ast.data option;
}

type t = {
  target : target;
  optimization : Cabol_common.Optimization_level.t;
  pretty : bool;
  validate_semantics : bool;
  emit_source_map : bool;
  emit_blueprint : bool;
  emit_manifest : bool;
  language_id : string;
  language_version : string;
  compiler_version : string;
  deterministic_seed : string;
  residual_mode : Backend_artifacts.residual_mode option;
  script_params : script_param list;
}

let default () =
  {
    target = Cardano_uplc_v3;
    optimization = Cabol_common.Optimization_level.default;
    pretty = true;
    validate_semantics = false;
    emit_source_map = false;
    emit_blueprint = false;
    emit_manifest = false;
    language_id = "cabol";
    language_version = "0.0.0";
    compiler_version = "dev";
    deterministic_seed = "";
    residual_mode = None;
    script_params = [];
  }
