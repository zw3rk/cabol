(* EP-F1 M1 — shared foundation of the locked checker, moved out of
   [Locked_surface] so that module does not grow: errors, the checker's
   nominal types, and the variable/pinning environments. [Locked_heads],
   [Locked_schema], and [Locked_surface] all build on this; it depends on
   nothing, so the schema bridge can live in [Locked_schema]. *)

module StringSet = Set.Make (String)

type lmode = LIn | LOut
type ldet = LDet | LSemidet | LMulti | LNondet

(* EP-F1 M3: `list(T)` and `map(K, V)` are structural types. Every other
   type application flattens to its head name (as before). *)
type ltyp =
  | LInteger
  | LString
  | LNamed of string
  | LList of ltyp
  | LMap of ltyp * ltyp

type error_kind = [ `Parse | `Checked ]

type locked_error = {
  code : string;
  span : Syntax.span;
  message : string;
  kind : error_kind;
}

let format_error (e : locked_error) =
  Printf.sprintf "%s: %s: %s" e.code (Syntax.string_of_span e.span) e.message

let string_of_error = format_error

let err ?(kind : error_kind = `Checked) code span message = { code; span; message; kind }

let rec string_of_ltyp = function
  | LInteger -> "integer"
  | LString -> "string"
  | LNamed name -> name
  | LList element -> Printf.sprintf "list(%s)" (string_of_ltyp element)
  | LMap (key, value) ->
      Printf.sprintf "map(%s, %s)" (string_of_ltyp key) (string_of_ltyp value)

let string_of_lmode = function LIn -> "in" | LOut -> "out"

let rec ltyp_equal left right =
  match (left, right) with
  | LInteger, LInteger | LString, LString -> true
  | LNamed a, LNamed b -> String.equal a b
  | LList a, LList b -> ltyp_equal a b
  | LMap (a_key, a_value), LMap (b_key, b_value) ->
      ltyp_equal a_key b_key && ltyp_equal a_value b_value
  | _ -> false

let named name = LNamed name

type signature = { sargs : (ltyp * lmode) list; sdet : ldet }

(* EP-F1 M3: the schema-signature converters lived here; they moved to
   [Locked_schema] with the type bridge, so this module depends on
   nothing and [Locked_schema] can use the shared clause parser. *)

let is_lower_name s =
  let length = String.length s in
  let rec scan index =
    if index = length then true
    else if s.[index] = '_' then
      index > 0 && index + 1 < length && s.[index + 1] <> '_' && scan (index + 1)
    else
      ((s.[index] >= 'a' && s.[index] <= 'z') || (s.[index] >= '0' && s.[index] <= '9'))
      && scan (index + 1)
  in
  length > 0 && s.[0] >= 'a' && s.[0] <= 'z' && scan 1

let is_variable_name s =
  String.length s > 0 && ((s.[0] >= 'A' && s.[0] <= 'Z') || s.[0] = '_')

let is_hex_string s =
  String.for_all (function '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true | _ -> false) s

(* R28 (ADDENDUM 12(8) txid rule + ADDENDUM 12(1) fixed-width ledger
   fields): the width classes of the bytes-scalar nominals. Every txid
   comparison accepts only a 64-hex literal (decoded to 32 bytes the same
   way on every route), a txid-typed const/param, or a ledger value; every
   other fixed-width ledger field compared against known bytes of a
   different width is a located refusal. `W_pkh` keeps the r24 payment-key
   reading (`pkh('56-hex')`, CLOG-E3011); the other five classes share
   one refusal code (CLOG-E3014). Widths, not nominals, decide: two
   same-width nominals joined through variables keep the walker's
   nominal (E3010) law. *)
type width_class =
  | W_pkh
  | W_txid
  | W_hash28
  | W_currency
  | W_hash32
  | W_token

let width_class_of_nominal = function
  | "payment_key_hash" -> Some W_pkh
  | "tx_out_id" -> Some W_txid
  | "script_hash" -> Some W_hash28
  | "currency_symbol" -> Some W_currency
  | "datum_hash" -> Some W_hash32
  | "token_name" -> Some W_token
  | _ -> None

let width_class_of_ltyp = function
  | LNamed name -> width_class_of_nominal name
  | _ -> None

(* The representative nominal whose decoder renders the class payload:
   every member of a class decodes the same hex text to the same bytes. *)
let representative_nominal = function
  | W_pkh -> "payment_key_hash"
  | W_txid -> "tx_out_id"
  | W_hash28 -> "script_hash"
  | W_currency -> "currency_symbol"
  | W_hash32 -> "datum_hash"
  | W_token -> "token_name"

(* The valid spelling of a quoted literal for the class: exactly the
   [hex_literal_problem] law below, so the eager and late judges agree. *)
let width_spelling_ok cls value =
  match cls with
  | W_pkh | W_hash28 ->
      String.length value = 56 && is_hex_string value
  | W_currency ->
      (* R30 (review r28 B3): the Ada currency symbol is the empty
         byte string, so a currency-symbol field takes two widths:
         0 (Ada) and 28. *)
      (String.length value = 0 || String.length value = 56)
      && is_hex_string value
  | W_txid | W_hash32 -> String.length value = 64 && is_hex_string value
  | W_token ->
      let n = String.length value in
      n <= 64 && n mod 2 = 0 && is_hex_string value

let string_of_width_class = function
  | W_pkh -> "payment-key"
  | W_txid -> "txid"
  | W_hash28 -> "28-byte hash"
  | W_currency -> "currency-symbol"
  | W_hash32 -> "32-byte hash"
  | W_token -> "token-name"

let width_expectation = function
  | W_pkh -> "pkh('<56 hex>') (exactly 56 hexadecimal characters, 28 bytes)"
  | W_txid ->
      "a 64-hex txid literal (exactly 64 hexadecimal characters, 32 bytes)"
  | W_hash28 ->
      "a 56-hex hash literal (exactly 56 hexadecimal characters, 28 bytes)"
  | W_currency ->
      "the empty Ada spelling or a 56-hex hash literal (0 or 56 hexadecimal characters, 0 or 28 bytes)"
  | W_hash32 ->
      "a 64-hex datum-hash literal (exactly 64 hexadecimal characters, 32 bytes)"
  | W_token ->
      "an even-length hex token-name literal (0-64 hexadecimal characters, 0-32 bytes)"

(* EP-F1 M3: the bytes-scalar types whose quoted literals are hex text.
   The checker decodes them once, at validation; the typed AST carries
   bytes payloads, and the lowerer treats every `A_string`/`P_string`
   payload as raw bytes. *)
let is_hex_scalar_name = function
  | "payment_key_hash" | "currency_symbol" | "script_hash" | "datum_hash"
  | "token_name" | "tx_out_id" ->
      true
  | _ -> false
(* G3 (lane 91): `tx_out_id` above takes 64-hex (32-byte transaction ids)
   for the FC04 authority reference; the 64-hex rule lives in
   [hex_literal_problem]. *)

let hex_to_bytes hex =
  let length = String.length hex in
  if length mod 2 <> 0 then None
  else
    let digit c =
      match c with
      | '0' .. '9' -> Some (Char.code c - Char.code '0')
      | 'a' .. 'f' -> Some (Char.code c - Char.code 'a' + 10)
      | 'A' .. 'F' -> Some (Char.code c - Char.code 'A' + 10)
      | _ -> None
    in
    let bytes = Bytes.create (length / 2) in
    let rec fill index =
      if index >= length then Some bytes
      else
        match (digit hex.[index], digit hex.[index + 1]) with
        | Some high, Some low ->
            Bytes.set bytes (index / 2) (Char.chr ((high * 16) + low));
            fill (index + 2)
        | _ -> None
    in
    fill 0

(* The typed-AST payload of a validated quoted literal: hex bytes at
   the hex-scalar positions, the raw text everywhere else. The [None]
   fallback is unreachable — validation passed — and keeps today's
   reading if it ever fires. *)
let literal_payload type_name value =
  if is_hex_scalar_name type_name then
    match hex_to_bytes value with
    | Some bytes -> Bytes.to_string bytes
    | None -> value
  else value

let hex_literal_problem type_name value =
  match type_name with
  | "payment_key_hash" | "script_hash" ->
      if String.length value = 56 && is_hex_string value then None
      else
        Some
          (Printf.sprintf
             "quoted %s literal must be exactly 56 hexadecimal characters (28 bytes)"
             type_name)
  | "currency_symbol" ->
      if
        (String.length value = 0 || String.length value = 56)
        && is_hex_string value
      then None
      else
        Some
          "quoted currency_symbol literal must be the empty Ada spelling or exactly 56 hexadecimal characters (28 bytes)"
  | "datum_hash" ->
      if String.length value = 64 && is_hex_string value then None
      else
        Some
          "quoted datum_hash literal must be exactly 64 hexadecimal characters (32 bytes)"
  | "token_name" ->
      if String.length value <= 64 && String.length value mod 2 = 0 && is_hex_string value
      then None
      else
        Some "quoted token_name literal must be 0-64 even-length hexadecimal characters"
  | "tx_out_id" ->
      if String.length value = 64 && is_hex_string value then None
      else
        Some
          "quoted tx_out_id literal must be exactly 64 hexadecimal characters (32 bytes)"
  | _ -> None

type field_origin =
  | Datum_field of (string * int)
  | Relation_param of (string * int)

type var_env = {
  var_types : (string, ltyp) Hashtbl.t;
  var_origins : (string, field_origin) Hashtbl.t;
  mutable bound : StringSet.t;
}

type schema_state = {
  datum_fields : (string * int, ltyp * Syntax.span) Hashtbl.t;
  relation_params : (string * int, ltyp * Syntax.span) Hashtbl.t;
}

let pin_variable (schema : schema_state) (env : var_env) name typ span :
    (unit, locked_error) result =
  match Hashtbl.find_opt env.var_types name with
  | Some previous when ltyp_equal previous typ -> Ok ()
  | Some previous ->
      Error
        (err "CLOG-E3010" span
           (Printf.sprintf "variable `%s` was previously used as %s and is used as %s here"
              name (string_of_ltyp previous) (string_of_ltyp typ)))
  | None ->
      Hashtbl.replace env.var_types name typ;
      (match Hashtbl.find_opt env.var_origins name with
       | None -> Ok ()
       | Some (Datum_field (constructor, position)) -> (
           let key = (constructor, position) in
           match Hashtbl.find_opt schema.datum_fields key with
           | Some (pinned, pinned_span) when not (ltyp_equal pinned typ) ->
               Error
                 (err "CLOG-E3010" span
                    (Printf.sprintf
                       "datum field %d of constructor `%s` was pinned to type %s at %s and is used as %s here"
                       (position + 1) constructor (string_of_ltyp pinned)
                       (Syntax.string_of_span pinned_span)
                       (string_of_ltyp typ)))
           | Some _ -> Ok ()
           | None ->
               Hashtbl.replace schema.datum_fields key (typ, span);
               Ok ())
       | Some (Relation_param (relation, position)) -> (
           let key = (relation, position) in
           match Hashtbl.find_opt schema.relation_params key with
           | Some (pinned, pinned_span) when not (ltyp_equal pinned typ) ->
               Error
                 (err "CLOG-E3010" span
                    (Printf.sprintf
                       "relation `%s` argument %d was pinned to type %s at %s and is used as %s here"
                       relation (position + 1) (string_of_ltyp pinned)
                       (Syntax.string_of_span pinned_span)
                       (string_of_ltyp typ)))
           | Some _ -> Ok ()
           | None ->
               Hashtbl.replace schema.relation_params key (typ, span);
               Ok ()))

let pin_datum_field (schema : schema_state) key typ span : (unit, locked_error) result =
  match Hashtbl.find_opt schema.datum_fields key with
  | Some (pinned, pinned_span) when not (ltyp_equal pinned typ) ->
      let constructor, position = key in
      Error
        (err "CLOG-E3010" span
           (Printf.sprintf
              "datum field %d of constructor `%s` was pinned to type %s at %s and is used as %s here"
              (position + 1) constructor (string_of_ltyp pinned)
              (Syntax.string_of_span pinned_span)
              (string_of_ltyp typ)))
  | Some _ -> Ok ()
  | None ->
      Hashtbl.replace schema.datum_fields key (typ, span);
      Ok ()

let pkh_literal_type (argument : Syntax.term Syntax.located) : (ltyp, locked_error) result =
  let open Syntax in
  match argument.node with
  | Atom value ->
      if String.length value = 56 && is_hex_string value then Ok (named "payment_key_hash")
      else
        Error
          (err "CLOG-E3011" argument.span
             "pkh/1 constant must carry exactly 56 hexadecimal characters (28 bytes, LD-D4)")
  | _ ->
      Error
        (err "CLOG-E3011" argument.span
           "pkh/1 takes a single quoted 56-hex payment-key literal (CLG-10)")
