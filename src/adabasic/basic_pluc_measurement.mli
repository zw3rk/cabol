type measured_cost = { cpu : int; memory : int }

type execution_cost =
  | Measured of measured_cost
  | Cost_unavailable of string

val flat_measure : string -> (bytes, string) result

val cost_measure :
  string -> Cabol_uplc.Uplc_ast.data -> execution_cost
