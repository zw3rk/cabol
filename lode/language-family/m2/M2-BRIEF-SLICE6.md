# M2 Slice 6 — KERN-004 interval predicates + KERN-008a bound stub

## Goal
1. **KERN-004:** POSIX time interval type + predicates used by C01 (contains, before, after, always, never) over `Types.Posix_time`.
2. **KERN-008a:** minimal static bound declaration type for collections (e.g. max_len) so M3 "visible bounds" is not vacuous.

## Deliver
### Interval (`src/kernel/interval.ml`)
```ocaml
type t = { lower : Types.Posix_time.t option; upper : Types.Posix_time.t option } (* None = ±∞ *)
val always : t
val never : t  (* or empty that contains nothing *)
val contains : t -> Types.Posix_time.t -> bool
val before : Types.Posix_time.t -> t  (* (-∞, t) or (-∞, t] — document *)
val after : Types.Posix_time.t -> t
val equal : t -> t -> bool
```

### Bounds (`src/kernel/bounds.ml`)
```ocaml
type static_bound = { name : string; max_len : int }
val declare : name:string -> max_len:int -> static_bound
val check_len : static_bound -> int -> (unit, Rejection.t) result
```

Re-export both. Tests for contains/before/after and bound check fail with a Rejection. make build + test-kernel. PROGRESS. Commit. No push.
