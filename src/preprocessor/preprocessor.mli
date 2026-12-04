(** CABOL Preprocessor - Handles COPY statement expansion
    
    This module implements the preprocessing phase for CABOL source files,
    expanding COPY statements before the main parsing phase. *)

(** Type representing a COPY statement *)
type copy_stmt = {
  filename : string;  (** Copybook name without extension *)
  replacing : (string * string) list option;  (** Optional REPLACING pairs *)
  suppressing : string list option;  (** Optional SUPPRESSING items *)
}

(** Exception raised when a copybook cannot be found *)
exception CopyFileNotFound of string

(* M55: a declared REPLACING/SUPPRESSING clause that yields zero parsed
   pairs is malformed COPY syntax. *)
exception InvalidReplacingClause of string

(** Exception raised for circular COPY dependencies *)
exception CircularCopy of string list

(** [preprocess_file ~copy_dirs filename content] preprocesses the CABOL source
    content, expanding all COPY statements. LD-C7: copybooks resolve from
    the directory of [filename] first, then [copy_dirs]; the working
    directory is never searched.
    @param copy_dirs List of directories to search for copybooks
    @param filename Name of the source file (for error reporting)
    @param content Source content to preprocess
    @return Preprocessed source with COPY statements expanded *)
val preprocess_file : copy_dirs:string list -> filename:string -> content:string -> string

type origin = {
  filename : string;
  line : int;
  column : int;
}
(** Exact physical source position for one transformed-text byte boundary. *)

type preprocessed
(** Transformed text with a total origin map for all byte boundaries. *)

val preprocess_file_with_origins :
  copy_dirs:string list -> filename:string -> content:string -> preprocessed
(** Preprocess a file while retaining main-file and copybook origins through
    COPY, SUPPRESSING, COPY REPLACING, and REPLACE directives. *)

val preprocessed_text : preprocessed -> string
(** Return the transformed text. *)

val origin_at : preprocessed -> int -> origin
(** Return the right-biased physical origin of a transformed byte boundary.
    This preserves the original additive API and is the correct origin for a
    token that starts at the boundary. *)

val start_origin_at : preprocessed -> int -> origin
(** Return the right-biased origin for a token start. *)

val end_origin_at : preprocessed -> int -> origin
(** Return the left-biased origin for a token end.  It can differ from
    [start_origin_at] where preprocessing joins discontinuous source spans. *)

(** [preprocess_string ~copy_dirs content] preprocesses a string of CABOL source,
    expanding all COPY statements. A freestanding string has no containing
    file, so only [copy_dirs] are searched — never the working directory.
    @param copy_dirs List of directories to search for copybooks
    @param content Source content to preprocess
    @return Preprocessed source with COPY statements expanded *)
val preprocess_string : copy_dirs:string list -> string -> string

(** [find_copybook ~copy_dirs ~containing_dir name] searches for a copybook
    file. Tries extensions in order: .cpy, .copy, .cabol. LD-C7: the
    containing file's directory first, then [copy_dirs], never the
    working directory.
    @param copy_dirs List of directories to search
    @param containing_dir The containing file's directory ([None] for
    freestanding strings)
    @param name Copybook name (may include path like "common/types")
    @return Full path to the copybook file
    @raise CopyFileNotFound if not found *)
val find_copybook :
  copy_dirs:string list -> containing_dir:string option -> string -> string

(** [expand_copy ~copy_dirs ~containing_dir ~seen stmt] expands a single COPY
    statement.
    @param copy_dirs List of directories to search for copybooks
    @param containing_dir The containing file's directory ([None] for
    freestanding strings)
    @param seen Set of already processed files (for circular dependency detection)
    @param stmt The COPY statement to expand
    @return Expanded content *)
val expand_copy :
  copy_dirs:string list ->
  containing_dir:string option ->
  seen:string list ->
  copy_stmt ->
  string

(** [apply_replacements replacements content] applies REPLACING clause substitutions.
    @param replacements List of (pattern, replacement) pairs
    @param content Content to process
    @return Content with replacements applied *)
val apply_replacements : (string * string) list -> string -> string

(** [apply_suppressing suppressions content] removes lines containing suppressed patterns.
    @param suppressions List of patterns to suppress
    @param content Content to process
    @return Content with suppressed lines removed *)
val apply_suppressing : string list -> string -> string

(** [extract_replace_pairs text] extracts replacement pairs from REPLACE directive text.
    @param text The text containing ==pattern== BY ==replacement== pairs
    @return List of (pattern, replacement) pairs *)
val extract_replace_pairs : string -> (string * string) list

(** [process_replace_directives content] processes REPLACE directives in content.
    Handles REPLACE and REPLACE OFF directives, applying replacements to appropriate sections.
    @param content Content to process
    @return Content with REPLACE directives processed *)
val process_replace_directives : string -> string

(** [clear_cache ()] clears all cached data.
    Useful when files have been modified outside the preprocessor. *)
val clear_cache : unit -> unit

(** [cache_stats ()] returns a string describing cache statistics *)
val cache_stats : unit -> string
