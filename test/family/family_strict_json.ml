(** Reject duplicate JSON object keys on decoded Yojson values.

    Yojson parses first; we walk [Assoc] key lists so equivalent decoded keys
    (for example [a] and [\u0061]) are caught as duplicates. *)

exception Duplicate_key of string
exception Invalid_json of string

let rec check_value = function
  | `Assoc pairs ->
      let rec loop seen = function
        | [] -> ()
        | (key, value) :: rest ->
            if List.mem key seen then raise (Duplicate_key key);
            check_value value;
            loop (key :: seen) rest
      in
      loop [] pairs
  | `List items -> List.iter check_value items
  | `Int _ | `Float _ | `String _ | `Bool _ | `Null -> ()
  | `Intlit _ | `Tuple _ | `Variant _ -> ()

let check_no_duplicate_keys input =
  let json =
    try Yojson.Safe.from_string input
    with Yojson.Json_error msg -> raise (Invalid_json msg)
  in
  check_value json
