(** Karda tabular-dialect retirement (R5) — the single owner of [KARD-E1008].

    Karda is an APL/K/q-inspired on-chain array language. The retired
    line-oriented tabular dialect is not Karda, and a possible SQL-like
    CardaSQL is separate future work in its own package. This module decides,
    for a public source, whether it is a tabular program and where it first
    becomes one.

    Detection is token- and statement-aware, never a substring scan:
    [#], [%], and [//] comments and double-quoted string contents may mention
    retired words freely, and an identifier that merely contains one (say
    [table_total]) is an ordinary name.

    [ASSERT <value> IN SIGNERS] is Karda vector syntax and remains valid.

    Both the library route ([Surface.compile_auto]) and the [karda] CLI report
    through this module so the code and message body cannot drift apart. *)

type hit = {
  token : string;  (** the retired keyword, upper-cased *)
  line : int;  (** one-based line of the first significant tabular token *)
  column : int;  (** one-based column of that token *)
}

val code : string
(** The stable diagnostic code, ["KARD-E1008"]. *)

val detect : string -> hit option
(** [detect src] is the first significant tabular token in [src], or [None]
    when the array language still owns the source. Blank lines and comments
    are skipped, so the hit is the first {e significant} token. *)

val message : hit -> string
(** The shared diagnostic body: states that the tabular dialect is not Karda
    and that CardaSQL is separate future work. *)

val error : hit -> Typed.error
(** The located library diagnostic carrying {!code}, the token span, and
    {!message}. *)

val located : path:string -> hit -> string
(** The CLI rendering: actual source path, line, and column, then {!code} and
    {!message}. *)
