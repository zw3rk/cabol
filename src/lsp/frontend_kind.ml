(** Which frontend a document belongs to. Kept dependency-free so
    [Lsp_types] (document state) and [Frontend_adapter] (the dispatch
    seam) can both refer to it: adapter -> types -> kind, no cycle. *)

type frontend =
  | Cabol
  | Pascard
  | Adabasic
  | Cardalog
  | Karda
  | Cardaql
  | Uplc_c
  | Spada
  | Forthano
  | Lamada
  | Linada
  | Adatalk
  | Obj_uplc

let all =
  [ Cabol; Pascard; Adabasic; Cardalog; Karda; Cardaql; Uplc_c; Spada;
    Forthano; Lamada; Linada; Adatalk; Obj_uplc ]

(** The LSP [languageId] of each frontend. *)
let language_id = function
  | Cabol -> "cabol"
  | Pascard -> "pascard"
  | Adabasic -> "adabasic"
  | Cardalog -> "cardalog"
  | Karda -> "karda"
  | Cardaql -> "cardaql"
  | Uplc_c -> "uplc-c"
  | Spada -> "spada"
  | Forthano -> "forthano"
  | Lamada -> "lamada"
  | Linada -> "linada"
  | Adatalk -> "adatalk"
  | Obj_uplc -> "obj-uplc"

(** Recognised file extension (with dot) of each frontend. *)
let extension = function
  | Cabol -> ".cabol"
  | Pascard -> ".pascard"
  | Adabasic -> ".abas"
  | Cardalog -> ".clog"
  | Karda -> ".karda"
  | Cardaql -> ".upql"
  | Uplc_c -> ".upc"
  | Spada -> ".ada"
  | Forthano -> ".4th"
  | Lamada -> ".lama"
  | Linada -> ".lina"
  | Adatalk -> ".atalk"
  | Obj_uplc -> ".m"

let of_language_id (id : string) : frontend option =
  let id = String.lowercase_ascii (String.trim id) in
  (* Aliases: Turbo native sends [objuplc]/[uplc] where the canonical
     ids are [obj-uplc]/[uplc-c]; accept both spellings so untitled
     buffers route by languageId instead of falling back to CABOL. *)
  let id =
    match id with
    | "objuplc" -> "obj-uplc"
    | "uplc" -> "uplc-c"
    | _ -> id
  in
  List.find_opt (fun f -> language_id f = id) all

(** Dispatch by file name/extension. Unknown extensions default to
    CABOL (the historical single-language behaviour). *)
let of_filename (filename : string) : frontend =
  let lower = String.lowercase_ascii filename in
  let match_ext f = Filename.check_suffix lower (extension f) in
  match List.find_opt match_ext all with
  | Some f -> f
  | None -> Cabol

let is_cabol = function Cabol -> true | _ -> false

(** Identifiers are case-insensitive in PasCard, AdaBasic and
    CardaQL (SQL keywords/identifiers fold to lower case). C99/C11
    identifiers are case-sensitive. *)
let case_insensitive = function
  | Pascard | Adabasic | Cardaql | Spada | Forthano -> true
  | Cabol | Cardalog | Karda | Uplc_c | Lamada | Linada | Adatalk | Obj_uplc ->
      false
