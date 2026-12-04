type selected = { state_directory : string; profile_path : string;
                  profile_json : Yojson.Safe.t;
                  tool_profile : Cabol_midnight.Direct_toolchain.profile }
val absolute : string -> string
val state_directory : ?getenv:(string -> string option) ->
  Midnight_product_cli.common -> (string, Midnight_product_bridge.error) result
val load : ?getenv:(string -> string option) -> Midnight_product_cli.common ->
  (selected, Midnight_product_bridge.error) result
val checked_bundle : state_directory:string -> network:string -> address:string ->
  package:string option -> (Yojson.Safe.t, Midnight_product_bridge.error) result
val runner : ?getenv:(string -> string option) -> unit ->
  (string, Midnight_product_bridge.error) result
val toolchain : ?getenv:(string -> string option) ->
  ?serializer_revision:string -> ?zkir_version:string ->
  ?ledger_version:string -> ?ir_major:int -> selected ->
  (Cabol_midnight.Direct_toolchain.resolved, Midnight_product_bridge.error) result
