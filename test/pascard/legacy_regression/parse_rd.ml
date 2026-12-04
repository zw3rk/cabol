(** Test-only PasCard line-oriented surface with multi-line case/if (PASC-0).

    See [parse.mli]. Errors include [line N:] when a physical line is known.
    Shared authority: {!Parse_rd_core}; this unit is the historical string
    error sink. Public [err] keeps the HEAD type and byte-exact messages. *)

include Parse_rd_core.Make (struct
  type t = string

  let fail ?filename:_ ?code:_ ?line ?text:_ msg =
    match line with
    | None -> Printf.sprintf "PasCard parse: %s" msg
    | Some n -> Printf.sprintf "PasCard parse: line %d: %s" n msg

  let io ~filename:_ msg = Printf.sprintf "PasCard parse: %s" msg
end)

(** Historical installed helper — exact HEAD type, byte-exact strings. *)
let err ?(line : int option) (msg : string) : ('a, string) result =
  match line with
  | None -> Error (Printf.sprintf "PasCard parse: %s" msg)
  | Some n -> Error (Printf.sprintf "PasCard parse: line %d: %s" n msg)
