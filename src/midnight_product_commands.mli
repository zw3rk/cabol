val check_source : copy_dirs:string list -> string ->
  (Yojson.Safe.t, Midnight_product_bridge.error) result
val run : Midnight_product_cli.command -> int
(* Uniform [<lang> midnight [FLAGS] FILE] route for the [cabol] binary.
   [args] starts with the literal [midnight] token. A directory FILE is
   a bundle (offline check / ABI / prove through the product bridge);
   a source FILE is admitted through the CABOL parser and the shared
   adapter chain ([lowered]) exactly like [cabol check]/[compile]. *)
val midnight_direct : string list -> int
val report_error : json:bool -> Midnight_product_bridge.error -> int
val compile : common:Midnight_product_cli.common ->
  zkir_version:string option -> ledger_version:string option ->
  ir_major:int option -> input_file:string ->
  program:Cabol_common.Ast.program -> output_dir:string ->
  serializer_pin_path:string option -> summary_json:bool -> int
