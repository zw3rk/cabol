type error = { code : string; message : string; exit_code : int;
               operation_id : string option }
type response = { result : Yojson.Safe.t; exit_code : int }
val error : ?operation_id:string -> string -> error
val parse_response : operation:string -> ?operation_id:string ->
  process_exit:int -> string -> (response, error) result
val invoke : ?environment:string array -> runner:string ->
  timeout_seconds:float -> request:Yojson.Safe.t -> unit -> (response, error) result
val new_operation_id : ?environment:string array -> runner:string ->
  unit -> (string, error) result
