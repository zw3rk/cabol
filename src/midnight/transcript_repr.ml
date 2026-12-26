(* Transcript-VM FieldRepr for flat byte-aligned values.
   The authority is midnight-ledger b355195: transient-crypto/src/fab.rs,
   onchain-vm/src/ops.rs and onchain-state/src/state.rs. Independent Rust
   vectors and asymmetric Compact gathers pin ordering and framing. *)

type field = Z.t

type shape_atom = Bytes of int

type aligned_value = { leaves : int list list; atoms : shape_atom list }

type path_entry = Value of aligned_value | Stack

type op =
  | Dup of int
  | Idx of { cached : bool; push_path : bool; path : path_entry list }
  | Push of { storage : bool; value : aligned_value }
  | Popeq of { cached : bool; result : aligned_value }
  | Member
  | Ins of { cached : bool; n : int }
  | Size
  | Eq
  (* A counted no-op padding entry in gathered transcripts. Its field
     representation is exactly n zero fields; n = 0 encodes to nothing
     (see encode_op). *)
  | Noop of int

(* ------------------------------------------------------------------ *)
(* Magnitude helpers                                                   *)
(* ------------------------------------------------------------------ *)

let invalid fmt = Printf.ksprintf (fun s -> raise (Invalid_argument s)) fmt

(* Field chunk capacity: 248 bits = 31 bytes (read.zkir constrain_bits
   var1 248; a 32-byte key therefore decomposes as 1 + 31 bytes). *)
let chunk_bytes = 31

let z_le (bytes : int list) : Z.t =
  List.fold_right
    (fun b acc ->
       if b < 0 || b > 255 then
         invalid "transcript: leaf byte %d out of byte range" b
       else Z.add (Z.mul acc (Z.of_int 256)) (Z.of_int b))
    bytes Z.zero

(* Most-significant-first chunk sizes for a width-byte magnitude:
    width 32 -> [1; 31], width 8 -> [8], width 1 -> [1], width 0 -> []. *)
let chunk_sizes width =
  if width <= 0 then []
  else
    let full = width / chunk_bytes and rem = width mod chunk_bytes in
    if rem = 0 then List.init full (fun _ -> chunk_bytes)
    else rem :: List.init full (fun _ -> chunk_bytes)

(* Leaves are little-endian. Split from byte zero into 31-byte chunks,
   then reverse the field list; the atom width retains missing high zeros. *)
let magnitude_fields (leaf : int list) (width : int) : field list =
  if width < 0 then invalid "transcript: negative atom width %d" width;
  let mag = z_le leaf in
  if Z.geq mag (Z.pow (Z.of_int 256) width) then
    invalid
      "transcript: leaf magnitude does not fit its %d-byte alignment atom" width;
  (* Recover width bytes in little-endian order. *)
  let padded_le =
    let rec go mag left acc =
      if left = 0 then acc
      else
        let q, r = Z.div_rem mag (Z.of_int 256) in
        go q (left - 1) (Z.to_int r :: acc)
    in
    go mag width [] |> List.rev |> Array.of_list
  in
  let pos = ref width in
  chunk_sizes width
  |> List.map (fun size ->
         let chunk =
           pos := !pos - size;
           List.init size (fun i -> padded_le.(!pos + i))
         in
         z_le chunk)

let value_fields (v : aligned_value) : field list =
  let n = List.length v.leaves and m = List.length v.atoms in
  if n <> m then
    invalid "transcript: aligned value has %d leaves but %d atoms" n m
  else
    let tags = List.map (fun (Bytes width) -> Z.of_int width) v.atoms in
    let payload = List.concat_map
      (fun (leaf, Bytes width) -> magnitude_fields leaf width)
      (List.combine v.leaves v.atoms) in
    Z.of_int m :: tags @ payload

(* ------------------------------------------------------------------ *)
(* The field_repr opcode table                                         *)
(* ------------------------------------------------------------------ *)

let check_range what low high v =
  if v < low || v > high then
    invalid "transcript: %s %d out of range [%d, %d]" what v low high

(* Real ledger-v9 (onchain-vm 4.0.1 ops.rs): Op::Noop { n: u32 } has
   FieldRepr = exactly n zero fields and field_size = n; n = 0 is
   accepted (upstream test noop_field_repr_is_n_zeros_across_chunk_boundaries
   covers 0, 1, 255, 256, 257, 513). The u32 bound itself is enforced by
   [check_noop_count] below, and the TOTAL encoded length over a whole
   call is bounded separately: [encode] runs the arithmetic
   [check_public_inputs_limit] preflight (ledger-v9
   MAX_CALL_PUBLIC_INPUTS = 65536) BEFORE any [List.concat_map]
   materialization, so repeated in-range noops such as
   [Noop 65536; Noop 1] are refused cleanly instead of allocating
   65537 zero fields one noop at a time. (Wave 1B D5, Owner 3A; R1-C1.) *)
let check_noop_count count =
  (* Upstream [n] is a u32: reject negatives and anything above
     [u32::MAX] instead of materializing unbounded zero lists. *)
  if count < 0 || count > 4294967295 then
    invalid "transcript: noop %d is out of u32 range" count

(* Key::Stack is -1 in the selected scalar field (upstream ops.rs). *)
let path_entry_fields = function
  | Stack -> [ Z.pred (Z.of_string Field_policy.modulus) ]
  | Value v -> value_fields v

let encode_op = function
  | Dup n ->
      check_range "dup n" 0 15 n;
      [ Z.of_int (0x30 + n) ]
  | Idx { cached; push_path; path } ->
      let len = List.length path in
      check_range "idx path length" 1 16 len;
      let base =
        0x50
        + (if cached then 0x10 else 0)
        + (if push_path then 0x20 else 0)
      in
      Z.of_int (base + (len - 1)) :: List.concat_map path_entry_fields path
  | Push { storage; value } ->
      Z.of_int (if storage then 0x11 else 0x10) :: Z.one :: value_fields value
  | Popeq { cached; result } ->
      Z.of_int (if cached then 0x0d else 0x0c) :: value_fields result
  | Member -> [ Z.of_int 0x18 ]
  | Ins { cached; n } ->
      check_range "ins n" 0 15 n;
      [ Z.of_int ((if cached then 0xa0 else 0x90) + n) ]
  | Size -> [ Z.of_int 0x04 ]
  | Eq -> [ Z.of_int 0x02 ]
  (* Noop { n } contributes exactly n zero fields (upstream FieldRepr
     writes n zeros in chunks; field_size = n). *)
  | Noop n ->
      check_noop_count n;
      (* Never materialize a giant zero list: counts above the v9
         MAX_CALL_PUBLIC_INPUTS backstop (65536) are refused here so
         every [encode] caller fails cleanly instead of exhausting
         memory on input such as [{"noop":4000000000}]. *)
      if n > 65536 then
        invalid
          "transcript: call has %d public inputs, exceeding ledger-v9 \
           MAX_CALL_PUBLIC_INPUTS=65536 (TooManyPublicInputs)"
          n;
      List.init n (fun _ -> Z.zero)

(* MAX_CALL_PUBLIC_INPUTS backstop (TooManyPublicInputs): transcript
   public_inputs_len is the field count of the encoded program. Defined
   here, before [encode], so the total-size preflight can run
   arithmetically ahead of any materialization. *)
let max_call_public_inputs = 65536

(* Field count computed arithmetically: a [Noop n] contributes [n]
   without materializing [n] zeros, so the backstop below can refuse
   oversized inputs before any [List.init] runs. Non-Noop ops encode
   to small vectors and are counted by encoding. *)
let op_field_count = function
  | Noop n ->
      check_noop_count n;
      Z.of_int n
  | op -> Z.of_int (List.length (encode_op op))

let public_inputs_len ops =
  let total =
    List.fold_left (fun acc op -> Z.add acc (op_field_count op)) Z.zero ops
  in
  if Z.compare total (Z.of_int max_int) > 0 then max_int else Z.to_int total

let check_public_inputs_limit ops =
  let n = public_inputs_len ops in
  if n > max_call_public_inputs then
    invalid
      "transcript: call has %d public inputs, exceeding ledger-v9 \
       MAX_CALL_PUBLIC_INPUTS=65536 (TooManyPublicInputs)"
      n

(* The total-size preflight runs BEFORE [List.concat_map] materializes
   any op: a call such as [Noop 65536; Noop 1] (each noop individually
   in range) is refused here on its arithmetic total of 65537, never
   allocated. Every [encode] caller (direct, backend replay, replay
   file) inherits the refusal. (R1-C1.) *)
let encode ops =
  check_public_inputs_limit ops;
  List.concat_map encode_op ops

(* ------------------------------------------------------------------ *)
(* Program builders — the exec-IR step vocabulary (SCHEMA §3.1)        *)
(* ------------------------------------------------------------------ *)

(* compactc's ledger field-index literal: Uint<8> cell index as a
   Bytes<1> atom with a minimal leaf ([[]] for 0 — the gathered form). *)
let field_index_value cell =
  if cell < 0 || cell > 255 then
    invalid "transcript: ledger field index %d out of Uint<8> range" cell
  else
    {
      leaves = [ (if cell = 0 then [] else [ cell ]) ];
      atoms = [ Bytes 1 ];
    }

let scalar_read_program ~cell ~claimed =
  [
    Dup 0;
    Idx
      {
        cached = false;
        push_path = false;
        path = [ Value (field_index_value cell) ];
      };
    Popeq { cached = false; result = claimed };
  ]

let map_read_program ~cell ~key ~claimed =
  [
    Dup 0;
    Idx
      {
        cached = false;
        push_path = false;
        path = [ Value (field_index_value cell) ];
      };
    (* The defining map property: the key rides the Idx path as a
       disclosed Value (disclose(k) fixes it at gather time; ANALYSIS
       §2.1). A scalar read carries exactly one Idx. *)
    Idx
      {
        cached = false;
        push_path = false;
        path = [ Value key ];
      };
    Popeq { cached = false; result = claimed };
  ]

let map_insert_program ~cell ~key ~value =
  [
    Idx
      {
        cached = false;
        push_path = true;
        path = [ Value (field_index_value cell) ];
      };
    Push { storage = false; value = key };
    Push { storage = true; value };
    Ins { cached = false; n = 1 };
    Ins { cached = true; n = 1 };
  ]

let map_init_program ~cell =
  ignore (field_index_value cell);
  invalid "transcript: map initialization requires a StateValue map; flat Cell values cannot represent it"

let member_program ~cell ~key ~claimed =
  [
    Dup 0;
    Idx
      {
        cached = false;
        push_path = false;
        path = [ Value (field_index_value cell) ];
      };
    (* Member takes the key as a pushed cell, not a path entry (ANALYSIS
       §2.1); the boolean claims through a CACHED popeq. *)
    Push { storage = false; value = key };
    Member;
    Popeq { cached = true; result = claimed };
  ]

(* ------------------------------------------------------------------ *)
(* Gathered-transcript JSON (queryLedgerState op arrays)               *)
(* ------------------------------------------------------------------ *)

let json_int fields name =
  match List.assoc_opt name fields with
  | Some (`Int i) -> Ok i
  | Some _ -> Error (name ^ " is not an integer")
  | None -> Error ("missing " ^ name)

(* Map a result-returning function over a list, failing on the first
   Error (the stdlib has no Result.list_map). *)
let rec list_map_errors f = function
  | [] -> Ok []
  | x :: rest -> (
      match f x with
      | Ok y ->
          Result.map (fun tail -> y :: tail) (list_map_errors f rest)
      | Error e -> Error e)

let json_bool fields name =
  match List.assoc_opt name fields with
  | Some (`Bool b) -> Ok b
  | Some _ -> Error (name ^ " is not a boolean")
  | None -> Error ("missing " ^ name)

(* {value: [[byte; ...]; ...], alignment: [{tag: atom, value: {tag:
   bytes, length: N}}; ...]} — flat atom lists only (every gathered
   capture has this shape). *)
let json_leaf json =
  match json with
  | `List bytes ->
      list_map_errors
        (function
          | `Int b when 0 <= b && b <= 255 -> Ok b
          | _ -> Error "leaf entry is not a byte")
        bytes
  | _ -> Error "value leaf is not a byte list"

let json_atom json =
  match json with
  | `Assoc atom -> (
      match
        (List.assoc_opt "tag" atom, List.assoc_opt "value" atom)
      with
      | Some (`String "atom"), Some (`Assoc shape) -> (
          match
            (List.assoc_opt "tag" shape, List.assoc_opt "length" shape)
          with
          | Some (`String "bytes"), Some (`Int length) when length >= 0 ->
              Ok (Bytes length)
          | _ -> Error "alignment atom is not {tag: bytes, length}")
      | _ -> Error "alignment atom is not {tag: atom, value: {...}}")
  | _ -> Error "alignment entry is not an object"

let json_aligned_value json =
  match json with
  | `Assoc fields -> (
      match
        (List.assoc_opt "value" fields, List.assoc_opt "alignment" fields)
      with
      | Some (`List leaves), Some (`List atoms) -> (
          match
            (list_map_errors json_leaf leaves, list_map_errors json_atom atoms)
          with
          | Ok leaves, Ok atoms -> Ok ({ leaves; atoms } : aligned_value)
          | Error e, _ | _, Error e -> Error ("aligned value: " ^ e))
      | _ -> Error "aligned value is not {value, alignment}")
  | _ -> Error "aligned value is not an object"

(* Path entries: {tag: value, value: aligned} | {tag: stack}. *)
let json_path_entry json =
  match json with
  | `Assoc fields -> (
      match List.assoc_opt "tag" fields with
      | Some (`String "value") -> (
          match List.assoc_opt "value" fields with
          | Some value_json ->
              Result.map (fun v -> Value v) (json_aligned_value value_json)
          | None -> Error "path entry value missing")
      | Some (`String "stack") -> Ok Stack
      | _ -> Error "path entry tag is not value/stack")
  | _ -> Error "path entry is not an object"

(* Push values: {tag: cell, content: aligned}. Empty Map is a distinct
   StateValue and unsupported by this flat Cell vocabulary. *)
let json_push_value json =
  match json with
  | `Assoc fields -> (
      match
        (List.assoc_opt "tag" fields, List.assoc_opt "content" fields)
      with
      | Some (`String "cell"), Some content ->
          json_aligned_value content
      | _ -> Error "push value is not {tag: cell, content}")
  | _ -> Error "push value is not an object"

let json_op json =
  match json with
  | `String "member" -> Ok Member
  | `String "size" -> Ok Size
  | `String "eq" -> Ok Eq
  | `String s ->
      Error
        ("unsupported transcript op \"" ^ s
       ^ "\" (ckpt: not modeled by transcript_repr; every other unknown \
          string op is out of scope)")
  | `Assoc [ (name, payload) ] -> (
      match (name, payload) with
      | "dup", `Assoc fields -> (
          match json_int fields "n" with
          | Ok n -> Ok (Dup n)
          | Error e -> Error ("dup: " ^ e))
      | "idx", `Assoc fields -> (
          match
            (json_bool fields "cached", json_bool fields "pushPath",
             List.assoc_opt "path" fields)
          with
          | Ok cached, Ok push_path, Some (`List path) -> (
              match list_map_errors json_path_entry path with
              | Ok path -> Ok (Idx { cached; push_path; path })
              | Error e -> Error ("idx: " ^ e))
          | Ok _, Ok _, Some _ -> Error "idx: path is not a list"
          | Ok _, Ok _, None -> Error "idx: missing path"
          | Error e, _, _ | _, Error e, _ -> Error ("idx: " ^ e))
      | "push", `Assoc fields -> (
          match
            (json_bool fields "storage",
             List.assoc_opt "value" fields)
          with
          | Ok storage, Some value_json -> (
              match json_push_value value_json with
              | Ok value -> Ok (Push { storage; value })
              | Error e -> Error ("push: " ^ e))
          | Ok _, None -> Error "push: missing value"
          | Error e, _ -> Error ("push: " ^ e))
      | "popeq", `Assoc fields -> (
          match
            (json_bool fields "cached", List.assoc_opt "result" fields)
          with
          | Ok _, Some `Null ->
              Error
                "popeq: result is unclaimed (gathered transcripts carry the \
                 claimed AlignedValue; result: undefined is the pre-gather \
                 program text)"
          | Ok cached, Some result_json -> (
              match json_aligned_value result_json with
              | Ok result -> Ok (Popeq { cached; result })
              | Error e -> Error ("popeq: " ^ e))
          | Ok _, None -> Error "popeq: missing result"
          | Error e, _ -> Error ("popeq: " ^ e))
      | "ins", `Assoc fields -> (
          match (json_bool fields "cached", json_int fields "n") with
          | Ok cached, Ok n -> Ok (Ins { cached; n })
          | Error e, _ | _, Error e -> Error ("ins: " ^ e))
      | "noop", `Int n -> (
          match
            (try
               check_noop_count n;
               Ok (Noop n)
             with Invalid_argument detail -> Error detail)
          with
          | Ok op -> Ok op
          | Error detail -> Error ("noop: " ^ detail))
      | "ckpt", _ ->
          Error
            "ckpt: not modeled by transcript_repr (upstream FieldRepr 0xff; \
             this module cannot emit it)"
      | name, _ -> Error ("unknown transcript op object \"" ^ name ^ "\""))
  | `Assoc _ -> Error "op object must have exactly one key"
  | _ -> Error "op is neither a string nor an object"

(* ------------------------------------------------------------------ *)
(* WP5: ledger-v9 (onchain-vm 4.0.1 / onchain-runtime 4.0.1) conformance *)
(* ------------------------------------------------------------------ *)

(* The opcode table above (Dup n in 0..15, Idx path length 1..16,
   Ins n in 0..15) already matches ledger-v9 exactly: v9 adds no new Op
   variants, and the 4.0.0/4.0.1 bounds on dup/swap/ins and idx path
   length are the ones enforced by encode_op. What v9 adds on top is
   collected here: canonical-field enforcement (InvalidBuiltinDecode),
   the 65536 public-input backstop (TooManyPublicInputs),
   the array type bound, v9 tag helpers, and the value-only commitment
   digest mode. *)

(* The MAX_CALL_PUBLIC_INPUTS backstop ([max_call_public_inputs],
   [public_inputs_len], [check_public_inputs_limit]) is defined next to
   [encode] above so its arithmetic preflight precedes materialization
   (R1-C1); it is not redefined here. *)

(* Type/array sizing bound (CHANGELOG_onchain-runtime 4.0.0/4.0.1):
   type-of-array over 16 elements is an error. *)
let max_array_type_length = 16

let check_array_type_length length =
  if length < 0 then invalid "transcript: negative array type length %d" length
  else if length > max_array_type_length then
    invalid
      "transcript: array type length %d exceeds the ledger-v9 bound 16"
      length

(* Canonical field validation (InvalidBuiltinDecode): Push / Idx path-key
   fields must satisfy 0 <= v < BLS12-381 scalar modulus. *)
let validate_canonical_field_z value =
  let modulus = Z.of_string Field_policy.modulus in
  if Z.lt value Z.zero || Z.geq value modulus then
    invalid
      "transcript: non-canonical field element rejected (InvalidBuiltinDecode)"

let validate_canonical_path_entry = function
  | Stack -> ()
  | Value v -> List.iter validate_canonical_field_z (value_fields v)

let validate_canonical_op = function
  | Dup _ | Member | Size | Eq -> ()
  | Idx { path; _ } -> List.iter validate_canonical_path_entry path
  | Push { value; _ } | Popeq { result = value; _ } ->
      List.iter validate_canonical_field_z (value_fields value)
  | Ins _ -> ()
  | Noop n -> check_noop_count n

(* Raw canonical check (InvalidBuiltinDecode) over an aligned value's
   full-width leaf magnitudes, before any chunking or modular reduction.
   Wave 1B D4 (Owner Decision 2A): wider atoms (e.g. Bytes<32>) are
   byte strings, not scalars: real ledger-v9 / compactc splits them
   into 1+31-byte chunks, each chunk field is checked < r by
   validate_canonical_op, and ~55% of random 32-byte values (whole
   magnitude >= r) are perfectly valid. Checking the whole 32-byte
   magnitude against r falsely rejected them, so no whole-magnitude
   check runs at any width here. (R3: a whole-magnitude check for
   width <= 31 bytes would be mathematically dead — such a magnitude
   is < 2^248 < r for the BLS12-381 scalar modulus r, so it could
   never fire — and is removed rather than kept as a vacuous branch.
   The per-chunk canonical check in [validate_canonical_op] is the
   live InvalidBuiltinDecode gate.) Only the leaves/atoms shape
   agreement is checked here. *)
let validate_canonical_aligned_value_raw (v : aligned_value) =
  if List.length v.leaves <> List.length v.atoms then
    invalid "transcript: aligned value has %d leaves but %d atoms"
      (List.length v.leaves) (List.length v.atoms)

let validate_canonical_op_raw = function
  | Dup _ | Member | Size | Eq | Ins _ -> ()
  | Noop n -> check_noop_count n
  | Idx { path; _ } ->
      List.iter
        (function
          | Stack -> ()
          | Value v -> validate_canonical_aligned_value_raw v)
        path
  | Push { value; _ } | Popeq { result = value; _ } ->
      validate_canonical_aligned_value_raw value

(* Array bound over an op's aligned values: no single value carries more
   than max_array_type_length atoms (or leaves). *)
let check_op_array_lengths op =
  let check_aligned (v : aligned_value) =
    check_array_type_length (List.length v.atoms);
    check_array_type_length (List.length v.leaves)
  in
  match op with
  | Dup _ | Member | Size | Eq | Ins _ -> ()
  | Noop n -> check_noop_count n
  | Idx { path; _ } ->
      List.iter
        (function Stack -> () | Value v -> check_aligned v)
        path
  | Push { value; _ } | Popeq { result = value; _ } -> check_aligned value

(* ledger-v9 transcript conformance for one parsed program: noop counts,
   canonical fields (chunked and raw magnitudes), the array bound, and
   the TooManyPublicInputs backstop. Raises Invalid_argument. *)
let validate_transcript_for_ledger_v9 ops =
  List.iter
    (fun op ->
      (match op with Noop n -> check_noop_count n | _ -> ());
      validate_canonical_op op;
      validate_canonical_op_raw op;
      check_op_array_lengths op)
    ops;
  check_public_inputs_limit ops

let of_json ?(ledger_v9 = false) json =
  match json with
  | `List items -> (
      match list_map_errors json_op items with
      | Ok ops ->
          if not ledger_v9 then Ok ops
          else (
            match
              (try
                 validate_transcript_for_ledger_v9 ops;
                 Ok ops
               with Invalid_argument detail -> Error detail)
            with
            | Ok ops -> Ok ops
            | Error detail -> Error ("transcript: " ^ detail))
      | Error e -> Error ("transcript: " ^ e))
  | _ -> Error "transcript: not an op array"

(* ledger-v9 tag helpers (deploy/state/operation/event bumps plus the
   VersionedVerifierKey V4 line). Kept literal here next to the opcode
   table; the WP6 pin-consistency test asserts equality with the
   Official_external_contract authority. *)
let contract_deploy_tag_v8 = "contract-deploy[v4]"

let contract_state_tag_v8 = "contract-state[v6]"

let contract_operation_tag_v8 = "contract-operation[v4]"

let event_tag_v8 = "event[v9]"

let contract_deploy_tag_v9 = "contract-deploy[v6]"

let contract_state_tag_v9 = "contract-state[v8]"

let contract_operation_tag_v9 = "contract-operation[v6]"

let event_tag_v9 = "event[v14]"

let versioned_verifier_key_v4 = "VersionedVerifierKey V4"

let ledger_v8_tags =
  [
    contract_deploy_tag_v8;
    contract_state_tag_v8;
    contract_operation_tag_v8;
    event_tag_v8;
    "ir-source[v2-generic]";
    "ir-instruction[v2]";
  ]

let ledger_v9_tags =
  [
    contract_deploy_tag_v9;
    contract_state_tag_v9;
    contract_operation_tag_v9;
    event_tag_v9;
    "ir-source[v3-generic]";
    "ir-instruction[v3]";
    versioned_verifier_key_v4;
  ]

(* Value-only communication commitment (ledger-v9 Fixed defects):
   the commitment hashes the value representation without the
   count/width alignment tags. *)
let value_only_fields (v : aligned_value) : field list =
  if List.length v.leaves <> List.length v.atoms then
    invalid "transcript: aligned value has %d leaves but %d atoms"
      (List.length v.leaves) (List.length v.atoms)
  else
    List.concat_map
      (fun (leaf, Bytes width) -> magnitude_fields leaf width)
      (List.combine v.leaves v.atoms)
