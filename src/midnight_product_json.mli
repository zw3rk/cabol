(** Strict JSON boundary: standard JSON only, unique object keys at all depths,
    valid UTF-8, and a bounded input. Errors never include supplied text. *)
val parse : string -> (Yojson.Safe.t, string) result
val read_file : string -> (Yojson.Safe.t, string) result
