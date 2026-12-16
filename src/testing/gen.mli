(** Deterministic generators producing integrated rose trees.

    A generator is a function from the shared PRNG state to a rose
    tree: drawing a case consumes randomness once, and the resulting
    tree carries every shrink candidate, so shrinking never needs
    the PRNG again. The PRNG is splitmix64 seeded by an [int64];
    a whole run is reproduced exactly by re-seeding. *)

(** Mutable PRNG state (splitmix64). *)
type rng = int64 ref

val rng_of_seed : int64 -> rng

val next_int64 : rng -> int64
(** Next splitmix64 output. *)

val next_int_in_range : rng -> lo:int -> hi:int -> int
(** Uniform integer in [[lo], [hi]] (both inclusive); requires
    [lo <= hi] and [hi - lo] fitting the host [int]. *)

type 'a t = rng -> 'a Rose_tree.tree

val run : int64 -> 'a t -> 'a Rose_tree.tree
(** Draw one tree from a fresh PRNG seeded by the given seed. *)

val draw : rng -> 'a t -> 'a Rose_tree.tree

val return : 'a -> 'a t

val map : ('a -> 'b) -> 'a t -> 'b t

val bind : 'a t -> ('a -> 'b t) -> 'b t

val filter : ?max_retries:int -> ('a -> bool) -> 'a t -> 'a t
(** Retry draws (at most [max_retries], default 100) until the root
    satisfies the predicate, then restrict the tree to satisfying
    candidates. Raises [Failure] when retries are exhausted. *)

val int_range : lo:int -> hi:int -> int t
(** Integer in [[lo], [hi]]; shrinking is a binary search toward
    [lo] (and toward [0] when the range straddles it): candidates
    are [lo] (resp. [0]), the midpoint, and [n - 1], recursively. *)

val bool : bool t
(** Shrinks [true] toward [false]. *)

val bytes_fixed : int -> bytes t
(** Exactly [n] bytes; shrinking zeroes out bytes (first whole-byte
    candidates, then halved bytes), lengths stay fixed — the hash
    shape (28/32 bytes). *)

val bytes_range : lo:int -> hi:int -> bytes t
(** Between [lo] and [hi] bytes; shrinking first shortens toward
    [lo] (halved prefix, then [n - 1]), then shrinks byte values
    toward [0x00] as in {!bytes_fixed}. *)

val list : lo:int -> hi:int -> 'a t -> 'a list t
(** Lists of length in [[lo], [hi]]; shrinking drops halves and
    elements first (shortest failing list wins), then shrinks
    elements independently. *)

val one_of : 'a t list -> 'a t
(** Pick a branch by PRNG; shrinking tries the other branches'
    roots (in list order) before the chosen branch's candidates.
    Raises [Invalid_argument] on an empty list. *)

val pair : 'a t -> 'b t -> ('a * 'b) t
