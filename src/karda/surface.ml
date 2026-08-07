(** Karda surface — minimal line-oriented TABLE/ROW/THRESHOLD reader →
    residual table-sum list-walk.

    This is deliberately tiny: one [TABLE], zero-or-more [ROW]s (id +
    lovelace), one [THRESHOLD]. The accept/reject outcome is decided by
    RESIDUAL UPLC that walks a [List Data] of [IData] lovelace amounts
    on-chain and runs [PLte threshold sum] — NOT by a host boolean (see
    [Array_core.compile_table_sum_list_walk_residual], the W11 table→list-walk
    bridge). The host only reads each row's lovelace into a bounded [int list]
    ([Array_core.lovelace_amounts]); the sum + threshold check is the residual
    fold. Same N ≤ [Array_core.max_bulk_residual_n] bound as W11.

    Grammar (one statement per line; blank lines and [%]/[#] comments ignored;
    statements do NOT carry a trailing period — unlike CardaLog):

      {v
      SCHEMA <name>                 optional header (W6-040): identifier, ignored
                                   by the residual — stored only so the source
                                   round-trips through [pretty]
      TABLE <name>                  required: table name (identifier)
      ROW <id> <lovelace>           one row: identifier key + non-negative lovelace
      THRESHOLD <lovelace>          threshold: on-chain sum must reach this
      CONSTRAINT <name> IS SUM >= N named threshold alias (W6-042): <name> is an
                 | CONSTRAINT <name> IS N  identifier label; semantically identical
                                   to [THRESHOLD N] (same residual fold + PLte)
      v}

    A program sets its on-chain sum bound with exactly one of [THRESHOLD] or
    [CONSTRAINT]; supplying both (or two of either) is a duplicate-threshold
    error. [SCHEMA] is an optional, residual-irrelevant header.

    WO surface residual example:

      {v
      TABLE t
      ROW a 10
      ROW b 20
      THRESHOLD 25
      v}

    Sums to 30 ≥ 25 → accept, decided by the on-chain fold (N=2 ≤
    [Array_core.max_bulk_residual_n]). The surface is a thin text entry point
    over the existing residual; it is not a full Karda grammar (no
    map/filter/group surface — see [AUDIT-FREEZE.md]). *)

open Cabol_backend

(** {1 AST} *)

(** A parsed surface program: exactly one [TABLE], zero-or-more [ROW]s in
    source order, and exactly one threshold — set by either a [THRESHOLD]
    statement or a [CONSTRAINT … IS …] alias (W6-042). [rows] are
    [(id, lovelace)] pairs. [schema_name] is the optional [SCHEMA] header
    (W6-040): a parsed-but-residual-irrelevant identifier, kept for
    round-trip and future column work. [constraint_name] is the optional
    [CONSTRAINT] label ([None] when the threshold came from a bare
    [THRESHOLD]). *)
type program = {
  schema_name : string option;
  table_name : string;
  rows : (string * int) list;
  threshold : int;
  constraint_name : string option;
}

(** A parsed surface statement. [line] is the 1-based source line, kept for
    error reporting and deterministic pretty-printing. *)
type stmt =
  | SchemaStmt of { name : string; line : int }
  | TableStmt of { name : string; line : int }
  | RowStmt of { id : string; amount : int; line : int }
  | ThresholdStmt of { value : int; line : int }
  | ConstraintStmt of { name : string; value : int; line : int }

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

(** {1 Parsing} *)

let err ~line ~raw msg = Error { line; msg; raw }

let errf ~line ~raw fmt = Printf.ksprintf (fun msg -> Error { line; msg; raw }) fmt

(** Parse one non-empty, non-comment line into a [stmt], or a located
    [parse_error]. The line number and raw (trimmed) text are threaded for
    error messages. *)
let parse_statement ~line ~raw (toks : string list) :
    (stmt, parse_error) result =
  match toks with
  | "SCHEMA" :: rest -> (match rest with
    | [ name ] when is_valid_ident name -> Ok (SchemaStmt { name; line })
    | [ name ] -> errf ~line ~raw "SCHEMA name %S is not a valid identifier" name
    | _ -> err ~line ~raw "SCHEMA expects exactly one name: `SCHEMA <name>`")
  | "TABLE" :: rest -> (match rest with
    | [ name ] when is_valid_ident name -> Ok (TableStmt { name; line })
    | [ name ] -> errf ~line ~raw "TABLE name %S is not a valid identifier" name
    | _ -> err ~line ~raw "TABLE expects exactly one name: `TABLE <name>`")
  | "ROW" :: rest -> (match rest with
    | [ id; amt ] when is_valid_ident id -> (match parse_uint amt with
      | Some n -> Ok (RowStmt { id; amount = n; line })
      | None -> errf ~line ~raw "ROW amount %S is not a non-negative integer" amt)
    | [ id; _ ] -> errf ~line ~raw "ROW id %S is not a valid identifier" id
    | _ -> err ~line ~raw "ROW expects `<id> <lovelace>`")
  | "THRESHOLD" :: rest -> (match rest with
    | [ amt ] -> (match parse_uint amt with
      | Some n -> Ok (ThresholdStmt { value = n; line })
      | None -> errf ~line ~raw "THRESHOLD %S is not a non-negative integer" amt)
    | _ -> err ~line ~raw "THRESHOLD expects one integer: `THRESHOLD <lovelace>`")
  (* CONSTRAINT <name> IS SUM >= N  —  W6-042 named threshold alias.
     Two spellings are accepted, both semantically identical to
     [THRESHOLD N]:
       CONSTRAINT <name> IS SUM >= N   (explicit sum-form; "SUM" and ">=" are
                                        keywords, N a non-negative integer)
       CONSTRAINT <name> IS N          (short form: just the threshold)
     The [<name>] is an identifier label carried on [program.constraint_name];
     it does not change the residual. Any other shape is a located error. *)
  | "CONSTRAINT" :: rest -> (match rest with
    | name :: "IS" :: after_is -> (match parse_uint name, after_is with
      | Some _, _ ->
          errf ~line ~raw "CONSTRAINT name %S looks like a number; expected an \
                           identifier" name
      | None, sum_part -> (match sum_part with
        | [ "SUM"; ">="; n ] | [ "SUM"; "≥"; n ] -> (match parse_uint n with
          | Some v -> Ok (ConstraintStmt { name; value = v; line })
          | None ->
              errf ~line ~raw "CONSTRAINT threshold %S is not a non-negative \
                               integer" n)
        | [ n ] -> (match parse_uint n with
          | Some v -> Ok (ConstraintStmt { name; value = v; line })
          | None ->
              errf ~line ~raw "CONSTRAINT short form expects an integer: \
                               `CONSTRAINT %s IS <lovelace>`" name)
        | _ ->
            err ~line ~raw
              "CONSTRAINT expects `IS SUM >= <lovelace>` or `IS <lovelace>`"))
    | _ -> err ~line ~raw
      "CONSTRAINT expects `<name> IS SUM >= <lovelace>` or `<name> IS <lovelace>`")
  | kw :: _ -> errf ~line ~raw
    "unknown statement %S (expected SCHEMA / TABLE / ROW / THRESHOLD / CONSTRAINT)"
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
    threshold set by either [THRESHOLD] or [CONSTRAINT] (W6-042). A second
    [SCHEMA], a second [TABLE], or a second threshold statement (two
    [THRESHOLD]s, two [CONSTRAINT]s, or one of each) is a whole-program error
    ([line = 0]). Missing [TABLE] or threshold is likewise a whole-program
    error. *)
let resolve (stmts : stmt list) : (program, parse_error) result =
  let schema_name = ref None in
  let table_name = ref None in
  (* threshold_kind records which statement set the threshold, so that a
     THRESHOLD+CONSTRAINT mix is reported as a duplicate rather than silently
     overwritten. *)
  let threshold_value = ref None in
  let threshold_kind = ref None in
  let constraint_name = ref None in
  let rows_rev = ref [] in
  let bad = ref None in
  let set_bad e = if !bad = None then bad := Some e in
  let set_threshold ?(kind : string = "THRESHOLD") ?(cname : string option = None)
      value =
    if !threshold_kind <> None then
      set_bad
        {
          line = 0;
          raw = "";
          msg =
            Printf.sprintf "duplicate threshold (%s after %s)"
              kind (Option.get !threshold_kind);
        }
    else begin
      threshold_value := Some value;
      threshold_kind := Some kind;
      Option.iter (fun n -> constraint_name := Some n) cname
    end
  in
  List.iter
    (fun s ->
      if !bad = None then
        match s with
        | SchemaStmt { name; _ } ->
          if !schema_name <> None then
            set_bad { line = 0; raw = "";
              msg = Printf.sprintf "duplicate SCHEMA (previous: %s)"
                (Option.get !schema_name) }
          else schema_name := Some name
        | TableStmt { name; _ } ->
          if !table_name <> None then
            set_bad { line = 0; raw = "";
              msg = Printf.sprintf "duplicate TABLE (previous: %s)"
                (Option.get !table_name) }
          else table_name := Some name
        | RowStmt { id; amount; _ } ->
          rows_rev := (id, amount) :: !rows_rev
        | ThresholdStmt { value; _ } ->
          set_threshold ~kind:"THRESHOLD" value
        | ConstraintStmt { name; value; _ } ->
          set_threshold ~kind:"CONSTRAINT" ~cname:(Some name) value)
    stmts;
  match !bad with
  | Some e -> Error e
  | None ->
    (match (!table_name, !threshold_value) with
     | None, _ -> Error { line = 0; raw = ""; msg = "missing TABLE statement" }
     | _, None ->
         Error
           { line = 0; raw = "";
             msg = "missing threshold (THRESHOLD or CONSTRAINT)" }
     | Some name, Some thr ->
       Ok
         {
           schema_name = !schema_name;
           table_name = name;
           rows = List.rev !rows_rev;
           threshold = thr;
           constraint_name = !constraint_name;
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
    (round-trip identity). A [SCHEMA] header (when present) is emitted first;
    a [CONSTRAINT]-set threshold round-trips as [CONSTRAINT <name> IS N] (the
    short form), and a bare [THRESHOLD] as [THRESHOLD N]. *)
let pretty (p : program) : string =
  let buf = Buffer.create 64 in
  Option.iter (fun n -> Printf.bprintf buf "SCHEMA %s\n" n) p.schema_name;
  Printf.bprintf buf "TABLE %s\n" p.table_name;
  List.iter (fun (id, amt) -> Printf.bprintf buf "ROW %s %d\n" id amt) p.rows;
  (match p.constraint_name with
   | None -> Printf.bprintf buf "THRESHOLD %d\n" p.threshold
   | Some name ->
       Printf.bprintf buf "CONSTRAINT %s IS %d\n" name p.threshold);
  Buffer.contents buf

(** {1 Eval readability (W5-009)} *)

(** Sum of the [ROW] lovelace amounts. This is the same value the on-chain
    residual fold computes from the [List Data] of [IData] amounts; computing
    it on the host is only for a human-readable eval line, never for the
    accept/reject decision (that is always the residual [PLte threshold sum]). *)
let row_sum (p : program) : int =
  List.fold_left (fun acc (_, amt) -> acc + amt) 0 p.rows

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

(** Compile a [program] to residual UPLC via the W11 table→list-walk bridge.

    Builds an [Array_core.t] from the program rows (host reads each row's
    lovelace), then delegates to
    [Array_core.compile_table_sum_list_walk_residual]: the accept/reject
    outcome is decided on-chain by a [List Data] walk + residual
    [PLte threshold sum] — NOT by a host boolean. The residual uses its
    built-in [Array_core.default_config] ([language_id=karda]). Raises
    [Invalid_argument] when the table has more than
    [Array_core.max_bulk_residual_n] rows. *)
let compile ?(name = "Karda-surface-residual") (p : program) :
    Compile.compile_outcome =
  let table =
    List.fold_left
      (fun tbl (id, amt) ->
        Array_core.add tbl (Array_core.row_of_lovelace ~key:id ~lovelace:amt))
      Array_core.empty p.rows
  in
  Array_core.compile_table_sum_list_walk_residual ~name ~table
    ~threshold:p.threshold
    ~reject_message:("karda: " ^ p.table_name ^ " below threshold") ()
