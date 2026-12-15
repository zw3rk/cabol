(** Shared uniform-CLI argument normalization for all five language
    binaries ([cabol], [pascard], [adabasic], [cardalog], [karda]).

    Pure argument handling only: no frontend, backend, or evaluator
    dependency, so every executable can share one implementation of
    flag/positional normalization instead of copy-pasting arg loops. *)

type partition = {
  positionals : string list;
  (** Non-flag tokens in encounter order (option values excluded). *)
  options : (string * string option) list;
  (** Every flag occurrence in encounter order: [(name, Some value)] for
      value-taking spellings ([--opt VALUE], [--opt=VALUE], [-oVALUE]),
      [(name, None)] for boolean spellings. [-O3] is reported as
      [("-O", Some "3")]. *)
  trailing : string list;
  (** Tokens after a literal [--] (forwarded verbatim, e.g. to pluc). *)
  saw_dashdash : bool;
}

val partition : value_options:string list -> string list -> (partition, string) result
(** Split [args] into positionals, options, and [--]-trailing tokens.
    Options may appear before or after positional [FILE] tokens; the
    token following a value-taking option is its value and is never
    classified as a positional, even when it starts with [-]. A literal
    [--] stops flag scanning. Unknown flags are kept in [options] for
    the caller to accept or reject with its own vocabulary. *)

val opt_values : string -> partition -> string list
(** Values of every [Some]-valued occurrence of [name], in order. *)

val opt_present : string -> partition -> bool
(** Whether [name] occurs at a flag position (any spelling). *)

val last_opt : string -> partition -> string option
(** Value of the last valued occurrence of [name]. *)

val single_file : partition -> (string, string) result
(** The sole positional, or an error when there is not exactly one. *)

val level_of_options : (string * string option) list -> (Optimization_level.t option, string) result
(** Resolve [-O {0,1,2,3}], attached [-O0]..[-O3], and [--no-optimize]
    occurrences; the last one wins. [None] when no level was named. *)

val normalize_command : string -> string
(** [run] and [eval] both normalize to [run] (eval is the legacy alias). *)

val version_banner : tool:string -> version:string -> language_id:string -> string
(** Uniform [<tool> <version> (language_id=<id>)] banner for all five
    binaries' [version] / [--version] routes. *)
