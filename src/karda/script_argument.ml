(* The script argument as a record: header parsing, checking, lowering.

   See script_argument.mli for the shape and the rules. The route is
   deliberately narrow: signer membership and validity bounds over the
   declared datum/redeemer fields, plus the literal forms of the same legs.
   Anything else a header source states is refused where it stands rather
   than half-lowered or silently routed elsewhere -- a source that declares
   its argument shape has said what it is, and falling back to an older
   route would answer a different question. *)

open Cabol_backend

module S = Syntax
module F = Residual_sc_fragment

(* {1 Located errors} *)

let point line column =
  { S.start_pos = { S.line; column }; S.end_pos = { S.line; column } }

let span_of_line line = point line 1

let error ~code ~span message = ({ Typed.code; span; message } : Typed.error)

let refuse (e : Typed.error) = raise (Typed.Refuse e)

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

(* Parse `[name: Type; name: Type]`. The field order is the record's field
   order and becomes the datum/redeemer index each field lowers to, which is
   the whole point of declaring the record in source. *)
let parse_field_list ~what ~line ~value_column (text : string) :
    (field list, Typed.error) result =
  let n = String.length text in
  let is_blank c = c = ' ' || c = '\t' in
  let column i = value_column + i in
  let error ~code at message = Error (error ~code ~span:(point line at) message) in
  let expect_char i c =
    if i < n && text.[i] = c then Ok (i + 1)
    else
      error ~code:"KARD-E2502" (column (min i n))
        (Printf.sprintf "expected `%c` in the %s record" c what)
  in
  let rec skip i = if i < n && is_blank text.[i] then skip (i + 1) else i in
  let rec ident i = if i < n && is_ident_char text.[i] then ident (i + 1) else i in
  let rec fields i acc =
    let i = skip i in
    if i < n && text.[i] = ']' then
      if acc = [] then
        error ~code:"KARD-E2502" (column i)
          (Printf.sprintf
             "an empty %s record declares nothing; write `%s: _` to ignore it" what what)
      else Ok (i + 1, List.rev acc)
    else
      let name_start = i in
      let name_stop = ident name_start in
      if name_stop = name_start then
        error ~code:"KARD-E2502" (column name_start)
          (Printf.sprintf "expected a field name in the %s record" what)
      else
        let name = String.sub text name_start (name_stop - name_start) in
        if not (is_identifier name) then
          error ~code:"KARD-E2502" (column name_start)
            (Printf.sprintf "`%s` is not a valid field name" name)
        else
          let i = skip name_stop in
          if i >= n || text.[i] <> ':' then
            error ~code:"KARD-E2502" (column (min i n))
              (Printf.sprintf "expected `:` after the field name `%s`" name)
          else
            let i = skip (i + 1) in
            let type_start = i in
            let type_stop = ident type_start in
            if type_stop = type_start then
              error ~code:"KARD-E2502" (column type_start)
                (Printf.sprintf "expected a type after `%s:`" name)
            else
              let type_name = String.sub text type_start (type_stop - type_start) in
              (match element_of_type_name type_name with
               | None ->
                   error ~code:"KARD-E2502" (column type_start)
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
                     error ~code:"KARD-E2502" (column (min i n))
                       (Printf.sprintf
                          "expected `;` or `]` after the type of `%s`" name))
  in
  let* after_open = expect_char 0 '[' in
  let* (stop, fields) = fields after_open [] in
  if skip stop <> n then
    error ~code:"KARD-E2502" (column stop)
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
        error ~code:"KARD-E2502" (column 0)
          (Printf.sprintf "duplicate field `%s` in the %s record" name what)
    | None -> Ok fields

(* Parse a datum/redeemer value: [_] or a record. A bare type name is
   refused with a message saying why: this route reads argument fields by
   projection, and a bare value has no field to project. *)
let parse_argument_decl ~what ~line ~value_column (text : string) :
    ([ `Ignored | `Record of field list ], Typed.error) result =
  if text = "_" then Ok `Ignored
  else if String.length text > 0 && text.[0] = '[' then
    match parse_field_list ~what ~line ~value_column text with
    | Ok fields -> Ok (`Record fields)
    | Error e -> Error e
  else
    Error
      (error ~code:"KARD-E2502" ~span:(point line value_column)
         (Printf.sprintf
            "write `%s: _` to ignore it, or `%s: [field: Type; ...]` to read its \
             fields; a bare value has no field to project"
            what what))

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

let split_unwrapped (src : string) : (split option, Typed.error) result =
  let lines = String.split_on_char '\n' src in
  let target = ref None in
  let purpose = ref None in
  let datum = ref None in
  let redeemer = ref None in
  let seen = ref [] in
  (* (keyword, line) already declared, for duplicate and line-specific errors. *)
  let first_decl_line = ref None in
  let header_lines = ref [] in
  (* 0-based indices of lines consumed by the header. *)
  let program_started = ref false in
  let bad = ref None in
  let set_bad e = if !bad = None then bad := Some e in
  let take_declaration lineno keyword value column =
    if List.mem_assoc keyword !seen then
      set_bad
        (error ~code:"KARD-E2503" ~span:(span_of_line lineno)
           (Printf.sprintf "duplicate `%s:` declaration" keyword))
    else begin
      seen := (keyword, lineno) :: !seen;
      if !first_decl_line = None then first_decl_line := Some lineno;
      header_lines := (lineno - 1) :: !header_lines;
      let apply result =
        match result with
        | Error e -> set_bad e
        | Ok () -> ()
      in
      apply
        (match keyword with
         | "plutus" ->
             Result.map
               (fun t -> target := Some t)
               (parse_target ~line:lineno ~column value)
         | "purpose" ->
             Result.map
               (fun p -> purpose := Some p)
               (parse_purpose ~line:lineno ~column value)
         | "datum" ->
             Result.map
               (fun (d : [ `Ignored | `Record of field list ]) ->
                 datum :=
                   Some
                     (match d with
                      | `Ignored -> Datum_ignored
                      | `Record fields -> Datum_record fields))
               (parse_argument_decl ~what:"datum" ~line:lineno ~value_column:column value)
         | _ ->
             Result.map
               (fun (r : [ `Ignored | `Record of field list ]) ->
                 redeemer :=
                   Some
                     (match r with
                      | `Ignored -> Redeemer_ignored
                      | `Record fields -> Redeemer_record fields))
               (parse_argument_decl ~what:"redeemer" ~line:lineno ~value_column:column value))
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
                    (error ~code:"KARD-E2504" ~span:(span_of_line lineno)
                       (Printf.sprintf
                          "the `%s:` declaration must precede the program" keyword))
              | None -> ()
            else
              match declaration_line trimmed with
              | Some (keyword, value, column) ->
                  take_declaration lineno keyword value column
              | None -> program_started := true)
    lines;
  match !bad with
  | Some e -> Error e
  | None ->
      if !seen = [] then Ok None
      else begin
        let first_line = Option.value !first_decl_line ~default:1 in
        let at_first = span_of_line first_line in
        (* Presence and consistency, each with its own located refusal: the
           version first, since it is the header's first duty, then the
           purpose, then what the purpose implies about the datum, then the
           redeemer. *)
        let target =
          match !target with
          | Some t -> t
          | None ->
              refuse
                (error ~code:"KARD-E2501" ~span:at_first
                   "a source with a declaration header must state its Plutus \
                    version: `plutus: v3`")
        in
        let purpose =
          match !purpose with
          | Some p -> p
          | None ->
              refuse
                (error ~code:"KARD-E2505" ~span:at_first
                   "a source with a declaration header must state its purpose: \
                    `purpose: spending` or `purpose: minting`")
        in
        let datum_line = List.assoc_opt "datum" !seen in
        (match (purpose, datum_line) with
         | Decl_minting, Some line ->
             (* The datum exists only inside the Spending variant of
                ScriptInfo; a minting script has none, so naming one is a
                purpose error, not a cosmetic one. *)
             refuse
               (error ~code:"KARD-E2506" ~span:(span_of_line line)
                  "the datum exists only under a spending purpose; a minting \
                   script has no datum to declare")
         | _ -> ());
        let datum =
          match (!datum, purpose) with
          | Some d, _ -> d
          | None, Decl_spending ->
              refuse
                (error ~code:"KARD-E2507" ~span:at_first
                   "a spending source must declare its datum record or ignore it: \
                    `datum: [field: Type; ...]` or `datum: _`")
          | None, Decl_minting -> Datum_ignored
        in
        let redeemer =
          match !redeemer with
          | Some r -> r
          | None ->
              refuse
                (error ~code:"KARD-E2508" ~span:at_first
                   "a source with a declaration header must declare its redeemer \
                    record or ignore it: `redeemer: [field: Type; ...]` or `redeemer: _`")
        in
        (match (purpose, redeemer) with
         | Decl_minting, Redeemer_ignored ->
             (* The Minting purpose gate rides on the redeemer binding -- it
                is the one entry point that takes a declared purpose -- so a
                minting source that ignores the redeemer cannot carry its own
                gate, and the inner signer leg would silently gate Spending
                instead. Refused rather than miscompiled. *)
             let redeemer_span =
               match List.assoc_opt "redeemer" !seen with
               | Some line -> span_of_line line
               | None -> at_first
             in
             refuse
               (error ~code:"KARD-E2512" ~span:redeemer_span
                  "a minting source must read its redeemer: the redeemer binding \
                   is what carries the Minting purpose gate")
         | _ -> ());
        (* Blank the header lines so body line numbers are the source's own. *)
        let body =
          String.concat "\n"
            (List.mapi
               (fun index line -> if List.mem index !header_lines then "" else line)
               lines)
        in
        Ok
          (Some { header = { target; purpose; datum; redeemer }; body; first_line })
      end

let split (src : string) : (split option, Typed.error) result =
  try split_unwrapped src with
  | Typed.Refuse e -> Error e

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
  | S.Boolean_and (l, r) | S.Boolean_or (l, r) ->
      argument_projections l @ argument_projections r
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
      | S.Require_always_accept _ -> [])
      (* the enrolled policy reads nothing, so it demands no argument field *)
    program

let field_of (fields : field list) (name : string) : field option =
  List.find_opt (fun (f : field) -> String.equal f.name name) fields

let field_index (fields : field list) (name : string) : int =
  let rec loop i = function
    | [] -> 0 (* unreachable: the projection was declared and checked *)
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
let check_reads (h : header) (program : S.program) : unit =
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
          refuse
            (error ~code:"KARD-E2509" ~span:(point field.line field.column)
               (Printf.sprintf
                  "field `%s` is declared in the %s record but never read" field.name what)))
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
let rec resolve env fuel (e : S.expr S.located) : S.expr S.located option =
  if fuel < 0 then None
  else
    match e.S.node with
    | S.Name name -> (
        match List.assoc_opt name env with
        | Some bound -> resolve env (fuel - 1) bound
        | None -> None)
    | _ -> Some e

let rec conjuncts env fuel (e : S.expr S.located) : S.expr S.located list option =
  match resolve env fuel e with
  | None -> None
  | Some { S.node = S.Boolean_and (left, right); _ } -> (
      match (conjuncts env fuel left, conjuncts env fuel right) with
      | Some l, Some r -> Some (l @ r)
      | _ -> None)
  | Some other -> Some [ other ]

(* The legs this route lowers. Each carries the span it was written at, so
   an unrecognised one can be refused where it stands. *)
type leg =
  | Literal_signer of string * S.span
  | Datum_signer of string * S.span
  | Redeemer_signer of string * S.span
  | Literal_validity of int * S.span
  | Datum_validity of string * S.span

let unrecognised (e : S.expr S.located) =
  refuse
    (error ~code:"KARD-E2511" ~span:e.S.span
       "this route lowers signer membership and validity bounds over the \
        declared datum and redeemer fields; the conjunct is not one of them")

let recognise_legs (program : S.program) : leg list =
  let env =
    List.filter_map
      (fun (statement : S.statement S.located) ->
        match statement.S.node with
        | S.Binding binding -> Some (binding.S.name.S.node, binding.S.value)
        | S.Require _ | S.Require_always_accept _ -> None)
      program
  in
  let fuel = List.length env + 1 in
  let requires =
    List.filter
      (fun (statement : S.statement S.located) ->
        match statement.S.node with
        | S.Require _ -> true
        | S.Binding _ | S.Require_always_accept _ -> false)
      program
  in
  let predicate =
    match requires with
    | [] ->
        refuse
          (error ~code:"KARD-E2511"
             ~span:
               (match program with
                | first :: _ -> first.S.span
                | [] -> point 1 1)
             "a policy must end in one require[\"...\"] <predicate>")
    | first :: _ :: _ ->
        refuse
          (error ~code:"KARD-E2511" ~span:first.S.span
             "this route lowers exactly one require; several stated policies is a \
              different program")
    | [ terminal ] -> (
        if
          (match List.rev program with
           | last :: _ -> last == terminal
           | [] -> false)
        then
          match terminal.S.node with
          | S.Require require -> require.S.predicate
          | S.Binding _ | S.Require_always_accept _ -> assert false
        else
          refuse
            (error ~code:"KARD-E2511" ~span:terminal.S.span
               "the require must be the terminal statement"))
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
                   lowering; refuse rather than silently change the predicate. *)
                refuse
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
                        refuse
                          (error ~code:"KARD-E2511" ~span:right.S.span
                             "the validity bound is outside the host integer domain")
                    | Some { S.node = S.Projection [ "datum"; field ]; _ } ->
                        Datum_validity (field, whole.S.span)
                    | _ -> unrecognised whole)
                | _ -> unrecognised whole)
            | _ -> unrecognised whole)
          parts
      in
      (* Two lower bounds is a different program than one; refuse rather than
         pick either. *)
      let validity =
        List.filter
          (function Literal_validity _ | Datum_validity _ -> true | _ -> false)
          legs
      in
      (match validity with
       | first :: _ :: _ ->
           let span =
             match first with
             | Literal_validity (_, span) | Datum_validity (_, span) -> span
             | _ -> assert false
           in
           refuse
             (error ~code:"KARD-E2511" ~span
                "at most one validity lower bound; two bounds is a different \
                 program than one")
       | _ -> ());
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

let compile_unwrapped ~path (sp : split) : Compile.compile_outcome =
  let h = sp.header in
  let get = function
    | Ok value -> value
    | Error e -> raise (Invalid_argument ("karda script argument: " ^ F.error_message e))
  in
  let program =
    match S.parse sp.body with
    | Error parse_error ->
        refuse
          { Typed.code = "KARD-E2000";
            span = parse_error.S.span;
            message = parse_error.message }
    | Ok program -> program
  in
  check_reads h program;
  let schema =
    match declared_schema h sp with
    | Ok schema -> schema
    | Error e -> refuse e
  in
  (match Typed.check_program ~schema program with
   | Error e -> refuse e
   | Ok _ -> ());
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
    site (Printf.sprintf "script-arg-%s-%s" what f.name)
      {
        Cabol_common.Ast.filename = path;
        line_start = f.line;
        line_end = f.line;
        col_start = f.column;
        col_end = f.column + String.length f.name;
      }
  in
  let span_site name (span : S.span) : F.site = site name (loc_of_span path span) in
  let scope = get (F.scope "karda-script-argument") in
  let success =
    get (F.unit_success ~scope ~site:(span_site "script-arg-accept" (point require_line 1)))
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
           check refused the rest. The default keeps this total. *)
        { name = field; element = Ele_payment_key_hash; line = 1; column = 1 }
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
        get
          (F.validity_starts_at_or_after ~scope ~context_var:"ctx" ~deadline
             ~site:(span_site "script-arg-validity" span)
             ~reject:"karda: the validity lower bound is before the deadline"
             ~success)
    | [ Datum_validity (field, span) ] ->
        get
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
        get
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
        get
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
        get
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
        get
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
  Compile.compile_from_cps config input


let compile ~path (sp : split) : Compile.compile_outcome =
  try compile_unwrapped ~path sp with
  | Typed.Refuse e -> Typed_refusal_boundary.rethrow e
