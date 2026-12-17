(** Shared source-file CLI for Midnight frontend executables. Parsing and source
    admission are delegated to the owning frontend; this module only admits the
    immutable checked contract into the shared product service. *)
type command = Check | Compile | Direct

type options = {
  command : command;
  source_path : string;
  output_dir : string option;
  format : Midnight_product_cli.midnight_format option;
  prove : Midnight_product_cli.midnight_prove;
  verify : bool;
  common : Midnight_product_cli.common;
}

type parse_error = { message : string; json : bool }
type parse_result = Parsed of options | Help of string | Error of parse_error

type checked_snapshot = {
  checked : Cabol_midnight.Checked_input.checked;
  source_digest : string;
}

type privacy_source = {
  claims_source : filename:string -> source:string -> bool;
  check_source : filename:string -> source:string ->
    (Cabol_midnight.Privacy_input.checked,
     Cabol_midnight.Checked_input.diagnostic list) result;
}
(** Language-owned privacy grammar selection and typed admission. A claimed
    privacy source never falls back to Boolean or legacy CABOL admission. *)

type map_source = {
  claims_source : filename:string -> source:string -> bool;
  check_source : filename:string -> source:string ->
    (Cabol_midnight.Map_input.checked,
     Cabol_midnight.Checked_input.diagnostic list) result;
}
(** Language-owned map grammar and typed admission. A claimed map source
    cannot fall back to privacy, Boolean or legacy CABOL admission. *)

type composition_source = {
  claims_source : filename:string -> source:string -> bool;
  check_source : filename:string -> source:string ->
    (Cabol_midnight.Map_privacy_input.checked,
     Cabol_midnight.Checked_input.diagnostic list) result;
}
(** Language-owned typed map/privacy composition. A claimed composition source
    never falls back to either standalone map or privacy admission. *)

type bounded_source = {
  claims_source : filename:string -> source:string -> bool;
  check_source : filename:string -> source:string ->
    (Cabol_midnight.Bounded_vector_input.checked,
     Cabol_midnight.Checked_input.diagnostic list) result;
}
(** Language-owned parser and checker for the exact bounded-vector input seam.
    A claimed source never falls back to another source admission route. *)

val parse : string list -> parse_result

(** Select the source target before a frontend's Cardano elaboration. An explicit
    target option always enters this driver, which rejects mismatches. Source
    detection is lexical and belongs to the frontend. *)
val selected :
  claims_source:(filename:string -> source:string -> bool) -> string list -> bool

val admit_source :
  check_source:(filename:string -> source:string ->
    (Cabol_midnight.Checked_input.checked,
     Cabol_midnight.Checked_input.diagnostic list) result) ->
  filename:string -> source:string ->
  (checked_snapshot, Cabol_midnight.Checked_input.diagnostic list) result

val run :
  ?bounded_source:bounded_source ->
  ?composition_source:composition_source ->
  ?map_source:map_source ->
  ?privacy_source:privacy_source ->
  check_source:(filename:string -> source:string ->
    (Cabol_midnight.Checked_input.checked,
     Cabol_midnight.Checked_input.diagnostic list) result) ->
  string list -> int
