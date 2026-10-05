(* transcript_repr.ml — Midnight transcript-VM op programs and their
   field_repr encoding. Lane M3, 2026-10-05.

   Encoding derivation (every constant accounted for; full evidence in
   SCRATCH/midnight-membership-re-2026-10-04/lanes/M3/encoder/REPORT.md):

   - Opcode table (upstream onchain-vm/src/ops.rs FieldRepr, quoted
     verbatim in ANALYSIS.md §2.2): Popeq 0x0c / 0x0d cached, then the
     result's AlignedValue fields; Push 0x10 / 0x11 storage, then the
     value's fields; Member 0x18; Dup n = 0x30|n; Idx = (0x50 |
     0x60 cached | 0x70 pushPath | 0x80 both) | (len-1), then each path
     entry (Value -> its fields, Stack -> nothing); Ins = 0x90|n /
     0xa0|n cached. Size 0x04 / Eq 0x02 per the M3 work-order brief
     (not in the ANALYSIS §2.2 quote; upstream emits them as bare
     "size"/"eq" string ops per op-tables.json). Ckpt = 0xff exists
     upstream but is not modeled: of_json rejects it by name.

   - AlignedValue -> fields: one width-tag field per atom (the atom's
     byte width), then the atom's magnitude. The width tag IS the IR
     constant: C1 read.zkir load_imm multiset {01,30,50,00,20,08,0C} is
     exactly our encoder output minus the CSE'd second 0x50 —
     01 = Bytes<1> width of the field-index entry, 00 = its zero
     magnitude, 20 = Bytes<32> key width (32), 08 = Bytes<8> result
     width (8). C1 insert.zkir multiset {01,70,00,10,20,11,08,91,A1}
     matches the same way. Values are minimal big-endian byte magnitudes
     (the gathered transcripts carry [[]] for zero), padded to the atom
     width, chunked most-significant-first into at most 31-byte (248-bit)
     fields: a Bytes<32> leaf is the circuit's 8-bit + 248-bit
     public-input pair in that order (read.zkir constrain_bits var0 8 /
     var1 248). Corroboration: in the serialized check-body preimages the
     claimed popeq values ride as magnitude<<2 bit patterns (claim 42 ->
     0xa8, lie 43 -> 0xac, claim 7 -> 0x1c, member true -> 0x04),
     i.e. plain magnitudes with no width padding inside the field. *)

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

(* ------------------------------------------------------------------ *)
(* Magnitude helpers                                                   *)
(* ------------------------------------------------------------------ *)

let invalid fmt = Printf.ksprintf (fun s -> raise (Invalid_argument s)) fmt

(* Field chunk capacity: 248 bits = 31 bytes (read.zkir constrain_bits
   var1 248; a 32-byte key therefore decomposes as 1 + 31 bytes). *)
let chunk_bytes = 31

let z_be (bytes : int list) : Z.t =
  List.fold_left
    (fun acc b ->
       if b < 0 || b > 255 then
         invalid "transcript: leaf byte %d out of byte range" b
       else Z.add (Z.mul acc (Z.of_int 256)) (Z.of_int b))
    Z.zero bytes

(* Most-significant-first chunk sizes for a width-byte magnitude:
    width 32 -> [1; 31], width 8 -> [8], width 1 -> [1], width 0 -> []. *)
let chunk_sizes width =
  if width <= 0 then []
  else
    let full = width / chunk_bytes and rem = width mod chunk_bytes in
    if rem = 0 then List.init full (fun _ -> chunk_bytes)
    else rem :: List.init full (fun _ -> chunk_bytes)

(* The magnitude fields of one leaf: pad to the atom width (the width is
   the wire shape, not the leaf length — the gathered form is minimal),
   then one field per chunk, most-significant chunk first. *)
let magnitude_fields (leaf : int list) (width : int) : field list =
  if width < 0 then invalid "transcript: negative atom width %d" width;
  let mag = z_be leaf in
  if Z.geq mag (Z.pow (Z.of_int 256) width) then
    invalid
      "transcript: leaf magnitude does not fit its %d-byte alignment atom" width;
  (* extract width bytes into big-endian order *)
  let padded_be =
    let rec go mag left acc =
      if left = 0 then acc
      else
        let q, r = Z.div_rem mag (Z.of_int 256) in
        go q (left - 1) (Z.to_int r :: acc)
    in
    go mag width [] |> Array.of_list
  in
  (* walk chunks from the most significant end; the sizes in
     chunk_sizes sum to width, so the front chunk consumes the high
     bytes (the 32-byte key's 1 + 31 split, IR order var0 8 / var1 248) *)
  let pos = ref 0 in
  chunk_sizes width
  |> List.map (fun size ->
         let chunk =
           List.init size (fun i -> padded_be.(!pos + i))
         in
         pos := !pos + size;
         z_be chunk)

let value_fields (v : aligned_value) : field list =
  let n = List.length v.leaves and m = List.length v.atoms in
  if n <> m then
    invalid "transcript: aligned value has %d leaves but %d atoms" n m
  else
    List.concat_map
      (fun (leaf, atom) ->
         match atom with
         | Bytes width -> Z.of_int width :: magnitude_fields leaf width)
      (List.combine v.leaves v.atoms)

(* ------------------------------------------------------------------ *)
(* The field_repr opcode table                                         *)
(* ------------------------------------------------------------------ *)

let check_range what low high v =
  if v < low || v > high then
    invalid "transcript: %s %d out of range [%d, %d]" what v low high

(* Key::Stack contributes nothing extra (ANALYSIS §2.2). *)
let path_entry_fields = function
  | Stack -> []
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
      Z.of_int (if storage then 0x11 else 0x10) :: value_fields value
  | Popeq { cached; result } ->
      Z.of_int (if cached then 0x0d else 0x0c) :: value_fields result
  | Member -> [ Z.of_int 0x18 ]
  | Ins { cached; n } ->
      check_range "ins n" 0 15 n;
      [ Z.of_int ((if cached then 0xa0 else 0x90) + n) ]
  | Size -> [ Z.of_int 0x04 ]
  | Eq -> [ Z.of_int 0x02 ]

let encode ops = List.concat_map encode_op ops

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
  [
    (* push{storage:false, Cell(fieldIdx)}; push{storage:true,
       newMap(new StateMap())}; ins{cached:false, n:1} — the empty map
       has no atoms, so its push emits the opcode alone. *)
    Push { storage = false; value = field_index_value cell };
    Push { storage = true; value = { leaves = []; atoms = [] } };
    Ins { cached = false; n = 1 };
  ]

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

(* Push values: {tag: cell, content: aligned}. The captured pushes are
   all cells; the init push of an empty StateMap is constructed by
   map_init_program, not parsed. *)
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
      | "ckpt", _ ->
          Error
            "ckpt: not modeled by transcript_repr (upstream FieldRepr 0xff; \
             this module cannot emit it)"
      | name, _ -> Error ("unknown transcript op object \"" ^ name ^ "\""))
  | `Assoc _ -> Error "op object must have exactly one key"
  | _ -> Error "op is neither a string nor an object"

let of_json json =
  match json with
  | `List items -> (
      match list_map_errors json_op items with
      | Ok ops -> Ok ops
      | Error e -> Error ("transcript: " ^ e))
  | _ -> Error "transcript: not an op array"
