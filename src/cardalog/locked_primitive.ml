(* EP-F1 M3 — the compiler's primitive table: the one small builtin
   vocabulary the library's `:- primitive(Name/Arity, Builtin).`
   declarations may name. Everything else the library uses is clauses;
   [Locked_lower] implements each builtin once.

   The table holds only primitives: Plutus Data access, comparisons,
   arithmetic. Signature checks stay absent (no locked relation needs
   them); hashes arrived with G5 (lane 91): the FC06 hashlock tests
   SHA-256 equality over byte strings. G1 (lane 91) unwraps a raw-bytes
   redeemer: the FC02 hello message is tested as bytes. G4 (lane 91)
   counts inputs at an authority outref: the FC04 one-shot mint. G8 (lane
   91) checks the mint leg: the policy mints exactly one token. *)

type builtin =
  | List_member
  | Map_member
  | Map_lookup
  | Data_constr_tag
  | Data_constr_field
  | Int_add
  | Int_sub
  | Current_context
  | Bytes_identity
  | Bytes_is_empty
  | Sha256
  | Redeemer_as_bytes
  | Datum_as_bytes
  | Input_authority_spent
  | Mints_exactly_one

let to_string = function
  | List_member -> "list_member"
  | Map_member -> "map_member"
  | Map_lookup -> "map_lookup"
  | Data_constr_tag -> "data_constr_tag"
  | Data_constr_field -> "data_constr_field"
  | Int_add -> "int_add"
  | Int_sub -> "int_sub"
  | Current_context -> "current_context"
  | Bytes_identity -> "bytes_identity"
  | Bytes_is_empty -> "bytes_is_empty"
  | Sha256 -> "sha256"
  | Redeemer_as_bytes -> "redeemer_as_bytes"
  | Datum_as_bytes -> "datum_as_bytes"
  | Input_authority_spent -> "input_authority_spent"
  | Mints_exactly_one -> "mints_exactly_one"

let doc = function
  | List_member ->
      "bounded membership over a Data list: a test when the element is bound, a bounded search when it is not"
  | Map_member ->
      "bounded membership over a Data map: enumerates key/value pairs, testing bound positions"
  | Map_lookup -> "keyed read of a Data map: the key is bound, the value is unified"
  | Data_constr_tag -> "the Constr tag of a Data value"
  | Data_constr_field -> "the field at a bound index of a Constr Data value"
  | Int_add -> "integer addition"
  | Int_sub -> "integer subtraction"
  | Current_context -> "the validator's own ScriptContext argument"
  | Bytes_identity -> "the identity on byte strings (a nominal cast between bytes types)"
  | Bytes_is_empty -> "succeeds when the byte string is empty (the Ada currency symbol)"
  | Sha256 ->
      "tests SHA-256 equality over byte strings: the bound preimage hashes and the digest compares equal"
  | Redeemer_as_bytes ->
      "unwraps a raw-bytes redeemer to its byte string (a Constr redeemer faults, as on the older route)"
  | Datum_as_bytes ->
      "unwraps a raw-bytes datum to its byte string (a Constr datum faults, as FromData does)"
  | Input_authority_spent ->
      "counts inputs at an authority outref and succeeds iff exactly one matches"
  | Mints_exactly_one ->
      "checks the policy's own mint entry holds exactly one token name with quantity one"

let of_string = function
  | "list_member" -> Some List_member
  | "map_member" -> Some Map_member
  | "map_lookup" -> Some Map_lookup
  | "data_constr_tag" -> Some Data_constr_tag
  | "data_constr_field" -> Some Data_constr_field
  | "int_add" -> Some Int_add
  | "int_sub" -> Some Int_sub
  | "current_context" -> Some Current_context
  | "bytes_identity" -> Some Bytes_identity
  | "bytes_is_empty" -> Some Bytes_is_empty
  | "sha256" -> Some Sha256
  | "redeemer_as_bytes" -> Some Redeemer_as_bytes
  | "datum_as_bytes" -> Some Datum_as_bytes
  | "input_authority_spent" -> Some Input_authority_spent
  | "mints_exactly_one" -> Some Mints_exactly_one
  | _ -> None

let all =
  [ List_member; Map_member; Map_lookup; Data_constr_tag; Data_constr_field;
    Int_add; Int_sub; Current_context; Bytes_identity; Bytes_is_empty; Sha256;
    Redeemer_as_bytes; Datum_as_bytes; Input_authority_spent;
    Mints_exactly_one ]

(* G7 (lane 91): the fixed arity each builtin lowers at (mirrors the
   `when arity = N` guards in the lowerers). Program-level
   `:- primitive` wirings must match, or the wiring is E3017. *)
let arity = function
  | List_member -> 2
  | Map_member -> 3
  | Map_lookup -> 3
  | Data_constr_tag -> 2
  | Data_constr_field -> 3
  | Int_add -> 3
  | Int_sub -> 3
  | Current_context -> 1
  | Bytes_identity -> 2
  | Bytes_is_empty -> 1
  | Sha256 -> 2
  | Redeemer_as_bytes -> 2
  | Datum_as_bytes -> 2
  | Input_authority_spent -> 3
  | Mints_exactly_one -> 2
