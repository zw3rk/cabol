(** THE AdaBasic pluc subprocess + cost-parsing harness (single copy; the
    [Basic_signer_envelope] fork was deleted 2026-08-22, review S5). *)

type measured_cost = { cpu : int; memory : int }

type execution_cost =
  | Measured of measured_cost
  | Cost_unavailable of string

type process_status =
  | WEXITED of int
  | WINTERRUPTED of int
  | WSTOPPED of int

type process_capture = {
  status : process_status;
  stdout : bytes;
  stderr : string;
}

val run_pluc :
  operation:string ->
  arguments:string list -> string -> (process_capture, string) result

val process_failure : operation:string -> process_capture -> string
val status_is_nonzero : process_status -> bool
val parse_cost_line : string -> measured_cost option
val cost_line : string -> measured_cost option
val data_constant : Cabol_uplc.Uplc_ast.data -> string
val flat_encode : string -> (bytes, string) result
val measure_cost : string -> Cabol_uplc.Uplc_ast.data -> execution_cost

(** Legacy entry names kept for the FC01/FC03/FC05 measurement routes. *)
val flat_measure : string -> (bytes, string) result

val cost_measure : string -> Cabol_uplc.Uplc_ast.data -> execution_cost
