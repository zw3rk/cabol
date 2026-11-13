(* The script argument as a record: header parsing, checking, lowering.

   See script_argument.mli for the shape and the rules. The route is
   deliberately narrow: signer membership and validity bounds over the
   declared datum/redeemer fields, plus the literal forms of the same legs.
   Anything else a header source states is refused where it stands rather
   than half-lowered or silently routed elsewhere -- a source that declares
   its argument shape has said what it is, and falling back to an older
   route would answer a different question. *)

open Cabol_backend

module Structured_refuse = Typed_schema.Structured_refuse

module S = Syntax
module F = Residual_sc_fragment

(* {1 Located errors} *)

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
  (* Prefer raw line text (with leading indent) so native spans land on the
     keyword token, not column 1 of a trimmed buffer. Legacy refusals still
     pin 1:1 via [legacy_span]. *)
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

(* Stdlib [Result] ships no operators; the backend defines the same pair. *)
let ( let* ) = Result.bind

let ( >>= ) = Result.bind

(* {1 Header scanning} *)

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

(* A significant line for the header scanner: non-blank and not a whole-line
   comment. The body parser (Syntax.parse) has its own, equivalent rule. *)
let significant (line : string) : string option =
  let t = trim line in
  if t = "" then None
  else if
    t.[0] = '%'
    || (String.length t > 1 && t.[0] = '/' && t.[1] = '/')
  then None
  else Some t

(* The declaration keywords, and nothing else: these four name the script
   argument's record parts. A program line whose binding name happens to
   collide (`datum: [1; 2]` as an array binding) never compiled before --
   its value could not check -- so claiming them for declarations takes no
   working source away. *)
let is_declaration_keyword (s : string) =
  List.mem s [ "plutus"; "purpose"; "datum"; "redeemer" ]

(* A declaration line is `<keyword>: <value>` with nothing before the
   keyword. Returns the keyword, the value text, and the 1-based column the
   value starts at, so value errors point at the value. Trailing comments
   are stripped: header values contain no strings, so cutting at the first
   [%] or [//] cannot cut inside one. *)
let declaration_line (t : string) : (string * string * int) option =
  let colon =
    try Some (String.index t ':') with
    | Not_found -> None
  in
  match colon with
  | None -> None
  | Some c ->
      let keyword = trim (String.sub t 0 c) in
      if not (is_declaration_keyword keyword) then None
      else
        let rest = String.sub t (c + 1) (String.length t - c - 1) in
        let cut =
          let at_percent =
            try String.index rest '%' with
            | Not_found -> String.length rest
          in
          let at_slash =
            try String.index rest '/' with
            | Not_found -> String.length rest
          in
          min at_percent at_slash
        in
        let value = trim (String.sub rest 0 cut) in
        let leading =
          let rec skip i =
            if i < String.length rest && (rest.[i] = ' ' || rest.[i] = '\t')
            then skip (i + 1)
            else i
          in
          skip 0
        in
        Some (keyword, value, c + 2 + leading)

type target = Decl_v1 | Decl_v2 | Decl_v3
type purpose = Decl_spending | Decl_minting

type element =
  | Ele_payment_key_hash
  | Ele_posix_time
  | Ele_lovelace
  | Ele_integer
  | Ele_string

type field = {
  name : string;
  element : element;
  line : int;
  column : int;
}

type datum_decl = Datum_ignored | Datum_record of field list
type redeemer_decl = Redeemer_ignored | Redeemer_record of field list

type header = {
  target : target;
  purpose : purpose;
  datum : datum_decl;
  redeemer : redeemer_decl;
}

type split = {
  header : header;
  body : string;
  first_line : int;
}

let element_of_type_name (name : string) : element option =
  match name with
  | "PaymentKeyHash" -> Some Ele_payment_key_hash
  | "PosixTime" -> Some Ele_posix_time
  | "Lovelace" -> Some Ele_lovelace
  | "Integer" -> Some Ele_integer
  | "String" -> Some Ele_string
  | _ -> None

(** Legacy [Typed.error] keeps the historical point span; [native] is the
    half-open token for [compile_located] only. *)
type dual_err = Typed.error * S.span

(* Parse `[name: Type; name: Type]`. The field order is the record's field
   order and becomes the datum/redeemer index each field lowers to, which is
   the whole point of declaring the record in source. *)
let parse_field_list ~what ~line ~value_column (text : string) :
    (field list, dual_err) result =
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
      error ~code:"KARD-E2502" at
        ?len:(if i < n then Some 1 else None)
        (Printf.sprintf "expected `%c` in the %s record" c what)
  in
  let rec skip i = if i < n && is_blank text.[i] then skip (i + 1) else i in
  let rec ident i = if i < n && is_ident_char text.[i] then ident (i + 1) else i in
  let rec fields i acc =
    let i = skip i in
    if i < n && text.[i] = ']' then
      if acc = [] then
        error ~code:"KARD-E2502" (column i) ~len:1
          (Printf.sprintf
             "an empty %s record declares nothing; write `%s: _` to ignore it" what what)
      else Ok (i + 1, List.rev acc)
    else
      let name_start = i in
      let name_stop = ident name_start in
      if name_stop = name_start then
        error ~code:"KARD-E2502" (column name_start)
          ?len:(if name_start < n then Some 1 else None)
          (Printf.sprintf "expected a field name in the %s record" what)
      else
        let name = String.sub text name_start (name_stop - name_start) in
        if not (is_identifier name) then
          error ~code:"KARD-E2502" (column name_start)
            ~len:(name_stop - name_start)
            (Printf.sprintf "`%s` is not a valid field name" name)
        else
          let i = skip name_stop in
          if i >= n || text.[i] <> ':' then
            (* Legacy: point where `:` was expected. Native: field-name token. *)
            let legacy : Typed.error =
              {
                code = "KARD-E2502";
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
              error ~code:"KARD-E2502" (column type_start)
                ?len:(if type_start < n then Some 1 else None)
                (Printf.sprintf "expected a type after `%s:`" name)
            else
              let type_name = String.sub text type_start (type_stop - type_start) in
              (match element_of_type_name type_name with
               | None ->
                   error ~code:"KARD-E2502" (column type_start)
                     ~len:(type_stop - type_start)
                     (Printf.sprintf
                        "unknown type `%s`; expected PaymentKeyHash, PosixTime, \
                         Lovelace, Integer, or String"
                        type_name)
               | Some element ->
                   let field = { name; element; line; column = column name_start } in
                   let i = skip type_stop in
                   if i < n && text.[i] = ';' then fields (i + 1) (field :: acc)
                   else if i < n && text.[i] = ']' then Ok (i + 1, List.rev (field :: acc))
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
                     error ~code:"KARD-E2502" at
                       ?len:(if len > 0 then Some len else None)
                       (Printf.sprintf
                          "expected `;` or `]` after the type of `%s`" name))
  in
  let* after_open = expect_char 0 '[' in
  let* (stop, fields) = fields after_open [] in
  if skip stop <> n then
    let leftover = n - stop in
    error ~code:"KARD-E2502" (column stop)
      ?len:(if leftover > 0 then Some leftover else None)
      (Printf.sprintf "unexpected text after the %s record" what)
  else
    let duplicate =
      let names = List.map (fun (f : field) -> f.name) fields in
      List.find_opt
        (fun name -> List.length (List.filter (( = ) name) names) > 1)
        names
    in
    match duplicate with
    | Some name ->
        (* Legacy: opening-bracket point (base column 0). Native: second name. *)
        let second =
          match
            List.filter (fun (f : field) -> String.equal f.name name) fields
          with
          | _ :: f :: _ -> f
          | _ ->
              {
                name;
                element = Ele_integer;
                line;
                column = column 0;
              }
        in
        let legacy : Typed.error =
          {
            code = "KARD-E2502";
            span = point line (column 0);
            message =
              Printf.sprintf "duplicate field `%s` in the %s record" name what;
          }
        in
        Error
          ( legacy,
            token_span ~line ~column:second.column name )
    | None -> Ok fields

(* Parse a datum/redeemer value: [_] or a record. A bare type name is
   refused with a message saying why: this route reads argument fields by
   projection, and a bare value has no field to project. *)
let parse_argument_decl ~what ~line ~value_column (text : string) :
    ([ `Ignored | `Record of field list ], dual_err) result =
  if text = "_" then Ok `Ignored
  else if String.length text > 0 && text.[0] = '[' then
    match parse_field_list ~what ~line ~value_column text with
    | Ok fields -> Ok (`Record fields)
    | Error e -> Error e
  else
    let legacy =
      error ~code:"KARD-E2502" ~span:(point line value_column)
        (Printf.sprintf
           "write `%s: _` to ignore it, or `%s: [field: Type; ...]` to read its \
            fields; a bare value has no field to project"
           what what)
    in
    Error (legacy, token_span ~line ~column:value_column text)

let parse_target ~line ~column (text : string) : (target, Typed.error) result =
  match text with
  | "v3" -> Ok Decl_v3
  | "v2" -> Ok Decl_v2
  | "v1" -> Ok Decl_v1
  | _ ->
      Error
        (error ~code:"KARD-E2502" ~span:(point line column)
           (Printf.sprintf "unknown Plutus version `%s`; expected v1, v2, or v3" text))

let parse_purpose ~line ~column (text : string) : (purpose, Typed.error) result =
  match text with
  | "spending" -> Ok Decl_spending
  | "minting" -> Ok Decl_minting
  | _ ->
      Error
        (error ~code:"KARD-E2502" ~span:(point line column)
           (Printf.sprintf
              "unknown purpose `%s`; this route lowers spending and minting" text))

(** Private scan outcome: public [split] projects [legacy] only; [split_structured]
    consumes optional [native] for [compile_located]. No module-level span table. *)
type private_ok = {
  split : split option;
  (* lineno → leading indent captured during the same scan (private). *)
  line_indents : (int * int) list;
  plutus_span : S.span option;
}

type private_split =
  | Private_ok of private_ok
  | Private_err of Typed.error * S.span option

(** Private structured carrier for [compile_located]: public [split] bytes plus
    same-scan indent map. Not part of the installed API. *)
type structured_split = {
  split : split;
  line_indent : int -> int;
  plutus_span : S.span option;
}

let split_private (src : string) : private_split =
  let lines = String.split_on_char '\n' src in
  let target = ref None in
  let purpose = ref None in
  let datum = ref None in
  let redeemer = ref None in
  let redeemer_ignored_native = ref None in
  let plutus_native = ref None in
  let seen = ref [] in
  (* (keyword, line) already declared, for duplicate and line-specific errors. *)
  let first_decl_line = ref None in
  let first_decl_text = ref None in
  let decl_raw_by_line = ref [] in
  (* lineno → raw declaration line text (indent preserved). *)
  let header_lines = ref [] in
  (* 0-based indices of lines consumed by the header. *)
  let line_indents = ref [] in
  let program_started = ref false in
  (* Local to this invocation only. *)
  let bad = ref (None : (Typed.error * S.span option) option) in
  let purpose_err = ref (None : (Typed.error * S.span) option) in
  let set_bad ?native e =
    if !bad = None then bad := Some (e, native)
  in
  let take_declaration lineno keyword value column line_text =
    let indent = leading_indent line_text in
    line_indents := (lineno, indent) :: !line_indents;
    if List.mem_assoc keyword !seen then
      set_bad
        ~native:(first_token_span ~line:lineno ~text:line_text)
        (error ~code:"KARD-E2503" ~span:(point lineno 1)
           (Printf.sprintf "duplicate `%s:` declaration" keyword))
    else begin
      seen := (keyword, lineno) :: !seen;
      decl_raw_by_line := (lineno, line_text) :: !decl_raw_by_line;
      if !first_decl_line = None then (
        first_decl_line := Some lineno;
        first_decl_text := Some line_text);
      header_lines := (lineno - 1) :: !header_lines;
      let value_native =
        token_span ~line:lineno ~column:(column + indent) value
      in
      let enrich_dual ((e : Typed.error), native) =
        set_bad ~native:(shift_span ~indent native) e
      in
      match keyword with
      | "plutus" -> (
          match parse_target ~line:lineno ~column value with
          | Error e -> set_bad ~native:value_native e
          | Ok t ->
              target := Some t;
              plutus_native := Some value_native)
      | "purpose" -> (
          match parse_purpose ~line:lineno ~column value with
          | Error e ->
              (* A lone [purpose:] line is the canonical-array GEN-10 header,
                 not this route. Remember the error only if later keywords
                 prove a script-argument header. *)
              if !purpose_err = None then
                purpose_err := Some (e, value_native)
          | Ok p -> purpose := Some p)
      | "datum" -> (
          match
            parse_argument_decl ~what:"datum" ~line:lineno ~value_column:column
              value
          with
          | Error dual -> enrich_dual dual
          | Ok `Ignored -> datum := Some Datum_ignored
          | Ok (`Record fields) -> datum := Some (Datum_record fields))
      | _ -> (
          match
            parse_argument_decl ~what:"redeemer" ~line:lineno
              ~value_column:column value
          with
          | Error dual -> enrich_dual dual
          | Ok `Ignored ->
              redeemer := Some Redeemer_ignored;
              redeemer_ignored_native := Some value_native
          | Ok (`Record fields) -> redeemer := Some (Redeemer_record fields))
    end
  in
  List.iteri
    (fun index line ->
      if !bad = None then
        match significant line with
        | None -> ()
        | Some trimmed ->
            let lineno = index + 1 in
            if !program_started then
              (* A declaration line after the program started is reported,
                 not ignored: a reader who wrote it meant it, and a scanner
                 that skipped it would compile a different program than the
                 one on the page. *)
              match declaration_line trimmed with
              | Some (keyword, _, _) ->
                  set_bad
                    ~native:(first_token_span ~line:lineno ~text:line)
                    (error ~code:"KARD-E2504" ~span:(point lineno 1)
                       (Printf.sprintf
                          "the `%s:` declaration must precede the program" keyword))
              | None -> ()
            else
              match declaration_line trimmed with
              | Some (keyword, value, column) ->
                  (* Trimmed [column] for public Typed.error; raw indent rides
                     only the private native sidecar. *)
                  take_declaration lineno keyword value column line
              | None -> program_started := true)
    lines;
  match !bad with
  | Some (e, native) -> Private_err (e, native)
  | None ->
      if !seen = [] then
        Private_ok
          { split = None; line_indents = []; plutus_span = None }
      else if
        match !seen with
        | [ ("purpose", _) ] -> true
        | _ -> false
      then
        (* GEN-10: [purpose: certifying] (or spending/minting) alone is the
           canonical array header. A script-argument header also names
           [plutus:] and datum/redeemer. *)
        Private_ok
          { split = None; line_indents = []; plutus_span = None }
      else
        match !purpose_err with
        | Some (e, native) -> Private_err (e, Some native)
        | None -> begin
        let first_line = Option.value !first_decl_line ~default:1 in
        let at_first = point first_line 1 in
        let first_token =
          first_token_span ~line:first_line
            ~text:(Option.value !first_decl_text ~default:"")
        in
        let keyword_span line =
          match List.assoc_opt line !decl_raw_by_line with
          | Some raw -> first_token_span ~line ~text:raw
          | None -> point line 1
        in
        let refuse_header ~code message =
          let legacy_error = error ~code ~span:at_first message in
          refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
            ~native_span:first_token ~legacy_span:at_first legacy_error
        in
        (* Presence and consistency, each with its own located refusal: the
           version first, since it is the header's first duty, then the
           purpose, then what the purpose implies about the datum, then the
           redeemer. *)
        let target =
          match !target with
          | Some t -> t
          | None ->
              refuse_header ~code:"KARD-E2501"
                "a source with a declaration header must state its Plutus \
                 version: `plutus: v3`"
        in
        let purpose =
          match !purpose with
          | Some p -> p
          | None ->
              refuse_header ~code:"KARD-E2505"
                "a source with a declaration header must state its purpose: \
                 `purpose: spending` or `purpose: minting`"
        in
        let datum_line = List.assoc_opt "datum" !seen in
        (match (purpose, datum_line) with
         | Decl_minting, Some line ->
             (* The datum exists only inside the Spending variant of
                ScriptInfo; a minting script has none, so naming one is a
                purpose error, not a cosmetic one. *)
             let legacy_span = point line 1 in
             refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
               ~native_span:(keyword_span line) ~legacy_span
               (error ~code:"KARD-E2506" ~span:legacy_span
                  "the datum exists only under a spending purpose; a minting \
                   script has no datum to declare")
         | _ -> ());
        let datum =
          match (!datum, purpose) with
          | Some d, _ -> d
          | None, Decl_spending ->
              refuse_header ~code:"KARD-E2507"
                "a spending source must declare its datum record or ignore it: \
                 `datum: [field: Type; ...]` or `datum: _`"
          | None, Decl_minting -> Datum_ignored
        in
        let redeemer =
          match !redeemer with
          | Some r -> r
          | None ->
              refuse_header ~code:"KARD-E2508"
                "a source with a declaration header must declare its redeemer \
                 record or ignore it: `redeemer: [field: Type; ...]` or `redeemer: _`"
        in
        (match (purpose, redeemer) with
         | Decl_minting, Redeemer_ignored ->
             (* The Minting purpose gate rides on the redeemer binding -- it
                is the one entry point that takes a declared purpose -- so a
                minting source that ignores the redeemer cannot carry its own
                gate, and the inner signer leg would silently gate Spending
                instead. Refused rather than miscompiled. *)
             let legacy_span =
               match List.assoc_opt "redeemer" !seen with
               | Some line -> point line 1
               | None -> at_first
             in
             let native_span =
               match !redeemer_ignored_native with
               | Some s -> s
               | None -> (
                   match List.assoc_opt "redeemer" !seen with
                   | Some line -> keyword_span line
                   | None -> first_token)
             in
             refuse_legacy ~origin:Cabol_backend.Diagnostic.Parser
               ~native_span ~legacy_span
               (error ~code:"KARD-E2512" ~span:legacy_span
                  "a minting source must read its redeemer: the redeemer binding \
                   is what carries the Minting purpose gate")
         | _ -> ());
        (* Blank the header lines so body line numbers are the source's own.
           Public bytes are empty strings (base); indent rides only the private
           structured carrier for [compile_located]. *)
        let body =
          String.concat "\n"
            (List.mapi
               (fun index line ->
                 if List.mem index !header_lines then "" else line)
               lines)
        in
        Private_ok
          {
            split =
              Some
                {
                  header = { target; purpose; datum; redeemer };
                  body;
                  first_line;
                };
            line_indents = !line_indents;
            plutus_span = !plutus_native;
          }
      end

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

let line_indent_of indents line =
  match List.assoc_opt line indents with
  | Some n -> n
  | None -> 0

(** Private [Surface.compile_located] path: header errors raise [Controlled]
    with Parser origin and optional native span. Public {!Script_argument.split}
    projects the legacy [Typed.error] only. *)
let split_structured (src : string) : structured_split option =
  match split_private src with
  | Private_ok { split = None; _ } -> None
  | Private_ok { split = Some sp; line_indents; plutus_span } ->
      Some
        {
          split = sp;
          line_indent = line_indent_of line_indents;
          plutus_span;
        }
  | Private_err (e, native) ->
      let native_span = Option.value native ~default:e.Typed.span in
      raise
        (Structured_refuse.Controlled
           (of_typed_enriched ~origin:Cabol_backend.Diagnostic.Parser
              ~native_span e))
  | exception Structured_refuse.Controlled r ->
      raise (Structured_refuse.Controlled r)

(* {1 The typed schema, derived from the declaration} *)

let schema_element = function
  | Ele_payment_key_hash -> Typed.Payment_key_hash
  | Ele_posix_time -> Typed.Posix_time
  | Ele_lovelace -> Typed.Lovelace
  | Ele_integer -> Typed.Integer
  | Ele_string -> Typed.String

let datum_element = function
  | Ele_payment_key_hash | Ele_string -> F.Datum_bytes
  | Ele_posix_time | Ele_lovelace | Ele_integer -> F.Datum_int

let declared_schema (h : header) (sp : split) : (Typed.schema, Typed.error) result =
  let map_schema_error result =
    Result.map_error
      (fun (e : Typed.schema_error) ->
        error ~code:e.Typed.code ~span:(span_of_line sp.first_line) e.Typed.message)
      result
  in
  let guard_id = "karda-script-argument" in
  map_schema_error
    (Typed.fc03_schema ~guard_id ~source:"tx.signatories length" ())
  >>= fun schema ->
  map_schema_error
    (Typed.add_scalar_projection schema ~path:[ "tx"; "validity"; "from" ]
       ~element:Typed.Posix_time)
  >>= fun schema ->
  map_schema_error
    (Typed.add_scalar_projection schema ~path:[ "tx"; "validity"; "to" ]
       ~element:Typed.Posix_time)
  >>= fun schema ->
  let add_fields schema what = function
    | `Ignored -> Ok schema
    | `Record (fields : field list) ->
        List.fold_left
          (fun result (field : field) ->
            result
            >>= fun schema ->
            map_schema_error
              (Typed.add_scalar_projection schema ~path:[ what; field.name ]
                 ~element:(schema_element field.element)))
          (Ok schema) fields
  in
  let datum =
    match h.datum with
    | Datum_ignored -> `Ignored
    | Datum_record fields -> `Record fields
  in
  let redeemer =
    match h.redeemer with
    | Redeemer_ignored -> `Ignored
    | Redeemer_record fields -> `Record fields
  in
  add_fields schema "datum" datum >>= fun schema -> add_fields schema "redeemer" redeemer

(* {1 Reading the declared fields off the body} *)

(* Every datum./redeemer. projection in the program, with its span. The
   scan covers binding bodies as well as the require, so a projection named
   through an intermediate binding still counts as a read. *)
let rec argument_projections (e : S.expr S.located) : (string list * S.span) list =
  match e.S.node with
  | S.Projection (("datum" :: _ | "redeemer" :: _) as path) -> [ (path, e.S.span) ]
  | S.Projection _ -> []
  | S.String_literal _ | S.Integer_literal _ | S.Name _ -> []
  | S.Array_literal values -> List.concat_map argument_projections values
  | S.Int_each v | S.Credential_each v | S.Lovelace_of v | S.Sha256_of v
  | S.Reduction (_, v) | S.Scan v ->
      argument_projections v
  | S.Generic_each (_, values) -> List.concat_map argument_projections values
  | S.Alignment a ->
      argument_projections a.S.left @ argument_projections a.S.right
      @ argument_projections a.S.on @ argument_projections a.S.missing
  | S.Membership (l, r) | S.Equality_each (l, r) | S.Mask_where (l, r)
  | S.Greater_equal (l, r) | S.Greater_than (l, r)
  | S.Mul (l, r) | S.Div (l, r) | S.Mod (l, r)
  | S.Boolean_and (l, r) | S.Boolean_or (l, r) ->
      argument_projections l @ argument_projections r
  | S.Value_view _ -> []
  | S.Lookup (source, key, default) ->
      argument_projections source @ argument_projections key
      @ Option.fold ~none:[] ~some:argument_projections default

let program_argument_projections (program : S.program) :
    (string list * S.span) list =
  List.concat_map
    (fun (statement : S.statement S.located) ->
      match statement.S.node with
      | S.Binding binding -> argument_projections binding.S.value
      | S.Require require -> argument_projections require.S.predicate
      | S.Purpose _ | S.Params _ | S.Require_always_accept _ -> [])
      (* the enrolled policy reads nothing, so it demands no argument field *)
    program

let field_of (fields : field list) (name : string) : field option =
  List.find_opt (fun (f : field) -> String.equal f.name name) fields

let field_index (fields : field list) (name : string) : int =
  let rec loop i = function
    | [] ->
        (* Unreachable when the invariants hold: the projection was declared
           and checked before lowering. Raise instead of silently reading
           field 0 (DEF-J-03). *)
        invalid_arg
          (Printf.sprintf
             "karda script-argument: field %S is not declared \
              (internal invariant broken)"
             name)
    | (f : field) :: rest ->
        if String.equal f.name name then i else loop (i + 1) rest
  in
  loop 0 fields

(* Check the reads against the declarations: under minting no datum read is
   legal at all; an argument declared ignored cannot be read; a read field
   must be declared; and a declared field must be read. Each failure names
   its own place. Syntactic, so it runs before the typed check and gives the
   argument-shaped reading of a mistake the checker would only call
   "unknown projection". *)
let check_reads ?(line_indent = fun _ -> 0) (h : header) (program : S.program)
    : unit =
  let reads = program_argument_projections program in
  if h.purpose = Decl_minting then
    List.iter
      (fun (path, span) ->
        match path with
        | "datum" :: _ ->
            refuse
              (error ~code:"KARD-E2506" ~span
                 "the datum exists only under a spending purpose")
        | _ -> ())
      reads;
  List.iter
    (fun (path, span) ->
      match path with
      | "datum" :: field :: _ -> (
          match h.datum with
          | Datum_ignored ->
              refuse
                (error ~code:"KARD-E2510" ~span
                   (Printf.sprintf
                      "the datum is declared ignored (`datum: _`) but the program \
                       reads `datum.%s`"
                      field))
          | Datum_record fields -> (
              match field_of fields field with
              | Some _ -> ()
              | None ->
                  refuse
                    (error ~code:"KARD-E2510" ~span
                       (Printf.sprintf
                          "`%s` is not a field of the declared datum record" field))))
      | "redeemer" :: field :: _ -> (
          match h.redeemer with
          | Redeemer_ignored ->
              refuse
                (error ~code:"KARD-E2510" ~span
                   (Printf.sprintf
                      "the redeemer is declared ignored (`redeemer: _`) but the \
                       program reads `redeemer.%s`"
                      field))
          | Redeemer_record fields -> (
              match field_of fields field with
              | Some _ -> ()
              | None ->
                  refuse
                    (error ~code:"KARD-E2510" ~span
                       (Printf.sprintf
                          "`%s` is not a field of the declared redeemer record" field))))
      | _ -> ())
    reads;
  let used what (fields : field list) =
    List.iter
      (fun (field : field) ->
        if
          not
            (List.exists
               (fun (path, _) ->
                 match path with
                 | [ what'; name ] when String.equal what what' ->
                     String.equal name field.name
                 | _ -> false)
               reads)
        then
          let legacy_span = point field.line field.column in
          let indent = line_indent field.line in
          let native =
            token_span ~line:field.line
              ~column:(field.column + indent) field.name
          in
          let legacy =
            error ~code:"KARD-E2509" ~span:legacy_span
              (Printf.sprintf
                 "field `%s` is declared in the %s record but never read"
                 field.name what)
          in
          refuse_legacy ~origin:Cabol_backend.Diagnostic.Typing
            ~native_span:native ~legacy_span legacy)
      fields
  in
  (match h.datum with
   | Datum_record fields -> used "datum" fields
   | Datum_ignored -> ());
  (match h.redeemer with
   | Redeemer_record fields -> used "redeemer" fields
   | Redeemer_ignored -> ())

(* {1 Recognising the policy legs} *)

(* Follow [Name] bindings to the expression they stand for, bounded by the
   binding count so a cycle cannot loop the recogniser. *)
(* M41: resolve and conjuncts are the shared Leg_recogniser skeleton. *)
let resolve env fuel (e : S.expr S.located) : S.expr S.located option =
  Leg_recogniser.resolve ~bindings:env ~fuel e

let conjuncts env fuel (e : S.expr S.located) : S.expr S.located list option =
  Leg_recogniser.conjuncts ~bindings:env ~fuel e

(* The legs this route lowers. Each carries the span it was written at, so
   an unrecognised one can be refused where it stands. *)
type leg =
  | Literal_signer of string * S.span
  | Datum_signer of string * S.span
  | Redeemer_signer of string * S.span
  | Literal_validity of int * S.span
  | Datum_validity of string * S.span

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
    (error ~code:"KARD-E2511" ~span:e.S.span
       "this route lowers signer membership and validity bounds over the \
        declared datum and redeemer fields; the conjunct is not one of them")

let recognise_legs (program : S.program) : leg list =
  let env =
    List.filter_map
      (fun (statement : S.statement S.located) ->
        match statement.S.node with
        | S.Binding binding -> Some (binding.S.name.S.node, binding.S.value)
        | S.Purpose _ | S.Params _ | S.Require _
        | S.Require_always_accept _ -> None)
      program
  in
  let fuel = List.length env + 1 in
  (* M41: the terminal-require shape and its wording are shared. *)
  let predicate =
    Leg_recogniser.terminal_require ~refuse:refuse_lowering
      ~code:"KARD-E2511" ~empty_program_span:(point 1 1)
      program
  in
  match conjuncts env fuel predicate with
  | None -> unrecognised predicate
  | Some parts ->
      let legs =
        List.map
          (fun (whole : S.expr S.located) ->
            match whole.S.node with
            | S.Membership (needle, haystack) -> (
                match (resolve env fuel needle, resolve env fuel haystack) with
                | Some { S.node = S.String_literal key; _ },
                  Some { S.node = S.Projection [ "tx"; "signatories" ]; _ } ->
                    Literal_signer (key, whole.S.span)
                | Some { S.node = S.Projection [ "datum"; field ]; _ },
                  Some { S.node = S.Projection [ "tx"; "signatories" ]; _ } ->
                    Datum_signer (field, whole.S.span)
                | Some { S.node = S.Projection [ "redeemer"; field ]; _ },
                  Some { S.node = S.Projection [ "tx"; "signatories" ]; _ } ->
                    Redeemer_signer (field, whole.S.span)
                | _ ->
                    (* The checker has already accepted the operands, so a
                       shape that reaches here type-checks but lowers to
                       nothing this route can express. *)
                    unrecognised whole)
            | S.Greater_than (_, _) ->
                (* Never weaken `>` to `>=`. This route has no strict-after
                   lowering; refuse_lowering rather than silently change the predicate. *)
                refuse_lowering
                  (error ~code:"KARD-E2511" ~span:whole.S.span
                     "strict `>` on the validity lower bound is not supported \
                      on this route; use `>=` for at-or-after, or a route that \
                      lowers strict-after")
            | S.Greater_equal (left, right) -> (
                match resolve env fuel left with
                | Some { S.node = S.Projection [ "tx"; "validity"; "from" ]; _ } -> (
                    match resolve env fuel right with
                    | Some { S.node = S.Integer_literal n; _ } when Z.fits_int n ->
                        Literal_validity (Z.to_int n, whole.S.span)
                    | Some { S.node = S.Integer_literal _; _ } ->
                        refuse_lowering
                          (error ~code:"KARD-E2511" ~span:right.S.span
                             "the validity bound is outside the host integer domain")
                    | Some { S.node = S.Projection [ "datum"; field ]; _ } ->
                        Datum_validity (field, whole.S.span)
                    | _ -> unrecognised whole)
                | _ -> unrecognised whole)
            | _ -> unrecognised whole)
          parts
      in
      (* Two lower bounds is a different program than one; refuse_lowering rather than
         pick either. *)
      let validity_spans =
        List.filter_map
          (function
            | Literal_validity (_, span) | Datum_validity (_, span) -> Some span
            | _ -> None)
          legs
      in
      Leg_recogniser.at_most_one_validity
        ~refuse_legacy:refuse_lowering_legacy ~code:"KARD-E2511"
        ~validity_spans;
      legs

(* {1 Lowering} *)

let guard_of = function
  | Decl_spending -> F.Guard_spending
  | Decl_minting -> F.Guard_minting

let backend_target = function
  | Decl_v1 -> Backend_config.Cardano_uplc_v1
  | Decl_v2 -> Backend_config.Cardano_uplc_v2
  | Decl_v3 -> Backend_config.Cardano_uplc_v3

let script_purpose = function
  | Decl_spending -> Cabol_kernel.Script_context.Spending
  | Decl_minting -> Cabol_kernel.Script_context.Minting

let loc_of_span path (span : S.span) : Cabol_common.Ast.loc =
  {
    Cabol_common.Ast.filename = path;
    line_start = span.S.start_pos.S.line;
    line_end = span.S.end_pos.S.line;
    col_start = span.S.start_pos.S.column;
    col_end = span.S.end_pos.S.column;
  }

let rec compile_structured_with ?requested_optimization ~path ~(line_indent : int -> int) (sp : split) :
    (Compile.compile_outcome, Structured_refuse.t) result =
  try Ok (compile_body_with ?requested_optimization ~path ~line_indent sp) with
  | Structured_refuse.Controlled e -> Error e

and compile_body_with ?requested_optimization ~path ~line_indent (sp : split) : Compile.compile_outcome =
  let h = sp.header in
  let field_public_span (f : field) =
    token_span ~line:f.line ~column:f.column f.name
  in
  let field_native_span (f : field) =
    token_span ~line:f.line
      ~column:(f.column + line_indent f.line) f.name
  in
  let fail_at (span : S.span) e =
    let legacy = "karda script argument: " ^ F.error_message e in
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
  let program =
    match S.parse sp.body with
    | Error parse_error ->
        (* The legacy CLI string names the compiling file, the way the
           canonical parse errors do (DEBT-DEFECTS-4 remainder). *)
        let legacy = S.string_of_parse_error ~path parse_error in
        raise (Structured_refuse.Controlled
          (Structured_refuse.make ~code:"KARD-E2001" ~span:(sr_span parse_error.span)
             ~message:parse_error.message
             ~origin:Cabol_backend.Diagnostic.Parser
             ~legacy_invalid_argument:legacy ()))
    | Ok program -> program
  in
  check_reads ~line_indent h program;
  let schema =
    match declared_schema h sp with
    | Ok schema -> schema
    | Error e -> refuse e
  in
  (match Typed.check_program ~schema program with
   | Error e -> refuse e
   | Ok _ -> ());
  compile_after_checks_with ?requested_optimization ~path ~get ~field_public_span ~field_native_span sp
    program

and compile_after_checks_with ?requested_optimization ~path ~get:_ ~field_public_span ~field_native_span
    (sp : split) program =
  let h = sp.header in
  let fail_at (span : S.span) e =
    let legacy = "karda script argument: " ^ F.error_message e in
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
  let legs = recognise_legs program in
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
    | None -> 1
  in
  let site name loc : F.site = { F.stable_name = name; loc } in
  let field_site what (f : field) : F.site =
    (* Fragment sites keep public/base columns so successful artifacts match
       [compile_auto]; [get_at] failures alone use [field_native_span]. *)
    let span = field_public_span f in
    site (Printf.sprintf "script-arg-%s-%s" what f.name)
      {
        Cabol_common.Ast.filename = path;
        line_start = span.S.start_pos.S.line;
        line_end = span.S.end_pos.S.line;
        col_start = span.S.start_pos.S.column;
        col_end = span.S.end_pos.S.column;
      }
  in
  let span_site name (span : S.span) : F.site = site name (loc_of_span path span) in
  let scope = get (F.scope "karda-script-argument") in
  let success =
    get_at (point require_line 1)
      (F.unit_success ~scope ~site:(span_site "script-arg-accept" (point require_line 1)))
  in
  let datum_fields =
    match h.datum with
    | Datum_record fields -> fields
    | Datum_ignored -> []
  in
  let redeemer_fields =
    match h.redeemer with
    | Redeemer_record fields -> fields
    | Redeemer_ignored -> []
  in
  let declared_field fields field =
    match field_of fields field with
    | Some f -> f
    | None ->
        (* Unreachable: check_reads refused undeclared reads, and the typed
           check refused the rest. Raise instead of fabricating a field so a
           broken invariant cannot silently lower the wrong column
           (DEF-J-03). *)
        invalid_arg
          (Printf.sprintf
             "karda script-argument: field %S is not declared \
              (internal invariant broken)"
             field)
  in
  let datum_field field = declared_field datum_fields field in
  let redeemer_field field = declared_field redeemer_fields field in
  (* Binder names are computable before the call that reserves them; the
     legs need names to reference while the bindings nest by callbacks. The
     two agree by construction: same scope, site and index. *)
  let datum_binder field =
    let f = datum_field field in
    F.datum_field_binder ~scope ~site:(field_site "datum" f)
      ~index:(field_index datum_fields field)
  in
  let redeemer_binder field =
    let f = redeemer_field field in
    F.redeemer_field_binder ~scope ~site:(field_site "redeemer" f)
      ~index:(field_index redeemer_fields field)
  in
  (* Innermost first: the validity bound runs innermost, literal signers wrap
     it, argument-read memberships wrap those -- per-deployment checks
     outermost among the legs, the order the backend's mixed example uses. *)
  let validity =
    match
      List.filter
        (function Literal_validity _ | Datum_validity _ -> true | _ -> false)
        legs
    with
    | [ Literal_validity (deadline, span) ] ->
        get_at span
          (F.validity_starts_at_or_after ~scope ~context_var:"ctx" ~deadline
             ~site:(span_site "script-arg-validity" span)
             ~reject:"karda: the validity lower bound is before the deadline"
             ~success)
    | [ Datum_validity (field, span) ] ->
        get_at span
          (F.validity_starts_at_or_after_bound ~scope ~context_var:"ctx"
             ~deadline_var:(datum_binder field)
             ~site:(span_site "script-arg-validity" span)
             ~reject:"karda: the validity lower bound is before the datum deadline"
             ~success)
    | _ -> success
  in
  let after_literals =
    List.fold_left
      (fun acc (key, span) ->
        get_at span
          (F.signer_present ~scope ~context_var:"ctx" ~pkh:(Bytes.of_string key)
             ~site:(span_site "script-arg-signer-literal" span)
             ~reject:"karda: the required signer is absent" ~success:acc))
      validity
      (List.filter_map
         (function Literal_signer (key, span) -> Some (key, span) | _ -> None)
         legs)
  in
  let after_bound =
    List.fold_left
      (fun acc (which, span) ->
        let pkh_var =
          match which with
          | `Datum field -> datum_binder field
          | `Redeemer field -> redeemer_binder field
        in
        get_at span
          (F.signer_present_bound ~scope ~context_var:"ctx" ~pkh_var
             ~site:(span_site "script-arg-signer-bound" span)
             ~reject:"karda: the named key did not sign" ~success:acc))
      after_literals
      (List.filter_map
         (function
           | Datum_signer (field, span) -> Some (`Datum field, span)
           | Redeemer_signer (field, span) -> Some (`Redeemer field, span)
           | _ -> None)
         legs)
  in
  (* Bindings outermost, in declaration order: the first declared field is
     the outermost walk, the composition the datum round established. The
     callback binder is the reserved name the legs already reference. *)
  let rec bind_datum index inner =
    match List.nth_opt datum_fields index with
    | None -> inner
    | Some field ->
        get_at (field_native_span field)
          (F.with_datum_field ~scope ~context_var:"ctx"
             ~index:(field_index datum_fields field.name)
             ~element:(datum_element field.element)
             ~site:(field_site "datum" field)
             ~reject:(Printf.sprintf "karda: datum field `%s` is unreadable" field.name)
             ~body:(fun _ -> Ok (bind_datum (index + 1) inner)))
  in
  let rec bind_redeemer index inner =
    match List.nth_opt redeemer_fields index with
    | None -> inner
    | Some field ->
        get_at (field_native_span field)
          (F.with_redeemer_field ~purpose:(guard_of h.purpose) ~scope
             ~context_var:"ctx"
             ~index:(field_index redeemer_fields field.name)
             ~element:(datum_element field.element)
             ~site:(field_site "redeemer" field)
             ~reject:(Printf.sprintf "karda: redeemer field `%s` is unreadable" field.name)
             ~body:(fun _ -> Ok (bind_redeemer (index + 1) inner)))
  in
  let fragment = bind_redeemer 0 (bind_datum 0 after_bound) in
  let cps_program =
    Cps_builder.program ~name:"karda-script-argument" ~params:[ "ctx" ]
      ~body:(F.term fragment) ()
  in
  let config =
    let c = Backend_config.default () in
    {
      c with
      Backend_config.target = backend_target h.target;
      language_id = "karda";
      language_version = "0.0.0";
      pretty = true;
      emit_source_map = false;
      residual_mode = Some Backend_artifacts.Residual;
    }
  in
  let input : Backend_input.t =
    {
      program = cps_program;
      source_files = [ { path; content = None } ];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some (script_purpose h.purpose);
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

let compile_after_checks ~path ~get:__p1 ~field_public_span ~field_native_span __p2 __p3 =
  compile_after_checks_with ~path ~get:__p1 ~field_public_span ~field_native_span __p2 __p3

let compile_body ~path ~line_indent __p1 =
  compile_body_with ~path ~line_indent __p1

let compile_structured ~path ~line_indent __p1 =
  compile_structured_with ~path ~line_indent __p1

let compile_with ?requested_optimization ~path (sp : split) : Compile.compile_outcome =
  match compile_structured_with ?requested_optimization ~path ~line_indent:(fun _ -> 0) sp with
  | Ok outcome -> outcome
  | Error e -> raise (Structured_refuse.Controlled e)

(** Located-only: attach Backend primary on BE-E011 using the raw plutus token. *)
let compile ~path __p1 =
  compile_with ~path __p1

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

(** Located compile entry: uses same-scan indent map from [structured_split]. *)
let compile_from_structured_with ?requested_optimization ~path (ss : structured_split) :
    Compile.compile_outcome =
  match compile_structured_with ?requested_optimization ~path ~line_indent:ss.line_indent ss.split with
  | Ok outcome -> enrich_be_e011 ~path ~plutus_span:ss.plutus_span outcome
  | Error e -> raise (Structured_refuse.Controlled e)
let compile_from_structured ~path __p1 =
  compile_from_structured_with ~path __p1

