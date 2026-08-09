(** Karda surface — line-oriented TABLE/ROW/THRESHOLD reader → residual
    table-sum fold, with an optional column-declaring SCHEMA.

    One [TABLE], zero-or-more [ROW]s, and one threshold ([THRESHOLD] /
    [CONSTRAINT] / [ASSERT]). The accept/reject outcome is decided by RESIDUAL
    UPLC — never a host boolean. Two residual paths, selected by whether the
    optional [SCHEMA] declares columns:

    - **Bare schema** (no declared columns): the residual walks a [List Data]
      of [IData] lovelace amounts on-chain and runs [PLte threshold sum] (the
      W11 table→list-walk bridge; [Array_core.compile_table_sum_list_walk_residual]).
    - **Column schema** (W6-040, [SCHEMA T = { id : INT, val : INT }]): the
      residual emits a [List Data] of N-field [Constr 0 […]] rows and projects
      the named amount column on chain ([tailList]*amount_col + [headList] +
      [unIData]), then folds with [addInteger] and checks [PLte threshold sum]
      ([Array_core.compile_ncol_column_sum_residual]). [SUM(col)] names the
      projected column; without it the last declared column is summed.

    Grammar (one statement per line; blank lines and [%]/[#] comments ignored;
    statements do NOT carry a trailing period — unlike CardaLog):

      {v
      SCHEMA <name>                       optional header (W6-040): identifier only,
      |   SCHEMA <name> = { c0 : INT, … }   OR a column declaration naming the
                                            residual table's columns (ROWs then
                                            carry per-column integer cells and
                                            SUM(col) projects one column)
      TABLE <name>                        required: table name (identifier)
      ROW <id> <lovelace>                 legacy row: identifier key + amount
      ROW <c0> <c1> …                     column row: one non-negative int per column
      THRESHOLD <lovelace>                threshold: on-chain sum must reach this
      CONSTRAINT <name>? IS SUM(col)? >= N named threshold alias (W6-042)
      ASSERT <name>? SUM(col)? >= N        anonymous/named alias of CONSTRAINT (W6-043)
      v}

    A program sets its on-chain sum bound with exactly one of [THRESHOLD],
    [CONSTRAINT], or [ASSERT]; supplying two (of any kind) is a
    duplicate-threshold error. [SUM(col)] must name a declared column when a
    column schema is present; without one it names no projection (legacy fold).

    WO surface residual example (bare schema):

      {v
      TABLE t
      ROW a 10
      ROW b 20
      THRESHOLD 25
      v}

    WO column-schema example:

      {v
      SCHEMA T = { id : INT, val : INT }
      TABLE t
      ROW 1 10
      ROW 2 20
      CONSTRAINT enough IS SUM(val) >= 25
      v}

    Both sum to 30 ≥ 25 → accept, decided by the on-chain fold. The surface is
    a thin text entry point over the residual builders; it is not a full Karda
    grammar (no map/filter/group surface — see [AUDIT-FREEZE.md]). *)

open Cabol_backend

(** {1 AST} *)

(** A parsed surface program: exactly one [TABLE], zero-or-more [ROW]s in
    source order, and exactly one threshold — set by either a [THRESHOLD]
    statement, a [CONSTRAINT … IS …] alias (W6-042), or an [ASSERT …] alias
    (W6-043). [rows] are [(id, lovelace)] pairs for the legacy bare-schema
    shape (no declared columns). [column_rows] holds full integer cell lists
    when a column-declaring [SCHEMA] is present (W6-040); [columns] is the
    declared column names ([] when no column schema). [schema_name] is the
    optional [SCHEMA] header name. [constraint_name] is the optional
    [CONSTRAINT]/[ASSERT] label ([None] when the threshold came from a bare
    [THRESHOLD] or anonymous [ASSERT]). [threshold_kind] records which keyword
    set the threshold so [pretty] can round-trip the keyword. [amount_column]
    is the optional named amount column for [SUM(col)] projection ([None] →
    last column / legacy amount). *)
type program = {
  schema_name : string option;
  columns : string list;
  table_name : string;
  rows : (string * int) list;
  column_rows : int list list;
  threshold : int;
  constraint_name : string option;
  threshold_kind : [ `Threshold | `Constraint | `Assert ];
  amount_column : string option;
}

(** A parsed surface statement. [line] is the 1-based source line, kept for
    error reporting and deterministic pretty-printing. *)
type stmt =
  | SchemaStmt of { name : string; columns : string list; line : int }
  | TableStmt of { name : string; line : int }
  | RowStmt of { cells : string list; line : int }
  | ThresholdStmt of { value : int; line : int }
  | ConstraintStmt of {
      name : string option;
      value : int;
      amount_col : string option;
      line : int;
    }
  | AssertStmt of {
      name : string option;
      value : int;
      amount_col : string option;
      line : int;
    }

(** Parse error: 1-based [line] ([0] for a whole-program missing-directive
    error), human [msg], and the [raw] line text ([""] when not line-scoped). *)
type parse_error = {
  line : int;
  msg : string;
  raw : string;
}

(** Format a parse error for display:
    [karda surface line N: <msg>: `<raw>`]. Whole-program errors ([line = 0])
    print without the line/raw suffix: [karda surface: <msg>]. *)
let parse_error_message (e : parse_error) : string =
  if e.line = 0 then Printf.sprintf "karda surface: %s" e.msg
  else Printf.sprintf "karda surface line %d: %s: `%s`" e.line e.msg e.raw

(** {1 Lexing helpers} *)

let is_ident_start c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'

let is_ident_rest c = is_ident_start c || (c >= '0' && c <= '9')

let is_digit c = c >= '0' && c <= '9'

let is_valid_ident (s : string) : bool =
  String.length s > 0
  && is_ident_start s.[0]
  &&
  let n = String.length s in
  let rec loop i = i >= n || (is_ident_rest s.[i] && loop (i + 1)) in
  loop 1

(** [index_of_opt x xs]: 0-based index of the first occurrence of [x] in [xs],
    or [None]. (Local [List.index_of_opt] is not available in this OCaml base.) *)
let index_of_opt (x : string) (xs : string list) : int option =
  let rec loop i = function
    | [] -> None
    | y :: _ when String.equal x y -> Some i
    | _ :: rest -> loop (i + 1) rest
  in
  loop 0 xs

(** Parse a non-negative integer literal: all digits, in [int] range.
    [None] when empty, signed, non-digit, or out of range. *)
let parse_uint (s : string) : int option =
  if s = "" then None
  else if String.for_all is_digit s then (try Some (int_of_string s) with _ -> None)
  else None

(** Trim leading/trailing ASCII spaces, tabs, and carriage returns. *)
let trim (s : string) : string =
  let n = String.length s in
  let i = ref 0 in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\r') do
    incr i
  done;
  let j = ref (n - 1) in
  while !j >= !i && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\r') do
    decr j
  done;
  String.sub s !i (!j - !i + 1)

let is_comment (s : string) : bool =
  String.length s > 0 && (s.[0] = '#' || s.[0] = '%')

(** Split a line into whitespace-separated tokens (spaces and tabs). *)
let tokenize (line : string) : string list =
  let n = String.length line in
  let toks = ref [] in
  let buf = Buffer.create 8 in
  let flush () =
    if Buffer.length buf > 0 then begin
      toks := Buffer.contents buf :: !toks;
      Buffer.clear buf
    end
  in
  for i = 0 to n - 1 do
    let c = line.[i] in
    if c = ' ' || c = '\t' then flush ()
    else Buffer.add_char buf c
  done;
  flush ();
  List.rev !toks

let vector_noncomment_lines (src : string) : string list =
  src |> String.split_on_char '\n' |> List.map trim
  |> List.filter (fun s ->
         s <> ""
         && not (is_comment s)
         && not (String.length s > 0 && s.[0] = '/'))

let is_vector_candidate_line (line : string) : bool =
  match List.map String.uppercase_ascii (tokenize line) with
  | "SIGNER" :: _ | "SIGNER-COUNT" :: _ | "VALID-LOWER" :: _
  | "PAID-TO" :: _ ->
      true
  | [ "ASSERT"; _; "IN"; "SIGNERS" ] -> true
  | _ -> false

let has_vector_candidate (src : string) : bool =
  List.exists is_vector_candidate_line (vector_noncomment_lines src)

(** Located parse-error constructors shared by all parsers. Defined early so
    the [SCHEMA] column parser ([parse_schema_columns]) can use them. *)
let err ~line ~raw msg = Error { line; msg; raw }

let errf ~line ~raw fmt = Printf.ksprintf (fun msg -> Error { line; msg; raw }) fmt

(** Tokenize a [SCHEMA … { col : TYPE, … }] line into column/type tokens.

    Splits the raw [SCHEMA] line on the structural punctuation [`{`], [`}`],
    [`:`], and [`,`], then whitespace-tokenizes each piece and discards the
    punctuation tokens themselves (their meaning is positional). Returns the
    list of column/type tokens in source order, so a caller can walk them as
    [col0; type0; col1; type1; …]. Used by the column-declaring [SCHEMA]
    parser. *)
let tokenize_schema_columns (raw : string) : string list =
  let buf = Buffer.create 16 in
  let toks = ref [] in
  let flush () =
    if Buffer.length buf > 0 then begin
      toks := Buffer.contents buf :: !toks;
      Buffer.clear buf
    end
  in
  let n = String.length raw in
  for i = 0 to n - 1 do
    let c = raw.[i] in
    match c with
    | '{' | '}' | ':' | ',' -> flush ()
    | ' ' | '\t' -> flush ()
    | _ -> Buffer.add_char buf c
  done;
  flush ();
  List.rev !toks

(** Parse a [SCHEMA T = { col0 : TYPE, col1 : TYPE, … }] column declaration
    list from the raw line text (after the [`SCHEMA`] keyword). Returns
    [Ok (name, [col0; col1; …])] when the declaration is well-formed, or a
    located [parse_error] otherwise.

    The accepted column [TYPE] is [INT] only (the surface amount column is an
    integer; other types are out of scope — W6-040 column-declaring form).
    Whitespace and the structural punctuation [`{`]/[`}`]/[`:`]/[`,`] are
    ignored; column names must be valid identifiers. *)
let parse_schema_columns ~line ~raw (after_schema : string) :
    (string * string list, parse_error) result =
  let cols_toks = tokenize_schema_columns after_schema in
  (* cols_toks is [name; "="; col0; "INT"; col1; "INT"; …]. *)
  match cols_toks with
  | name :: "=" :: rest when is_valid_ident name ->
      (* rest is [col0; type0; col1; type1; …]; pair them up, each type must
         be INT. *)
      let rec pair acc = function
        | [] -> Ok (List.rev acc)
        | col :: ty :: more when is_valid_ident col ->
            if String.equal ty "INT" then pair (col :: acc) more
            else
              errf ~line ~raw
                "SCHEMA column %S has type %S; only INT columns are supported"
                col ty
        | col :: _ ->
            errf ~line ~raw "SCHEMA column %S is not a valid identifier" col
      in
      (match pair [] rest with
       | Error _ as e -> e
       | Ok cols ->
           if cols = [] then err ~line ~raw "SCHEMA column declaration is empty"
           else Ok (name, cols))
  | name :: "=" :: _ ->
      errf ~line ~raw "SCHEMA name %S is not a valid identifier" name
  | _ ->
      err ~line ~raw
        "SCHEMA expects `<name> = { <col> : INT, … }` (column declaration)"

(** {1 Parsing} *)

(** Parse the threshold right-hand side shared by [CONSTRAINT] and [ASSERT]:
    [rhs] is the token list after the keyword (and, for CONSTRAINT, after
    [IS]). Accepted shapes:

      {v
      SUM >= <N>            anonymous sum-form
      SUM(col) >= <N>       named-column sum-form (W6-040 column projection)
      SUM(col) <N>          (>= optional on a bare integer — see note)
      <N>                   anonymous short form
      v}

    Returns a [ConstraintStmt] or [AssertStmt] per [kw]. The [>=] separator is
    optional in the sum-form ([SUM 25] == [SUM >= 25]) to keep the surface
    forgiving; [≥] is also accepted. [SUM(col)] names the amount column to
    project when a column schema is present (W6-040); the column name must be
    a valid identifier and is carried as [amount_col]. *)
let threshold_rhs ~line ~raw ~kw ~name (rhs : string list) :
    (stmt, parse_error) result =
  (* Strip an optional leading [>=] / [≥] separator — kept permissive so
     [SUM 25] and [SUM >= 25] both parse. Returns [Some n] when a non-negative
     integer remains. *)
  let mk ?(amount_col : string option = None) value : stmt =
    match kw with
    | "CONSTRAINT" -> ConstraintStmt { name; value; amount_col; line }
    | "ASSERT" -> AssertStmt { name; value; amount_col; line }
    | _ -> assert false
  in
  (* The whitespace tokenizer leaves [SUM(col)] as one token when there are no
     internal spaces. Normalise: split a leading [SUM(col)] into
     [["SUM"; "("; col; ")"]] so the match below handles both spellings. *)
  let normalised_rhs =
    match rhs with
    | tok :: more
      when String.length tok >= 5 && String.sub tok 0 4 = "SUM("
           && String.get tok (String.length tok - 1) = ')' ->
        let inner = String.sub tok 4 (String.length tok - 5) in
        if is_valid_ident inner then "SUM" :: "(" :: inner :: ")" :: more
        else rhs
    | _ -> rhs
  in
  match normalised_rhs with
  | "SUM" :: rest ->
      (* SUM(col)? >=? N  — optional column name in parens, optional [>=]. *)
      (match rest with
       | "(" :: col :: ")" :: more when is_valid_ident col ->
           (match more with
            | [ ">="; n ] | [ "≥"; n ] -> (match parse_uint n with
              | Some v -> Ok (mk ~amount_col:(Some col) v)
              | None ->
                  errf ~line ~raw "%s threshold %S is not a non-negative integer"
                    kw n)
            | [ n ] -> (match parse_uint n with
              | Some v -> Ok (mk ~amount_col:(Some col) v)
              | None ->
                  errf ~line ~raw "%s threshold %S is not a non-negative integer"
                    kw n)
            | _ ->
                errf ~line ~raw "%s expects `SUM(%s) >= <lovelace>`" kw col)
       | "(" :: _ | _ :: "(" :: _ ->
           err ~line ~raw
             (Printf.sprintf
                "%s SUM column must be a parenthesized identifier: `SUM(<col>)`"
                kw)
       | ">=" :: n :: [] | "≥" :: n :: [] -> (match parse_uint n with
         | Some v -> Ok (mk v)
         | None ->
             errf ~line ~raw "%s threshold %S is not a non-negative integer" kw n)
       | n :: [] -> (match parse_uint n with
         | Some v -> Ok (mk v)
         | None -> errf ~line ~raw "%s threshold %S is not a non-negative integer" kw n)
       | _ -> errf ~line ~raw "%s expects `SUM(col)? >= <lovelace>` or `<lovelace>`" kw)
  | [ ">="; n ] | [ "≥"; n ] -> (match parse_uint n with
    | Some v -> Ok (mk v)
    | None -> errf ~line ~raw "%s threshold %S is not a non-negative integer" kw n)
  | [ n ] -> (match parse_uint n with
    | Some v -> Ok (mk v)
    | None -> errf ~line ~raw "%s expects a non-negative integer threshold" kw)
  | _ -> errf ~line ~raw
    "%s expects `SUM(col)? >= <lovelace>` or `<lovelace>`" kw

(** Parse one non-empty, non-comment line into a [stmt], or a located
    [parse_error]. The line number and raw (trimmed) text are threaded for
    error messages. *)
let parse_statement ~line ~raw (toks : string list) :
    (stmt, parse_error) result =
  match toks with
  (* SCHEMA <name>                     — residual-irrelevant header (W6-040)
     SCHEMA <name> = { c0 : INT, … }   — column-declaring form (W6-040): names
                                          the residual table's columns, so
                                          [ROW]s carry per-column integer cells
                                          and [SUM(col)] projects one column. *)
  | "SCHEMA" :: rest -> (match rest with
    | [ name ] when is_valid_ident name -> Ok (SchemaStmt { name; columns = []; line })
    | [ name ] -> errf ~line ~raw "SCHEMA name %S is not a valid identifier" name
    | _ ->
        (* Column-declaring form: re-tokenize the raw text after the keyword to
           recover the structural punctuation, then parse the column list. *)
        let after_schema =
          String.sub raw 6 (String.length raw - 6)
          (* drop "SCHEMA" prefix; the rest is `<name> = { … }` *)
        in
        (match parse_schema_columns ~line ~raw after_schema with
         | Error _ as e -> e
         | Ok (name, cols) -> Ok (SchemaStmt { name; columns = cols; line })))
  | "TABLE" :: rest -> (match rest with
    | [ name ] when is_valid_ident name -> Ok (TableStmt { name; line })
    | [ name ] -> errf ~line ~raw "TABLE name %S is not a valid identifier" name
    | _ -> err ~line ~raw "TABLE expects exactly one name: `TABLE <name>`")
  | "ROW" :: rest -> (match rest with
    | [] -> err ~line ~raw "ROW expects `<id> <lovelace>` or `<c0> <c1> …`"
    | cells ->
        (* Two row shapes share one keyword:
           - Legacy `<id> <lovelace>`: first cell an identifier, second a uint.
           - Column `<c0> <c1> …`: every cell a non-negative integer (a
             column-declaring SCHEMA has integer columns). Distinguish by whether
             the first cell parses as an identifier; if not, require all-uint. *)
        (match cells with
         | id :: amt :: [] when is_valid_ident id ->
             (* Legacy shape: `ROW <id> <lovelace>` — id + single amount. The
                cells are stored as raw tokens; resolve re-validates and folds
                them when there is no column schema. *)
             (match parse_uint amt with
              | Some _ -> Ok (RowStmt { cells = [ id; amt ]; line })
              | None ->
                  errf ~line ~raw "ROW amount %S is not a non-negative integer" amt)
         | _ ->
             (* Column shape: `ROW <c0> <c1> …` — every cell a non-negative int. *)
             let parse_all = List.map parse_uint cells in
             if List.for_all Option.is_some parse_all then
               Ok (RowStmt { cells; line })
             else
               errf ~line ~raw
                 "ROW id %S is not a valid identifier and not all cells are \
                  non-negative integers"
                 (match cells with c :: _ -> c | [] -> "")))
  | "THRESHOLD" :: rest -> (match rest with
    | [ amt ] -> (match parse_uint amt with
      | Some n -> Ok (ThresholdStmt { value = n; line })
      | None -> errf ~line ~raw "THRESHOLD %S is not a non-negative integer" amt)
    | _ -> err ~line ~raw "THRESHOLD expects one integer: `THRESHOLD <lovelace>`")
  (* CONSTRAINT <name>? IS SUM(col)? >= N  |  CONSTRAINT <name>? IS N
     |  CONSTRAINT <name>? IS SUM(col)? >= N
     — W6-042 named threshold alias. Semantically identical to [THRESHOLD N]:
     the sum is the same residual fold (of the amount column, defaulting to the
     last column when no column schema), compared with [PLte]. The [<name>] is
     an optional identifier label ([None] ⇒ anonymous). [SUM(col)] names the
     amount column to project when a column schema is present (W6-040). *)
  | "CONSTRAINT" :: rest -> (match rest with
    | name :: "IS" :: after_is when is_valid_ident name ->
        threshold_rhs ~line ~raw ~kw:"CONSTRAINT" ~name:(Some name) after_is
    | "IS" :: after_is ->
        threshold_rhs ~line ~raw ~kw:"CONSTRAINT" ~name:None after_is
    | _ -> err ~line ~raw
      "CONSTRAINT expects `<name>? IS SUM(col)? >= <lovelace>` or `IS <lovelace>`")
  (* ASSERT <name>? SUM(col)? >= N  |  ASSERT <name>? N  |  ASSERT <name>?
     — W6-043 anonymous/named alias of CONSTRAINT/THRESHOLD. Same residual.
     [ASSERT SUM >= N] and [ASSERT c] both select the same threshold fold +
     [PLte]. The [<name>] is an optional identifier label. *)
  | "ASSERT" :: rest -> (match rest with
    | name :: sum_part
      when is_valid_ident name && not (String.equal name "SUM") && sum_part <> [] ->
        (* Named: [ASSERT <name> SUM(col)? >= N] / [ASSERT <name> N]. [SUM] is a
           keyword, so it is never a name — [ASSERT SUM >= N] falls through to
           the anonymous branch below. *)
        threshold_rhs ~line ~raw ~kw:"ASSERT" ~name:(Some name) sum_part
    | sum_part -> threshold_rhs ~line ~raw ~kw:"ASSERT" ~name:None sum_part)
  | kw :: _ -> errf ~line ~raw
    "unknown statement %S (expected SCHEMA / TABLE / ROW / THRESHOLD / \
     CONSTRAINT / ASSERT)"
      kw
  | [] -> err ~line ~raw "empty statement"

(** Parse the source into a statement list (source order), or the first
    located [parse_error]. Blank lines and [%]/[#] comments are skipped. *)
let parse_stmts (src : string) : (stmt list, parse_error) result =
  let lines = String.split_on_char '\n' src in
  let rec loop line_no acc = function
    | [] -> Ok (List.rev acc)
    | raw_line :: rest ->
      let line_no = line_no + 1 in
      let trimmed = trim raw_line in
      if trimmed = "" || is_comment trimmed then loop line_no acc rest
      else
        let toks = tokenize trimmed in
        match toks with
        | [] -> loop line_no acc rest
        | _ -> (match parse_statement ~line:line_no ~raw:trimmed toks with
          | Error e -> Error e
          | Ok s -> loop line_no (s :: acc) rest)
  in
  loop 0 [] lines

(** Resolve a statement list into a [program]: at most one [SCHEMA] header,
    exactly one [TABLE], zero-or-more [ROW]s in source order, and exactly one
    threshold set by [THRESHOLD], [CONSTRAINT], or [ASSERT]. A second
    [SCHEMA]/[TABLE], or a second threshold statement, is a whole-program
    error ([line = 0]). Missing [TABLE] or threshold is likewise a whole-program
    error.

    When a column-declaring [SCHEMA] is present, every [ROW] must carry exactly
    [ncols] integer cells (validated against the schema); [SUM(col)] must name a
    declared column. When no column schema is present, [ROW]s keep the legacy
    `<id> <lovelace>` shape and [SUM(col)] names no projection. *)
let resolve (stmts : stmt list) : (program, parse_error) result =
  let schema_name = ref None in
  let columns = ref [] in
  let table_name = ref None in
  (* threshold_kind records which statement set the threshold, so that a
     THRESHOLD/CONSTRAINT/ASSERT mix is reported as a duplicate rather than
     silently overwritten. *)
  let threshold_value = ref None in
  let threshold_kind = ref (None : [ `Threshold | `Constraint | `Assert ] option) in
  let constraint_name = ref None in
  let amount_column = ref None in
  let rows_rev = ref [] in            (* legacy (id, amount) rows *)
  let column_rows_rev = ref [] in     (* full cell-list rows, column schema *)
  let bad = ref None in
  let set_bad e = if !bad = None then bad := Some e in
  let has_col_schema () = !columns <> [] in
  let ncols () = List.length !columns in
  let set_threshold
      ?(kind : [ `Threshold | `Constraint | `Assert ] = `Threshold)
      ~(cname : string option) ~(col : string option) value =
    if !threshold_kind <> None then
      let kind_str = function `Threshold -> "THRESHOLD" | `Constraint -> "CONSTRAINT"
        | `Assert -> "ASSERT" in
      set_bad
        {
          line = 0;
          raw = "";
          msg =
            Printf.sprintf "duplicate threshold (%s after %s)"
              (kind_str kind) (kind_str (Option.get !threshold_kind));
        }
    else begin
      threshold_value := Some value;
      threshold_kind := Some kind;
      Option.iter (fun n -> constraint_name := Some n) cname;
      Option.iter (fun c -> amount_column := Some c) col
    end
  in
  List.iter
    (fun s ->
      if !bad = None then
        match s with
        | SchemaStmt { name; columns = cols; _ } ->
            if !schema_name <> None then
              set_bad { line = 0; raw = "";
                msg = Printf.sprintf "duplicate SCHEMA (previous: %s)"
                  (Option.get !schema_name) }
            else begin
              schema_name := Some name;
              columns := cols
            end
        | TableStmt { name; _ } ->
            if !table_name <> None then
              set_bad { line = 0; raw = "";
                msg = Printf.sprintf "duplicate TABLE (previous: %s)"
                  (Option.get !table_name) }
            else table_name := Some name
        | RowStmt { cells; line; _ } ->
            (* Validate the row against the (optional) column schema. With a
               column schema, every cell must be a uint and there must be
               exactly [ncols] cells. Without, the legacy [id amount] shape is
               required (id ident + single amount). *)
            if has_col_schema () then begin
              let parsed = List.map parse_uint cells in
              if not (List.for_all Option.is_some parsed) then
                set_bad
                  { line; raw = "";
                    msg =
                      Printf.sprintf
                        "ROW has a non-integer cell; SCHEMA declares %d INT \
                         columns" (ncols ()) }
              else if List.length cells <> ncols () then
                set_bad
                  { line; raw = "";
                    msg =
                      Printf.sprintf "ROW has %d cells; SCHEMA declares %d columns"
                        (List.length cells) (ncols ()) }
              else
                column_rows_rev :=
                  List.map Option.get parsed :: !column_rows_rev
            end else begin
              (* Legacy shape: [id amount]. *)
              (match cells with
               | [ id; amt ] when is_valid_ident id ->
                   (match parse_uint amt with
                    | Some n -> rows_rev := (id, n) :: !rows_rev
                    | None ->
                        set_bad { line; raw = "";
                          msg = "ROW amount is not a non-negative integer" })
               | _ ->
                   set_bad { line; raw = "";
                     msg = "ROW expects `<id> <lovelace>` (no column schema)" })
            end
        | ThresholdStmt { value; _ } ->
            set_threshold ~kind:`Threshold ~cname:None ~col:None value
        | ConstraintStmt { name; value; amount_col; line; _ } ->
            (* Validate [SUM(col)] names a declared column when a column schema
               is present. *)
            (match amount_col with
             | Some col when has_col_schema () && not (List.mem col !columns) ->
                 set_bad { line; raw = "";
                   msg = Printf.sprintf "CONSTRAINT SUM(%s): column %S not declared \
                                          by SCHEMA" col col }
             | _ -> ());
            set_threshold ~kind:`Constraint ~cname:name ~col:amount_col value
        | AssertStmt { name; value; amount_col; line; _ } ->
            (match amount_col with
             | Some col when has_col_schema () && not (List.mem col !columns) ->
                 set_bad { line; raw = "";
                   msg = Printf.sprintf "ASSERT SUM(%s): column %S not declared \
                                          by SCHEMA" col col }
             | _ -> ());
            set_threshold ~kind:`Assert ~cname:name ~col:amount_col value)
    stmts;
  match !bad with
  | Some e -> Error e
  | None ->
    (match (!table_name, !threshold_value) with
     | None, _ -> Error { line = 0; raw = ""; msg = "missing TABLE statement" }
     | _, None ->
         Error
           { line = 0; raw = "";
             msg = "missing threshold (THRESHOLD, CONSTRAINT, or ASSERT)" }
     | Some name, Some thr ->
         let default_kind =
           Option.value !threshold_kind ~default:`Threshold
         in
         Ok
           {
             schema_name = !schema_name;
             columns = !columns;
             table_name = name;
             rows = List.rev !rows_rev;
             column_rows = List.rev !column_rows_rev;
             threshold = thr;
             constraint_name = !constraint_name;
             threshold_kind = default_kind;
             amount_column = !amount_column;
           })

(** Parse a Karda surface program from source text.

    Returns [Ok program] on a well-formed [SCHEMA]?/[TABLE]/[ROW]…/[THRESHOLD]
    or [CONSTRAINT] program, or [Error msg] with a located human-readable
    message (see [parse_error_message]). *)
let parse (src : string) : (program, string) result =
  match parse_stmts src with
  | Error e -> Error (parse_error_message e)
  | Ok stmts -> (match resolve stmts with
    | Error e -> Error (parse_error_message e)
    | Ok p -> Ok p)

(** {1 Pretty-printing} *)

(** Deterministic canonical text form of a [program], one statement per line,
    newline-terminated. [parse (pretty p) = p] for any well-formed [p]
    (round-trip identity). A column-declaring [SCHEMA] round-trips its column
    list; a [CONSTRAINT]/[ASSERT]-set threshold round-trips in its short form
    ([CONSTRAINT <name> IS N] / [ASSERT <name> N]), and a bare [THRESHOLD] as
    [THRESHOLD N]. A column-schema program emits [ROW <c0> <c1> …] rows; a
    bare-schema program emits [ROW <id> <amount>] rows. *)
let pretty (p : program) : string =
  let buf = Buffer.create 64 in
  (match p.schema_name with
   | None -> ()
   | Some n ->
       if p.columns = [] then Printf.bprintf buf "SCHEMA %s\n" n
       else
         let cols =
           String.concat ", " (List.map (fun c -> c ^ " : INT") p.columns)
         in
         Printf.bprintf buf "SCHEMA %s = { %s }\n" n cols);
  Printf.bprintf buf "TABLE %s\n" p.table_name;
  if p.columns = [] then
    List.iter (fun (id, amt) -> Printf.bprintf buf "ROW %s %d\n" id amt) p.rows
  else
    List.iter
      (fun cells ->
        Printf.bprintf buf "ROW %s\n"
          (String.concat " " (List.map string_of_int cells)))
      p.column_rows;
  (* Round-trip the threshold in its short form, preserving the keyword. A
     named [SUM(col)] projection is re-emitted as `IS SUM(col) N` /
     `ASSERT name SUM(col) N`; an anonymous sum-form with a column is
     `IS SUM(col) N`. *)
  let col_suffix = match p.amount_column with
    | Some c -> Printf.sprintf "SUM(%s) " c
    | None -> "SUM " in
  (match (p.threshold_kind, p.constraint_name, p.amount_column) with
   | `Threshold, _, _ -> Printf.bprintf buf "THRESHOLD %d\n" p.threshold
   | `Constraint, Some name, Some _ ->
       Printf.bprintf buf "CONSTRAINT %s IS %s>= %d\n" name col_suffix p.threshold
   | `Constraint, Some name, None ->
       Printf.bprintf buf "CONSTRAINT %s IS %d\n" name p.threshold
   | `Constraint, None, Some _ ->
       Printf.bprintf buf "CONSTRAINT IS %s>= %d\n" col_suffix p.threshold
   | `Constraint, None, None ->
       Printf.bprintf buf "CONSTRAINT IS %d\n" p.threshold
   | `Assert, Some name, Some _ ->
       Printf.bprintf buf "ASSERT %s %s>= %d\n" name col_suffix p.threshold
   | `Assert, Some name, None ->
       Printf.bprintf buf "ASSERT %s %d\n" name p.threshold
   | `Assert, None, Some _ ->
       Printf.bprintf buf "ASSERT %s>= %d\n" col_suffix p.threshold
   | `Assert, None, None ->
       Printf.bprintf buf "ASSERT %d\n" p.threshold);
  Buffer.contents buf

(** {1 Eval readability (W5-009)} *)

(** Sum of the [ROW] amounts. With a column schema this sums the
    [amount_column] (or the last declared column when [amount_column] is
    [None]); without a schema it sums the legacy lovelace amounts. This is the
    same value the on-chain residual fold computes; computing it on the host is
    only for a human-readable eval line, never for the accept/reject decision
    (that is always the residual [PLte threshold sum]). *)
let row_sum (p : program) : int =
  if p.columns = [] then
    List.fold_left (fun acc (_, amt) -> acc + amt) 0 p.rows
  else
    (* Default to the last declared column when no SUM(col) projection. *)
    let col_idx =
      match p.amount_column with
      | Some c -> index_of_opt c p.columns
      | None -> Some (List.length p.columns - 1)
    in
    match col_idx with
    | None -> 0
    | Some i ->
        List.fold_left
          (fun acc cells -> acc + List.nth cells i)
          0 p.column_rows

(** One-line human-readable summary of an evaluation: the row sum, the
    threshold, the delta ([sum - threshold]), and an accept/reject reason.

    Accept when [sum >= threshold]; otherwise the reason quotes the
    [reject_message] the residual would emit on-chain (the same
    "karda: <table> below threshold" string used by [compile]). The outcome
    the on-chain fold reaches — never a host boolean baked into the residual
    — is reflected here only so a human reading [karda eval] output can see
    why the script accepted or rejected. One line, newline-terminated. *)
let eval_summary ?(reject_message = "karda: below threshold") (p : program) :
    string =
  let sum = row_sum p in
  let delta = sum - p.threshold in
  if sum >= p.threshold then
    Printf.sprintf "ACCEPT  sum=%d  threshold=%d  delta=+%d  (sum >= threshold)\n"
      sum p.threshold delta
  else
    Printf.sprintf
      "REJECT  sum=%d  threshold=%d  delta=%d  (%s)\n"
      sum p.threshold delta reject_message

(** {1 Compile} *)

(** Resolve the projected amount column index for a column-schema program.
    [amount_column] (a named [SUM(col)]) selects the column; otherwise the last
    declared column is summed. Returns the 0-based column index. *)
let amount_col_index (p : program) : int =
  match p.amount_column with
  | Some c ->
      (match index_of_opt c p.columns with
       | Some i -> i
       | None ->
           (* resolve already rejects SUM(col) for an undeclared column, so this
              is unreachable from the surface. Default to the last column. *)
           List.length p.columns - 1)
  | None -> List.length p.columns - 1

(** Compile a [program] to residual UPLC.

    Two residual paths, selected by the presence of a column-declaring
    [SCHEMA]:

    - **Column schema** (W6-040): delegates to
      [Array_core.compile_ncol_column_sum_residual] — a [List Data] of N-field
      [Constr 0 […]] rows walked unrolled, projecting the named amount column
      on chain ([tailList]*amount_col + [headList] + [unIData]) and folding with
      [addInteger], then residual [PLte threshold sum]. The host only reads the
      row cell integers; the projection + sum is residual UPLC.

    - **Bare schema** (legacy): builds an [Array_core.t] from the program rows
      (host reads each row's lovelace) and delegates to
      [Array_core.compile_table_sum_list_walk_residual] — the W11 table→list-
      walk bridge.

    In both paths the accept/reject outcome is decided on-chain by residual
    UPLC — NOT by a host boolean. Raises [Invalid_argument] when the table has
    more than [Array_core.max_bulk_residual_n] rows. *)
let compile ?(name = "Karda-surface-residual") (p : program) :
    Compile.compile_outcome =
  let reject_message = "karda: " ^ p.table_name ^ " below threshold" in
  if p.columns = [] then begin
    let table =
      List.fold_left
        (fun tbl (id, amt) ->
          Array_core.add tbl (Array_core.row_of_lovelace ~key:id ~lovelace:amt))
        Array_core.empty p.rows
    in
    Array_core.compile_table_sum_list_walk_residual ~name ~table
      ~threshold:p.threshold ~reject_message ()
  end else begin
    let ncols = List.length p.columns in
    let amount_col = amount_col_index p in
    Array_core.compile_ncol_column_sum_residual ~name ~ncols ~amount_col
      ~rows:p.column_rows ~threshold:p.threshold ~reject_message ()
  end

(** {1 W8-003 vector / residual SC directives (dual-parse beside SCHEMA/TABLE)}

    These compile to [Residual_sc_pred] single-pass residual walks — not host
    bools. JOIN / GROUP BY are rejected as residual product.

    W11-B signer-count syntax is:

      SIGNER-COUNT 2 OF "a1" "a2" "a3"

    The threshold must be positive, the authorized list must be non-empty and
    duplicate-free, and the threshold may not exceed its length. It is a
    standalone vector leg and cannot be combined with SIGNER, ASSERT ... IN
    SIGNERS, VALID-LOWER, or PAID-TO. *)

type vector_sc =
  | Vec_signer of string
  | Vec_paid of string * int
  | Vec_valid of int
  | Vec_signer_count of { threshold : int; authorized : string list }

(** Parse multi-line vector residual SC directives. JOIN/GROUP BY refuse.
    A vector candidate makes the whole non-comment source vector-only, so
    SCHEMA/TABLE/ROW or arbitrary lines cannot be ignored around it.
    Multi SIGNER / ASSERT IN SIGNERS accumulate as And (W11-D011); VALID-LOWER
    and PAID-TO are singleton legs. *)
type vector_sc_legs = {
  signers : string list;
  valid : int option;
  paid : (string * int) option;
  signer_count : (int * string list) option;
}

let parse_vector_sc_legs (src : string) : (vector_sc_legs, string) result =
  let lines = vector_noncomment_lines src in
  let source_has_vector_candidate = has_vector_candidate src in
  let upper s = String.uppercase_ascii s in
  let toks line = tokenize line in
  let strip_q s =
    let n = String.length s in
    if n >= 2 && s.[0] = '"' && s.[n - 1] = '"' then String.sub s 1 (n - 2)
    else s
  in
  let valid_authorized_token s =
    let n = String.length s in
    if n = 0 then false
    else if not (String.contains s '"') then true
    else
      n >= 2
      && s.[0] = '"'
      && s.[n - 1] = '"'
      && not (String.contains (String.sub s 1 (n - 2)) '"')
  in
  let reserved_authorized_token s =
    List.mem (upper s)
      [
        "ACCEPT";
        "ASSERT";
        "BY";
        "GROUP";
        "IN";
        "JOIN";
        "OF";
        "PAID-TO";
        "PROGRAM";
        "REJECT";
        "REQUIRE";
        "ROW";
        "SCHEMA";
        "SIGNER";
        "SIGNER-COUNT";
        "SIGNERS";
        "SUM";
        "TABLE";
        "THRESHOLD";
        "CONSTRAINT";
        "VALID-LOWER";
        "IS";
      ]
  in
  let operator_token s = List.mem s [ "="; "<>"; "<"; ">"; "<="; ">=" ] in
  if lines = [] then Error "karda vector: empty"
  else
    let signers = ref [] in
    let valid = ref None in
    let paid = ref None in
    let signer_count = ref None in
    let hit = ref false in
    let refuse = ref None in
    let signer_count_mix_error () =
      "karda vector SIGNER-COUNT: cannot mix signer-count with SIGNER, \
       ASSERT ... IN SIGNERS, VALID-LOWER, or PAID-TO"
    in
    let signer_count_malformed_error line =
      Printf.sprintf
        "karda vector SIGNER-COUNT: unknown/malformed trailing line: %s" line
    in
    let parse_signer_count_int s =
      try Some (int_of_string s) with
      | Failure _ -> None
    in
    let has_other_legs () =
      !signers <> [] || !valid <> None || !paid <> None
    in
    List.iter
      (fun line ->
        if !refuse = None then
          let t = List.map upper (toks line) in
          let raw = toks line in
          match (t, raw) with
          | "SIGNER-COUNT" :: _, _ ->
              hit := true;
              if !signer_count <> None then
                refuse := Some
                  "karda vector SIGNER-COUNT: multiple signer-count clauses"
              else if has_other_legs () then
                refuse := Some (signer_count_mix_error ())
              else
                (match raw with
                 | _ :: threshold :: of_word :: authorized ->
                     if upper of_word <> "OF" then
                       refuse :=
                         Some
                           "karda vector SIGNER-COUNT: expected `SIGNER-COUNT \
                            <N> OF <authorized PKH> ...`"
                     else
                       (match parse_signer_count_int threshold with
                      | None ->
                          refuse :=
                            Some
                              "karda vector SIGNER-COUNT: threshold must be an \
                               integer"
                      | Some n when n <= 0 ->
                          refuse :=
                            Some
                              "karda vector SIGNER-COUNT: threshold must be \
                               greater than zero"
                      | Some _n when authorized = [] ->
                          refuse :=
                            Some
                              "karda vector SIGNER-COUNT: missing authorized \
                               PKHs after OF"
                      | Some n ->
                          if
                            List.exists
                              (fun token -> not (valid_authorized_token token))
                              authorized
                          then
                            refuse :=
                              Some
                                "karda vector SIGNER-COUNT: authorized PKH \
                                 is malformed; use a bare or properly quoted \
                                 nonempty token"
                          else
                            let authorized = List.map strip_q authorized in
                            if
                              List.exists
                                (fun token ->
                                  reserved_authorized_token token
                                  || operator_token token)
                                authorized
                            then
                              refuse :=
                                Some
                                  "karda vector SIGNER-COUNT: authorized PKH \
                                   cannot be a reserved or operator token"
                            else if List.exists (( = ) "") authorized then
                              refuse :=
                                Some
                                  "karda vector SIGNER-COUNT: authorized PKH \
                                   must not be empty"
                            else if
                              List.length
                                (List.sort_uniq String.compare authorized)
                              <> List.length authorized
                            then
                              refuse :=
                                Some
                                  "karda vector SIGNER-COUNT: duplicate \
                                   authorized PKH"
                            else if n > List.length authorized then
                              refuse :=
                                Some
                                  "karda vector SIGNER-COUNT: threshold exceeds \
                                   authorized PKH count"
                            else signer_count := Some (n, authorized))
                 | _ ->
                     refuse :=
                       Some
                         "karda vector SIGNER-COUNT: expected `SIGNER-COUNT \
                           <N> OF <authorized PKH> ...`")
          | [ "JOIN" ], _ | "JOIN" :: _, _ ->
              refuse :=
                Some "karda: JOIN is not residual product (use vector paid/signer)"
          | [ "GROUP"; "BY" ], _ | "GROUP" :: "BY" :: _, _ ->
              refuse :=
                Some
                  "karda: GROUP BY is not residual product (use column residual \
                   SCHEMA or vector PAID-TO)"
          | "SIGNER" :: _, _ ->
              hit := true;
              (match raw with
               | [ _; pkh ] ->
                   if !signer_count <> None then
                     refuse := Some (signer_count_mix_error ())
                   else signers := strip_q pkh :: !signers
               | _ ->
                   refuse :=
                     Some
                       (if !signer_count <> None then
                          signer_count_malformed_error line
                        else "karda vector SIGNER: expected `SIGNER <pkh>`"))
          | [ "ASSERT"; _; "IN"; "SIGNERS" ], [ _; pkh; _; _ ] ->
              hit := true;
              if !signer_count <> None then
                refuse := Some (signer_count_mix_error ())
              else signers := strip_q pkh :: !signers
          | "PAID-TO" :: _, _ -> (
              hit := true;
              match (t, raw) with
              | [ "PAID-TO"; _; ">="; _ ], [ _; addr; _; n ] -> (
                  match parse_uint n with
                  | Some need ->
                      if !signer_count <> None then
                        refuse := Some (signer_count_mix_error ())
                      else if !paid <> None then
                        refuse :=
                          Some
                            "karda vector PAID-TO: multiple PAID-TO clauses"
                      else paid := Some (strip_q addr, need)
                  | None ->
                      refuse :=
                        Some
                          (if !signer_count <> None then
                             signer_count_malformed_error line
                           else "karda vector PAID-TO: need non-negative int"))
              | _ ->
                  refuse :=
                    Some
                      (if !signer_count <> None then
                         signer_count_malformed_error line
                       else
                         "karda vector PAID-TO: expected \
                          `PAID-TO <address> >= <lovelace>`"))
          | "VALID-LOWER" :: _, _ -> (
              hit := true;
              match (t, raw) with
              | [ "VALID-LOWER"; ">="; _ ], [ _; _; n ] -> (
                  match parse_uint n with
                  | Some d ->
                      if !signer_count <> None then
                        refuse := Some (signer_count_mix_error ())
                      else if !valid <> None then
                        refuse :=
                          Some
                            "karda vector VALID-LOWER: multiple \
                             VALID-LOWER clauses"
                      else valid := Some d
                  | None ->
                      refuse :=
                        Some
                          (if !signer_count <> None then
                             signer_count_malformed_error line
                           else "karda vector VALID-LOWER: need int"))
              | _ ->
                  refuse :=
                    Some
                      (if !signer_count <> None then
                         signer_count_malformed_error line
                       else
                         "karda vector VALID-LOWER: expected \
                          `VALID-LOWER >= <slot>`"))
          | _ when !hit || source_has_vector_candidate ->
              refuse :=
                Some
                  (if !signer_count <> None then signer_count_malformed_error line
                   else
                     Printf.sprintf
                       "karda vector: unknown line (not ignored): %s" line)
          | _ -> ())
      lines;
    match !refuse with
    | Some msg -> Error msg
    | None ->
        if not !hit then
          Error
            "karda vector: expected SIGNER|PAID-TO|VALID-LOWER|ASSERT … IN SIGNERS"
        else
          Ok
            {
              signers = List.rev !signers;
              valid = !valid;
              paid = !paid;
              signer_count = !signer_count;
            }

(** Single-leg view for tests that still use [parse_vector_sc]. *)
let parse_vector_sc (src : string) : (vector_sc, string) result =
  match parse_vector_sc_legs src with
  | Error e -> Error e
  | Ok { signers; valid; paid; signer_count } -> (
      match (signer_count, paid, valid, signers) with
      | Some (threshold, authorized), _, _, _ ->
          Ok (Vec_signer_count { threshold; authorized })
      | None, Some (a, n), _, _ -> Ok (Vec_paid (a, n))
      | None, None, Some d, _ -> Ok (Vec_valid d)
      | None, None, None, p :: _ -> Ok (Vec_signer p)
      | None, None, None, [] -> Error "karda vector: no legs")

(** Compile vector residual SC directives via [Residual_sc_pred] compile-only
    API (artifacts stamped [Residual] / CLI [RESIDUAL-SC]). Multi-leg uses
    W9 residual compose (single UPLC). *)
let compile_vector_sc ?(name = "Karda-vector-sc")
    ?(residual_mode = Backend_artifacts.Residual) (v : vector_sc) :
    Compile.compile_outcome =
  let _ = name in
  match v with
  | Vec_signer pkh ->
      Residual_sc_pred.compile_signer_member ~residual_mode ~pkh ()
  | Vec_paid (addr, need) ->
      Residual_sc_pred.compile_value_paid_to_ge ~residual_mode ~addr ~need ()
  | Vec_valid deadline ->
      Residual_sc_pred.compile_validity_lower_ok ~residual_mode ~deadline ()
  | Vec_signer_count { threshold; authorized } ->
      Residual_sc_pred.compile_signer_count_ge ~residual_mode ~authorized
        ~threshold ()

let compile_vector_sc_legs ?(name = "Karda-vector-sc")
    ?(residual_mode = Backend_artifacts.Residual) (legs : vector_sc_legs) :
    Compile.compile_outcome =
  let _ = name in
  match legs.signer_count with
  | Some (threshold, authorized) ->
      if legs.signers <> [] || legs.valid <> None || legs.paid <> None then
        invalid_arg
          "karda vector SIGNER-COUNT: cannot mix signer-count with SIGNER, \
           ASSERT ... IN SIGNERS, VALID-LOWER, or PAID-TO"
      else
        Residual_sc_pred.compile_signer_count_ge ~residual_mode ~authorized
          ~threshold ()
  | None ->
      Residual_sc_pred.compile_residual_sc_legs ~residual_mode
        ~signers:legs.signers ?deadline:legs.valid ?paid:legs.paid ()

let contains_ci hay needle =
  let h = String.lowercase_ascii hay and n = String.lowercase_ascii needle in
  let nh = String.length h and nn = String.length n in
  let rec scan i =
    if i + nn > nh then false
    else if String.sub h i nn = n then true
    else scan (i + 1)
  in
  nn = 0 || scan 0

let public_fc03_guard_id = "karda-public-fc03"
let public_fc03_maximum = Z.of_int 8
let public_fc03_default_path = "karda-surface.karda"
let public_fc01_guard_id = "karda-public-fc01"
let public_fc01_maximum = Z.of_int 8
let public_fc05_output_guard_id = "karda-public-fc05-outputs"
let public_fc05_signer_guard_id = "karda-public-fc05-signers"
let public_fc05_output_maximum = Z.of_int 8
let public_fc05_signer_maximum = Z.of_int 8

let is_syntax_fc01_shape (program : Syntax.program) : bool =
  let named name expression =
    match expression.Syntax.node with
    | Syntax.Name actual -> String.equal name actual
    | _ -> false
  in
  let projection path expression =
    match expression.Syntax.node with
    | Syntax.Projection actual -> actual = path
    | _ -> false
  in
  let binding name statement =
    match statement.Syntax.node with
    | Syntax.Binding value when String.equal name value.name.node ->
        Some value.value
    | _ -> None
  in
  match program with
  | [ credentials; matches; selected; paid; paid_lovelace; paid_enough;
      unlocked; claim_ok; { Syntax.node = Syntax.Require require; _ } ] ->
      let credentials_form =
        match binding "credentials" credentials with
        | Some { Syntax.node = Syntax.Credential_each address; _ } ->
            projection [ "tx"; "outputs"; "address" ] address
        | _ -> false
      in
      let matches_form =
        match binding "matches" matches with
        | Some { Syntax.node = Syntax.Equality_each (left, right); _ } ->
            named "credentials" left
            && projection [ "datum"; "beneficiary" ] right
        | _ -> false
      in
      let selected_form =
        match binding "selected" selected with
        | Some { Syntax.node = Syntax.Mask_where (source, mask); _ } ->
            projection [ "tx"; "outputs"; "value" ] source
            && named "matches" mask
        | _ -> false
      in
      let paid_form =
        match binding "paid" paid with
        | Some { Syntax.node = Syntax.Reduction (Syntax.Sum, operand); _ } ->
            named "selected" operand
        | _ -> false
      in
      let paid_lovelace_form =
        match binding "paid_lovelace" paid_lovelace with
        | Some { Syntax.node = Syntax.Lovelace_of operand; _ } ->
            named "paid" operand
        | _ -> false
      in
      let paid_enough_form =
        match binding "paid_enough" paid_enough with
        | Some { Syntax.node = Syntax.Greater_equal (left, right); _ } ->
            named "paid_lovelace" left
            && projection [ "datum"; "amount" ] right
        | _ -> false
      in
      let unlocked_form =
        match binding "unlocked" unlocked with
        | Some { Syntax.node = Syntax.Greater_equal (left, right); _ } ->
            projection [ "tx"; "validity"; "from" ] left
            && projection [ "datum"; "deadline" ] right
        | _ -> false
      in
      let claim_ok_form =
        match binding "claim_ok" claim_ok with
        | Some { Syntax.node = Syntax.Boolean_and (left, right); _ } ->
            named "paid_enough" left && named "unlocked" right
        | _ -> false
      in
      credentials_form && matches_form && selected_form && paid_form
      && paid_lovelace_form && paid_enough_form && unlocked_form
      && claim_ok_form && named "claim_ok" require.predicate
  | _ -> false

(* These are deliberately only dispatch predicates.  They mirror the parsed
   FC01/FC03/FC05 forms without lowering them; the corresponding [*_live] modules
   remain the single owners of schema construction, Typed validation, Array
   IR lowering, strict graph extraction, limits, and live residual compiling.
   Dispatch therefore cannot be selected by source substrings, filenames, or
   legacy vector keywords. *)
let is_syntax_fc03_shape (program : Syntax.program) : bool =
  let named name expression =
    match expression.Syntax.node with
    | Syntax.Name actual -> String.equal name actual
    | _ -> false
  in
  let projection path expression =
    match expression.Syntax.node with
    | Syntax.Projection actual -> actual = path
    | _ -> false
  in
  let binding name = function
    | { Syntax.node = Syntax.Binding value; _ } ->
        if String.equal name value.name.node then Some value.value else None
    | _ -> None
  in
  match program with
  | [ authorized; signed; votes; count; enough;
      { Syntax.node = Syntax.Require require; _ } ] ->
      let authorized_form =
        match binding "authorized" authorized with
        | Some { Syntax.node = Syntax.Array_literal values; _ } ->
            List.for_all
              (fun value ->
                match value.Syntax.node with
                | Syntax.String_literal _ -> true
                | _ -> false)
              values
        | _ -> false
      in
      let signed_form =
        match binding "signed" signed with
        | Some { Syntax.node = Syntax.Membership (left, right); _ } ->
            named "authorized" left
            && projection [ "tx"; "signatories" ] right
        | _ -> false
      in
      let votes_form =
        match binding "votes" votes with
        | Some { Syntax.node = Syntax.Int_each operand; _ } ->
            named "signed" operand
        | _ -> false
      in
      let count_form =
        match binding "count" count with
        | Some { Syntax.node = Syntax.Reduction (Syntax.Sum, operand); _ } ->
            named "votes" operand
        | _ -> false
      in
      let enough_form =
        match binding "enough" enough with
        | Some { Syntax.node = Syntax.Greater_equal (left, right); _ } ->
            named "count" left
            && (match right.Syntax.node with
                | Syntax.Integer_literal _ -> true
                | _ -> false)
        | _ -> false
      in
      authorized_form && signed_form && votes_form && count_form && enough_form
      && named "enough" require.predicate
  | _ -> false

let is_syntax_fc05_shape (program : Syntax.program) : bool =
  let named name expression =
    match expression.Syntax.node with
    | Syntax.Name actual -> String.equal name actual
    | _ -> false
  in
  let projection path expression =
    match expression.Syntax.node with
    | Syntax.Projection actual -> actual = path
    | _ -> false
  in
  let string_literal expected expression =
    match expression.Syntax.node with
    | Syntax.String_literal actual -> String.equal expected actual
    | _ -> false
  in
  let binding name = function
    | { Syntax.node = Syntax.Binding value; _ }
      when String.equal name value.name.node -> Some value.value
    | _ -> None
  in
  let boolean_and left right expression =
    match expression.Syntax.node with
    | Syntax.Boolean_and (actual_left, actual_right) ->
        named left actual_left && named right actual_right
    | _ -> false
  in
  let boolean_or left right expression =
    match expression.Syntax.node with
    | Syntax.Boolean_or (actual_left, actual_right) ->
        named left actual_left && named right actual_right
    | _ -> false
  in
  match program with
  | [ credentials; matches; selected; paid; paid_lovelace;
      beneficiary_signed; custodian_signed; paid_enough; unlocked; claim_ok;
      claim_action; cancel_action; claim_selected; cancel_selected; authorized;
      { Syntax.node = Syntax.Require require; _ } ] ->
      let credentials_form =
        match binding "credentials" credentials with
        | Some { Syntax.node = Syntax.Credential_each address; _ } ->
            projection [ "tx"; "outputs"; "address" ] address
        | _ -> false
      in
      let matches_form =
        match binding "matches" matches with
        | Some { Syntax.node = Syntax.Equality_each (left, right); _ } ->
            named "credentials" left
            && projection [ "datum"; "beneficiary" ] right
        | _ -> false
      in
      let selected_form =
        match binding "selected" selected with
        | Some { Syntax.node = Syntax.Mask_where (source, mask); _ } ->
            projection [ "tx"; "outputs"; "value" ] source
            && named "matches" mask
        | _ -> false
      in
      let paid_form =
        match binding "paid" paid with
        | Some { Syntax.node = Syntax.Reduction (Syntax.Sum, operand); _ } ->
            named "selected" operand
        | _ -> false
      in
      let paid_lovelace_form =
        match binding "paid_lovelace" paid_lovelace with
        | Some { Syntax.node = Syntax.Lovelace_of operand; _ } ->
            named "paid" operand
        | _ -> false
      in
      let beneficiary_signed_form =
        match binding "beneficiary_signed" beneficiary_signed with
        | Some { Syntax.node = Syntax.Membership (left, right); _ } ->
            projection [ "datum"; "beneficiary" ] left
            && projection [ "tx"; "signatories" ] right
        | _ -> false
      in
      let custodian_signed_form =
        match binding "custodian_signed" custodian_signed with
        | Some { Syntax.node = Syntax.Membership (left, right); _ } ->
            projection [ "datum"; "custodian" ] left
            && projection [ "tx"; "signatories" ] right
        | _ -> false
      in
      let paid_enough_form =
        match binding "paid_enough" paid_enough with
        | Some { Syntax.node = Syntax.Greater_equal (left, right); _ } ->
            named "paid_lovelace" left
            && projection [ "datum"; "amount" ] right
        | _ -> false
      in
      let unlocked_form =
        match binding "unlocked" unlocked with
        | Some { Syntax.node = Syntax.Greater_equal (left, right); _ } ->
            projection [ "tx"; "validity"; "from" ] left
            && projection [ "datum"; "deadline" ] right
        | _ -> false
      in
      (* [Syntax.parse] folds infix [&] from the left, so the canonical source
         is [(beneficiary_signed & unlocked) & paid_enough]. *)
      let claim_ok_form =
        match binding "claim_ok" claim_ok with
        | Some { Syntax.node = Syntax.Boolean_and
                    ( { Syntax.node = Syntax.Boolean_and (left, middle); _ },
                      right ); _ } ->
            named "beneficiary_signed" left
            && named "unlocked" middle
            && named "paid_enough" right
        | _ -> false
      in
      let action_form name literal statement =
        match binding name statement with
        | Some { Syntax.node = Syntax.Equality_each (left, right); _ } ->
            projection [ "redeemer"; "action" ] left
            && string_literal literal right
        | _ -> false
      in
      let claim_selected_form =
        match binding "claim_selected" claim_selected with
        | Some expression -> boolean_and "claim_action" "claim_ok" expression
        | None -> false
      in
      let cancel_selected_form =
        match binding "cancel_selected" cancel_selected with
        | Some expression ->
            boolean_and "cancel_action" "custodian_signed" expression
        | None -> false
      in
      let authorized_form =
        match binding "authorized" authorized with
        | Some expression -> boolean_or "claim_selected" "cancel_selected" expression
        | None -> false
      in
      credentials_form && matches_form && selected_form && paid_form
      && paid_lovelace_form && beneficiary_signed_form && custodian_signed_form
      && paid_enough_form && unlocked_form && claim_ok_form
      && action_form "claim_action" "CLAIM" claim_action
      && action_form "cancel_action" "CANCEL" cancel_action
      && claim_selected_form && cancel_selected_form && authorized_form
      && named "authorized" require.predicate
      && String.equal require.message.node "vault action unauthorized"
  | _ -> false

type canonical_route = [ `Fc01 | `Fc03 | `Fc05 | `Unsupported ]

let canonical_route (program : Syntax.program) : canonical_route =
  match program with
  | [] -> `Unsupported
  | _ when is_syntax_fc01_shape program -> `Fc01
  | _ when is_syntax_fc03_shape program -> `Fc03
  | _ when is_syntax_fc05_shape program -> `Fc05
  | _ ->
      (* Preserve K1B's exact ordinary typed errors for non-FC01/FC03/FC05 canonical
         programs before the fail-closed remainder. *)
      (match Typed.check_program program with
       | Error error -> raise (Invalid_argument (Typed.string_of_error error))
       | Ok _ -> `Unsupported)

(** Prefer the bounded, structurally recognized canonical FC01/FC03/FC05 plan
    and route it through the existing live teaching-ScriptContext residual.
    FC01 and FC05 require explicit compile-time teaching specialization; remaining
    well-typed canonical programs retain the exact K1B fail-closed diagnostic.
    Otherwise preserve the vector residual SC → TABLE/SCHEMA residual path. A
    source containing a vector candidate never falls back after a vector
    diagnostic. Fixture residual demos stamp Fixture_residual. *)
let compile_auto ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization
    ?fc05_specialization (src : string) :
    Compile.compile_outcome =
  match Syntax.parse src with
  | Ok ((first_statement :: _) as program) ->
      (match canonical_route program with
       | `Fc01 ->
           (match fc01_specialization with
            | None ->
                let error : Typed.error =
                  { code = "KARD-E2213";
                    span = first_statement.Syntax.span;
                    message =
                      "canonical lowering through Surface.compile_auto is not yet supported" }
                in
                raise (Invalid_argument (Typed.string_of_error error))
            | Some specialization ->
                (match
                   Fc01_live.lower_source ~path ~guard_id:public_fc01_guard_id
                     ~maximum:public_fc01_maximum ~specialization src
                 with
                 | Error error ->
                     raise (Invalid_argument (Fc01_live.string_of_error error))
                 | Ok plan ->
                     (match Fc01_live.compile plan with
                      | Error error ->
                          raise (Invalid_argument (Fc01_live.string_of_error error))
                      | Ok compiled ->
                          { artifacts = Some (Fc01_live.artifact compiled);
                            diagnostics = [] })))
       | `Fc03 ->
        (match
           Fc03_live.lower_source ~path ~guard_id:public_fc03_guard_id
             ~maximum:public_fc03_maximum src
         with
         | Error error -> raise (Invalid_argument (Fc03_live.string_of_error error))
         | Ok plan ->
             (match Fc03_live.compile plan with
              | Error error ->
                  raise (Invalid_argument (Fc03_live.string_of_error error))
              | Ok compiled ->
                  { artifacts = Some (Fc03_live.artifact compiled); diagnostics = [] }))
       | `Fc05 ->
           (match fc05_specialization with
            | None ->
                let error : Typed.error =
                  { code = "KARD-E2213";
                    span = first_statement.Syntax.span;
                    message =
                      "canonical lowering through Surface.compile_auto is not yet supported" }
                in
                raise (Invalid_argument (Typed.string_of_error error))
            | Some specialization ->
                (match
                   Fc05_live.lower_source ~path
                     ~output_guard_id:public_fc05_output_guard_id
                     ~signer_guard_id:public_fc05_signer_guard_id
                     ~output_maximum:public_fc05_output_maximum
                     ~signer_maximum:public_fc05_signer_maximum
                     ~specialization src
                 with
                 | Error error ->
                     raise (Invalid_argument (Fc05_live.string_of_error error))
                 | Ok plan ->
                     (match Fc05_live.compile plan with
                      | Error error ->
                          raise (Invalid_argument (Fc05_live.string_of_error error))
                      | Ok compiled ->
                          { artifacts = Some (Fc05_live.artifact compiled);
                            diagnostics = [] })))
       | `Unsupported ->
        let error : Typed.error =
          { code = "KARD-E2213";
            span = first_statement.Syntax.span;
            message =
              "canonical lowering through Surface.compile_auto is not yet supported" }
        in
        raise (Invalid_argument (Typed.string_of_error error)))
  | Ok [] | Error _ ->
      let residual_mode =
        if contains_ci src "fixture-residual" || contains_ci src "mode: fixture" then
          Backend_artifacts.Fixture_residual
        else Backend_artifacts.Residual
      in
      match parse_vector_sc_legs src with
      | Ok legs -> compile_vector_sc_legs ~name ~residual_mode legs
      | Error vec_err -> (
          (* Only fall through to SCHEMA/TABLE when the source is not a pure
             residual-vector program. JOIN/GROUP BY refuse must stay hard errors. *)
          if
            has_vector_candidate src
            || String.starts_with ~prefix:"karda vector SIGNER-COUNT" vec_err
            || String.starts_with ~prefix:"karda: JOIN" vec_err
            || String.starts_with ~prefix:"karda: GROUP" vec_err
          then raise (Invalid_argument vec_err)
          else
            match parse src with
            | Error msg -> raise (Invalid_argument msg)
            | Ok p -> compile ~name p)
