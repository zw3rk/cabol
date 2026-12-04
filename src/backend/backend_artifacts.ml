(** Artifacts produced by a successful [Compile.compile_from_cps] call. *)

type structural_report = {
  pre_opt_ok : bool;
  post_opt_ok : bool;
  messages : string list;
}

type residual_mode = Host_fold | Residual | Fixture_residual

let string_of_residual_mode = function
  | Host_fold -> "host-fold"
  | Residual -> "residual"
  | Fixture_residual -> "fixture-residual"

(** W8-004 CLI honesty stamps (bracketed form for compile summaries).

    Maps residual_mode to the Wave-8 standard labels:
    - [HOST-FOLD] — compiler decided accept/reject
    - [FIXTURE-RESIDUAL] — residual vars host-injected from Sc_fixture
    - [RESIDUAL-SC] — on-chain residual walk (list/SC Data CEK), not host-fold *)
let cli_stamp_of_residual_mode = function
  | Host_fold -> "[HOST-FOLD]"
  | Residual -> "[RESIDUAL-SC]"
  | Fixture_residual -> "[FIXTURE-RESIDUAL]"

let cli_stamp_of_option = function
  | None -> "[HOST-FOLD]" (* legacy unstamped = host fold *)
  | Some m -> cli_stamp_of_residual_mode m

(* R4-P0 compile-time parameter stamp (design-review option i-a). *)
type params_mode = Params_applied | Params_audit

let string_of_params_mode = function
  | Params_applied -> "applied"
  | Params_audit -> "audit"

type params_info = {
  params_digest : string;
  params_names : string list;
  params_mode : params_mode;
}

type t = {
  uplc_program : Cabol_uplc.Uplc_ast.program;
  uplc_text : string;
  uplc_compact_text : string option;
  source_map_v3 : string option;
  structural_report : structural_report;
  build_fingerprint : string;
  residual_mode : residual_mode option;
  (* BE-OPT-FORCE honesty stamp: the optimization level ACTUALLY used,
     which may exceed the caller's request (residual artifacts are forced
     to O3+ when they ship without a source map — see Compile step 4). *)
  effective_optimization : Cabol_common.Optimization_level.t;
  (* R4-P0: Some _ iff the compile declared script parameters. *)
  script_params_info : params_info option;
}
