(** Hedgehog-style integrated rose tree: a generated value together
    with its lazy tree of shrink candidates. Shrinking walks this
    tree, so [bind]/[map] preserve structural invariants by
    construction — every descendant satisfies whatever invariant the
    generator enforces. *)

type 'a tree = Node of 'a * 'a tree Seq.t

val pure : 'a -> 'a tree
(** A singleton tree with no shrink candidates. *)

val root : 'a tree -> 'a

val children : 'a tree -> 'a tree Seq.t

val map : ('a -> 'b) -> 'a tree -> 'b tree

val bind : 'a tree -> ('a -> 'b tree) -> 'b tree
(** Integrated bind: the result's shrink candidates are the shrink
    candidates of the bound tree interleaved with the shrink
    candidates of the continuation applied to each candidate. *)

val pair : 'a tree -> 'b tree -> ('a * 'b) tree
(** Combine two trees; children shrink the left component first,
    then the right. *)

val filter : ('a -> bool) -> 'a tree -> 'a tree
(** Drop candidates (and their subtrees) failing the predicate; the
    root is kept as given — callers must ensure it satisfies the
    predicate. *)
