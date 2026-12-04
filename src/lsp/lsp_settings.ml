(** LSP settings parsed from the client's [initializationOptions].

    Each knob defaults to ON so that an LSP client which doesn't
    forward settings (or which lives in an editor that doesn't have
    these toggles in its UI) gets the full feature set.

    Today only ever read at startup; if/when we need dynamic
    updates wire [workspace/didChangeConfiguration]. *)

type t = {
  inlay_pic : bool;
  inlay_encoding : bool;
  inlay_field_index : bool;
  codelens_uplc : bool;
}

let defaults = {
  inlay_pic = true;
  inlay_encoding = true;
  inlay_field_index = true;
  codelens_uplc = true;
}

(** Pull a nested boolean out of the [initializationOptions]
    JSON. Path elements navigate Assoc keys; missing keys fall
    back to [default]. *)
let json_bool ~default path json =
  let rec walk path j =
    match path, j with
    | [], `Bool b -> b
    | [], _ -> default
    | k :: rest, `Assoc fields ->
      (match List.assoc_opt k fields with
       | Some sub -> walk rest sub
       | None -> default)
    | _, _ -> default
  in
  walk path json

(** Parse settings from the (possibly absent) initializationOptions
    payload. Falls back to {!defaults} for any missing fields. *)
let of_init_options = function
  | None -> defaults
  | Some json ->
    {
      inlay_pic = json_bool ~default:true ["inlayHints"; "pic"] json;
      inlay_encoding =
        json_bool ~default:true ["inlayHints"; "encoding"] json;
      inlay_field_index =
        json_bool ~default:true ["inlayHints"; "fieldIndex"] json;
      codelens_uplc =
        json_bool ~default:true ["codeLens"; "showGeneratedUplc"] json;
    }
