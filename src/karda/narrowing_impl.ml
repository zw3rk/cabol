(* m8: the script argument as one value, reached by path and narrowed.

   See narrowing.mli for the surface and the rules. The route is deliberately
   the previous round's shape -- signer membership and validity bounds over
   bound values, plus the literals of the same legs -- with the argument
   reached honestly: one root, paths resolved against Cabol_common.Ledger_v3,
   and narrowing as the one operation that proves a constructor. A leg this
   route cannot lower is refused where it stands. *)

open Cabol_backend

module Structured_refuse = Typed_schema.Structured_refuse

module L = Cabol_common.Ledger_v3
module S = Syntax
module F = Residual_sc_fragment
module E = Cabol_backend.Enrolled_sc_fragment

(* {1 Located errors and text helpers} *)

let point line column =
  { S.start_pos = { S.line; column }; S.end_pos = { S.line; column } }

(** Half-open span covering [text] starting at 1-based [column]. *)
let token_span ~line ~column text =
  let len = String.length text in
  {
    S.start_pos = { S.line; column };
    end_pos = { S.line; column = column + len };
  }

let cols_span ~line ~start ~stop =
  {
    S.start_pos = { S.line; column = start };
    end_pos = { S.line; column = stop };
  }

let sr_span (s : S.span) : Structured_refuse.span =
  Structured_refuse.span
    ~start_line:s.S.start_pos.S.line ~start_col:s.S.start_pos.S.column
    ~end_line:s.S.end_pos.S.line ~end_col:s.S.end_pos.S.column

let of_typed ~(origin : Cabol_backend.Diagnostic.origin) (e : Typed.error) =
  let legacy = Typed.string_of_error e in
  Structured_refuse.make ~code:e.Typed.code ~span:(sr_span e.Typed.span)
    ~message:e.Typed.message ~origin ~legacy_invalid_argument:legacy ()

(** Private located path: [native_span] for [compile_located]; [e.span] remains
    the public/legacy coordinate embedded in [Typed.string_of_error]. *)
let of_typed_enriched ~(origin : Cabol_backend.Diagnostic.origin)
    ~(native_span : S.span) (e : Typed.error) =
  Structured_refuse.make ~code:e.Typed.code ~span:(sr_span native_span)
    ~legacy_span:(sr_span e.Typed.span) ~message:e.Typed.message ~origin
    ~legacy_invalid_argument:(Typed.string_of_error e) ()

let shift_span ~(indent : int) (s : S.span) : S.span =
  if indent <= 0 then s
  else
    {
      S.start_pos =
        { s.S.start_pos with S.column = s.S.start_pos.S.column + indent };
      end_pos = { s.S.end_pos with S.column = s.S.end_pos.S.column + indent };
    }

let span_of_line ?(text = "") line =
  let sr = Structured_refuse.span_of_line ~line ~text in
  {
    S.start_pos =
      { S.line = sr.start_pos.line; column = sr.start_pos.column };
    end_pos = { S.line = sr.end_pos.line; column = sr.end_pos.column };
  }

let first_token_span ~(line : int) ~(text : string) : S.span =
  let length = String.length text in
  let start = ref 0 in
  while
    !start < length
    && (text.[!start] = ' ' || text.[!start] = '\t' || text.[!start] = '\r')
  do
    incr start
  done;
  let stop = ref !start in
  while
    !stop < length
    && text.[!stop] <> ':'
    && text.[!stop] <> ' '
    && text.[!stop] <> '\t'
    && text.[!stop] <> '\r'
  do
    incr stop
  done;
  {
    S.start_pos = { S.line; column = !start + 1 };
    end_pos = { S.line; column = !stop + 1 };
  }

let error ~code ~span message = ({ Typed.code; span; message } : Typed.error)

let refuse ?(origin = Cabol_backend.Diagnostic.Typing) (e : Typed.error) =
  raise (Structured_refuse.Controlled (of_typed ~origin e))

let refuse_legacy ~(origin : Cabol_backend.Diagnostic.origin)
    ~(native_span : S.span) ~(legacy_span : S.span) (e : Typed.error) =
  raise
    (Structured_refuse.Controlled
       (Structured_refuse.make ~code:e.Typed.code ~span:(sr_span native_span)
          ~legacy_span:(sr_span legacy_span) ~message:e.Typed.message ~origin
          ~legacy_invalid_argument:(Typed.string_of_error e) ()))

let ( let* ) = Result.bind

let ( >>= ) = Result.bind

let trim (s : string) : string =
  let n = String.length s in
  let is_blank c = c = ' ' || c = '\t' || c = '\r' in
  let i = ref 0 in
  while !i < n && is_blank s.[!i] do
    incr i
  done;
  let j = ref (n - 1) in
  while !j >= !i && is_blank s.[!j] do
    decr j
  done;
  String.sub s !i (!j - !i + 1)

(** Leading blank count on [s] (spaces/tabs/CR each count as one column). *)
let leading_indent (s : string) : int =
  let n = String.length s in
  let is_blank c = c = ' ' || c = '\t' || c = '\r' in
  let i = ref 0 in
  while !i < n && is_blank s.[!i] do
    incr i
  done;
  !i

let is_ident_start c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'

let is_ident_char c = is_ident_start c || (c >= '0' && c <= '9')

let is_identifier (s : string) =
  String.length s > 0
  && is_ident_start s.[0]
  &&
  (let rec loop i =
     i = String.length s || (is_ident_char s.[i] && loop (i + 1))
   in
   loop 1)

(* A name this surface declares: lexer-valid and not one of the body
   grammar's reserved words, which the body lexer would never accept as a
   name. *)
let is_decl_identifier (s : string) =
  is_identifier s && not (List.mem s [ "in"; "where"; "require" ])

(* A significant line: non-blank and not a whole-line comment. Same rule as
   the body parser's. *)
let significant (line : string) : string option =
  let t = trim line in
  if t = "" then None
  else if
    t.[0] = '%'
    || (String.length t > 1 && t.[0] = '/' && t.[1] = '/')
  then None
  else Some t

(* Cut a trailing `/ ...` comment. Header lines write
   `s: Spending $ ctx`script   / purpose gate`, so [/] is this surface's
   trailing-comment marker on declaration and narrowing lines. Those lines
   carry no string literals, so cutting at the first [/] cannot cut inside
   one; body lines keep the body lexer's own [%] and [//] rule. *)
let cut_slash_comment (s : string) : string =
  match String.index_opt s '/' with
  | None -> s
  | Some i -> String.sub s 0 i

(* Lookup path: k's `` ` `` only. `.` is apply-at-depth / special names. *)
let split_k_path (s : string) : string list =
  let buf = Buffer.create 16 in
  let acc = ref [] in
  let flush () =
    let part = Buffer.contents buf in
    Buffer.clear buf;
    if part <> "" then acc := part :: !acc
  in
  String.iter
    (fun c -> if c = '`' then flush () else Buffer.add_char buf c)
    s;
  flush ();
  List.rev !acc

let path_equal a b = List.equal String.equal (split_k_path a) (split_k_path b)

(* 1-based column of the first occurrence of [sub] in [t], or 1 when absent.
   Prefer {!column_in_segment} for operands after delimiters when tokens may
   repeat on the same line. *)
let column_of (t : string) (sub : string) : int =
  let n = String.length sub in
  let rec find i =
    if i + n > String.length t then -1
    else if String.sub t i n = sub then i
    else find (i + 1)
  in
  let index = find 0 in
  if index < 0 then 1 else index + 1

(** Leading blank count on [s]. *)
let lead_blanks (s : string) : int =
  let is_blank c = c = ' ' || c = '\t' in
  let rec loop i =
    if i < String.length s && is_blank s.[i] then loop (i + 1) else i
  in
  loop 0

(** 1-based column of [token] starting at 0-based [base] in the trimmed line,
    after [lead] blanks inside the segment that begins at [base]. *)
let column_at ~(base : int) ~(lead : int) = base + lead + 1

(* {1 The ledger names this surface spells} *)

(* The element constructors, once. The spellings and every lookup below come
   from Ledger_v3; this list fixes no shape of its own. *)
let elements : L.element list =
  [ L.Bytes; L.Integer; L.Data; L.PubKeyHash; L.CurrencySymbol; L.PosixTime;
    L.Lovelace; L.Address; L.Value ]

let element_names = List.map L.element_name elements

(* Karda's own spelling for one element: the design's example writes
   [PaymentKeyHash] where the ledger says [PubKeyHash]. This alias is the
   surface's whole own vocabulary -- every other spelling is the ledger's,
   and no shape is defined here. *)
let surface_aliases =
  [ ("PaymentKeyHash", L.PubKeyHash); ("ByteString", L.Bytes) ]

let element_of_name (text : string) : L.element option =
  match List.assoc_opt text surface_aliases with
  | Some e -> Some e
  | None ->
      List.find_opt
        (fun (e : L.element) -> String.equal (L.element_name e) text)
        elements

let is_ledger_type_name (s : string) =
  L.record s <> None || L.variant s <> None

(* The first field of [fields] whose type satisfies [pred]. *)
let field_by_ty pred (fields : L.field list) : L.field option =
  List.find_opt (fun (f : L.field) -> pred f.L.ty) fields

let as_element = function L.Element e -> Some e | _ -> None

(* The derived spellings: every special position this route reads is named
   by the ledger's own field name, found by shape, never written here. *)
let script_field =
  (* ScriptContext's Sum-typed field: the script info. *)
  field_by_ty (function Sum _ -> true | _ -> false) L.script_context.L.fields

let redeemer_field =
  (* ScriptContext's undecoded Data field: the redeemer. *)
  field_by_ty
    (function Element e -> e = L.Data | _ -> false)
    L.script_context.L.fields

let spending_def =
  match L.variant "Spending" with
  | Some v -> v
  | None -> invalid_arg "karda narrowing: Ledger_v3 has no Spending variant"

let datum_field =
  (* Spending's Maybe-typed field: the optional datum. *)
  field_by_ty (function Maybe_of _ -> true | _ -> false)
    spending_def.L.variant_fields

let ref_field =
  (* Spending's record-typed field: the output reference. *)
  field_by_ty (function Record _ -> true | _ -> false)
    spending_def.L.variant_fields

let ref_record_name =
  match ref_field with
  | Some { L.ty = Record name; _ } -> name
  | _ -> invalid_arg "karda narrowing: Ledger_v3 Spending carries no record"

let ref_record_def =
  match L.record ref_record_name with
  | Some d -> d
  | None -> invalid_arg "karda narrowing: Ledger_v3 has no record for ref"

let tx_field =
  (* ScriptContext's record-typed field: the transaction info. Its name is
     the path component; the record it names is the next level. *)
  match field_by_ty (function L.Record _ -> true | _ -> false)
      L.script_context.L.fields with
  | Some field -> field
  | None -> invalid_arg "karda narrowing: ScriptContext carries no TxInfo"

let signatories_field =
  (* TxInfo's list of public key hashes. "Signatories is TxInfo field 8" was
     derived three different ways across the tree: a hard-coded
     [tails_n ~n:8] in the oldest backend predicate module, the index-derived
     walk in the fragment layer, and a pure shape match here. The canonical
     derivation is the one every ledger consumer shares: the index
     [Cabol_common.Plutus_v3.TxInfo.signatories] carries, which
     [Ledger_v3.tx_info] also stamps on its field. Selection is by that
     index and is then verified against the expected shape, so the two facts
     cannot drift apart silently -- a ledger reorder moves the index, a
     second PubKeyHash list would move the shape. *)
  let canonical_index = Cabol_common.Plutus_v3.TxInfo.signatories in
  match
    List.find_opt
      (fun (f : L.field) -> f.L.index = canonical_index)
      L.tx_info.L.fields
  with
  | Some ({ L.ty = List_of (Element e); _ } as field) when e = L.PubKeyHash ->
      Some field
  | Some field ->
      invalid_arg
        (Printf.sprintf
           "karda narrowing: Ledger_v3's field at TxInfo index %d is `%s`, \
            not the signatories list -- the ledger description and the \
            Plutus_v3 layout have diverged"
           canonical_index field.L.name)
  | None ->
      invalid_arg
        (Printf.sprintf
           "karda narrowing: Ledger_v3 TxInfo has no field at the \
            Plutus_v3 signatories index %d"
           canonical_index)

let validity_field =
  field_by_ty (function Record _ -> true | _ -> false) L.tx_info.L.fields

let interval_def =
  match validity_field with
  | Some { L.ty = Record name; _ } -> (
      match L.record name with
      | Some d -> d
      | None -> invalid_arg "karda narrowing: no Interval record")
  | _ -> invalid_arg "karda narrowing: TxInfo carries no validity record"

(* The lower bound is the Interval field at [Plutus_v3.Interval.lower_bound_idx]
   -- the ledger layout fact the backend's walk uses.  The Interval record
   nests PosixTime inside [Bound]/[Extended]; selection is by the stamped
   index, not by scanning for an [Element PosixTime] at the top level. *)
let from_field =
  let canonical_index = Cabol_common.Plutus_v3.Interval.lower_bound_idx in
  match
    List.find_opt
      (fun (f : L.field) -> f.L.index = canonical_index)
      interval_def.L.fields
  with
  | Some field -> field
  | None ->
      invalid_arg
        (Printf.sprintf
           "karda narrowing: Ledger_v3 Interval has no field at \
            lower_bound_idx %d"
           canonical_index)

(* {1 Types} *)

type target = Decl_v1 | Decl_v2 | Decl_v3

type element = L.element

type rfield = {
  name : string;
  element : element;
  line : int;
  column : int;
}

type record_decl = {
  record_name : string;
  fields : rfield list;
  line : int;
}

type constr_field = rfield

type constr_decl = {
  constr_name : string;
  tag : int;
  constr_fields : constr_field list;
  line : int;
}

type arg_narrowing = {
  bound : string;
  record : record_decl;
  subject : [ `Datum | `Redeemer ];
  line : int;
}

type split = {
  target : target;
  arg_name : string;
  arg_line : int;
  records : record_decl list;
  constrs : constr_decl list;
  script_variant : string;
  script_bind : string;
  script_line : int;
  arg_narrowings : arg_narrowing list;
  body : string;
  first_line : int;
}

(* {1 Declaration parsing} *)

let parse_target ~line ~column (text : string) : (target, Typed.error) result =
  match text with
  | "v3" -> Ok Decl_v3
  | "v2" -> Ok Decl_v2
  | "v1" -> Ok Decl_v1
  | _ ->
      Error
        (error ~code:"KARD-E2602" ~span:(point line column)
           (Printf.sprintf
              "unknown Plutus version `%s`; expected v1, v2, or v3" text))

(* The element a field's type names, resolved against the ledger's own list.
   An unknown name is refused at the field with the accepted spellings in
   the message -- which come from the ledger, not from here. *)
let parse_element ~what ~line ~column (text : string) :
    (element, Typed.error) result =
  match element_of_name text with
  | Some e -> Ok e
  | None ->
      Error
        (error ~code:"KARD-E2602" ~span:(point line column)
           (Printf.sprintf
              "unknown type `%s` for %s; the ledger element types are: %s"
              text what (String.concat ", " element_names)))

(** Legacy [Typed.error] keeps the historical point span; [native] is the
    half-open token for [compile_located] only. *)
type dual_err = Typed.error * S.span

(* Parse `[name: Type; name: Type]`. Declaration order is the record's field
   order and fixes the index each field lowers to. *)
let parse_field_list ~record ~line ~value_column (text : string) :
    (rfield list, dual_err) result =
  let n = String.length text in
  let is_blank c = c = ' ' || c = '\t' in
  let column i = value_column + i in
  let error ~code at ?len message =
    let legacy = error ~code ~span:(point line at) message in
    let native =
      match len with
      | Some length when length > 0 ->
          cols_span ~line ~start:at ~stop:(at + length)
      | _ -> point line at
    in
    Error (legacy, native)
  in
  let expect_char i c =
    if i < n && text.[i] = c then Ok (i + 1)
    else
      let at = column (min i n) in
      error ~code:"KARD-E2602" at
        ?len:(if i < n then Some 1 else None)
        (Printf.sprintf "expected `%c` in the %s record" c record)
  in
  let rec skip i = if i < n && is_blank text.[i] then skip (i + 1) else i in
  let rec ident i = if i < n && is_ident_char text.[i] then ident (i + 1) else i in
  let rec fields i acc =
    let i = skip i in
    if i < n && text.[i] = ']' then
      if acc = [] then
        error ~code:"KARD-E2602" (column i) ~len:1
          (Printf.sprintf
             "an empty %s record declares nothing; drop the declaration \
              instead" record)
      else Ok (i + 1, List.rev acc)
    else
      let name_start = i in
      let name_stop = ident name_start in
      if name_stop = name_start then
        error ~code:"KARD-E2602" (column name_start)
          ?len:(if name_start < n then Some 1 else None)
          (Printf.sprintf "expected a field name in the %s record" record)
      else
        let name = String.sub text name_start (name_stop - name_start) in
        if not (is_identifier name) then
          error ~code:"KARD-E2602" (column name_start)
            ~len:(name_stop - name_start)
            (Printf.sprintf "`%s` is not a valid field name" name)
        else
          let i = skip name_stop in
          if i >= n || text.[i] <> ':' then
            (* Legacy: point where `:` was expected. Native: field-name token. *)
            let legacy : Typed.error =
              {
                code = "KARD-E2602";
                span = point line (column (min i n));
                message =
                  Printf.sprintf "expected `:` after the field name `%s`" name;
              }
            in
            let native =
              cols_span ~line ~start:(column name_start)
                ~stop:(column name_stop)
            in
            Error (legacy, native)
          else
            let i = skip (i + 1) in
            let type_start = i in
            let type_stop = ident type_start in
            if type_stop = type_start then
              error ~code:"KARD-E2602" (column type_start)
                ?len:(if type_start < n then Some 1 else None)
                (Printf.sprintf "expected a type after `%s:`" name)
            else
              let type_name =
                String.sub text type_start (type_stop - type_start)
              in
              match
                parse_element ~what:(Printf.sprintf "field `%s`" name) ~line
                  ~column:(column type_start) type_name
              with
              | Error e ->
                  Error
                    ( e,
                      token_span ~line ~column:(column type_start) type_name )
              | Ok element ->
                  let field : rfield =
                    { name; element; line; column = column name_start }
                  in
                  let i = skip type_stop in
                  if i < n && text.[i] = ';' then fields (i + 1) (field :: acc)
                  else if i < n && text.[i] = ']' then
                    Ok (i + 1, List.rev (field :: acc))
                  else
                    let at = column (min i n) in
                    let len =
                      if i >= n then 0
                      else
                        let rec tok j =
                          if
                            j < n
                            && (not (is_blank text.[j]))
                            && text.[j] <> ';'
                            && text.[j] <> ']'
                          then tok (j + 1)
                          else j
                        in
                        let stop = tok i in
                        if stop > i then stop - i else 1
                    in
                    error ~code:"KARD-E2602" at
                      ?len:(if len > 0 then Some len else None)
                      (Printf.sprintf
                         "expected `;` or `]` after the type of `%s`" name)
  in
  let* after_open = expect_char 0 '[' in
  let* (stop, fields) = fields after_open [] in
  if skip stop <> n then
    let leftover = n - stop in
    error ~code:"KARD-E2602" (column stop)
      ?len:(if leftover > 0 then Some leftover else None)
      (Printf.sprintf "unexpected text after the %s record" record)
  else
    let duplicate =
      let names = List.map (fun (f : rfield) -> f.name) fields in
      List.find_opt
        (fun name -> List.length (List.filter (( = ) name) names) > 1)
        names
    in
    match duplicate with
    | Some name ->
        (* Legacy: opening-bracket point (base). Native: second field name. *)
        let second =
          match
            List.filter (fun (f : rfield) -> String.equal f.name name) fields
          with
          | _ :: f :: _ -> f
          | _ ->
              {
                name;
                element = L.Integer;
                line;
                column = value_column;
              }
        in
        let legacy : Typed.error =
          {
            code = "KARD-E2603";
            span = point line value_column;
            message =
              Printf.sprintf "duplicate field `%s` in the %s record" name record;
          }
        in
        Error
          ( legacy,
            token_span ~line ~column:second.column name )
    | None -> Ok fields

let constr_value_shape (value : string) : bool =
  let t = trim value in
  String.length t >= 6
  && String.sub t 0 6 = "Constr"
  && (String.length t = 6 || t.[6] = ' ')

(** Parse `Constr <tag> []` or `Constr <tag> [field: Type; ...]`.
    Legacy Typed.error stays a point at [value_column] (base). Native spans
    cover the offending token/run for [compile_located]; zero-width only for
    a true insertion point (empty after `Constr`). *)
let parse_constr_decl ~name ~line ~value_column (text : string) :
    (constr_decl, dual_err) result =
  let t = trim text in
  let is_blank c = c = ' ' || c = '\t' in
  let lead_blanks s =
    let rec loop i =
      if i < String.length s && is_blank s.[i] then loop (i + 1) else i
    in
    loop 0
  in
  let first_token_len s =
    let rec loop i =
      if i < String.length s && not (is_blank s.[i]) then loop (i + 1) else i
    in
    loop 0
  in
  let error ~code ~native_col ?len message =
    let legacy = error ~code ~span:(point line value_column) message in
    let native =
      match len with
      | Some length when length > 0 ->
          cols_span ~line ~start:native_col ~stop:(native_col + length)
      | _ -> point line native_col
    in
    Error (legacy, native)
  in
  if not (constr_value_shape t) then
    error ~code:"KARD-E2625" ~native_col:value_column ~len:(String.length t)
      (Printf.sprintf "expected `Constr <tag> [...]` for `%s`" name)
  else
    let after_raw = String.sub t 6 (String.length t - 6) in
    let after_lead = lead_blanks after_raw in
    let after = trim after_raw in
    let after_col = value_column + 6 + after_lead in
    let tag_end =
      let rec loop i =
        if i < String.length after && after.[i] >= '0' && after.[i] <= '9' then
          loop (i + 1)
        else i
      in
      loop 0
    in
    if tag_end = 0 then
      let tok_len = first_token_len after in
      error ~code:"KARD-E2625" ~native_col:after_col
        ?len:(if tok_len > 0 then Some tok_len else None)
        (Printf.sprintf "`%s` Constr declaration is missing its tag" name)
    else
      let tag_text = String.sub after 0 tag_end in
      let tag =
        try int_of_string tag_text with
        | Failure _ -> -1
      in
      if tag < 0 then
        error ~code:"KARD-E2625" ~native_col:after_col ~len:tag_end
          (Printf.sprintf "`%s` Constr tag must be a non-negative integer" name)
      else
        let rest_raw =
          String.sub after tag_end (String.length after - tag_end)
        in
        let rest_lead = lead_blanks rest_raw in
        let rest = trim rest_raw in
        let rest_col = after_col + tag_end + rest_lead in
        if rest = "[]" then
          Ok { constr_name = name; tag; constr_fields = []; line }
        else if String.length rest > 0 && rest.[0] = '[' then
          let field_column = value_column + String.length t - String.length rest in
          match parse_field_list ~record:name ~line ~value_column:field_column rest with
          | Error e -> Error e
          | Ok constr_fields ->
              Ok { constr_name = name; tag; constr_fields; line }
        else
          let tok_len = first_token_len rest in
          error ~code:"KARD-E2625" ~native_col:rest_col
            ?len:(if tok_len > 0 then Some tok_len else None)
            (Printf.sprintf
               "`%s` Constr fields must be `[]` or `[field: Type; ...]`" name)

(* {1 The line classes of this surface's header} *)

type line_class =
  | C_plutus of string * int  (* value text, column of the value *)
  | C_arg of string * string * int * int
      (* name, type text, name column, type column *)
  | C_record of string * string * int * int
      (* name, value text, name column, value column *)
  | C_constr of string * string * int * int
      (* name, value text (`Constr N [...]`), name column, value column *)
  | C_old of string  (* purpose/datum/redeemer: the removed declarations *)
  | C_narrowing of string * string * string * int * int * int
      (* bind, constructor, target text, columns of each *)
  | C_bare_narrowing of string * string * int * int
      (* constructor, target — refused: `$` is a cast, bind it *)
  | C_program

(* The declaration keywords the previous round's header owned. They name the
   three-argument V1/V2 model this surface removes; in a source that carries
   this surface's signature they are reported (E2617), and in a source that
   does not, [split] returns [None] and the previous round's route keeps
   them unchanged. *)
let old_keywords = [ "purpose"; "datum"; "redeemer" ]

(* Does bracketed text start like `field: Element ...`? The element check is
   what separates a record declaration from a body binding of an array
   literal: `[beneficiary: PaymentKeyHash; ...]` against `[1; 2; 3]`, in
   which no element name can follow a colon. Public [classify] / [split] /
   [compile_auto] keep this base pin exactly — unknown types and missing
   colons stay [C_program]. *)
let record_value_shape (value : string) : bool =
  String.length value > 0 && value.[0] = '['
  &&
  let inner = String.sub value 1 (String.length value - 1) in
  match String.index_opt inner ':' with
  | None -> false
  | Some colon ->
      let stop =
        let at_semi =
          try String.index_from inner colon ';' with
          | Not_found -> String.length inner
        in
        let at_close =
          try String.index_from inner colon ']' with
          | Not_found -> String.length inner
        in
        min at_semi at_close
      in
      Option.is_some
        (element_of_name
           (trim (String.sub inner (colon + 1) (stop - colon - 1))))

(** Private scan sidecar only: bracketed text that looks like a field attempt
    but fails the public [record_value_shape] pin (`[x: Nope]`, `[x Integer]`).
    Must not own `[1; 2; 3]` / string arrays, and must not steal `[1x: Integer]`
    (that stays public [C_record] → E2602). *)
let malformed_record_candidate_shape (value : string) : bool =
  if record_value_shape value then false
  else
    let t = trim value in
    let n = String.length t in
    if n = 0 || t.[0] <> '[' then false
    else
      let is_blank c = c = ' ' || c = '\t' in
      let is_digit c = c >= '0' && c <= '9' in
      let rec skip i = if i < n && is_blank t.[i] then skip (i + 1) else i in
      let rec name_chars i =
        if i < n && is_ident_char t.[i] then name_chars (i + 1) else i
      in
      let after_open = skip 1 in
      (* Empty `[]` on a declaration line is a malformed record attempt. *)
      if after_open < n && t.[after_open] = ']' then true
      else if after_open >= n then false
      else if not (is_ident_start t.[after_open] || is_digit t.[after_open]) then
        false
      else
        let name_stop = name_chars after_open in
        let j = skip name_stop in
        (j < n && t.[j] = ':') || (j < n && is_ident_start t.[j])

(** One tokenisation of a significant line: public classification plus an
    optional same-scan malformed-record candidate. Public [classify] /
    [split] project [class_] only; structured split may consume the
    candidate. No second parse of the line. *)
type classify_outcome = {
  class_ : line_class;
  malformed_candidate : (string * string * int * int) option;
      (* name, value, name column, value column — trimmed coordinates *)
}

let classify_with_candidate (line : string) : classify_outcome =
  let none class_ = { class_; malformed_candidate = None } in
  let commented = cut_slash_comment line in
  let t = trim commented in
  let col sub = column_of t sub in
  if t = "" then none C_program
  else
    (* A narrowing line contains [$]; the character is in no Karda token, so
       its presence before the program is unambiguous. The k form binds the
       cast: `s: Spending $ ctx`script`. A bare `Spending $ ctx`script` is
       classified so it can be refused with that reason.

       Operand columns are derived from delimiter offsets plus trim offsets
       so a later repeated token (`s: Spending $ s`, `s: s $ ctx`) names the
       syntactic occurrence after `:` / `$`, not the first substring match. *)
    match String.index_opt t '$' with
    | Some dollar ->
        let before = String.sub t 0 dollar in
        let after =
          String.sub t (dollar + 1) (String.length t - dollar - 1)
        in
        let before_lead = lead_blanks before in
        let after_lead = lead_blanks after in
        let left = trim before in
        let rhs = trim after in
        if rhs = "" then none C_program
        else
          let rhs_col = column_at ~base:(dollar + 1) ~lead:after_lead in
          (match String.index_opt left ':' with
           | Some colon ->
               let bind = trim (String.sub left 0 colon) in
               let constr_part =
                 String.sub left (colon + 1) (String.length left - colon - 1)
               in
               let constr_lead = lead_blanks constr_part in
               let constr = trim constr_part in
               if is_identifier bind && is_identifier constr then
                 let left_base = before_lead in
                 let bind_col = column_at ~base:left_base ~lead:0 in
                 let constr_col =
                   column_at ~base:(left_base + colon + 1) ~lead:constr_lead
                 in
                 none
                   (C_narrowing
                      ( bind,
                        constr,
                        rhs,
                        bind_col,
                        constr_col,
                        rhs_col ))
               else none C_program
           | None ->
               if is_identifier left then
                 let left_col = column_at ~base:0 ~lead:before_lead in
                 none (C_bare_narrowing (left, rhs, left_col, rhs_col))
               else none C_program)
    | None -> (
        match String.index_opt t ':' with
        | None -> none C_program
        | Some colon ->
            let keyword = trim (String.sub t 0 colon) in
            let value_part =
              String.sub t (colon + 1) (String.length t - colon - 1)
            in
            let value_lead = lead_blanks value_part in
            let value = trim value_part in
            let value_column = column_at ~base:(colon + 1) ~lead:value_lead in
            let name_column = col keyword in
            if List.mem keyword old_keywords then none (C_old keyword)
            else if String.equal keyword "plutus" then
              none (C_plutus (value, value_column))
            else if
              is_identifier keyword
              && (String.equal value L.script_context.L.record_name
                 || (is_identifier value && is_ledger_type_name value))
            then none (C_arg (keyword, value, name_column, value_column))
            else if record_value_shape value && is_identifier keyword then
              none (C_record (keyword, value, name_column, value_column))
            else if constr_value_shape value && is_identifier keyword then
              none (C_constr (keyword, value, name_column, value_column))
            else
              let malformed_candidate =
                if
                  is_identifier keyword
                  && (not (String.equal keyword "plutus"))
                  && malformed_record_candidate_shape value
                then Some (keyword, value, name_column, value_column)
                else None
              in
              { class_ = C_program; malformed_candidate })

(** Public classification projection of {!classify_with_candidate}. *)
let classify (line : string) : line_class =
  (classify_with_candidate line).class_

(* {1 The header scan} *)

type scan_state = {
  mutable target : (target * int) option;
  mutable arg : (string * string * int * int) option;
      (* name, type text, name column, line *)
  mutable records_raw : (string * string * int * int * int * int) list;
      (* name, value text, name column, value column, line, indent *)
  mutable constrs_raw : (string * string * int * int * int * int) list;
      (* name, value text, name column, value column, line, indent *)
  mutable narrowings_raw :
    (string * string * string * int * int * int * int * int) list;
      (* bind, constr, rhs, bind col, constr col, rhs col, line, indent *)
  mutable old_lines : (string * int * string) list;
      (* keyword, line, raw line text *)
      (* keyword, line; for the removed-declaration refusal *)
  mutable first_line : int option;
  mutable first_line_text : string option;
  mutable consumed : int list;
      (* 0-based line indices claimed by the header *)
  mutable signature : bool;
      (* this surface's own declarations were seen before the program *)
  mutable program_started : bool;
  mutable bad : Typed.error option;
  mutable bad_native : S.span option;
      (* Same-scan sidecar: first public [C_program] line that still looks like
         a malformed record attempt. Public [split] ignores this;
         [split_structured] may prefer Parser E2602 from it. *)
  mutable malformed_record :
    (string * string * int * int * int * int) option;
      (* name, value, name column, value column, line, indent *)
  mutable plutus_native : S.span option;
  mutable script_constr_native : S.span option;
  mutable line_indents : (int * int) list;
}

let set_bad ?(native : S.span option) (st : scan_state) e =
  if st.bad = None then begin
    st.bad <- Some e;
    st.bad_native <- native
  end

let old_keyword_message keyword =
  match keyword with
  | "purpose" ->
      "there is no `purpose:` declaration here: casting the script \
       (`s: Spending $ <arg>`script`) is what states the purpose"
  | "datum" ->
      "there is no `datum:` declaration here: the datum is a path from the \
       Spending cast (`d: VestingDatum $ s`datum`), like any other sum"
  | _ ->
      "there is no `redeemer:` declaration here: the redeemer is a path from \
       the argument (`<Record> $ <arg>.redeemer`), not a sibling of the datum"

(* Scan the source's significant lines: declarations, then narrowings, then
   the program. A declaration or narrowing after the program has started is
   reported where it stands, once this surface's signature has been seen;
   without one, [split] returns [None] and the older routes own the source. *)
let scan (src : string) : scan_state =
  let st =
    { target = None; arg = None; records_raw = []; constrs_raw = [];
      narrowings_raw = [];
      old_lines = []; first_line = None; first_line_text = None;
      consumed = []; signature = false;
      program_started = false; bad = None; bad_native = None;
      malformed_record = None; plutus_native = None;
      script_constr_native = None; line_indents = [] }
  in
  String.split_on_char '\n' src
  |> List.iteri (fun index line ->
         if st.bad = None then
           match significant line with
           | None -> ()
           | Some _ ->
               let lineno = index + 1 in
               let indent = leading_indent line in
               st.line_indents <- (lineno, indent) :: st.line_indents;
               let at_keyword = first_token_span ~line:lineno ~text:line in
               let at_line = point lineno 1 in
               let { class_; malformed_candidate } =
                 classify_with_candidate line
               in
               if st.program_started then begin
                 (match class_ with
                  | C_program -> ()
                  | _ ->
                      if st.signature then
                        let what =
                          match class_ with
                          | C_plutus _ -> "declaration"
                          | C_arg _ -> "argument declaration"
                          | C_record _ -> "record declaration"
                          | C_constr _ -> "constructor declaration"
                          | C_narrowing _ | C_bare_narrowing _ -> "narrowing"
                          | C_old _ | C_program -> "declaration"
                        in
                        set_bad st ~native:at_keyword
                          (error ~code:"KARD-E2604" ~span:at_line
                             (Printf.sprintf
                                "the %s must precede the program" what)));
               end
               else begin
                 (if st.first_line = None then (
                    st.first_line <- Some lineno;
                    st.first_line_text <- Some line));
                 (match class_ with
                  | C_program ->
                      st.program_started <- true;
                      if st.malformed_record = None then
                        (match malformed_candidate with
                         | Some (name, value, name_column, value_column) ->
                             st.malformed_record <-
                               Some
                                 ( name,
                                   value,
                                   name_column,
                                   value_column,
                                   lineno,
                                   indent )
                         | None -> ())
                  | C_plutus (value, column) ->
                      if st.target <> None then
                        set_bad st ~native:at_keyword
                          (error ~code:"KARD-E2603" ~span:at_line
                             "duplicate `plutus:` declaration")
                      else
                        (match parse_target ~line:lineno ~column value with
                         | Error e ->
                             set_bad st
                               ~native:
                                 (token_span ~line:lineno
                                    ~column:(column + indent) value)
                               e
                         | Ok target ->
                             st.target <- Some (target, lineno);
                             st.plutus_native <-
                               Some
                                 (token_span ~line:lineno
                                    ~column:(column + indent) value));
                  | C_arg (name, type_text, name_column, type_column) ->
                      if st.arg <> None then
                        set_bad st ~native:at_keyword
                          (error ~code:"KARD-E2603" ~span:at_line
                             "duplicate argument declaration")
                      else if not (is_decl_identifier name) then
                        set_bad st
                          ~native:
                            (token_span ~line:lineno
                               ~column:(name_column + indent) name)
                          (error ~code:"KARD-E2605"
                             ~span:(point lineno name_column)
                             (Printf.sprintf
                                "`%s` is not a valid argument name" name))
                      else if
                        not
                          (String.equal type_text
                             L.script_context.L.record_name)
                      then
                        set_bad st
                          ~native:
                            (token_span ~line:lineno
                               ~column:(type_column + indent) type_text)
                          (error ~code:"KARD-E2605"
                             ~span:(point lineno name_column)
                             (Printf.sprintf
                                "the one argument is a %s, not a %s; write \
                                 `%s: %s`"
                                 L.script_context.L.record_name type_text name
                                 L.script_context.L.record_name))
                      else st.arg <- Some (name, type_text, name_column, lineno)
                  | C_record (name, value, name_column, value_column) ->
                      st.records_raw <-
                        (name, value, name_column, value_column, lineno, indent)
                        :: st.records_raw
                  | C_constr (name, value, name_column, value_column) ->
                      st.constrs_raw <-
                        (name, value, name_column, value_column, lineno, indent)
                        :: st.constrs_raw
                  | C_old keyword ->
                      st.old_lines <- (keyword, lineno, line) :: st.old_lines
                  | C_narrowing
                      (bind, constr, rhs, bind_column, constr_column, rhs_column)
                    ->
                      st.narrowings_raw <-
                        ( bind,
                          constr,
                          rhs,
                          bind_column,
                          constr_column,
                          rhs_column,
                          lineno,
                          indent )
                        :: st.narrowings_raw
                  | C_bare_narrowing (constr, _, constr_column, _) ->
                      set_bad st
                        ~native:
                          (token_span ~line:lineno
                             ~column:(constr_column + indent) constr)
                        (error ~code:"KARD-E2618"
                           ~span:(point lineno constr_column)
                           (Printf.sprintf
                              "narrowing is a cast; bind the result (`s: %s $ \
                               ctx`script`). A bare `$` does not open fields"
                              constr)));
                 (* The signature is what routes a source here: an argument
                    declaration, a record declaration, or a narrowing, seen
                    before the program. An old keyword does not sign. *)
                 (match class_ with
                  | C_arg _ | C_record _ | C_constr _ | C_narrowing _
                  | C_bare_narrowing _ ->
                      st.signature <- true
                  | _ -> ());
                 (* Only the header's own lines are consumed; the program
                    starts here and keeps its lines. *)
                 if class_ <> C_program then
                   st.consumed <- index :: st.consumed
               end);
  st

(* {1 split} *)

(** Private scan outcome: public [split] projects [legacy] only; [split_structured]
    consumes optional [native] for [compile_located]. No module-level span table. *)
type private_ok = {
  split : split option;
  line_indents : (int * int) list;
  plutus_span : S.span option;
  script_constr_span : S.span option;
}

type private_split =
  | Private_ok of private_ok
  | Private_err of Typed.error * S.span option

(** Located seam carrier: public split bytes plus same-scan token spans. *)
type located_split = {
  split : split;
  line_indent : int -> int;
  plutus_span : S.span option;
  script_constr_span : S.span option;
}

(** When [prefer_malformed_record] is set, a same-scan sidecar that failed the
    public [record_value_shape] pin may supply Parser E2602 at the bad field /
    type token — even when no later declaration produced public E2604.
    Public [split] never sets the preference. *)
let split_private ?(prefer_malformed_record = false) (src : string) :
    private_split =
  let st = scan src in
  let prefer_sidecar () =
    match prefer_malformed_record, st.malformed_record, st.signature with
    | true, Some (name, value, _, value_column, line, indent), true -> (
        match parse_field_list ~record:name ~line ~value_column value with
        | Error (e, native) ->
            Some (e, Some (shift_span ~indent native))
        | Ok _ -> None)
    | _ -> None
  in
  match prefer_sidecar () with
  | Some (e, native) -> Private_err (e, native)
  | None -> (
  match st.bad with
  | Some e -> Private_err (e, st.bad_native)
  | None ->
      if not st.signature then
        Private_ok
          {
            split = None;
            line_indents = st.line_indents;
            plutus_span = None;
            script_constr_span = None;
          }
      else begin
        let first_line = Option.value st.first_line ~default:1 in
        let at_first = point first_line 1 in
        let first_token =
          first_token_span ~line:first_line
            ~text:(Option.value st.first_line_text ~default:"")
        in
        let refuse_header ~code message =
          let legacy_error = error ~code ~span:at_first message in
          refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
            ~native_span:first_token ~legacy_span:at_first legacy_error
        in
        (* The removed declarations are reported before anything else: a
           reader who wrote one meant the shape they name, and the reason it
           is gone answers before the shape's own complaints. *)
        (match List.rev st.old_lines with
         | (keyword, line, raw) :: _ ->
             let legacy_span = point line 1 in
             let legacy_error =
               error ~code:"KARD-E2617" ~span:legacy_span
                 (old_keyword_message keyword)
             in
             refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
               ~native_span:(first_token_span ~line ~text:raw)
               ~legacy_span legacy_error
         | [] -> ());
        let target =
          match st.target with
          | Some (t, _) -> t
          | None ->
              refuse_header ~code:"KARD-E2601"
                "a narrowing source must state its Plutus version: \
                 `plutus: v3`"
        in
        let arg_name, arg_line =
          match st.arg with
          | Some (name, _, _, line) -> (name, line)
          | None ->
              refuse_header ~code:"KARD-E2605"
                (Printf.sprintf
                   "a narrowing source must name its one argument: \
                    `<name>: %s`" L.script_context.L.record_name)
        in
        (* Records: names, duplicates, ledger collisions, field lists. *)
        let records =
          List.rev st.records_raw
          |> List.map
               (fun (name, value, name_column, value_column, line, indent) ->
                 let name_native =
                   token_span ~line ~column:(name_column + indent) name
                 in
                 if not (is_decl_identifier name) then
                   let legacy =
                     error ~code:"KARD-E2602" ~span:(point line value_column)
                       (Printf.sprintf "`%s` is not a valid record name" name)
                   in
                   refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                     ~native_span:name_native ~legacy_span:legacy.Typed.span
                     legacy
                 else if is_ledger_type_name name then
                   let legacy =
                     error ~code:"KARD-E2616" ~span:(span_of_line line)
                       (Printf.sprintf
                          "`%s` is a ledger type; the ledger's shape is not \
                           the contract author's to declare" name)
                   in
                   refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                     ~native_span:name_native ~legacy_span:legacy.Typed.span
                     legacy
                 else
                   match
                     parse_field_list ~record:name ~line ~value_column value
                   with
                   | Error (e, native) ->
                       refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                         ~native_span:(shift_span ~indent native)
                         ~legacy_span:e.Typed.span e
                   | Ok fields -> { record_name = name; fields; line })
        in
        let record_names =
          List.map (fun (r : record_decl) -> r.record_name) records
        in
        (* [records_raw] / [constrs_raw] are newest-first; the first match is
           the later offending declaration in source order. *)
        let later_raw name raws =
          List.find_opt
            (fun (n, _, _, _, _, _) -> String.equal n name)
            raws
        in
        List.iter
          (fun name ->
            if List.length (List.filter (( = ) name) record_names) > 1 then
              match later_raw name st.records_raw with
              | Some (n, _, name_column, _, line, indent) ->
                  let legacy =
                    error ~code:"KARD-E2603" ~span:at_first
                      (Printf.sprintf "duplicate record `%s`" name)
                  in
                  refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                    ~native_span:
                      (token_span ~line ~column:(name_column + indent) n)
                    ~legacy_span:at_first legacy
              | None ->
                  refuse_header ~code:"KARD-E2603"
                    (Printf.sprintf "duplicate record `%s`" name))
          record_names;
        let constrs =
          List.rev st.constrs_raw
          |> List.map
               (fun (name, value, name_column, value_column, line, indent) ->
                 let name_native =
                   token_span ~line ~column:(name_column + indent) name
                 in
                 if not (is_decl_identifier name) then
                   let legacy =
                     error ~code:"KARD-E2625" ~span:(point line value_column)
                       (Printf.sprintf "`%s` is not a valid Constr name" name)
                   in
                   refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                     ~native_span:name_native ~legacy_span:legacy.Typed.span
                     legacy
                 else if is_ledger_type_name name then
                   let legacy =
                     error ~code:"KARD-E2616" ~span:(span_of_line line)
                       (Printf.sprintf
                          "`%s` is a ledger type; the ledger's shape is not \
                           the contract author's to declare" name)
                   in
                   refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                     ~native_span:name_native ~legacy_span:legacy.Typed.span
                     legacy
                 else
                   match parse_constr_decl ~name ~line ~value_column value with
                   | Error (e, native) ->
                       refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                         ~native_span:(shift_span ~indent native)
                         ~legacy_span:e.Typed.span e
                   | Ok decl -> decl)
        in
        let constr_names =
          List.map (fun (c : constr_decl) -> c.constr_name) constrs
        in
        List.iter
          (fun name ->
            if List.length (List.filter (( = ) name) constr_names) > 1 then
              match later_raw name st.constrs_raw with
              | Some (n, _, name_column, _, line, indent) ->
                  let legacy =
                    error ~code:"KARD-E2603" ~span:at_first
                      (Printf.sprintf "duplicate Constr `%s`" name)
                  in
                  refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                    ~native_span:
                      (token_span ~line ~column:(name_column + indent) n)
                    ~legacy_span:at_first legacy
              | None ->
                  refuse_header ~code:"KARD-E2603"
                    (Printf.sprintf "duplicate Constr `%s`" name))
          constr_names;
        let tags = List.map (fun (c : constr_decl) -> c.tag) constrs in
        List.iter
          (fun tag ->
            if List.length (List.filter (( = ) tag) tags) > 1 then
              (* Newest-first raw: first Constr whose parsed tag matches. *)
              match
                List.find_opt
                  (fun (n, _, _, _, line, _) ->
                    List.exists
                      (fun (c : constr_decl) ->
                        c.tag = tag && String.equal c.constr_name n
                        && c.line = line)
                      constrs)
                  st.constrs_raw
              with
              | Some (n, value, name_column, value_column, line, indent) ->
                  let tag_native =
                    (* Absolute half-open span of the later numeric tag in
                       `Constr <tag> ...`, not the constructor name. *)
                    let t = trim value in
                    let is_blank c = c = ' ' || c = '\t' in
                    let lead s =
                      let rec loop i =
                        if i < String.length s && is_blank s.[i] then loop (i + 1)
                        else i
                      in
                      loop 0
                    in
                    let after_raw =
                      if constr_value_shape t then
                        String.sub t 6 (String.length t - 6)
                      else ""
                    in
                    let after_lead = lead after_raw in
                    let after = trim after_raw in
                    let tag_end =
                      let rec loop i =
                        if
                          i < String.length after && after.[i] >= '0'
                          && after.[i] <= '9'
                        then loop (i + 1)
                        else i
                      in
                      loop 0
                    in
                    let tag_col = value_column + 6 + after_lead + indent in
                    if tag_end > 0 then
                      cols_span ~line ~start:tag_col ~stop:(tag_col + tag_end)
                    else
                      token_span ~line ~column:(name_column + indent) n
                  in
                  let legacy =
                    error ~code:"KARD-E2603" ~span:at_first
                      (Printf.sprintf "duplicate Constr tag %d" tag)
                  in
                  refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                    ~native_span:tag_native ~legacy_span:at_first legacy
              | None ->
                  refuse_header ~code:"KARD-E2603"
                    (Printf.sprintf "duplicate Constr tag %d" tag))
          tags;
        List.iter
          (fun name ->
            if List.mem name constr_names then
              let pick_later a b =
                let (_, _, _, _, line_a, _) = a in
                let (_, _, _, _, line_b, _) = b in
                if line_b >= line_a then b else a
              in
              match
                ( later_raw name st.records_raw,
                  later_raw name st.constrs_raw )
              with
              | Some rec_raw, Some constr_raw ->
                  let n, _, name_column, _, line, indent =
                    pick_later rec_raw constr_raw
                  in
                  let legacy =
                    error ~code:"KARD-E2603" ~span:at_first
                      (Printf.sprintf "`%s` names both a record and a Constr"
                         name)
                  in
                  refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                    ~native_span:
                      (token_span ~line ~column:(name_column + indent) n)
                    ~legacy_span:at_first legacy
              | Some (n, _, name_column, _, line, indent), None
              | None, Some (n, _, name_column, _, line, indent) ->
                  let legacy =
                    error ~code:"KARD-E2603" ~span:at_first
                      (Printf.sprintf "`%s` names both a record and a Constr"
                         name)
                  in
                  refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                    ~native_span:
                      (token_span ~line ~column:(name_column + indent) n)
                    ~legacy_span:at_first legacy
              | None, None ->
                  refuse_header ~code:"KARD-E2603"
                    (Printf.sprintf "`%s` names both a record and a Constr" name))
          record_names;
        let record_of name =
          List.find_opt
            (fun (r : record_decl) -> String.equal r.record_name name)
            records
        in
        (* The derived target spellings, now that the argument name is
           known. *)
        let script_field_name =
          match script_field with
          | Some f -> f.L.name
          | None -> invalid_arg "karda narrowing: no script field"
        in
        let redeemer_field_name =
          match redeemer_field with
          | Some f -> f.L.name
          | None -> invalid_arg "karda narrowing: no redeemer field"
        in
        let datum_name =
          match datum_field with
          | Some f -> f.L.name
          | None -> invalid_arg "karda narrowing: no datum field"
        in
        let script_path = arg_name ^ "`" ^ script_field_name in
        let redeemer_path = arg_name ^ "`" ^ redeemer_field_name in
        let variant_names =
          String.concat "|"
            (List.map
               (fun (v : L.variant_def) -> v.L.variant_name)
               L.script_info)
        in
        let narrowings = List.rev st.narrowings_raw in
        (* Assigned names only. `$` is a cast: `s: Spending $ ctx`script`
           binds `s`. Fields are reached by path (`s`datum`), not opened. *)
        let opened = ref [ (arg_name, span_of_line arg_line) ] in
        let bind_name name line ~native =
          if List.mem_assoc name !opened then
            let legacy =
              error ~code:"KARD-E2611" ~span:(span_of_line line)
                (Printf.sprintf
                   "the cast on line %d binds `%s`, which is already in \
                    scope; a cast does not shadow" line name)
            in
            refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
              ~native_span:native ~legacy_span:legacy.Typed.span legacy
          else opened := (name, span_of_line line) :: !opened
        in
        let script = ref None in
        let arg_narrowings_rev = ref [] in
        List.iter
          (fun (bind, constr, rhs, bind_column, constr_column, rhs_column, line, indent)
            ->
            if not (is_decl_identifier bind) then
              let legacy =
                error ~code:"KARD-E2605" ~span:(point line bind_column)
                  (Printf.sprintf "`%s` is not a valid binding name" bind)
              in
              refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                ~native_span:
                  (token_span ~line ~column:(bind_column + indent) bind)
                ~legacy_span:legacy.Typed.span legacy
            else begin
            bind_name bind line
              ~native:(token_span ~line ~column:(bind_column + indent) bind);
            if String.contains rhs '.' then
              refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                ~native_span:
                  (token_span ~line ~column:(rhs_column + indent) rhs)
                ~legacy_span:(point line rhs_column)
                (error ~code:"KARD-E2609" ~span:(point line rhs_column)
                   "`.` is apply-at-depth, not lookup; write `ctx`script` \
                    not `ctx.script`");
            if L.variant constr <> None then begin
              if not (path_equal rhs script_path) then
                refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                  ~native_span:
                    (token_span ~line ~column:(rhs_column + indent) rhs)
                  ~legacy_span:(point line rhs_column)
                  (error ~code:"KARD-E2609" ~span:(point line rhs_column)
                     (Printf.sprintf
                        "the variant narrowing `%s $ %s` must target `%s`"
                        constr rhs script_path));
              if !script <> None then
                refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                  ~native_span:
                    (token_span ~line ~column:(constr_column + indent) constr)
                  ~legacy_span:(span_of_line line)
                  (error ~code:"KARD-E2607" ~span:(span_of_line line)
                     "the script is narrowed twice; a program states one \
                      purpose");
              script := Some (bind, constr, line);
              st.script_constr_native <-
                Some
                  (token_span ~line ~column:(constr_column + indent) constr)
            end
            else
              match record_of constr with
              | None ->
                  let legacy =
                    error ~code:"KARD-E2608" ~span:(span_of_line line)
                      (Printf.sprintf
                         "unknown constructor `%s`; a narrowing names a \
                          ledger variant (%s) or a declared record" constr
                         variant_names)
                  in
                  refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                    ~native_span:
                      (token_span ~line ~column:(constr_column + indent) constr)
                    ~legacy_span:legacy.Typed.span legacy
              | Some record ->
                  let bind_record subject =
                    arg_narrowings_rev :=
                      { bound = bind; record; subject; line }
                      :: !arg_narrowings_rev
                  in
                  if path_equal rhs redeemer_path then bind_record `Redeemer
                  else
                    let rhs_parts = split_k_path rhs in
                    let spending_bind =
                      match !script with
                      | Some (b, variant, _)
                        when String.equal variant spending_def.L.variant_name
                        ->
                          Some b
                      | _ -> None
                    in
                    let datum_path_of s_bind = [ s_bind; datum_name ] in
                    if
                      match spending_bind with
                      | Some s_bind ->
                          List.equal String.equal rhs_parts
                            (datum_path_of s_bind)
                      | None -> false
                    then bind_record `Datum
                    else if path_equal rhs script_path then
                      refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                        ~native_span:
                          (token_span ~line ~column:(rhs_column + indent) rhs)
                        ~legacy_span:(point line rhs_column)
                        (error ~code:"KARD-E2609"
                           ~span:(point line rhs_column)
                           (Printf.sprintf
                              "`%s` is a declared record, not a variant; its \
                               narrowing targets `%s` or `%s`datum`" constr
                              redeemer_path
                              (Option.value spending_bind ~default:"s")))
                    else
                      refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
                        ~native_span:
                          (token_span ~line ~column:(rhs_column + indent) rhs)
                        ~legacy_span:(point line rhs_column)
                        (error ~code:"KARD-E2610"
                           ~span:(point line rhs_column)
                           (Printf.sprintf
                              "the datum is a field of the %s cast; narrow \
                               the script to %s first (`d: %s $ s`%s`)"
                              spending_def.L.variant_name
                              spending_def.L.variant_name constr datum_name))
            end)
          narrowings;
        let script_bind, script_variant, script_line =
          match !script with
          | Some (bind, variant, line) -> (bind, variant, line)
          | None ->
              refuse_header ~code:"KARD-E2606"
                (Printf.sprintf
                   "a narrowing source must narrow `%s` exactly once -- \
                    that is what states its purpose" script_path)
        in
        let arg_narrowings = List.rev !arg_narrowings_rev in
        (* Blank the header's lines so the body's line numbers are the
           source's own. *)
        let body =
          String.concat "\n"
            (List.mapi
               (fun index line ->
                 if List.mem index st.consumed then "" else line)
               (String.split_on_char '\n' src))
        in
        Private_ok
          {
            split =
              Some
                {
                  target;
                  arg_name;
                  arg_line;
                  records;
                  constrs;
                  script_variant;
                  script_bind;
                  script_line;
                  arg_narrowings;
                  body;
                  first_line;
                };
            line_indents = st.line_indents;
            plutus_span = st.plutus_native;
            script_constr_span = st.script_constr_native;
          }
      end)

(* {1 Resolving paths against the ledger} *)

(* Where a leaf the body reads lives, and how to bind it. *)
type leaf =
  | Leaf_datum of record_decl * rfield
  | Leaf_redeemer of record_decl * rfield
  | Leaf_policy
  | Leaf_ref of L.field  (* a field of the spending output reference *)

type shape =
  | Ledger of L.ty
  | User of record_decl * [ `Datum | `Redeemer ]
  | Variant of L.variant_def

type value = {
  shape : shape;
  leaf : leaf option;
  from_ref : bool;
      (* this value is the spending output reference; its fields bind *)
}

let string_of_shape = function
  | Ledger t -> L.string_of_ty t
  | User (r, _) -> r.record_name
  | Variant v -> v.L.variant_name

(* The environment the body resolves in: the argument root and the names
   bound by casts. Fields are not opened; they are reached by path. *)
let env_of (sp : split) : (string * value) list =
  let script_def =
    match L.variant sp.script_variant with
    | Some v -> v
    | None ->
        (* M59: the splitter only admits recognised ledger variants; typed
           internal refusal instead of [assert false]. *)
        refuse
          (error ~code:"KARD-E2019" ~span:(span_of_line sp.script_line)
             (Printf.sprintf "internal: script variant `%s` split without a \
                              ledger variant definition" sp.script_variant))
  in
  let arg_value =
    { shape = Ledger (L.Record L.script_context.L.record_name);
      leaf = None;
      from_ref = false }
  in
  let script_value =
    { shape = Variant script_def; leaf = None; from_ref = false }
  in
  let narrowing_value (n : arg_narrowing) =
    ( n.bound,
      { shape = User (n.record, n.subject); leaf = None; from_ref = false } )
  in
  (sp.arg_name, arg_value)
  :: (sp.script_bind, script_value)
  :: List.map narrowing_value sp.arg_narrowings

(* Step one field into [v]. Sums and Maybes refuse with the narrowing that
   would prove them, which is the operation the surface offers instead.
   Returns the message rather than a located error: the caller knows the
   span, this function knows the shape. *)
let value_of_ledger_field (field : L.field) : value =
  match field.L.ty with
  | L.Record _ ->
      { shape = Ledger field.L.ty; leaf = None; from_ref = true }
  | L.Element e when e = L.CurrencySymbol ->
      { shape = Ledger field.L.ty; leaf = Some Leaf_policy; from_ref = false }
  | _ ->
      { shape = Ledger field.L.ty; leaf = None; from_ref = false }

let step_value ~(so_far : string) (v : value) (f : string) :
    (value, string) result =
  if v.from_ref then
    match L.field_of ref_record_def f with
    | Some field ->
        Ok
          { shape = Ledger field.L.ty;
            leaf =
              (match as_element field.L.ty with
               | Some _ -> Some (Leaf_ref field)
               | None -> None);
            from_ref = false }
    | None ->
        Error
          (Printf.sprintf "`%s` has no field `%s`; it is a %s" so_far f
             ref_record_name)
  else
    match v.shape with
    | Variant def -> (
        match
          List.find_opt
            (fun (field : L.field) -> String.equal field.L.name f)
            def.L.variant_fields
        with
        | Some field -> Ok (value_of_ledger_field field)
        | None ->
            Error
              (Printf.sprintf "`%s` is a %s; it has no field `%s`" so_far
                 def.L.variant_name f))
    | User (record, subject) -> (
        match List.find_opt (fun (rf : rfield) -> String.equal rf.name f)
            record.fields
        with
        | Some rf ->
            let leaf =
              match subject with
              | `Datum -> Leaf_datum (record, rf)
              | `Redeemer -> Leaf_redeemer (record, rf)
            in
            Ok
              { shape = Ledger (L.Element rf.element);
                leaf = Some leaf;
                from_ref = false }
        | None ->
            Error
              (Printf.sprintf "`%s` is a %s; it has no field `%s`" so_far
                 record.record_name f))
    | Ledger (L.Record name) -> (
        match L.record name with
        | Some def -> (
            match L.field_of def f with
            | Some field ->
                Ok
                  { shape = Ledger field.L.ty;
                    leaf = None;
                    from_ref = false }
            | None ->
                Error
                  (Printf.sprintf "`%s` is a %s; it has no field `%s`" so_far
                     name f))
        | None ->
            (* M59: a [Ledger (Record _)] shape is only built from an
               existing record definition; report the internal-invariant
               refutation through the located error channel (rendered by
               [walk] at the projection span) instead of [assert false]. *)
            Error
              (Printf.sprintf
                 "internal: record shape `%s` has no record definition; \
                  this is a compiler bug" name))
    | Ledger (L.Sum name) ->
        Error
          (Printf.sprintf
             "`%s` is the sum %s; narrow it (`s: <Variant> $ %s`) rather \
              than project a field" so_far name so_far)
    | Ledger (L.Maybe_of _) ->
        Error
          (Printf.sprintf
             "`%s` is a Maybe; narrow it (`d: <Record> $ %s`) rather than \
              project it" so_far so_far)
    | Ledger (L.Element e) ->
        Error
          (Printf.sprintf "`%s` is a %s; it has no field `%s`" so_far
             (L.element_name e) f)
    | Ledger (L.List_of (L.Record record_name)) -> (
        (* Aligned list projection: `tx.outputs.address` / `tx.outputs.value`
           keep a List_of of the element field's type, matching the array
           language's output-axis shape. *)
        match L.record record_name with
        | Some def -> (
            match L.field_of def f with
            | Some field ->
                Ok
                  { shape = Ledger (L.List_of field.L.ty);
                    leaf = None;
                    from_ref = false }
            | None ->
                Error
                  (Printf.sprintf
                     "`%s` is a list of %s; it has no element field `%s`" so_far
                     record_name f))
        | None ->
            (* M59: same invariant as the [Record] arm above — a
               [List_of (Record _)] shape is only built from an existing
               record definition; located typed error instead of
               [assert false]. *)
            Error
              (Printf.sprintf
                 "internal: list-of-record shape `%s` has no record \
                  definition; this is a compiler bug" record_name))
    | Ledger (L.List_of _) ->
        Error (Printf.sprintf "`%s` is a list; it has no field `%s`" so_far f)

(* Resolve a projection path. A root that is neither the argument nor a
   name bound by a cast is a body binding or a typo: both are named. *)
let resolve_path env (path : string list) (span : S.span) :
    (value, Typed.error) result =
  match path with
  | [] -> Error (error ~code:"KARD-E2613" ~span "an empty path")
  | root :: rest -> (
      match List.assoc_opt root env with
      | None ->
          Error
            (error ~code:"KARD-E2612" ~span
               (Printf.sprintf
                  "`%s` is not in scope; a path starts at the argument or at \
                   a name bound by a cast" root))
      | Some v ->
          let rec walk rest v acc =
            match rest with
            | [] -> Ok v
            | f :: more -> (
                let so_far = String.concat "." (List.rev (f :: acc)) in
                match step_value ~so_far v f with
                | Error message ->
                    Error (error ~code:"KARD-E2613" ~span message)
                | Ok v' -> walk more v' (f :: acc))
          in
          walk rest v [ root ])

(* {1 Checking the body} *)

(* Every name and projection the body uses, resolved. Bindings enter scope
   in statement order -- the same order the casts live by -- and a binding
   that shadows the argument or a cast name is reported at the binding, not
   silently rebound. *)
let rec check_expr env bindings (e : S.expr S.located) : unit =
  match e.S.node with
  | S.Name name -> (
      match List.assoc_opt name bindings with
      | Some _ -> ()
      | None ->
          if List.mem_assoc name env then ()
          else
            refuse
              (error ~code:"KARD-E2612" ~span:e.S.span
                 (Printf.sprintf
                    "unresolved name `%s`; an unresolved name is an error, \
                     never a literal" name)))
  | S.Projection path -> (
      (* A path rooted at a binding would hide where the value comes from
         behind a name; the path is written from its root instead. *)
      match path with
      | root :: _ when List.mem_assoc root bindings ->
          refuse
            (error ~code:"KARD-E2613" ~span:e.S.span
               (Printf.sprintf
                  "`%s` is a binding, not a root; write the whole path from \
                   the argument" root))
      | _ -> (
          match resolve_path env path e.S.span with
          | Ok _ -> ()
          | Error err -> refuse err))
  | S.String_literal _ | S.Integer_literal _ -> ()
  | S.Array_literal values -> List.iter (check_expr env bindings) values
  | S.Int_each v | S.Credential_each v | S.Lovelace_of v | S.Sha256_of v
  | S.Reduction (_, v) | S.Scan v ->
      check_expr env bindings v
  | S.Generic_each (_, values) -> List.iter (check_expr env bindings) values
  | S.Alignment a ->
      check_expr env bindings a.S.left;
      check_expr env bindings a.S.right;
      check_expr env bindings a.S.on;
      check_expr env bindings a.S.missing
  | S.Membership (l, r) | S.Equality_each (l, r) | S.Mask_where (l, r)
  | S.Greater_equal (l, r) | S.Greater_than (l, r)
  | S.Mul (l, r) | S.Div (l, r) | S.Mod (l, r)
  | S.Boolean_and (l, r) | S.Boolean_or (l, r) ->
      check_expr env bindings l;
      check_expr env bindings r
  | S.Value_view _ -> ()
      (* A checked value view names no datum./redeemer. projection and binds
         nothing; its identity arguments are literals checked at typing. *)
  | S.Lookup (source, key, default) ->
      check_expr env bindings source;
      check_expr env bindings key;
      Option.iter (check_expr env bindings) default

let check_body (env : (string * value) list) (program : S.program) : unit =
  let bindings = ref [] in
  List.iter
    (fun (statement : S.statement S.located) ->
      match statement.S.node with
      | S.Binding binding ->
          let name = binding.S.name.S.node in
          if List.mem_assoc name !bindings || List.mem_assoc name env then
            refuse
              (error ~code:"KARD-E2611" ~span:binding.S.name.S.span
                 (Printf.sprintf
                    "the binding `%s` shadows a name that is already in \
                     scope; shadowing is reported, not silently rebound" name))
          else bindings := (name, binding.S.value) :: !bindings;
          check_expr env !bindings binding.S.value
      | S.Require require ->
          check_expr env !bindings require.S.predicate
      | S.Purpose _ | S.Params _ | S.Require_always_accept _ ->
          (* the enrolled policy states no predicate, so the narrowing checker
             has nothing to check for it; whether it may sit inside a narrowed
             program is the canonical route's decision, not this walk's *)
          ())
    program

(* {1 Recognising the legs} *)

(* Follow [Name] bindings to the expression they stand for, bounded by the
   binding count so a cycle cannot loop the recogniser. *)
(* M41: resolve and conjuncts are the shared Leg_recogniser skeleton. *)
let resolve bindings fuel (e : S.expr S.located) : S.expr S.located option =
  Leg_recogniser.resolve ~bindings ~fuel e

let conjuncts bindings fuel (e : S.expr S.located) :
    S.expr S.located list option =
  Leg_recogniser.conjuncts ~bindings ~fuel e

(* The legs this route lowers, with the span each was written at. *)
type leg =
  | Literal_signer of string * S.span
  | Bound_signer of leaf * S.span
  | Literal_validity of int * S.span
  | Bound_validity of leaf * S.span

(** Post-check lowerer refusal (after parse/typecheck). *)
let refuse_lowering (e : Typed.error) =
  refuse ~origin:Cabol_backend.Diagnostic.Lowering e

(** Located lowering refusal: [native_span] for [compile_located]; [e.span] and
    [legacy_invalid_argument] keep the public [compile_auto] pin. *)
let refuse_lowering_legacy ~(native_span : S.span) ~(legacy_span : S.span)
    (e : Typed.error) =
  refuse_legacy ~origin:Cabol_backend.Diagnostic.Lowering ~native_span ~legacy_span
    { e with Typed.span = legacy_span }

let unrecognised (e : S.expr S.located) =
  refuse_lowering
    (error ~code:"KARD-E2615" ~span:e.S.span
       "this route lowers signer membership over the signatories path and \
        validity bounds over the lower-bound path, with literals or narrowed \
        names as operands; the conjunct is not one of them")

(* Which element kinds the backend can bind, and as what. *)
let datum_element_of (e : L.element) : F.datum_element option =
  match e with
  | L.Bytes | L.PubKeyHash | L.CurrencySymbol -> Some F.Datum_bytes
  | L.Integer | L.PosixTime | L.Lovelace -> Some F.Datum_int
  | L.Data | L.Address | L.Value -> None

let leaf_kind = function
  | Leaf_datum (_, f) | Leaf_redeemer (_, f) ->
      Option.map
        (function F.Datum_bytes -> `Bytes | F.Datum_int -> `Int)
        (datum_element_of f.element)
  | Leaf_policy -> Some `Bytes
  | Leaf_ref field -> (
      match as_element field.L.ty with
      | Some e ->
          Option.map
            (function F.Datum_bytes -> `Bytes | F.Datum_int -> `Int)
            (datum_element_of e)
      | None -> None)

let leaf_describe = function
  | Leaf_datum (_, f) | Leaf_redeemer (_, f) ->
      Printf.sprintf "`%s` (%s)" f.name (L.element_name f.element)
  | Leaf_policy -> "the policy (a CurrencySymbol)"
  | Leaf_ref field ->
      Printf.sprintf "`%s` (%s)" field.L.name (L.string_of_ty field.L.ty)

let kind_name = function
  | `Bytes -> "a byte-string value (a key hash)"
  | `Int -> "an integer value (a time or a quantity)"

(* The canonical leg paths, spelled from the ledger's own field names with
   the argument as root: the signatories list and the interval's lower
   bound. *)
let canonical_paths (sp : split) : string list * string list =
  let tx_name = tx_field.L.name in
  let signatories_name =
    match signatories_field with
    | Some f -> f.L.name
    | None -> invalid_arg "karda narrowing: no signatories field"
  in
  let validity_name =
    match validity_field with
    | Some f -> f.L.name
    | None -> invalid_arg "karda narrowing: no validity field"
  in
  ( [ sp.arg_name; tx_name; signatories_name ],
    [ sp.arg_name; tx_name; validity_name; from_field.L.name ] )

let string_of_path = String.concat "`"

let recognise_legs (sp : split) (env : (string * value) list)
    (program : S.program) : leg list =
  let bindings =
    List.filter_map
      (fun (statement : S.statement S.located) ->
        match statement.S.node with
        | S.Binding binding -> Some (binding.S.name.S.node, binding.S.value)
        | S.Purpose _ | S.Params _ | S.Require _
        | S.Require_always_accept _ -> None)
      program
  in
  let fuel = List.length bindings + 1 in
  (* M41: the terminal-require shape and its wording are shared. *)
  let predicate =
    Leg_recogniser.terminal_require ~refuse:refuse_lowering
      ~code:"KARD-E2615" ~empty_program_span:(point sp.first_line 1)
      program
  in
  let signatories_path, validity_from_path = canonical_paths sp in
  (* An operand of a leg: a narrowed leaf of the wanted kind, or a located
     refusal that names what the operand turned out to be. *)
  let leaf_operand kind (e : S.expr S.located) : leaf =
    (* [resolve] answers [None] for a name that is not a body binding -- a
       cast name lives in [env], not here. Look at the expression then. *)
    let seen =
      match resolve bindings fuel e with
      | Some seen -> seen
      | None -> e
    in
    match seen.S.node with
    | S.Name name -> (
        match List.assoc_opt name env with
        | Some { leaf = Some leaf; _ } -> (
            match leaf_kind leaf with
            | Some kind' when kind' = kind -> leaf
            | _ ->
                refuse_lowering
                  (error ~code:"KARD-E2614" ~span:e.S.span
                     (Printf.sprintf
                        "the operand is %s, which this leg cannot read; the \
                         leg reads %s" (leaf_describe leaf) (kind_name kind))))
        | Some { leaf = None; shape; _ } ->
            refuse_lowering
              (error ~code:"KARD-E2614" ~span:e.S.span
                 (Printf.sprintf
                    "the operand is a %s; this route cannot bind it as %s"
                    (string_of_shape shape) (kind_name kind)))
        | None ->
            refuse_lowering
              (error ~code:"KARD-E2614" ~span:e.S.span
                 (Printf.sprintf
                    "`%s` is an intermediate binding; a leg operand is a \
                     literal or a path from a cast" name)))
    | S.Projection path -> (
        match resolve_path env path e.S.span with
        | Error err -> refuse_lowering err
        | Ok { leaf = Some leaf; _ } -> (
            match leaf_kind leaf with
            | Some kind' when kind' = kind -> leaf
            | _ ->
                refuse_lowering
                  (error ~code:"KARD-E2614" ~span:e.S.span
                     (Printf.sprintf
                        "the operand is %s, which this leg cannot read; the \
                         leg reads %s" (leaf_describe leaf) (kind_name kind))))
        | Ok { shape; _ } ->
            refuse_lowering
              (error ~code:"KARD-E2614" ~span:e.S.span
                 (Printf.sprintf
                    "the path `%s` is a %s; only a cast opens a value this \
                     leg can read" (string_of_path path)
                    (string_of_shape shape))))
    | _ -> unrecognised e
  in
  let is_canonical (e : S.expr S.located) canonical =
    match resolve bindings fuel e with
    | Some { S.node = S.Projection p; _ } -> List.equal String.equal p canonical
    | _ -> false
  in
  let legs =
    match conjuncts bindings fuel predicate with
    | None -> unrecognised predicate
    | Some parts ->
        List.map
          (fun (whole : S.expr S.located) ->
            match whole.S.node with
            | S.Membership (needle, haystack) ->
                if not (is_canonical haystack signatories_path) then
                  (match resolve bindings fuel haystack with
                   | Some { S.node = S.Projection p; _ } ->
                       refuse_lowering
                         (error ~code:"KARD-E2614" ~span:haystack.S.span
                            (Printf.sprintf
                               "membership is lowered over `%s`, the \
                                signatories path; `%s` is a different path"
                               (string_of_path signatories_path)
                               (string_of_path p)))
                   | _ -> unrecognised haystack)
                else
                  (match resolve bindings fuel needle with
                   | Some { S.node = S.String_literal key; _ } ->
                       Literal_signer (key, whole.S.span)
                   | _ ->
                       Bound_signer (leaf_operand `Bytes needle, whole.S.span))
            | S.Greater_equal (left, right) ->
                if not (is_canonical left validity_from_path) then
                  (match resolve bindings fuel left with
                   | Some { S.node = S.Projection p; _ } ->
                       refuse_lowering
                         (error ~code:"KARD-E2614" ~span:left.S.span
                            (Printf.sprintf
                               "the validity bound is lowered over `%s`, the \
                                interval's lower bound; `%s` is a different \
                                path" (string_of_path validity_from_path)
                               (string_of_path p)))
                   | _ -> unrecognised left)
                else
                  (match resolve bindings fuel right with
                   | Some { S.node = S.Integer_literal n; _ } when Z.fits_int n ->
                       Literal_validity (Z.to_int n, whole.S.span)
                   | Some { S.node = S.Integer_literal _; _ } ->
                       refuse_lowering
                         (error ~code:"KARD-E2615" ~span:right.S.span
                            "the validity bound is outside the host integer \
                             domain")
                   | _ ->
                       Bound_validity (leaf_operand `Int right, whole.S.span))
            | _ -> unrecognised whole)
          parts
  in
  (* M41: the at-most-one-validity refusal is shared; the spans come from
     the legs this route matched. *)
  let validity_spans =
    List.filter_map
      (function
        | Literal_validity (_, span) | Bound_validity (_, span) -> Some span
        | _ -> None)
      legs
  in
  Leg_recogniser.at_most_one_validity ~refuse_legacy:refuse_lowering_legacy
    ~code:"KARD-E2615" ~validity_spans;
  legs

(* {1 Lowering} *)

(* The variant spellings this route maps onto the backend's guards and the
   kernel's purposes. The names are Ledger_v3's variant names; the mapping
   is the whole job -- nothing here redefines a shape. *)
let guard_of_variant name =
  match name with
  | "Minting" -> Some F.Guard_minting
  | "Spending" -> Some F.Guard_spending
  | "Rewarding" -> Some F.Guard_rewarding
  | "Certifying" -> Some F.Guard_certifying
  | "Voting" -> Some F.Guard_voting
  | "Proposing" -> Some F.Guard_proposing
  | _ -> None

let kernel_purpose_of_variant name =
  match guard_of_variant name with
  | Some F.Guard_minting -> Some Cabol_kernel.Script_context.Minting
  | Some F.Guard_spending -> Some Cabol_kernel.Script_context.Spending
  | Some F.Guard_rewarding -> Some Cabol_kernel.Script_context.Rewarding
  | Some F.Guard_certifying -> Some Cabol_kernel.Script_context.Certifying
  | Some F.Guard_voting -> Some Cabol_kernel.Script_context.Voting
  | Some F.Guard_proposing -> Some Cabol_kernel.Script_context.Proposing
  | None -> None

let backend_target = function
  | Decl_v1 -> Backend_config.Cardano_uplc_v1
  | Decl_v2 -> Backend_config.Cardano_uplc_v2
  | Decl_v3 -> Backend_config.Cardano_uplc_v3

let loc_of_span path (span : S.span) : Cabol_common.Ast.loc =
  {
    Cabol_common.Ast.filename = path;
    line_start = span.S.start_pos.S.line;
    line_end = span.S.end_pos.S.line;
    col_start = span.S.start_pos.S.column;
    col_end = span.S.end_pos.S.column;
  }

let field_index (record : record_decl) (name : string) : int =
  let rec loop i = function
    | [] ->
        (* Unreachable when the invariants hold: the field was declared and
           checked before lowering. Raise instead of silently reading
           field 0 (DEF-J-03). *)
        invalid_arg
          (Printf.sprintf
             "karda narrowing: field %S is not declared on the record \
              (internal invariant broken)"
             name)
    | f :: rest -> if String.equal f.name name then i else loop (i + 1) rest
  in
  loop 0 record.fields

type record_constr_schema = {
  constr_tag : int;
  constr_arity : int;
  constr_elements : L.element list;
}

(** Ordinary declared records use the Plutus Data product encoding. The
    declaration fixes the complete schema: tag 0, exactly one field per
    declaration entry, and the ordered element decoders. Keep this derivation
    next to field indexing so the shape guard and projections cannot acquire
    separate schema rules. *)
let record_constr_schema (record : record_decl) =
  { constr_tag = 0;
    constr_arity = List.length record.fields;
    constr_elements =
      List.map (fun (field : rfield) -> field.element) record.fields }

(** Shared live-list ceiling used by the canonical Karda routes. Membership
    checks validate the complete list before searching it, so a matching key
    near either end cannot hide a ninth signer. *)

let line_indent_of indents line =
  match List.assoc_opt line indents with
  | Some n -> n
  | None -> 0

(** Project a raised [Controlled] refusal back to the legacy [Typed.error]
    the public split contract returns. The legacy coordinate is the
    [legacy_span] the refusal carries (the public/legacy projection pinned by
    the legacy CLI text); only refusals without one fall back to the native
    span. The surface handler adds the compiling file. *)
let typed_of_controlled (r : Structured_refuse.t) : Typed.error =
  let pos (p : Structured_refuse.position) : S.position =
    { S.line = p.Structured_refuse.line; S.column = p.Structured_refuse.column
    }
  in
  let span =
    match r.Structured_refuse.legacy_span with
    | Some legacy -> legacy
    | None -> r.Structured_refuse.span
  in
  { Typed.code = r.Structured_refuse.code;
    span =
      { S.start_pos = pos span.start_pos; S.end_pos = pos span.end_pos };
    message = r.Structured_refuse.message }

let split (src : string) : (split option, Typed.error) result =
  try
    match split_private src with
    | Private_ok { split; _ } -> Ok split
    | Private_err (e, _) -> Error e
  with Structured_refuse.Controlled r -> Error (typed_of_controlled r)

(** Private [Surface.compile_located] path: header errors raise [Controlled]
    with Parser origin and optional native span. Public {!Narrowing.split}
    projects the legacy [Typed.error] only. Prefer same-scan malformed-record
    sidecar E2602 over later public E2604. *)
let split_structured (src : string) : located_split option =
  match split_private ~prefer_malformed_record:true src with
  | Private_ok { split = None; _ } -> None
  | Private_ok
      { split = Some split; line_indents; plutus_span; script_constr_span } ->
      Some
        {
          split;
          line_indent = line_indent_of line_indents;
          plutus_span;
          script_constr_span;
        }
  | Private_err (e, native) ->
      let native_span = Option.value native ~default:e.Typed.span in
      raise
        (Structured_refuse.Controlled
           (of_typed_enriched ~origin:Cabol_backend.Diagnostic.Parser
              ~native_span e))
  | exception Structured_refuse.Controlled r ->
      raise (Structured_refuse.Controlled r)

let _header_span (sp : split) : Structured_refuse.span =
  Structured_refuse.span_of_line ~line:sp.first_line ~text:""

let compile_unwrapped_with ?requested_optimization ~path ?script_constr_span ?output_file
    ~(line_indent : int -> int) ~(program : S.program) (sp : split) :
    Compile.compile_outcome =
  let fail_at (span : S.span) e =
    let legacy = "karda narrowing: " ^ F.error_message e in
    raise
      (Structured_refuse.Controlled
         (Structured_refuse.make ~code:(F.error_code e) ~span:(sr_span span)
            ~message:(F.error_message e)
            ~origin:Cabol_backend.Diagnostic.Lowering
            ~legacy_invalid_argument:legacy ()))
  in
  let get_at (span : S.span) = function
    | Ok value -> value
    | Error e -> fail_at span e
  in
  let get = get_at (span_of_line sp.first_line) in
  let env = env_of sp in
  check_body env program;
  let legs = recognise_legs sp env program in
  let guard =
    match guard_of_variant sp.script_variant with
    | Some g -> g
    | None ->
        refuse
          (error ~code:"KARD-E2608" ~span:(span_of_line sp.script_line)
             (Printf.sprintf "`%s` is not a ledger variant" sp.script_variant))
  in
  let kernel_purpose =
    match kernel_purpose_of_variant sp.script_variant with
    | Some p -> p
    | None ->
        (* M59: the guard arm above refuses unknown variants; reaching
           here means the variant table lost an entry — typed internal
           refusal instead of [assert false]. *)
        refuse_lowering
          (error ~code:"KARD-E2019" ~span:(span_of_line sp.script_line)
             (Printf.sprintf
                "internal: script variant `%s` recognised without a kernel \
                 purpose" sp.script_variant))
  in
  let require_line =
    match
      List.find_opt
        (fun (statement : S.statement S.located) ->
          match statement.S.node with
          | S.Require _ -> true
          | _ -> false)
        program
    with
    | Some statement -> statement.S.span.S.start_pos.S.line
    | None -> sp.first_line
  in
  let field_public_span (f : rfield) =
    token_span ~line:f.line ~column:f.column f.name
  in
  let field_native_span (f : rfield) =
    token_span ~line:f.line
      ~column:(f.column + line_indent f.line) f.name
  in
  let site name loc : F.site = { F.stable_name = name; loc } in
  let span_site name (span : S.span) : F.site =
    site name (loc_of_span path span)
  in
  let field_site what (f : rfield) : F.site =
    (* Fragment sites keep public/base columns; [get_at] failures use native. *)
    let span = field_public_span f in
    site (Printf.sprintf "narrow-%s-%s" what f.name)
      {
        Cabol_common.Ast.filename = path;
        line_start = span.S.start_pos.S.line;
        line_end = span.S.end_pos.S.line;
        col_start = span.S.start_pos.S.column;
        col_end = span.S.end_pos.S.column;
      }
  in
  let scope = get (F.scope "karda-narrowing") in
  let success =
    get_at (point require_line 1)
      (F.unit_success ~scope
         ~site:(span_site "narrow-accept" (point require_line 1)))
  in
  (* Every datum cast addresses the same inline Spending datum. Equal runtime
     schemas are aliases and need one guard. Incompatible schemas are a source
     contradiction, so reject the later cast instead of emitting a residual
     whose nested guards can never all succeed. *)
  let datum_schema =
    let rec collect seen = function
      | [] -> seen
      | (narrowing : arg_narrowing) :: rest -> (
          match narrowing.subject with
          | `Redeemer -> collect seen rest
          | `Datum ->
              let schema = record_constr_schema narrowing.record in
              match seen with
              | None -> collect (Some (schema, narrowing.record.line)) rest
              | Some (expected, _) when expected = schema -> collect seen rest
              | Some (expected, _) ->
                  refuse_lowering
                    (error ~code:"KARD-E2615"
                       ~span:(span_of_line narrowing.line)
                       (Printf.sprintf
                          "the datum was already narrowed as Constr %d with %d \
                           fields; `%s` declares Constr %d with %d fields; the \
                           tag, arity, and ordered element types must agree"
                          expected.constr_tag expected.constr_arity
                          narrowing.record.record_name schema.constr_tag
                          schema.constr_arity)))
    in
    collect None sp.arg_narrowings
  in
  (* The leaves the legs read, in first-use order. Each becomes exactly one
     binding; the binder names are computable before the calls that reserve
     them, which the legs need -- the name and the reservation agree by
     construction, from the same scope, site and index. *)
  let used_leaves =
    List.rev
      (List.fold_left
         (fun acc leg ->
           let leaf =
             match leg with
             | Literal_signer _ | Literal_validity _ -> None
             | Bound_signer (leaf, _) | Bound_validity (leaf, _) -> Some leaf
           in
           match leaf with
           | None -> acc
           | Some leaf ->
               if List.mem leaf acc then acc else leaf :: acc)
         [] legs)
  in
  let site_of_leaf = function
    | Leaf_datum (_, f) -> field_site "datum" f
    | Leaf_redeemer (_, f) -> field_site "redeemer" f
    | Leaf_policy ->
        span_site "narrow-policy" (span_of_line sp.script_line)
    | Leaf_ref _ ->
        span_site "narrow-ref" (span_of_line sp.script_line)
  in
  let binder_of_leaf leaf =
    match leaf with
    | Leaf_datum (record, f) ->
        F.datum_field_binder ~scope ~site:(site_of_leaf leaf)
          ~index:(field_index record f.name)
    | Leaf_redeemer (record, f) ->
        F.redeemer_field_binder ~scope ~site:(site_of_leaf leaf)
          ~index:(field_index record f.name)
    | Leaf_policy -> F.minting_policy_binder ~scope ~site:(site_of_leaf leaf)
    | Leaf_ref field ->
        F.spending_ref_binder ~scope ~site:(site_of_leaf leaf)
          ~index:field.L.index
  in
  (* Innermost first: the validity bound runs innermost, literal signers wrap
     it, narrowed-name legs wrap those -- the composition order the previous
     round established. *)
  let validity =
    match
      List.filter
        (function Literal_validity _ | Bound_validity _ -> true | _ -> false)
        legs
    with
    | [ Literal_validity (deadline, span) ] ->
        get_at span
          (F.validity_starts_at_or_after ~scope ~context_var:"ctx" ~deadline
             ~site:(span_site "narrow-validity" span)
             ~reject:"karda: the validity lower bound is before the deadline"
             ~success)
    | [ Bound_validity (leaf, span) ] ->
        get_at span
          (F.validity_starts_at_or_after_bound ~scope ~context_var:"ctx"
             ~deadline_var:(binder_of_leaf leaf)
             ~site:(span_site "narrow-validity" span)
             ~reject:"karda: the validity lower bound is before the deadline"
             ~success)
    | _ -> success
  in
  let after_literals =
    List.fold_left
      (fun acc (key, span) ->
        get_at span
          (E.signer_present ~bounds:E.bounds
             ~overflow_site:(span_site "narrow-signers-literal-overflow" span)
             ~overflow_reject:"tx.signatories length exceeds the enrolled bound" ~scope ~context_var:"ctx"
             ~pkh:(Bytes.of_string key)
             ~site:(span_site "narrow-signer-literal" span)
             ~reject:"karda: the required signer is absent" ~success:acc))
      validity
      (List.filter_map
         (function Literal_signer (key, span) -> Some (key, span) | _ -> None)
         legs)
  in
  let after_bound =
    List.fold_left
      (fun acc (leaf, span) ->
        get_at span
          (E.signer_present_bound ~bounds:E.bounds
             ~overflow_site:(span_site "narrow-signers-max8" span)
             ~overflow_reject:
               "karda: tx.signatories length exceeds the checked bound"
             ~scope ~context_var:"ctx"
             ~pkh_var:(binder_of_leaf leaf)
             ~site:(span_site "narrow-signer-bound" span)
             ~reject:"karda: the named key did not sign" ~success:acc))
      after_literals
      (List.filter_map
         (function
           | Bound_signer (leaf, span) -> Some (leaf, span)
           | _ -> None)
         legs)
  in
  (* The leaves in source order: the argument narrowings in the order they
     were written, declaration order within each record, then the script's
     own bindings (the policy, the reference fields). The composition reads
     the way the source narrows. *)
  let narrowing_leaves (n : arg_narrowing) =
    List.filter
      (fun leaf ->
        match (leaf, n.subject) with
        | Leaf_datum (r, _), `Datum -> r == n.record
        | Leaf_redeemer (r, _), `Redeemer -> r == n.record
        | _ -> false)
      used_leaves
    |> List.sort (fun a b ->
           (* Declaration order within the record. *)
           let index = function
             | Leaf_datum (r, f) | Leaf_redeemer (r, f) ->
                 field_index r f.name
             | _ -> 0
           in
           compare (index a) (index b))
  in
  let script_leaves =
    List.filter
      (function Leaf_policy | Leaf_ref _ -> true | _ -> false)
      used_leaves
  in
  let ordered_leaves =
    List.concat_map narrowing_leaves sp.arg_narrowings @ script_leaves
  in
  let field_span = field_native_span in
  let wrap_leaf leaf inner =

    match leaf with
    | Leaf_datum (record, f) ->
        get_at (field_span f)
          (F.with_datum_field ~scope ~context_var:"ctx"
             ~index:(field_index record f.name)
             ~element:
               (match datum_element_of f.element with
                | Some e -> e
                | None ->
                    (* M59: the recogniser only produces datum leaves with
                       datum elements; typed internal refusal instead of
                       [assert false]. *)
                    refuse_lowering
                      (error ~code:"KARD-E2019" ~span:(field_span f)
                         (Printf.sprintf
                            "internal: datum field `%s` narrowed without a \
                             datum element" f.name)))
             ~site:(site_of_leaf leaf)
             ~reject:
               (Printf.sprintf "karda: datum field `%s` is unreadable" f.name)
             ~body:(fun _ -> Ok inner))
    | Leaf_redeemer (record, f) ->
        get_at (field_span f)
          (F.with_redeemer_field ~purpose:guard ~scope ~context_var:"ctx"
             ~index:(field_index record f.name)
             ~element:
               (match datum_element_of f.element with
                | Some e -> e
                | None ->
                    (* M59: same invariant as the datum leaf above; typed
                       internal refusal instead of [assert false]. *)
                    refuse_lowering
                      (error ~code:"KARD-E2019" ~span:(field_span f)
                         (Printf.sprintf
                            "internal: redeemer field `%s` narrowed without \
                             a datum element" f.name)))
             ~site:(site_of_leaf leaf)
             ~reject:
               (Printf.sprintf "karda: redeemer field `%s` is unreadable" f.name)
             ~body:(fun _ -> Ok inner))
    | Leaf_policy ->
        let purpose_span =
          Option.value script_constr_span ~default:(span_of_line sp.script_line)
        in
        get_at purpose_span
          (F.with_minting_policy ~scope ~context_var:"ctx"
             ~site:(site_of_leaf leaf)
             ~reject:"karda: the policy id is unreadable"
             ~body:(fun _ -> Ok inner))
    | Leaf_ref field ->
        let purpose_span =
          Option.value script_constr_span ~default:(span_of_line sp.script_line)
        in
        get_at purpose_span
          (F.with_spending_ref_field ~scope ~context_var:"ctx"
             ~index:field.L.index
             ~element:
               (match as_element field.L.ty with
                | Some e -> (
                    match datum_element_of e with
                    | Some de -> de
                    | None ->
                        (* M59: reference leaves carry datum-backed types;
                           typed internal refusal instead of
                           [assert false]. *)
                        refuse_lowering
                          (error ~code:"KARD-E2019" ~span:purpose_span
                             (Printf.sprintf
                                "internal: output reference field `%s` \
                                 element is not a datum element" field.L.name)))
                | None ->
                    (* M59: same invariant — reference leaves are only
                       built over element-typed ledger fields; typed
                       internal refusal instead of [assert false]. *)
                    refuse_lowering
                      (error ~code:"KARD-E2019" ~span:purpose_span
                         (Printf.sprintf
                            "internal: output reference field `%s` has no \
                             element type" field.L.name)))
             ~site:(site_of_leaf leaf)
             ~reject:
               (Printf.sprintf
                  "karda: output reference field `%s` is unreadable"
                  field.L.name)
             ~body:(fun _ -> Ok inner))
  in
  (* First = outermost: fold from the inside out over the ordered leaves. *)
  let bound_fragment =
    List.fold_left
      (fun inner leaf -> wrap_leaf leaf inner)
      after_bound
      (List.rev ordered_leaves)
  in
  (* A datum cast states a complete declared-record schema, not merely the
     positions the body happens to read. Validate its product tag and exact
     arity once, outside all datum-field projections. *)
  let shape_guarded_fragment =
    match datum_schema with
    | None -> bound_fragment
    | Some (schema, line) ->
        let span = span_of_line line in
        get_at span
          (F.guard_spending_datum_constr ~scope ~context_var:"ctx"
             ~constr_tag:schema.constr_tag ~constr_arity:schema.constr_arity
             ~site:(span_site "narrow-datum-schema" span)
             ~reject:
               "karda: datum constructor shape does not match its declaration"
             ~success:bound_fragment)
  in
  (* The script narrowing is the gate: outermost, because the outermost
     declared purpose is the program's. *)
  let fragment =
    let purpose_span =
      Option.value script_constr_span ~default:(span_of_line sp.script_line)
    in
    get_at purpose_span
      (F.declare_purpose ~purpose:guard ~scope ~context_var:"ctx"
         ~site:(span_site "narrow-purpose" purpose_span)
         ~reject:
           (Printf.sprintf
              "karda: the script does not run for the %s purpose"
              sp.script_variant)
         ~success:shape_guarded_fragment)
  in
  let cps_program =
    Cps_builder.program ~name:"karda-narrowing" ~params:[ "ctx" ]
      ~body:(F.term fragment) ()
  in
  (* Public compile stamps [output_file] onto fragment sites already carrying
     the real source path. [compile_auto] / [compile_located] omit it and keep
     the established unmapped residual. Do not invent mappings after the fact. *)
  let source_map_locs =
    match output_file with
    | None -> None
    | Some output_file ->
        Some
          (get_at (span_of_line sp.first_line)
             (F.to_source_map_locs ~output_file fragment)
           |> fun locs -> {locs with use_locs = []; use_site_names = []})
  in
  let config =
    let c = Backend_config.default () in
    { c with
      Backend_config.target = backend_target sp.target;
      language_id = "karda";
      language_version = "0.0.0";
      pretty = true;
      emit_source_map = Option.is_some source_map_locs;
      residual_mode = Some Backend_artifacts.Residual
    }
  in
  let input : Backend_input.t =
    { program = cps_program;
      source_files = [ { path; content = None } ];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some kernel_purpose;
      source_map_locs
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

let compile_unwrapped ~path ?script_constr_span ?output_file ~line_indent ~program __p1 =
  compile_unwrapped_with ~path ?script_constr_span ?output_file ~line_indent ~program __p1

let compile_structured_with ?requested_optimization ~path ?script_constr_span ?output_file
    ~(line_indent : int -> int) (sp : split) :
    (Compile.compile_outcome, Structured_refuse.t) result =
  match S.parse sp.body with
  | Error parse_error ->
      (* The legacy CLI string names the compiling file, the way the
         canonical parse errors do (DEBT-DEFECTS-4 remainder). *)
      let legacy = S.string_of_parse_error ~path parse_error in
      Error
        (Structured_refuse.make ~code:"KARD-E2001"
           ~span:(sr_span parse_error.span)
           ~message:parse_error.message
           ~origin:Cabol_backend.Diagnostic.Parser
           ~legacy_invalid_argument:legacy ())
  | Ok program -> (
      try
        Ok
          (compile_unwrapped_with ?requested_optimization ~path ?script_constr_span ?output_file
             ~line_indent ~program sp)
      with
      | Structured_refuse.Controlled e -> Error e)

(** Located-only: attach Backend primary on BE-E011 using the raw plutus token. *)
let compile_structured ~path ?script_constr_span ?output_file ~line_indent __p1 =
  compile_structured_with ~path ?script_constr_span ?output_file ~line_indent __p1

let enrich_be_e011 ~path ~(plutus_span : S.span option)
    (outcome : Compile.compile_outcome) : Compile.compile_outcome =
  match (outcome.artifacts, outcome.diagnostics, plutus_span) with
  | None, [ d ], Some span
    when String.equal d.Cabol_backend.Diagnostic.code "BE-E011"
         && d.Cabol_backend.Diagnostic.primary = None ->
      let primary : Cabol_backend.Diagnostic.loc =
        {
          filename = path;
          line_start = span.S.start_pos.S.line;
          line_end = span.S.end_pos.S.line;
          col_start = span.S.start_pos.S.column;
          col_end = span.S.end_pos.S.column;
        }
      in
      {
        artifacts = None;
        diagnostics =
          [
            {
              d with
              Cabol_backend.Diagnostic.primary = Some primary;
              origin = Cabol_backend.Diagnostic.Backend;
            };
          ];
      }
  | _ -> outcome

let compile_with ?requested_optimization ~path (sp : split) : Compile.compile_outcome =
  match compile_structured_with ?requested_optimization ~path ~line_indent:(fun _ -> 0) sp with
  | Ok outcome -> outcome
  | Error e -> raise (Structured_refuse.Controlled e)

let compile ~path __p1 =
  compile_with ~path __p1

let compile_from_located_with ?requested_optimization ~path ?output_file (ls : located_split) :
    Compile.compile_outcome =
  match
    compile_structured_with ?requested_optimization ~path ?script_constr_span:ls.script_constr_span
      ?output_file ~line_indent:ls.line_indent ls.split
  with
  | Ok outcome -> outcome
  | Error e -> raise (Structured_refuse.Controlled e)

(** Path/type-check a program body in the environment of [sp], optionally
    extending the root environment with Constr field names so arm-local
    redeemer binders resolve. Returns a structural {!Typed.error} on refusal. *)
let compile_from_located ~path ?output_file __p1 =
  compile_from_located_with ~path ?output_file __p1

let typecheck_program ?(redeemer_fields = []) (sp : split)
    (program : S.program) : (unit, Typed.error) result =
  try
    let env =
      List.fold_left
        (fun env (f : constr_field) ->
          ( f.name,
            { shape = Ledger (L.Element f.element);
              leaf = None;
              from_ref = false } )
          :: env)
        (env_of sp) redeemer_fields
    in
    check_body env program;
    Ok ()
  with
  | Structured_refuse.Controlled r ->
      Error
        {
          Typed.code = r.code;
          span =
            {
              S.start_pos =
                {
                  S.line = r.span.start_pos.line;
                  column = r.span.start_pos.column;
                };
              end_pos =
                {
                  S.line = r.span.end_pos.line;
                  column = r.span.end_pos.column;
                };
            };
          message = r.message;
        }
