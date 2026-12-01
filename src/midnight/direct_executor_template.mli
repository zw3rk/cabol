(** Installed, versioned generator and non-executing scalar execution-IR check. *)
type error = { code : string; detail : string }
type circuit = { source_name : string; compact_name : string; classification : string }
val identity : Yojson.Safe.t
val validate : abi:Yojson.Safe.t -> exec:Yojson.Safe.t -> (circuit list, error) result
val validate_map_audit : abi:Yojson.Safe.t -> exec:Yojson.Safe.t -> (circuit list, error) result
(** Test-only structural-shape qualification for the enrolled C1 audit
    spelling [Map<Bytes<32>, Uint<64>>]: map descriptor key/value refs, ABI
    map boundaries with exact key/value widths/kinds/policies and mapOf
    declarations, empty-map constructor cell initials (scalar query steps
    refuse map state), and query-map-read / query-map-insert steps with
    cell/descriptor identity, key/value wire typing, definite-assignment
    reads/binds, plain-insert write semantics and mandatory
    [disclosure=true]. This checks shape only, not exact code-owned C1
    circuit/artifact enrollment (Rust owner), and never promotes maps.
    Explicit opt-in only — there is no environment-flag bypass, and
    [validate] stays scalar-only for Product_service. *)

val validate_field_map_audit : abi:Yojson.Safe.t -> exec:Yojson.Safe.t -> (circuit list, error) result
(** Test-only structural-shape qualification for the enrolled C1 audit
    spelling [Map<Bytes<32>, Field>] ([c1-map-bytes32-field-v1]): map
    descriptor key/value refs, ABI map boundaries with exact
    key/value widths/kinds/policies (Bytes<32> key, Field value with
    raw-data payload) and mapOf declarations, empty-map constructor
    cell initials, and standalone disclosed-insert steps with
    cell/descriptor identity, key/value wire typing and mandatory
    [disclosure=true]. This checks shape only, not exact code-owned C1
    circuit/artifact enrollment (Rust owner), and never promotes maps.
    Explicit opt-in only — there is no environment-flag bypass, and
    [validate] stays scalar-only for Product_service. *)

val validate_map_rmw_audit : abi:Yojson.Safe.t -> exec:Yojson.Safe.t -> (circuit list, error) result
(** Structural validation for the additive C2 map RMW candidate. This admits
    add/subtract map metadata and typed arithmetic expressions; product
    admission still requires [Midnight_map_policy] exact graph checks. *)

val canonical_exec_ir_text : string -> string
(** Parse then serialize standard JSON with a trailing newline. Parser-accepted
    comments and formatting never become JavaScript source. *)

val render : contract_name:string -> exec_ir_text:string -> circuits:circuit list -> string
val required_assets : circuit -> string list
val circuit_json : circuit -> Yojson.Safe.t
