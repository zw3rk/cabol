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



(** Private located path: [native_span] for [compile_located]; [e.span] remains
    the public/legacy coordinate embedded in [Typed.string_of_error]. *)


let shift_span ~(indent : int) (s : S.span) : S.span =
  if indent <= 0 then s
  else
    {
      S.start_pos =
        { s.S.start_pos with S.column = s.S.start_pos.S.column + indent };
      end_pos = { s.S.end_pos with S.column = s.S.end_pos.S.column + indent };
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
    span. *)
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
    with Parser origin and optional native span. Public {!Script_argument.split}
    projects the legacy [Typed.error] only. *)
