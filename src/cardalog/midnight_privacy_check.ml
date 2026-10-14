module Privacy = Cabol_midnight.Privacy_input
module Checked = Cabol_midnight.Checked_input
module S = Midnight_privacy_syntax
module T = Midnight_syntax

exception Refusal of Checked.diagnostic

let to_privacy_span (at : S.span) : Privacy.span =
  {
    Privacy.filename = at.start_pos.filename;
    Privacy.line_start = at.start_pos.line;
    Privacy.col_start = max 0 (at.start_pos.column - 1);
    Privacy.line_end = at.end_pos.line;
    Privacy.col_end = max 0 (at.end_pos.column - 1);
  }

let to_checked_span (at : S.span) : Checked.span =
  {
    Checked.filename = at.start_pos.filename;
    Checked.line_start = at.start_pos.line;
    Checked.col_start = max 0 (at.start_pos.column - 1);
    Checked.line_end = at.end_pos.line;
    Checked.col_end = max 0 (at.end_pos.column - 1);
  }

let checked_of_privacy (d : Privacy.diagnostic) : Checked.diagnostic =
  {
    Checked.code = d.Privacy.code;
    Checked.message = d.Privacy.message;
    Checked.span =
      {
        Checked.filename = d.Privacy.span.Privacy.filename;
        Checked.line_start = d.Privacy.span.Privacy.line_start;
        Checked.col_start = d.Privacy.span.Privacy.col_start;
        Checked.line_end = d.Privacy.span.Privacy.line_end;
        Checked.col_end = d.Privacy.span.Privacy.col_end;
      };
  }

let refuse (at : S.span) code message =
  raise
    (Refusal
       {
         Checked.code = code;
         Checked.message = message;
         Checked.span = to_checked_span at;
       })

let fallback_span filename : S.span =
  let pos : T.position = { filename; line = 1; column = 1 } in
  { start_pos = pos; end_pos = pos }

let claims_source = S.claims_source

(* Declared value types on this route. Scalar, map and wider forms are not
   represented here: they are refused and stay on their own routes. *)
type cell_type = Boolean | Bytes of { width : int; padded : bool }

type cell_init = Bool_init of bool | Bytes_init of string

(* Fixed-bytes widths are validated before any allocation or integer
   conversion: digit shapes are checked first, overlong digit strings are
   refused without conversion, and only then is the bounded integer parsed.
   Oversized or malformed widths are located diagnostics, never [String.make]. *)
let max_fixed_bytes = 4096

let decimal_digits text =
  let rec loop index =
    index >= String.length text
    || (match text.[index] with '0' .. '9' -> loop (index + 1) | _ -> false)
  in
  String.length text > 0 && loop 0

let parse_bounded_width span digits ~what =
  if not (decimal_digits digits) then
    refuse span "CARDALOG-MIDNIGHT-PRIVACY-TYPE"
      (what ^ " need a positive width such as bytes32")
  else if String.length digits > 4 then
    refuse span "CARDALOG-MIDNIGHT-PRIVACY-WIDTH"
      (Printf.sprintf "%s width %s exceeds the %d-byte bound" what digits
         max_fixed_bytes)
  else
    match int_of_string_opt digits with
    | Some width when width >= 1 && width <= max_fixed_bytes -> width
    | _ ->
        refuse span "CARDALOG-MIDNIGHT-PRIVACY-WIDTH"
          (Printf.sprintf "%s width %s is outside the 1..%d byte bound" what
             digits max_fixed_bytes)

(* [zero<N>] literals are validated before any allocation: non-digit suffixes
   are not zero literals (callers fall through to their own located
   refusal), while digit suffixes outside 1..[max_fixed_bytes] are located
   refusals rather than a [String.make] of source-chosen size. *)
let zero_bytes span name =
  if
    String.length name <= 4
    || not (String.equal (String.sub name 0 4) "zero")
  then None
  else
    let digits = String.sub name 4 (String.length name - 4) in
    if not (decimal_digits digits) then None
    else if String.length digits > 4 then
      refuse span "CARDALOG-MIDNIGHT-PRIVACY-WIDTH"
        (Printf.sprintf "zero%s exceeds the %d-byte allocation bound" digits
           max_fixed_bytes)
    else
      match int_of_string_opt digits with
      | Some width when width >= 1 && width <= max_fixed_bytes ->
          Some (String.make width '\000')
      | _ ->
          refuse span "CARDALOG-MIDNIGHT-PRIVACY-WIDTH"
            (Printf.sprintf "zero%s is outside the 1..%d byte bound" digits
               max_fixed_bytes)

let parse_cell_type (t : T.term T.located) =
  let name =
    match t.node with
    | T.Atom name when T.is_lower_identifier name -> name
    | T.Atom name
      when String.length name > 5
           && String.equal (String.sub name 0 5) "bytes" ->
        (* Bytes-like words route to width validation even when the suffix
           breaks lowercase syntax, so a malformed width is a precise TYPE
           refusal rather than a generic TERM refusal. *)
        name
    | T.Atom _ ->
        refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-TERM"
          "Expected a type atom using lowercase CardaLog identifier syntax"
    | _ ->
        refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-TERM"
          "Expected a type atom"
  in
  if String.equal name "boolean" then Boolean
  else if
    String.length name > 5 && String.equal (String.sub name 0 5) "bytes"
  then
    let width =
      parse_bounded_width t.span
        (String.sub name 5 (String.length name - 5))
        ~what:"Fixed-bytes types"
    in
    Bytes { width; padded = width = 64 }
  else
    refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-TYPE"
      ("Type " ^ name
     ^ " is outside the CardaLog privacy subset: Boolean and fixed bytes \
        only; scalar and wider forms retain their own routes")

let parse_cell_init (typ : cell_type) (t : T.term T.located) =
  match typ, t.node with
  | Boolean, T.Atom name
    when T.is_lower_identifier name && (String.equal name "true"
                                      || String.equal name "false") ->
      Bool_init (String.equal name "true")
  | Boolean, _ ->
      refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-INITIALIZER"
        "Boolean ledger cells initialize with true or false"
  | Bytes { width; padded = _ }, T.Atom name -> (
      match zero_bytes t.span name with
      | Some bytes when String.length bytes = width -> Bytes_init bytes
      | Some bytes ->
          refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-WIDTH"
            (Printf.sprintf
               "zero%d does not match the declared bytes<%d> width"
               (String.length bytes) width)
      | None ->
          refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-INITIALIZER"
            "Bytes cells initialize with zero<N> of matching width or a \
             string literal")
  | Bytes { width; padded }, T.String text ->
      let fits =
        if padded then String.length text <= width
        else String.length text = width
      in
      if not fits then
        refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-BYTES-BOUNDARY"
          (Printf.sprintf
             "Initializer has %d bytes but the declaration requires %s %d"
             (String.length text)
             (if padded then "at most" else "exactly")
             width)
      else Bytes_init text
  | Bytes _, _ ->
      refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-INITIALIZER"
        "Bytes cells initialize with zero<N> of matching width or a string \
         literal"

let privacy_value_type = function
  | Boolean -> Privacy.Boolean
  | Bytes { width; padded } ->
      Privacy.Bytes
        {
          width;
          policy =
            (if padded then Privacy.Padded else Privacy.Exact);
        }

let lower_atom (t : T.term T.located) =
  match t.node with
  | T.Atom name when T.is_lower_identifier name -> name
  | T.Atom _ ->
      refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-TERM"
        "Expected an atom using lowercase CardaLog identifier syntax"
  | _ ->
      refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-TERM"
        "Expected a lowercase atom"

let raw_atom (t : T.term T.located) =
  match t.node with
  | T.Atom name -> name
  | _ ->
      refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-TERM"
        "Expected an atom literal"

let string_literal (t : T.term T.located) =
  match t.node with
  | T.String text -> text
  | _ ->
      refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-TERM"
        "Expected a string literal"

let integer_literal (t : T.term T.located) =
  match t.node with
  | T.Integer value -> value
  | _ ->
      refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-TERM"
        "Expected an integer literal"

let indicator (t : T.term T.located) =
  match t.node with
  | T.Indicator (name, arity) -> name, arity
  | _ ->
      refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-PREDICATE"
        "Expected a predicate indicator such as post_message/1"

let expect_indicator t expected_name =
  let name, arity = indicator t in
  if not (String.equal name expected_name) || not (Z.equal arity Z.one)
  then
    refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-PREDICATE"
      ("Expected " ^ expected_name ^ "/1")

let expect_arity span name arguments count =
  if List.length arguments <> count then
    refuse span "CARDALOG-MIDNIGHT-PRIVACY-ARITY"
      (Printf.sprintf "%s requires exactly %d argument%s" name count
         (if count = 1 then "" else "s"))

type ledger_cell = {
  cell_name : string;
  cell_type : cell_type;
  cell_init : cell_init;
  cell_span : S.span;
}

type hash_argument =
  | Hash_bytes of string
  | Hash_local of string
  | Hash_ledger of string

type local_source =
  | Public_input
  | Witness_fetch of string
  | Derived_hash of hash_argument list

type entry_local = {
  local_name : string;
  local_type : cell_type;
  local_source : local_source;
  local_span : S.span;
}

type resolved_value =
  | Const_bool of bool
  | Const_bytes of string
  | Local_ref of string
  | Ledger_ref of string

type requirement = {
  req_condition : resolved_value * resolved_value;
  req_code : string;
  req_span : S.span;
}

type write = {
  write_cell : string;
  write_value : resolved_value;
  write_span : S.span;
}

type entry_model = {
  entry_name : string;
  entry_span : S.span;
  bound_cell : string;
  locals : entry_local list;
  requirements : requirement list;
  writes : write list;
}

let check_source ~filename ~source =
  match S.parse ~filename source with
  | Error (error : T.parse_error) ->
      Error
        [
          {
            Checked.code = "CARDALOG-MIDNIGHT-PRIVACY-SYNTAX";
            Checked.message = error.message;
            Checked.span = to_checked_span error.span;
          };
        ]
  | Ok program -> (
      let default_span =
        match program with
        | statement :: _ -> statement.span
        | [] -> fallback_span filename
      in
      let run () =
        let statements =
          List.map (fun (st : T.statement T.located) -> st.node) program
        in
        let directives, clauses =
          List.fold_left
            (fun (directives, clauses) -> function
              | T.Directive directive -> directive :: directives, clauses
              | T.Clause clause -> directives, clause :: clauses
              | T.Query (_, span) ->
                  refuse span "CARDALOG-MIDNIGHT-PRIVACY-QUERY"
                    "Queries are not entries in a Midnight privacy source")
            ([], []) statements
        in
        let directives = List.rev directives
        and clauses = List.rev clauses in
        let allowed =
          [
            "module";
            "use_module";
            "target";
            "predicate";
            "argument";
            "determinism";
            "new_ledger";
            "ledger_argument";
            "host_callback";
            "entry_local";
            "require_after_success";
            "write_after_success";
            "entry";
          ]
        in
        List.iter
          (fun (directive : S.directive) ->
            if not (List.mem directive.name.node allowed) then
              refuse directive.span
                "CARDALOG-MIDNIGHT-PRIVACY-DIRECTIVE"
                ("Unsupported Midnight privacy directive "
               ^ directive.name.node))
          directives;
        let by_name name =
          List.filter
            (fun (directive : S.directive) ->
              String.equal directive.name.node name)
            directives
        in
        let one_global name =
          match by_name name with
          | [ (directive : S.directive) ] -> directive
          | [] ->
              refuse default_span
                "CARDALOG-MIDNIGHT-PRIVACY-DIRECTIVE"
                ("Missing required directive " ^ name)
          | (directive : S.directive) :: _ ->
              refuse directive.span
                "CARDALOG-MIDNIGHT-PRIVACY-DUPLICATE"
                ("Directive " ^ name ^ " must occur exactly once")
        in
        let module_directive = one_global "module" in
        expect_arity module_directive.span "module/2"
          module_directive.arguments 2;
        let contract_name =
          lower_atom (List.nth module_directive.arguments 0)
        in
        let export_term = List.nth module_directive.arguments 1 in
        let exports =
          match export_term.node with
          | T.List items -> items
          | _ ->
              refuse export_term.span
                "CARDALOG-MIDNIGHT-PRIVACY-EXPORT"
                "Module exports must be a list of entry indicators"
        in
        if exports = [] then
          refuse export_term.span "CARDALOG-MIDNIGHT-PRIVACY-EXPORT"
            "The privacy contract exports at least one entry";
        let entry_names = List.map (fun item -> indicator item) exports in
        List.iter
          (fun item ->
            let _, arity = indicator item in
            if not (Z.equal arity Z.one) then
              refuse item.span
                "CARDALOG-MIDNIGHT-PRIVACY-PREDICATE-ARITY"
                "Privacy entries carry exactly one ledger-bound Boolean \
                 argument")
          exports;
        let export_names = List.map fst entry_names in
        let seen_names =
          List.sort_uniq String.compare export_names
        in
        if List.length seen_names <> List.length export_names then
          refuse export_term.span "CARDALOG-MIDNIGHT-PRIVACY-DUPLICATE"
            "Module exports must name each entry exactly once";
        (* Every entry-scoped directive names its owning entry explicitly.
           Ownership and indicator shape are validated here, before any
           per-entry filtering, so a misspelled entry (a
           require_after_success(clear_mesage/1, ...) quietly dropping its
           authorization), a wrong-arity indicator or a malformed indicator
           can never be silently ignored. *)
        let entry_scoped =
          [
            "predicate";
            "argument";
            "determinism";
            "ledger_argument";
            "entry_local";
            "require_after_success";
            "write_after_success";
            "entry";
          ]
        in
        List.iter
          (fun (d : S.directive) ->
            if
              List.exists
                (fun scoped -> String.equal scoped d.name.node)
                entry_scoped
            then
              match d.arguments with
              | [] ->
                  refuse d.span "CARDALOG-MIDNIGHT-PRIVACY-ARITY"
                    (d.name.node
                   ^ " requires an entry indicator such as post_message/1 \
                      as its first argument")
              | first :: _ -> (
                  match first.node with
                  | T.Indicator (candidate, arity) ->
                      if not (Z.equal arity Z.one) then
                        refuse first.span
                          "CARDALOG-MIDNIGHT-PRIVACY-PREDICATE-ARITY"
                          ("Privacy entries carry exactly one ledger-bound \
                            Boolean argument: expected " ^ candidate ^ "/1")
                      else if
                        not
                          (List.exists
                             (fun exported ->
                               String.equal exported candidate)
                             export_names)
                      then
                        refuse first.span
                          "CARDALOG-MIDNIGHT-PRIVACY-REFERENCE"
                          ("Entry-scoped directive " ^ d.name.node
                         ^ " names unknown entry " ^ candidate
                         ^ ": expected one of "
                          ^ String.concat ", " export_names)
                  | _ ->
                      refuse first.span
                        "CARDALOG-MIDNIGHT-PRIVACY-PREDICATE"
                        "Expected a predicate indicator such as \
                         post_message/1"))
          directives;
        let use_module = one_global "use_module" in
        expect_arity use_module.span "use_module/1" use_module.arguments 1;
        if
          not
            (String.equal
               (lower_atom (List.nth use_module.arguments 0))
               "midnight_zkir_v1")
        then
          refuse
            (List.nth use_module.arguments 0).span
            "CARDALOG-MIDNIGHT-PRIVACY-DIRECTIVE"
            "use_module/1 must be midnight_zkir_v1";
        let target = one_global "target" in
        expect_arity target.span "target/1" target.arguments 1;
        if
          not
            (String.equal
               (lower_atom (List.nth target.arguments 0))
               "midnight_zkir_v1")
        then
          refuse
            (List.nth target.arguments 0).span
            "CARDALOG-MIDNIGHT-PRIVACY-TARGET"
            "The privacy boundary requires target midnight_zkir_v1";
        let ledger_directives = by_name "new_ledger" in
        if ledger_directives = [] then
          refuse default_span "CARDALOG-MIDNIGHT-PRIVACY-LEDGER"
            "The privacy boundary requires at least one public ledger cell";
        let ledger_names =
          List.map
            (fun (d : S.directive) ->
              expect_arity d.span "new_ledger/3" d.arguments 3;
              lower_atom (List.nth d.arguments 0))
            ledger_directives
        in
        if
          List.length (List.sort_uniq String.compare ledger_names)
          <> List.length ledger_names
        then
          refuse
            (List.hd ledger_directives).span
            "CARDALOG-MIDNIGHT-PRIVACY-DUPLICATE"
            "Ledger cells must have distinct names";
        let ledgers =
          List.map2
            (fun (d : S.directive) name ->
              let typ = parse_cell_type (List.nth d.arguments 1) in
              let init =
                parse_cell_init typ (List.nth d.arguments 2)
              in
              { cell_name = name; cell_type = typ; cell_init = init;
                cell_span = d.span })
            ledger_directives ledger_names
        in
        let find_ledger name =
          List.find_opt (fun cell -> String.equal cell.cell_name name)
            ledgers
        in
        let callback_directive = one_global "host_callback" in
        expect_arity callback_directive.span "host_callback/3"
          callback_directive.arguments 3;
        let callback_name =
          raw_atom (List.nth callback_directive.arguments 0)
        in
        if callback_name = "" then
          refuse
            (List.nth callback_directive.arguments 0).span
            "CARDALOG-MIDNIGHT-PRIVACY-CALLBACK"
            "Witness callbacks need a non-empty identifier";
        let callback_arity =
          integer_literal (List.nth callback_directive.arguments 1)
        in
        if not (Z.equal callback_arity Z.zero) then
          refuse
            (List.nth callback_directive.arguments 1).span
            "CARDALOG-MIDNIGHT-PRIVACY-CALLBACK-ARITY"
            "Witness callbacks are fresh zero-argument invocations";
        let callback_type =
          parse_cell_type (List.nth callback_directive.arguments 2)
        in
        (match callback_type with
        | Bytes { width = 32; padded = false } -> ()
        | _ ->
            refuse
              (List.nth callback_directive.arguments 2).span
              "CARDALOG-MIDNIGHT-PRIVACY-WITNESS-TYPE"
              "Witness callbacks return exactly bytes32");
        let resolve_callback candidate =
          String.map
            (function '_' -> '-' | ch -> Char.uppercase_ascii ch)
            candidate
        in
        let for_entry name =
          List.filter
            (fun (d : S.directive) ->
              match d.arguments with
              | first :: _ -> (
                  match first.node with
                  | T.Indicator (candidate, arity)
                    when String.equal candidate name
                         && Z.equal arity Z.one ->
                      true
                  | _ -> false)
              | [] -> false)
            directives
        in
        let one_entry entry_name directive_name =
          match
            List.filter
              (fun (d : S.directive) ->
                String.equal d.name.node directive_name)
              (for_entry entry_name)
          with
          | [ directive ] -> directive
          | [] ->
              refuse default_span
                "CARDALOG-MIDNIGHT-PRIVACY-DIRECTIVE"
                ("Missing " ^ directive_name ^ " for entry " ^ entry_name)
          | directive :: _ ->
              refuse directive.span
                "CARDALOG-MIDNIGHT-PRIVACY-DUPLICATE"
                (directive_name ^ " must occur exactly once for entry "
               ^ entry_name)
        in
        (* All entry-local names across entries, for cross-entry diagnosis. *)
        let entry_local_directives = by_name "entry_local" in
        let local_owner local_name =
          List.find_opt
            (fun (d : S.directive) ->
              match d.arguments with
              | first :: second :: _ -> (
                  match first.node, second.node with
                  | T.Indicator (_candidate, arity), T.Atom other
                    when Z.equal arity Z.one
                         && T.is_lower_identifier other
                         && String.equal other local_name ->
                      true
                  | _ -> false)
              | _ -> false)
            entry_local_directives
        in
        let owner_entry (d : S.directive) =
          match d.arguments with
          | first :: _ -> (
              match first.node with
              | T.Indicator (candidate, _) -> candidate
              | _ -> "<unknown>")
          | [] -> "<unknown>"
        in
        let models =
          List.map
            (fun entry_name ->
              let predicate = one_entry entry_name "predicate" in
              expect_arity predicate.span "predicate/1" predicate.arguments
                1;
              expect_indicator (List.nth predicate.arguments 0) entry_name;
              let argument = one_entry entry_name "argument" in
              expect_arity argument.span "argument/4" argument.arguments 4;
              expect_indicator (List.nth argument.arguments 0) entry_name;
              if
                not
                  (Z.equal
                     (integer_literal (List.nth argument.arguments 1))
                     Z.one)
              then
                refuse
                  (List.nth argument.arguments 1).span
                  "CARDALOG-MIDNIGHT-PRIVACY-ARGUMENT"
                  "Privacy relation argument positions are 1";
              if
                not
                  (String.equal
                     (lower_atom (List.nth argument.arguments 2))
                     "boolean")
              then
                refuse
                  (List.nth argument.arguments 2).span
                  "CARDALOG-MIDNIGHT-PRIVACY-ARGUMENT-TYPE"
                  "Privacy relation arguments are Boolean";
              if
                not
                  (String.equal
                     (lower_atom (List.nth argument.arguments 3))
                     "in")
              then
                refuse
                  (List.nth argument.arguments 3).span
                  "CARDALOG-MIDNIGHT-PRIVACY-ARGUMENT-MODE"
                  "Privacy relation arguments use mode in";
              let determinism = one_entry entry_name "determinism" in
              expect_arity determinism.span "determinism/2"
                determinism.arguments 2;
              expect_indicator
                (List.nth determinism.arguments 0)
                entry_name;
              if
                not
                  (String.equal
                     (lower_atom (List.nth determinism.arguments 1))
                     "semidet")
              then
                refuse
                  (List.nth determinism.arguments 1).span
                  "CARDALOG-MIDNIGHT-PRIVACY-DETERMINISM"
                  "Privacy entries are semidet";
              let binding = one_entry entry_name "ledger_argument" in
              expect_arity binding.span "ledger_argument/3"
                binding.arguments 3;
              expect_indicator (List.nth binding.arguments 0) entry_name;
              if
                not
                  (Z.equal
                     (integer_literal (List.nth binding.arguments 1))
                     Z.one)
              then
                refuse
                  (List.nth binding.arguments 1).span
                  "CARDALOG-MIDNIGHT-PRIVACY-LEDGER-BINDING"
                  "Relation argument 1 must read the ledger cell";
              let bound_name =
                lower_atom (List.nth binding.arguments 2)
              in
              (match find_ledger bound_name with
              | Some { cell_type = Boolean; _ } -> ()
              | _ ->
                  refuse
                    (List.nth binding.arguments 2).span
                    "CARDALOG-MIDNIGHT-PRIVACY-LEDGER-BINDING"
                    "Relation argument 1 must bind a Boolean ledger cell");
              let entry = one_entry entry_name "entry" in
              expect_arity entry.span "entry/2" entry.arguments 2;
              expect_indicator (List.nth entry.arguments 0) entry_name;
              if
                not
                  (String.equal
                     (lower_atom (List.nth entry.arguments 1))
                     "unit")
              then
                refuse
                  (List.nth entry.arguments 1).span
                  "CARDALOG-MIDNIGHT-PRIVACY-RESULT"
                  "Privacy entries return unit";
              let local_directives =
                List.filter
                  (fun (d : S.directive) ->
                    String.equal d.name.node "entry_local")
                  (for_entry entry_name)
              in
              let local_names =
                List.map
                  (fun (d : S.directive) ->
                    expect_arity d.span "entry_local/4" d.arguments 4;
                    expect_indicator (List.nth d.arguments 0) entry_name;
                    lower_atom (List.nth d.arguments 1))
                  local_directives
              in
              if
                List.length (List.sort_uniq String.compare local_names)
                <> List.length local_names
              then
                refuse
                  (List.hd local_directives).span
                  "CARDALOG-MIDNIGHT-PRIVACY-DUPLICATE"
                  ("Entry " ^ entry_name
                 ^ " declares each local exactly once");
              let rec resolve_locals earlier = function
                | [] -> []
                | ((d : T.directive), local_name) :: rest ->
                    let typ =
                      parse_cell_type (List.nth d.arguments 2)
                    in
                    let kind_term = List.nth d.arguments 3 in
                    let source =
                      match kind_term.node with
                      | T.Atom name
                        when T.is_lower_identifier name
                             && String.equal name "public_input" ->
                          Public_input
                      | T.Call (callback, [ target ])
                        when String.equal callback.node "witness" -> (
                          let wanted = raw_atom target in
                          if
                            not
                              (String.equal
                                 (resolve_callback wanted)
                                 (resolve_callback callback_name))
                          then
                            refuse target.span
                              "CARDALOG-MIDNIGHT-PRIVACY-WITNESS-CALLBACK"
                              ("Entry-local witness must fetch the \
                                declared callback " ^ callback_name);
                          (match typ with
                          | Bytes { width = 32; padded = false } -> ()
                          | _ ->
                              refuse
                                (List.nth d.arguments 2).span
                                "CARDALOG-MIDNIGHT-PRIVACY-WITNESS-TYPE"
                                "Witness locals hold exactly bytes32");
                          Witness_fetch wanted)
                      | T.Call (derived, [ hash ])
                        when String.equal derived.node "derived" -> (
                          match hash.node with
                          | T.Call (persistent, hash_args)
                            when String.equal persistent.node
                                   "persistent_hash" ->
                              if hash_args = [] then
                                refuse hash.span
                                  "CARDALOG-MIDNIGHT-PRIVACY-HASH"
                                  "Persistent hashing requires at least one \
                                   bytes argument";
                              let resolve_hash_argument
                                  (arg : T.term T.located) =
                                match arg.node with
                                | T.String text -> Hash_bytes text
                                | T.Atom name -> (
                                    match zero_bytes arg.span name with
                                    | Some bytes -> Hash_bytes bytes
                                    | None -> (
                                        (* Sanctioned bare-local spelling:
                                           persistent_hash("bboard:pk:",
                                           secret_key). Bare atoms resolve
                                           through the existing typed scopes
                                           only: an earlier-declared local
                                           of this entry. Anything else
                                           keeps its located refusal below,
                                           so the sanctioned syntax is
                                           unchanged. *)
                                        match
                                          List.find_opt
                                            (fun local ->
                                              String.equal local.local_name
                                                name)
                                            earlier
                                        with
                                        | Some local -> (
                                            match local.local_type with
                                            | Bytes _ -> Hash_local name
                                            | Boolean ->
                                                refuse arg.span
                                                  "CARDALOG-MIDNIGHT-PRIVACY-HASH-TYPE"
                                                  "Persistent hashing takes \
                                                   fixed-bytes arguments")
                                        | None -> (
                                            match local_owner name with
                                            | Some owner
                                              when not
                                                     (String.equal
                                                        (owner_entry owner)
                                                        entry_name) ->
                                                refuse arg.span
                                                  "CARDALOG-MIDNIGHT-PRIVACY-SCOPE"
                                                  ("Entry-local " ^ name
                                                 ^ " belongs to entry "
                                                  ^ owner_entry owner
                                                  ^ " and never crosses \
                                                     entries")
                                            | Some _ ->
                                                refuse arg.span
                                                  "CARDALOG-MIDNIGHT-PRIVACY-DEFINITE-ASSIGNMENT"
                                                  ("Entry-local " ^ name
                                                 ^ " is read before any \
                                                    ordered fetch or \
                                                    assignment dominates \
                                                    this use")
                                            | None -> (
                                                (* A bare atom naming a
                                                   ledger cell is not a
                                                   sanctioned hash form: the
                                                   explicit ledger(Cell)
                                                   wrapper keeps ledger reads
                                                   distinct from local reads,
                                                   so a misspelled local
                                                   cannot silently bind a
                                                   cell. *)
                                                match find_ledger name with
                                                | Some _ ->
                                                    refuse arg.span
                                                      "CARDALOG-MIDNIGHT-PRIVACY-HASH-ARGUMENT"
                                                      ("Hash argument "
                                                     ^ name
                                                     ^ " names a ledger \
                                                        cell: write ledger("
                                                      ^ name
                                                      ^ ") so ledger reads \
                                                         stay explicit")
                                                | None ->
                                                    refuse arg.span
                                                      "CARDALOG-MIDNIGHT-PRIVACY-HASH-ARGUMENT"
                                                      "Hash arguments are \
                                                       string literals, \
                                                       bare earlier locals, \
                                                       local(Name) or \
                                                       ledger(Cell)"))))
                                | T.Call (wrapper, [ inner ])
                                  when String.equal wrapper.node "local"
                                  -> (
                                    let inner_name =
                                      lower_atom inner
                                    in
                                    match
                                      List.find_opt
                                        (fun local ->
                                          String.equal local.local_name
                                            inner_name)
                                        earlier
                                    with
                                    | Some local -> (
                                        match local.local_type with
                                        | Bytes _ -> Hash_local inner_name
                                        | Boolean ->
                                            refuse inner.span
                                              "CARDALOG-MIDNIGHT-PRIVACY-HASH-TYPE"
                                              "Persistent hashing takes \
                                               fixed-bytes arguments")
                                    | None -> (
                                        match local_owner inner_name with
                                        | Some owner
                                          when not
                                                 (String.equal
                                                    (owner_entry owner)
                                                    entry_name) ->
                                            refuse inner.span
                                              "CARDALOG-MIDNIGHT-PRIVACY-SCOPE"
                                              ("Entry-local " ^ inner_name
                                             ^ " belongs to entry "
                                              ^ owner_entry owner
                                              ^ " and never crosses entries")
                                        | _ ->
                                            refuse inner.span
                                              "CARDALOG-MIDNIGHT-PRIVACY-DEFINITE-ASSIGNMENT"
                                              ("Entry-local " ^ inner_name
                                             ^ " is read before any ordered \
                                                fetch or assignment \
                                                dominates this use")))
                                | T.Call (wrapper, [ inner ])
                                  when String.equal wrapper.node "ledger"
                                  -> (
                                    let cell_name = lower_atom inner in
                                    match find_ledger cell_name with
                                    | Some { cell_type = Bytes _; _ } ->
                                        Hash_ledger cell_name
                                    | _ ->
                                        refuse inner.span
                                          "CARDALOG-MIDNIGHT-PRIVACY-HASH-TYPE"
                                          "Persistent hashing takes \
                                           fixed-bytes arguments")
                                | _ ->
                                    refuse arg.span
                                      "CARDALOG-MIDNIGHT-PRIVACY-HASH-ARGUMENT"
                                      "Hash arguments are string literals, \
                                       bare earlier locals, local(Name) or \
                                       ledger(Cell)"
                              in
                              let resolved =
                                List.map resolve_hash_argument hash_args
                              in
                              (match typ with
                              | Bytes { width = 32; padded = false } ->
                                  ()
                              | _ ->
                                  refuse
                                    (List.nth d.arguments 2).span
                                    "CARDALOG-MIDNIGHT-PRIVACY-TYPE"
                                    "Derived locals hold the bytes32 \
                                     persistent-hash result");
                              Derived_hash resolved
                          | _ ->
                              refuse hash.span
                                "CARDALOG-MIDNIGHT-PRIVACY-LOCAL-SOURCE"
                                "Derived locals are \
                                 derived(persistent_hash(...))")
                      | _ ->
                          refuse kind_term.span
                            "CARDALOG-MIDNIGHT-PRIVACY-LOCAL-SOURCE"
                            "Entry-local sources are public_input, \
                             witness(Callback) or \
                             derived(persistent_hash(...))"
                    in
                    let local =
                      {
                        local_name;
                        local_type = typ;
                        local_source = source;
                        local_span = d.span;
                      }
                    in
                    local :: resolve_locals (earlier @ [ local ]) rest
              in
              let locals =
                resolve_locals []
                  (List.combine local_directives local_names)
              in
              let find_local local_name =
                List.find_opt
                  (fun local -> String.equal local.local_name local_name)
                  locals
              in
              let resolve_literal (t : T.term T.located) =
                match t.node with
                | T.Atom name
                  when T.is_lower_identifier name
                       && (String.equal name "true"
                         || String.equal name "false") ->
                    Const_bool (String.equal name "true")
                | T.Atom name -> (
                    match zero_bytes t.span name with
                    | Some bytes -> Const_bytes bytes
                    | None ->
                        refuse t.span
                          "CARDALOG-MIDNIGHT-PRIVACY-TERM"
                          "Literals are true, false, zero<N> or string \
                           literals")
                | T.String text -> Const_bytes text
                | T.Integer _ ->
                    refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-TYPE"
                      "Numeric literals stay on the existing routes: no \
                       numeric widening on the privacy subset"
                | _ ->
                    refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-TERM"
                      "Literals are true, false, zero<N> or string literals"
              in
              let resolve_side (t : T.term T.located) =
                match t.node with
                | T.Call (constant, [ literal ])
                  when String.equal constant.node "constant" ->
                    resolve_literal literal
                | T.Call (wrapper, [ inner ])
                  when String.equal wrapper.node "local" -> (
                    let inner_name = lower_atom inner in
                    match find_local inner_name with
                    | Some _ -> Local_ref inner_name
                    | None -> (
                        match local_owner inner_name with
                        | Some owner ->
                            refuse inner.span
                              "CARDALOG-MIDNIGHT-PRIVACY-SCOPE"
                              ("Entry-local " ^ inner_name ^ " belongs to \
                                entry "
                              ^ owner_entry owner
                              ^ " and never crosses entries")
                        | None ->
                            refuse inner.span
                              "CARDALOG-MIDNIGHT-PRIVACY-REFERENCE"
                              ("Unresolved entry-local " ^ inner_name)))
                | T.Call (wrapper, [ inner ])
                  when String.equal wrapper.node "ledger" -> (
                    let cell_name = lower_atom inner in
                    match find_ledger cell_name with
                    | Some _ -> Ledger_ref cell_name
                    | None ->
                        refuse inner.span
                          "CARDALOG-MIDNIGHT-PRIVACY-REFERENCE"
                          ("Unresolved ledger cell " ^ cell_name))
                | _ ->
                    refuse t.span "CARDALOG-MIDNIGHT-PRIVACY-VALUE"
                      "Values are constant(...), local(...) or ledger(...)"
              in
              let check_raw_publication (d : S.directive) value =
                match value with
                | Local_ref inner_name -> (
                    match find_local inner_name with
                    | Some { local_source = Witness_fetch _; _ } ->
                        refuse d.span
                          "CARDALOG-MIDNIGHT-PRIVACY-WITNESS-PUBLICATION"
                          ("Entry " ^ entry_name
                         ^ " publishes raw witness bytes: disclose an \
                            explicit derived value instead")
                    | _ -> ())
                | _ -> ()
              in
              let requirements =
                List.map
                  (fun (d : S.directive) ->
                    let count = List.length d.arguments in
                    if count <> 2 && count <> 3 then
                      refuse d.span
                        "CARDALOG-MIDNIGHT-PRIVACY-ARITY"
                        "require_after_success/3 is \
                         require_after_success(Entry, Condition, Code)";
                    expect_indicator (List.nth d.arguments 0) entry_name;
                    let condition = List.nth d.arguments 1 in
                    let sides =
                      match condition.node with
                      | T.Call (equal, [ left; right ])
                        when String.equal equal.node "equal" ->
                          resolve_side left, resolve_side right
                      | _ ->
                          refuse condition.span
                            "CARDALOG-MIDNIGHT-PRIVACY-REQUIRE-CONDITION"
                            "Post-success requirements are equal(A, B) \
                             over local(...), ledger(...) and \
                             constant(...)"
                    in
                    let code =
                      if count = 3 then
                        string_literal (List.nth d.arguments 2)
                      else "CARDALOG-REQUIRE-FAILURE"
                    in
                    { req_condition = sides; req_code = code;
                      req_span = d.span })
                  (List.filter
                     (fun (d : S.directive) ->
                       String.equal d.name.node "require_after_success")
                     (for_entry entry_name))
              in
              let writes =
                List.map
                  (fun (d : S.directive) ->
                    let count = List.length d.arguments in
                    if count = 4 then
                      refuse d.span
                        "CARDALOG-MIDNIGHT-PRIVACY-DISCLOSURE"
                        "Public writes require the explicit disclosed \
                         fifth argument";
                    expect_arity d.span "write_after_success/5" d.arguments
                      5;
                    expect_indicator (List.nth d.arguments 0) entry_name;
                    let cell_name =
                      lower_atom (List.nth d.arguments 1)
                    in
                    (match find_ledger cell_name with
                    | Some _ -> ()
                    | None ->
                        refuse
                          (List.nth d.arguments 1).span
                          "CARDALOG-MIDNIGHT-PRIVACY-WRITE-TARGET"
                          ("Unresolved ledger cell " ^ cell_name));
                    let value = resolve_side (List.nth d.arguments 2) in
                    check_raw_publication d value;
                    if
                      not
                        (String.equal
                           (lower_atom (List.nth d.arguments 3))
                           "once")
                    then
                      refuse
                        (List.nth d.arguments 3).span
                        "CARDALOG-MIDNIGHT-PRIVACY-MULTIPLICITY"
                        "Writes apply once";
                    if
                      not
                        (String.equal
                           (lower_atom (List.nth d.arguments 4))
                           "disclosed")
                    then
                      refuse
                        (List.nth d.arguments 4).span
                        "CARDALOG-MIDNIGHT-PRIVACY-DISCLOSURE"
                        "Public writes require WITH DISCLOSURE";
                    {
                      write_cell = cell_name;
                      write_value = value;
                      write_span = d.span;
                    })
                  (List.filter
                     (fun (d : S.directive) ->
                       String.equal d.name.node "write_after_success")
                     (for_entry entry_name))
              in
              (* Set semantics: identical duplicate writes collapse;
                 contradictory writes to one cell are refused. *)
              let value_key = function
                | Const_bool value -> "bool:" ^ string_of_bool value
                | Const_bytes text ->
                    "bytes:" ^ string_of_int (String.length text) ^ ":"
                    ^ text
                | Local_ref name -> "local:" ^ name
                | Ledger_ref name -> "ledger:" ^ name
              in
              let writes =
                List.fold_left
                  (fun kept write ->
                    match
                      List.find_opt
                        (fun other ->
                          String.equal other.write_cell write.write_cell)
                        kept
                    with
                    | None -> kept @ [ write ]
                    | Some other
                      when String.equal
                             (value_key other.write_value)
                             (value_key write.write_value) ->
                        kept
                    | Some _ ->
                        refuse write.write_span
                          "CARDALOG-MIDNIGHT-PRIVACY-CONTRADICTORY"
                          ("Contradictory writes to ledger cell "
                         ^ write.write_cell
                         ^ ": set semantics cannot stage two values"))
                  [] writes
              in
              {
                entry_name;
                entry_span = entry.span;
                bound_cell = bound_name;
                locals;
                requirements;
                writes;
              })
            export_names
        in
        (* Pure finite relations: ground Boolean facts only,
           order-independent with set semantics. *)
        let facts =
          List.map
            (fun (clause : S.clause) ->
              match clause.head.node with
              | T.Call (name, [ argument ])
                when T.is_lower_identifier name.node
                     && List.mem name.node export_names -> (
                  if clause.body <> [] then
                    refuse clause.span
                      "CARDALOG-MIDNIGHT-PRIVACY-RULE-BODY"
                      "Privacy relations contain ground facts only";
                  match argument.node with
                  | T.Atom value
                    when T.is_lower_identifier value
                         && (String.equal value "true"
                           || String.equal value "false") ->
                      name.node, String.equal value "true", clause.span
                  | _ ->
                      refuse argument.span
                        "CARDALOG-MIDNIGHT-PRIVACY-TYPE"
                        "Privacy relation facts contain Boolean literals")
              | _ ->
                  refuse clause.span
                    "CARDALOG-MIDNIGHT-PRIVACY-CLAUSE"
                    "Expected a ground Entry/1 fact for a declared entry")
            clauses
        in
        let facts_for entry_name =
          let ordered =
            List.filter_map
              (fun (name, value, span) ->
                if String.equal name entry_name then Some (value, span)
                else None)
              facts
          in
          let unique =
            List.fold_left
              (fun kept ((value, _) as fact) ->
                if
                  List.exists
                    (fun (kept_value, _) -> kept_value = value)
                    kept
                then kept
                else kept @ [ fact ])
              [] ordered
          in
          if unique = [] then
            refuse default_span
              "CARDALOG-MIDNIGHT-PRIVACY-FINITE-RELATION"
              ("Entry " ^ entry_name
             ^ " needs at least one ground Boolean fact");
          unique
        in
        let to_privacy = to_privacy_span in
        let id ordinal : Privacy.declaration_id =
          { Privacy.frontend = "cardalog"; Privacy.ordinal = ordinal }
        in
        let ledger_ids =
          List.mapi (fun ordinal cell -> cell.cell_name, id ordinal) ledgers
        in
        let ledger_id name = List.assoc name ledger_ids in
        let next_ordinal = ref (List.length ledgers) in
        let entry_tables =
          List.map
            (fun (model : entry_model) ->
              let table =
                List.map
                  (fun (local : entry_local) ->
                    let ordinal = !next_ordinal in
                    incr next_ordinal;
                    local.local_name, id ordinal)
                  model.locals
              in
              model.entry_name, table)
            models
        in
        let entry_ids =
          List.map
            (fun (model : entry_model) ->
              let ordinal = !next_ordinal in
              incr next_ordinal;
              model.entry_name, id ordinal)
            models
        in
        let local_id entry_name local_name =
          List.assoc local_name (List.assoc entry_name entry_tables)
        in
        let declarations =
          List.map2
            (fun cell ordinal ->
              {
                Privacy.id = id ordinal;
                Privacy.name = cell.cell_name;
                Privacy.value_type = privacy_value_type cell.cell_type;
                Privacy.storage = Privacy.Public_ledger;
                Privacy.initial_value =
                  (match cell.cell_init with
                  | Bool_init value -> Privacy.Bool value
                  | Bytes_init text -> Privacy.Bytes_lit text);
                Privacy.span = to_privacy cell.cell_span;
              })
            ledgers
            (List.init (List.length ledgers) Fun.id)
          @ List.concat_map
              (fun (model : entry_model) ->
                List.map
                  (fun (local : entry_local) ->
                    {
                      Privacy.id = local_id model.entry_name local.local_name;
                      Privacy.name = local.local_name;
                      Privacy.value_type =
                        privacy_value_type local.local_type;
                      Privacy.storage =
                        (match local.local_source with
                        | Public_input -> Privacy.Public_argument
                        | Witness_fetch _ -> Privacy.Witness
                        | Derived_hash _ -> Privacy.Local);
                      Privacy.initial_value = Privacy.Absent;
                      Privacy.span = to_privacy local.local_span;
                    })
                  model.locals)
            models
        in
        let expression_of_value entry_name at = function
          | Const_bool value -> Privacy.Bool_lit (value, at)
          | Const_bytes text -> Privacy.Bytes_lit (text, at)
          | Local_ref name ->
              Privacy.Reference (local_id entry_name name, at)
          | Ledger_ref name -> Privacy.Reference (ledger_id name, at)
        in
        let entries =
          List.map
            (fun (model : entry_model) ->
              let facts = facts_for model.entry_name in
              let condition_span =
                to_privacy (snd (List.hd facts))
              in
              let status_id = ledger_id model.bound_cell in
              let tuple_match (value, fact_span) =
                let at = to_privacy fact_span in
                Privacy.Equal
                  ( Privacy.Reference (status_id, at),
                    Privacy.Bool_lit (value, at),
                    at )
              in
              let relation_match =
                match facts with
                | first :: rest ->
                    List.fold_left
                      (fun previous current ->
                        Privacy.Or
                          ( previous,
                            tuple_match current,
                            to_privacy (snd current) ))
                      (tuple_match first) rest
                | [] -> assert false
              in
              let guard =
                Privacy.Reject_if
                  {
                    condition =
                      Privacy.Not (relation_match, condition_span);
                    code = "CARDALOG-RELATION-FAILURE";
                    message =
                      "The finite relation has no matching case";
                    span = condition_span;
                  }
              in
              let staged_locals =
                List.map
                  (fun (local : entry_local) ->
                    let at = to_privacy local.local_span in
                    let target =
                      local_id model.entry_name local.local_name
                    in
                    match local.local_source with
                    | Public_input -> None
                    | Witness_fetch _ ->
                        Some
                          (Privacy.Fetch_witness
                             {
                               callback = callback_name;
                               target;
                               span = at;
                             })
                    | Derived_hash hash_args ->
                        let arguments =
                          List.map
                            (function
                              | Hash_bytes text ->
                                  Privacy.Bytes_lit (text, at)
                              | Hash_local name ->
                                  Privacy.Reference
                                    ( local_id model.entry_name name,
                                      at )
                              | Hash_ledger name ->
                                  Privacy.Reference
                                    (ledger_id name, at))
                            hash_args
                        in
                        Some
                          (Privacy.Assign_local
                             {
                               target;
                               value =
                                 Privacy.Hash
                                   { args = arguments;
                                     span = at };
                               span = at;
                             }))
                  model.locals
              in
              let staged_locals = List.filter_map Fun.id staged_locals in
              let staged_requirements =
                List.map
                  (fun req ->
                    let at = to_privacy req.req_span in
                    let left, right = req.req_condition in
                    Privacy.Require
                      {
                        condition =
                          Privacy.Equal
                            ( expression_of_value model.entry_name at left,
                              expression_of_value model.entry_name at
                                right,
                              at );
                        code = req.req_code;
                        message =
                          "CardaLog post-success requirement failed";
                        span = at;
                      })
                  model.requirements
              in
              let staged_writes =
                List.map
                  (fun write ->
                    let at = to_privacy write.write_span in
                    Privacy.Write_public
                      {
                        target = ledger_id write.write_cell;
                        value =
                          expression_of_value model.entry_name at
                            write.write_value;
                        span = at;
                      })
                  model.writes
              in
              {
                Privacy.id = List.assoc model.entry_name entry_ids;
                Privacy.name = model.entry_name;
                Privacy.arguments =
                  List.filter_map
                    (fun (local : entry_local) ->
                      match local.local_source with
                      | Public_input ->
                          Some
                            (local_id model.entry_name local.local_name)
                      | Witness_fetch _ | Derived_hash _ -> None)
                    model.locals;
                Privacy.effects =
                  [ guard ] @ staged_locals @ staged_requirements
                  @ staged_writes
                  @ [ Privacy.Return_unit (to_privacy model.entry_span) ];
                Privacy.result_type = Privacy.Unit;
                Privacy.span = to_privacy model.entry_span;
              })
            models
        in
        let contract : Privacy.contract =
          {
            Privacy.frontend = "cardalog";
            Privacy.name = contract_name;
            Privacy.target = Privacy.Midnight_zkir_v1;
            Privacy.declarations = declarations;
            Privacy.entries = entries;
            Privacy.span = to_privacy module_directive.span;
          }
        in
        (match Privacy.check contract with
        | Ok checked -> checked
        | Error (first :: _) -> raise (Refusal (checked_of_privacy first))
        | Error [] -> assert false)
      in
      (try Ok (run ()) with Refusal diagnostic -> Error [ diagnostic ]))
