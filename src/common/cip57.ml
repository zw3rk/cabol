(** CIP-57 Plutus blueprint generator.

    Emits the JSON document described by Cardano CIP-57
    ({:https://cips.cardano.org/cip/CIP-0057}). The blueprint is the
    handshake between an on-chain validator and off-chain tooling
    (wallets, indexers, cardano-cli) — it carries:

    - Preamble metadata: title, version, plutus version, license.
    - Per-validator schemas for datum / redeemer derived from the
      LINKAGE records.
    - The compiled UPLC as double-CBOR-wrapped hex.
    - A blake2b-224 hash of the wrapped bytes (the on-chain script
      hash) — when a hash function is available; otherwise omitted
      and the consumer computes it themselves from [compiledCode].

    Schema inference walks the LINKAGE record's [data_entry] tree:
    a level-01 group becomes a constructor (Constr 0 of its leaf
    fields), an OCCURS subordinate becomes a list, PIC 9 leaves
    become integers, PIC X leaves become bytestrings. Nested groups
    recurse. *)

open Ast

(** {2 JSON builder}

    A tiny, dependency-free JSON serialiser. The blueprint is a
    one-shot output so we don't need streaming or pretty-printing
    libraries — [Buffer]-based concatenation is plenty. *)

type json =
  | J_str of string
  | J_int of int
  | J_arr of json list
  | J_obj of (string * json) list

let rec write buf = function
  | J_str s ->
      Buffer.add_char buf '"';
      String.iter (fun c ->
        match c with
        | '"' -> Buffer.add_string buf "\\\""
        | '\\' -> Buffer.add_string buf "\\\\"
        | '\n' -> Buffer.add_string buf "\\n"
        | '\r' -> Buffer.add_string buf "\\r"
        | '\t' -> Buffer.add_string buf "\\t"
        | c when Char.code c < 0x20 ->
            Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
        | c -> Buffer.add_char buf c
      ) s;
      Buffer.add_char buf '"'
  | J_int n -> Buffer.add_string buf (string_of_int n)
  | J_arr xs ->
      Buffer.add_char buf '[';
      List.iteri (fun i x ->
        if i > 0 then Buffer.add_char buf ',';
        write buf x
      ) xs;
      Buffer.add_char buf ']'
  | J_obj kvs ->
      Buffer.add_char buf '{';
      List.iteri (fun i (k, v) ->
        if i > 0 then Buffer.add_char buf ',';
        write buf (J_str k);
        Buffer.add_char buf ':';
        write buf v
      ) kvs;
      Buffer.add_char buf '}'

(** Pretty-print with 2-space indentation. Easier to diff in
    review and matches the formatting most CIP-57 producers emit. *)
let rec write_pretty buf indent = function
  | J_str _ | J_int _ as v -> write buf v
  | J_arr [] -> Buffer.add_string buf "[]"
  | J_arr xs ->
      Buffer.add_string buf "[\n";
      let next = indent ^ "  " in
      List.iteri (fun i x ->
        if i > 0 then Buffer.add_string buf ",\n";
        Buffer.add_string buf next;
        write_pretty buf next x
      ) xs;
      Buffer.add_char buf '\n';
      Buffer.add_string buf indent;
      Buffer.add_char buf ']'
  | J_obj [] -> Buffer.add_string buf "{}"
  | J_obj kvs ->
      Buffer.add_string buf "{\n";
      let next = indent ^ "  " in
      List.iteri (fun i (k, v) ->
        if i > 0 then Buffer.add_string buf ",\n";
        Buffer.add_string buf next;
        write buf (J_str k);
        Buffer.add_string buf ": ";
        write_pretty buf next v
      ) kvs;
      Buffer.add_char buf '\n';
      Buffer.add_string buf indent;
      Buffer.add_char buf '}'

let to_string json =
  let buf = Buffer.create 1024 in
  write_pretty buf "" json;
  Buffer.contents buf

(** {2 CBOR bytestring encoding}

    CIP-57's [compiledCode] field carries the flat-encoded UPLC
    wrapped twice in CBOR bytestrings (the same convention
    [scripts/make_envelope.sh] implements for cardano-cli envelopes).
    A CBOR major-type-2 bytestring header is:

    - [0x40 | len]                  for [len < 24]
    - [0x58, len]                   for [len < 256]
    - [0x59, hi, lo]                for [len < 65536]
    - [0x5a, b3, b2, b1, b0]        otherwise (32-bit limit)

    All numbers are big-endian. *)

let cbor_bs_header buf len =
  if len < 24 then
    Buffer.add_char buf (Char.chr (0x40 lor len))
  else if len < 256 then begin
    Buffer.add_char buf '\x58';
    Buffer.add_char buf (Char.chr len)
  end else if len < 65536 then begin
    Buffer.add_char buf '\x59';
    Buffer.add_char buf (Char.chr ((len lsr 8) land 0xff));
    Buffer.add_char buf (Char.chr (len land 0xff))
  end else begin
    Buffer.add_char buf '\x5a';
    Buffer.add_char buf (Char.chr ((len lsr 24) land 0xff));
    Buffer.add_char buf (Char.chr ((len lsr 16) land 0xff));
    Buffer.add_char buf (Char.chr ((len lsr 8) land 0xff));
    Buffer.add_char buf (Char.chr (len land 0xff))
  end

(** Double-CBOR-wrap [flat_bytes] (the flat-encoded UPLC bytes)
    and return the lowercase hex string suitable for the
    [compiledCode] field. *)
let double_cbor_wrap_hex flat_bytes =
  let inner = Buffer.create (Bytes.length flat_bytes + 8) in
  cbor_bs_header inner (Bytes.length flat_bytes);
  Buffer.add_bytes inner flat_bytes;
  let inner_bytes = Buffer.to_bytes inner in
  let outer = Buffer.create (Bytes.length inner_bytes + 8) in
  cbor_bs_header outer (Bytes.length inner_bytes);
  Buffer.add_bytes outer inner_bytes;
  let hex = Buffer.create (Buffer.length outer * 2) in
  Bytes.iter (fun c ->
    Buffer.add_string hex (Printf.sprintf "%02x" (Char.code c))
  ) (Buffer.to_bytes outer);
  Buffer.contents hex

(** {2 PIC → CIP-57 schema}

    CABOL [PIC] clauses map to a small set of Plutus Data primitives.
    A trailing [(n)] count is informational for sizing — the on-chain
    type is the underlying primitive regardless of width. *)

(* R2 Non-Midnight PIC: edited-numeric digit positions ([9], [Z],
   [*]) classify as integer, matching lowering ([parse_pic] counts
   [Z]/[*] as digit positions). [ZZZ] previously fell through to
   "bytes" while lowering as [TInt]. [pic_is_alpha] is still checked
   first in [primitive_schema], so repeat-count digits in [X(29)]
   never win. *)
(* R2: normalize case first so lowercase pictures ([zzz], [x(29)],
   [s9(20)]) classify exactly like their uppercase forms instead of
   falling through to the "bytes" default. *)
let pic_is_digit pic =
  let pic = String.uppercase_ascii pic in
  String.contains pic '9' || String.contains pic 'S'
  || String.contains pic 'Z' || String.contains pic '*'
let pic_is_alpha pic =
  let pic = String.uppercase_ascii pic in
  String.contains pic 'X' || String.contains pic 'A'

let primitive_schema ?title pic =
  let data_type =
    (* DEF-C-02: check the alphabetic indicators (X/A) FIRST. The old
       digit-first order read the repeat-count digit of a parenthesised
       size — e.g. the "29" in "X(29)" — as a numeric picture and emitted
       {"dataType":"integer"} for a bytestring field. The sibling
       Type_checker.classify_pic checks X/A first for the same reason. *)
    if pic_is_alpha pic then "bytes"
    else if pic_is_digit pic then "integer"
    else "bytes"  (* sensible default — alphanumeric coverage *)
  in
  let base = [ "dataType", J_str data_type ] in
  match title with
  | Some t -> J_obj (("title", J_str t) :: base)
  | None -> J_obj base

(** Recursive schema for a [data_entry]. Top-level callers pass the
    level-01 record's subordinates; this function turns them into a
    Constr 0 [fields] schema. OCCURS subordinates become [list] of
    the element schema. Nested groups recurse. *)
let rec entry_schema (entry : data_entry node) : json =
  match entry.node with
  | ConditionName _ -> J_obj []   (* level-88 entries don't appear on-chain *)
  | DataDescription d ->
      let inner =
        match d.subordinates, d.picture with
        | [], Some pic -> primitive_schema ~title:d.name pic
        | [], None ->
            (* No PIC, no subordinates — treat as opaque bytes
               rather than fail; the user can refine the blueprint
               manually if needed. *)
            primitive_schema ~title:d.name "X"
        | subs, _ ->
            J_obj [
              "title", J_str d.name;
              "dataType", J_str "constructor";
              "index", J_int 0;
              "fields", J_arr (List.map entry_schema subs);
            ]
      in
      match d.occurs with
      | Some (_n, _) ->
          J_obj [
            "title", J_str d.name;
            "dataType", J_str "list";
            "items", inner;
          ]
      | None -> inner

(** Build the schema for an entire LINKAGE record (level-01 group):
    a Constr 0 wrapping the leaf subordinates' schemas. *)
let linkage_record_schema (name, _loc, entries) : json =
  J_obj [
    "title", J_str name;
    "dataType", J_str "constructor";
    "index", J_int 0;
    "fields", J_arr (List.map entry_schema entries);
  ]

(** {2 Blueprint assembly} *)

(** Map [script_purpose] to the CIP-57 [purpose] enum.
    Spending validators have datum + redeemer; minting policies
    have redeemer only. *)
let purpose_string = Purpose.blueprint_name

let needs_datum = function
  | Spending   -> true
  | Minting    -> false
  | Certifying -> false
  | Rewarding  -> false
  | Voting     -> false
  | Proposing  -> false

(** EP-CABOL M1: the declared purpose as a title suffix and a CIP-57
    [purpose] value. Named purposes keep today's single value; R1
    and R2 use the [any] suffix and list all six purposes with
    [oneOf]. Provisional (spellings live in [Purpose]). *)
let program_purpose_suffix = function
  | Named purpose -> purpose_string purpose
  | No_context | Any_purpose -> Purpose.blueprint_any_suffix

let program_purpose_json = function
  | Named purpose -> J_str (purpose_string purpose)
  | No_context | Any_purpose ->
      J_obj [ "oneOf", J_arr (List.map (fun name -> J_str name)
                                Purpose.all_blueprint_names) ]

let program_needs_datum = function
  | Named purpose -> needs_datum purpose
  | No_context | Any_purpose -> false

(** Build the [validators] array entry for a CABOL program. *)
let validator_entry ~program ~compiled_code_hex ~hash_hex =
  let id = program.identification.node in
  let linkage = program.data.node.linkage_records in
  let datum_redeemer_context =
    (* Convention: the first LINKAGE record is the DATUM (for
       spending) or REDEEMER (for minting); the second is the
       REDEEMER (spending only); the third is the CONTEXT, which
       we don't expose in the schema because the script
       constructor is the V3 ScriptContext and is the same for
       every contract. *)
    match linkage with
    | a :: b :: _ when program_needs_datum id.script_purpose ->
        Some (a, Some b)
    | a :: _ when not (program_needs_datum id.script_purpose) ->
        Some (a, None)
    | a :: _ -> Some (a, None)
    | [] -> None
  in
  let datum_schema, redeemer_schema =
    match datum_redeemer_context with
    | None -> None, None
    | Some (a, b_opt) when program_needs_datum id.script_purpose ->
        let datum = Some (linkage_record_schema a) in
        let redeemer = Option.map linkage_record_schema b_opt in
        datum, redeemer
    | Some (a, _) ->
        None, Some (linkage_record_schema a)
  in
  let title =
    id.contract_id ^ "." ^ program_purpose_suffix id.script_purpose
  in
  let entries = ref [
    "title", J_str title;
    "purpose", program_purpose_json id.script_purpose;
    "compiledCode", J_str compiled_code_hex;
  ] in
  (match hash_hex with
   | Some h -> entries := !entries @ [ "hash", J_str h ]
   | None -> ());
  (match datum_schema with
   | Some s -> entries := !entries @ [
       "datum", J_obj [
         "title", J_str "datum";
         "schema", s;
       ]
     ]
   | None -> ());
  (match redeemer_schema with
   | Some s -> entries := !entries @ [
       "redeemer", J_obj [
         "title", J_str "redeemer";
         "schema", s;
       ]
     ]
   | None -> ());
  J_obj !entries

(** Build the full CIP-57 blueprint document. *)
let build_blueprint ~program ~compiled_code_hex ~hash_hex =
  let id = program.identification.node in
  let description =
    let parts = List.filter_map (fun x -> x) [
      Option.map (Printf.sprintf "Author: %s") id.author;
      Option.map (Printf.sprintf "Date: %s") id.date_written;
    ] in
    if parts = [] then "Compiled by CABOL"
    else "Compiled by CABOL — " ^ String.concat "; " parts
  in
  J_obj [
    "preamble", J_obj [
      "title", J_str id.contract_id;
      "description", J_str description;
      "version", J_str (Option.value id.version ~default:"1.0.0");
      "plutusVersion", J_str "v3";
      "license", J_str "Apache-2.0";
    ];
    "validators", J_arr [
      validator_entry ~program ~compiled_code_hex ~hash_hex
    ];
    "definitions", J_obj [];
  ]
