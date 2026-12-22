(** Which frontend a document belongs to (see the [.ml]). *)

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

val all : frontend list

(** The LSP [languageId] of each frontend. *)
val language_id : frontend -> string

(** Recognised file extension (with dot) of each frontend. *)
val extension : frontend -> string

(** Dispatch by LSP [languageId] ([None] when unrecognised). *)
val of_language_id : string -> frontend option

(** Dispatch by file name/extension; unknown extensions are CABOL. *)
val of_filename : string -> frontend

val is_cabol : frontend -> bool

(** Identifiers are case-insensitive in PasCard, AdaBasic and CardaQL. *)
val case_insensitive : frontend -> bool
