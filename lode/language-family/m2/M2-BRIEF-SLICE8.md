# M2 Slice 8 — KERN-007a schema declaration stub (provisional ADR-038)

## Goal
Schema declaration + provisional content fingerprint for artifact identity experiments. Script hash is NOT identity-bearing.

## Deliver
`src/kernel/schema.ml` + `.mli`:
```ocaml
type field = { name : string; typ : string }  (* typ is placeholder string for now *)
type t = { name : string; version : int; fields : field list }
val make : name:string -> version:int -> fields:field list -> t
val content_fingerprint : t -> string  (* stable hash of name/version/fields; e.g. digest of canonical string *)
val equal : t -> t -> bool
```
Document in mli: identity is schema content hash; script hash elsewhere is manifest-only until ADR-038.

Tests: same schema → same fingerprint; field order sensitivity (document choice: sorted or as-given).
Re-export Kernel.Schema. make build + test-kernel. PROGRESS. Commit. No push.
