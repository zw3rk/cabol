(** Lossless conversion from CLI inputs to the frozen typed bridge values.
    Names are matched against ABI aliases by the existing input adapter. *)
type supplied = Text of string list | Json of Yojson.Safe.t
type error = { code : string; message : string; exit_code : int }
val encode_arguments : abi:Yojson.Safe.t -> entrypoint:string -> supplied ->
  ((string * Yojson.Safe.t list), error) result
