val check_source : copy_dirs:string list -> string ->
  (Yojson.Safe.t, Midnight_product_bridge.error) result
val run : Midnight_product_cli.command -> int
val report_error : json:bool -> Midnight_product_bridge.error -> int
val compile : common:Midnight_product_cli.common ->
  zkir_version:string option -> ledger_version:string option ->
  ir_major:int option -> input_file:string ->
  program:Cabol_common.Ast.program -> output_dir:string ->
  serializer_pin_path:string option -> summary_json:bool -> int
