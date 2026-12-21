(** SPADA lowering to [Cabol_backend.Cardano_ir.program] (Wave S4):
    verified typed packages -> [Cardano_ir] -> [Cardano_ir_lower.compile]
    under [Backend_input.No_fields]. Sound runtime check synthesis
    from the [Spada_vc] report (proven checks erased under
    [--proof=erase-proven], everything emitted under [--proof=audit]),
    deep datum/redeemer ingress validation, reachability-pruned
    helpers, and the [needed_txinfo_fields] cross-check. *)

module IR = Cabol_backend.Cardano_ir
module Vc = Spada_vc

type mode = Vc.mode

val purpose_of_sub : Spada_check.sub_info -> Cabol_kernel.Script_context.purpose option

val wire_ty_of : Spada_check.t -> string -> IR.ty

(** Build the [Cardano_ir.program] for a checked package. [Error]
    carries diagnostics (IR validation, txinfo cross-check). *)
val program_of_ck :
  ?guards_on:bool ->
  mode -> Vc.report -> Spada_check.t -> (IR.program, Cabol_backend.Diagnostic.t list) result

(** Full route: parse -> check -> flow -> VC -> lower -> compile.
    [Error] carries every diagnostic when any stage fails; [Ok]
    carries the backend outcome (warnings included). *)
val compile_source :
  ?mode:mode ->
  ?checked_all:bool ->
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?debug_labels:bool ->
  ?cabol_checks:Cabol_common.Check_policy.t ->
  path:string ->
  string ->
  (Cabol_backend.Compile.compile_outcome, Cabol_backend.Diagnostic.t list) result

(** Compile an already-checked package with an existing VC report. *)
val compile_ck :
  mode ->
  Vc.report ->
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?debug_labels:bool ->
  ?cabol_checks:Cabol_common.Check_policy.t ->
  ?source_path:string ->
  Spada_check.t ->
  (Cabol_backend.Compile.compile_outcome, Cabol_backend.Diagnostic.t list) result

(** TxInfo field indices the lowering expects the backend to need,
    computed from executable reads + emitted checks (modeling
    [EOwnScriptHash] => Tx_Inputs). Used by the cross-check and tests. *)
val expected_txinfo_fields :
  mode -> Vc.report -> Spada_check.t -> int list
