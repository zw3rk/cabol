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
      TABLE <name>            required: table name (identifier)
      ROW <id> <lovelace>     one row: identifier key + non-negative lovelace
      THRESHOLD <lovelace>    required: on-chain sum must reach this
      v}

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
    source order, and one [THRESHOLD]. [rows] are [(id, lovelace)] pairs. *)
type program = {
  table_name : string;
  rows : (string * int) list;
  threshold : int;
}

(** A parsed surface statement. [line] is the 1-based source line, kept for
    error reporting and deterministic pretty-printing. *)
type stmt =
  | TableStmt of { name : string; line : int }
  | RowStmt of { id : string; amount : int; line : int }
  | ThresholdStmt of { value : int; line : int }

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
  | kw :: _ -> errf ~line ~raw
    "unknown statement %S (expected TABLE / ROW / THRESHOLD)" kw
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

(** Resolve a statement list into a [program]: exactly one [TABLE], at most
    one [THRESHOLD], and rows in source order. Missing/duplicate [TABLE] or
    [THRESHOLD] is a whole-program error ([line = 0]). *)
let resolve (stmts : stmt list) : (program, parse_error) result =
  let table_name = ref None in
  let threshold = ref None in
  let rows_rev = ref [] in
  let bad = ref None in
  let set_bad e = if !bad = None then bad := Some e in
  List.iter
    (fun s ->
      if !bad = None then
        match s with
        | TableStmt { name; _ } ->
          if !table_name <> None then
            set_bad { line = 0; raw = "";
              msg = Printf.sprintf "duplicate TABLE (previous: %s)"
                (Option.get !table_name) }
          else table_name := Some name
        | RowStmt { id; amount; _ } ->
          rows_rev := (id, amount) :: !rows_rev
        | ThresholdStmt { value; _ } ->
          if !threshold <> None then
            set_bad { line = 0; raw = "";
              msg = Printf.sprintf "duplicate THRESHOLD (previous: %d)"
                (Option.get !threshold) }
          else threshold := Some value)
    stmts;
  match !bad with
  | Some e -> Error e
  | None ->
    (match (!table_name, !threshold) with
     | None, _ -> Error { line = 0; raw = ""; msg = "missing TABLE statement" }
     | _, None -> Error { line = 0; raw = ""; msg = "missing THRESHOLD statement" }
     | Some name, Some thr ->
       Ok { table_name = name; rows = List.rev !rows_rev; threshold = thr })

(** Parse a Karda surface program from source text.

    Returns [Ok program] on a well-formed [TABLE]/[ROW]/[THRESHOLD] program,
    or [Error msg] with a located human-readable message
    (see [parse_error_message]). *)
let parse (src : string) : (program, string) result =
  match parse_stmts src with
  | Error e -> Error (parse_error_message e)
  | Ok stmts -> (match resolve stmts with
    | Error e -> Error (parse_error_message e)
    | Ok p -> Ok p)

(** {1 Pretty-printing} *)

(** Deterministic canonical text form of a [program], one statement per line,
    newline-terminated. [parse (pretty p) = p] for any well-formed [p]
    (round-trip identity). *)
let pretty (p : program) : string =
  let buf = Buffer.create 64 in
  Printf.bprintf buf "TABLE %s\n" p.table_name;
  List.iter (fun (id, amt) -> Printf.bprintf buf "ROW %s %d\n" id amt) p.rows;
  Printf.bprintf buf "THRESHOLD %d\n" p.threshold;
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
