(** Parser interface for CABOL language

    This module provides a clean API for parsing CABOL source files, handling
    file I/O, lexing, parsing, and error reporting. *)

open Cabol_common
module Preprocessor = Cabol_preprocessor.Preprocessor

(** Parse result type *)
type parse_result = Ok of Ast.program | Error of parse_error

and parse_error = {
  filename : string;
  line : int;
  column : int;
  diagnostic_code : string option;
  message : string;
  source_line : string option;
  (** Snapshot of the actual parsed buffer's line for this error, when
      the entry point had the buffer (R1: [parse_string]). The single
      renderer prefers it to re-reading the file, so unsaved buffers
      and stale disk contents render truthfully. [None] keeps the
      file-read behaviour with the single-line fallback. *)
}

exception ParseError of parse_error
(** Exception for parse errors *)

(** Lexer invariants (M7). The lexer keeps picture/string/token state
    ([Lexer.pic_mode], [Lexer.token_queue], [Lexer.prev_emitted_token],
    [Lexer.blaster_mode]) in module globals; a full per-lexbuf threading
    would change the [Lexer.next_token : lexbuf -> token] contract used by
    every [Parser.program] call site and is not done. The provably safe
    bound, enforced here, is:

    - every public parse entry takes [parse_mutex] for the whole parse;
    - the first thing under the lock is [Lexer.from_string] /
      [Lexer.from_channel], whose [reset_state] clears every global, so
      state from a previous (even aborted) parse cannot leak into the
      next one — sequential or concurrent.

    Ambient remainder: direct [Lexer] users outside [Parse] (test
    executables only) do not get this guarantee and must reset before
    lexing. The checker half of M7 ([Type_checker.warnings]) was moved
    into a per-call context record; nothing ambient is left there. *)
let parse_mutex = Mutex.create ()

let with_parse_lock f =
  Mutex.lock parse_mutex;
  Fun.protect ~finally:(fun () -> Mutex.unlock parse_mutex) f

(** Convert lexer position to line/column *)
let position_info pos =
  let line = pos.Lexing.pos_lnum in
  let column = pos.Lexing.pos_cnum - pos.Lexing.pos_bol in
  (line, column)

(** Stable machine-readable codes for parser-owned diagnostics. Human
    messages stay unchanged; generated replay and LSP clients should use
    these codes when present. *)
let diagnostic_code_of_message message =
  let has_prefix prefix text =
    let prefix_length = String.length prefix in
    String.length text >= prefix_length
    && String.sub text 0 prefix_length = prefix
  in
  if
    has_prefix "CONFIGURATION SECTION requires COMPILER-TARGET." message
  then Some "CABOL-TARGET-MISSING"
  else if
    has_prefix "Unknown COMPILER-TARGET PLUTUS-UPLC-V3." message
  then Some "CABOL-TARGET-UNSUPPORTED"
  else if has_prefix "Unknown COMPILER-TARGET " message then
    Some "CABOL-TARGET-UNKNOWN"
  else if
    has_prefix "DISCLOSE target FROM source is invalid." message
  then Some "CABOL-DISCLOSURE-DIRECTION"
  else None

(** Stable code for lexer-owned diagnostics. LD-C1 (user decision
    2026-11-13): a `*` comment line inside an unfinished statement is
    refused at lex time with PARSE-044 (registered in parser.mly);
    every other lexical error keeps CABOL-LEXICAL-ERROR. Matched on the
    raw lexer message, before the "Lexical error: " prefix is added. *)
let diagnostic_code_of_lex_message message =
  let prefix = "'*' starts a comment inside an unfinished statement" in
  let prefix_length = String.length prefix in
  if
    String.length message >= prefix_length
    && String.sub message 0 prefix_length = prefix
  then "PARSE-044"
  else "CABOL-LEXICAL-ERROR"

(** Create error from position and message *)
let make_error ?diagnostic_code ?source_line filename pos message =
  let line, column = position_info pos in
  let diagnostic_code =
    match diagnostic_code with
    | Some _ as code -> code
    | None -> diagnostic_code_of_message message
  in
  { filename; line; column; diagnostic_code; message; source_line }

(** Parse a string containing CABOL source code *)
let parse_string ?(filename = "<string>") source =
  with_parse_lock (fun () ->
    let lexbuf = Lexer.from_string filename source in
    try
      let program = Parser.program Lexer.next_token lexbuf in
      Ok program
    with
    | Lexer.LexError (msg, pos) ->
        Error
          (make_error
             ~diagnostic_code:(diagnostic_code_of_lex_message msg)
             filename pos
             ("Lexical error: " ^ msg))
    | Parser.Error ->
        let pos = lexbuf.Lexing.lex_curr_p in
        let _line_start = pos.pos_bol in
        let _current_pos = pos.pos_cnum in
        (* R1: keep the actual buffer line as a snapshot for the single
           renderer — [Error_report] must not re-read it from the
           filesystem, where the file may be absent or hold different
           text. Summary/details stay separate from layout: only the
           raw line is stored, never a rendered block. *)
        let source_line =
          try
            (* Try to extract the current line from source *)
            let lines = String.split_on_char '\n' source in
            Some (List.nth lines (pos.pos_lnum - 1))
          with _ -> None
        in
        (* Store a plain summary plus analysis details — not a rendered
           diagnostic (CORRECTNESS-1/SOLID-1): the single renderer
           [Error_report.format_error_with_context] lays out the header,
           source line and caret from the stored location, preferring
           the snapshot above to the file. *)
        let message =
          "Syntax error"
          ^ Syntax_helper.syntax_error_details
              (match source_line with Some line -> line | None -> "")
        in
        Error
          (make_error ~diagnostic_code:"CABOL-SYNTAX-ERROR"
             ?source_line:source_line filename pos message)
    | Syntax_helper.Semantic_error (code, message, startpos, _endpos) ->
        (* M8: a grammar-action failure is reported at the offending
           production's start position with its stable diagnostic code,
           not at the raw lookahead position with no code. *)
        Error (make_error ~diagnostic_code:code filename startpos message)
    | Failure msg -> Error (make_error filename lexbuf.Lexing.lex_curr_p msg)
    | e ->
        let pos = lexbuf.Lexing.lex_curr_p in
        Error
          (make_error ~diagnostic_code:"CABOL-PARSE-UNEXPECTED" filename pos
             ("Unexpected error: " ^ Printexc.to_string e)))

(** Parse transformed text while exposing physical source positions to
    Menhir.  Before each lex call we restore the lexer's transformed offset;
    after it returns we replace only the public token positions with origins.
    This keeps ocamllex state coherent while every [$startpos]/[$endpos]
    consumed by the grammar names the original main file or copybook. *)
let parse_preprocessed preprocessed =
  with_parse_lock (fun () ->
    let source = Preprocessor.preprocessed_text preprocessed in
    let initial_origin = Preprocessor.start_origin_at preprocessed 0 in
    let lexbuf = Lexer.from_string initial_origin.filename source in
    let raw_start = ref lexbuf.Lexing.lex_start_p in
    let raw_current = ref lexbuf.Lexing.lex_curr_p in
    let physical_position
        (origin_at : Preprocessor.preprocessed -> int -> Preprocessor.origin)
        position =
      let (origin : Preprocessor.origin) =
        origin_at preprocessed position.Lexing.pos_cnum
      in
      {
        Lexing.pos_fname = origin.filename;
        pos_lnum = origin.line;
        pos_bol = 0;
        pos_cnum = origin.column;
      }
    in
    let next_token lexbuf =
      lexbuf.Lexing.lex_start_p <- !raw_start;
      lexbuf.Lexing.lex_curr_p <- !raw_current;
      let token = Lexer.next_token lexbuf in
      raw_start := lexbuf.Lexing.lex_start_p;
      raw_current := lexbuf.Lexing.lex_curr_p;
      lexbuf.Lexing.lex_start_p <-
        physical_position Preprocessor.start_origin_at !raw_start;
      lexbuf.Lexing.lex_curr_p <-
        physical_position Preprocessor.end_origin_at !raw_current;
      token
    in
    let source_line position =
      try
        let channel = open_in position.Lexing.pos_fname in
        Fun.protect
          ~finally:(fun () -> close_in_noerr channel)
          (fun () ->
            let rec nth line =
              let text = input_line channel in
              if line = position.pos_lnum then text else nth (line + 1)
            in
            nth 1)
      with _ -> ""
    in
    try Ok (Parser.program next_token lexbuf) with
    | Lexer.LexError (message, raw_position) ->
        let position =
          physical_position Preprocessor.start_origin_at raw_position
        in
        Error
          (make_error
             ~diagnostic_code:(diagnostic_code_of_lex_message message)
             position.pos_fname position ("Lexical error: " ^ message))
    | Parser.Error ->
        let position = lexbuf.Lexing.lex_curr_p in
        (* Plain summary plus analysis details; layout is the single
           renderer's job (CORRECTNESS-1/SOLID-1). *)
        let message =
          "Syntax error"
          ^ Syntax_helper.syntax_error_details (source_line position)
        in
        Error
          (make_error ~diagnostic_code:"CABOL-SYNTAX-ERROR"
             position.pos_fname position message)
    | Syntax_helper.Semantic_error (code, message, startpos, _endpos) ->
        (* FIX3: grammar-action positions are already physical —
           [next_token] rewrote lex_start_p/lex_curr_p to origins
           before the parser consumed them, so [$startpos] in actions
           (which [raise_semantic] captures) must be used directly.
           Re-mapping here double-maps (origin_at of a column) and
           lands near file top. Matches the raw-path arms and the
           [Parser.Error] arm above, which all use positions as-is. *)
        Error
          (make_error ~diagnostic_code:code startpos.pos_fname startpos
             message)
    | Failure message ->
        let position = lexbuf.Lexing.lex_curr_p in
        Error (make_error position.pos_fname position message)
    | exception_ ->
        let position = lexbuf.Lexing.lex_curr_p in
        Error
          (make_error ~diagnostic_code:"CABOL-PARSE-UNEXPECTED"
             position.pos_fname position
             ("Unexpected error: " ^ Printexc.to_string exception_)))

(** Parse a file containing CABOL source code (without preprocessing) *)
let parse_file_raw filename =
  try
    let channel = open_in filename in
    (* ERROR-3: the channel closes on every path — including a raise
       from [Lexer.from_channel] (outside the inner [try]) or any other
       exception from the locked parse, which used to escape with the
       channel open. *)
    Fun.protect
      ~finally:(fun () -> close_in_noerr channel)
      (fun () ->
        with_parse_lock (fun () ->
          let lexbuf = Lexer.from_channel filename channel in
          try
          let program = Parser.program Lexer.next_token lexbuf in
          Ok program
        with
        | Lexer.LexError (msg, pos) ->
            Error
              (make_error
                 ~diagnostic_code:(diagnostic_code_of_lex_message msg)
                 filename pos
                 ("Lexical error: " ^ msg))
        | Parser.Error ->
            let pos = lexbuf.Lexing.lex_curr_p in
            (* Read the source line from file for better error reporting *)
            let source_line =
              try
                seek_in channel (pos.pos_bol);
                input_line channel
              with _ -> ""
            in
            (* Plain summary plus analysis details; layout is the single
               renderer's job (CORRECTNESS-1/SOLID-1). *)
            let message =
              "Syntax error" ^ Syntax_helper.syntax_error_details source_line
            in
            Error
              (make_error ~diagnostic_code:"CABOL-SYNTAX-ERROR" filename pos
                 message)
        | Syntax_helper.Semantic_error (code, message, startpos, _endpos) ->
            (* M8: located, coded grammar-action failure. *)
            Error
              (make_error ~diagnostic_code:code filename startpos
                 message)
        | Failure msg ->
            Error (make_error filename lexbuf.Lexing.lex_curr_p msg)
        | e ->
            let pos = lexbuf.Lexing.lex_curr_p in
            Error
              (make_error ~diagnostic_code:"CABOL-PARSE-UNEXPECTED" filename pos
                 ("Unexpected error: " ^ Printexc.to_string e)))
        )
  with Sys_error msg ->
    Error
      {
        filename;
        line = 0;
        column = 0;
        diagnostic_code = Some "CABOL-FILE-ERROR";
        message = "File error: " ^ msg;
        source_line = None;
      }

(* DEF-C-06/C-08: the preprocessor signals COPY problems with typed
   exceptions that carry no position. [parse_file] owes its callers an
   [Error] result (see parse.mli), never a raise, so convert each
   exception into a located diagnostic with a stable CABOL-COPY-* code.
   The location is best-effort: the first occurrence of the copybook
   reference in the source when one can be found, otherwise the start of
   the file (safe for the renderer once DEF-C-01's column clamp is in
   place). *)
let locate_copy_stmt filename content needle =
  let line_at offset =
    let line = ref 1 and bol = ref 0 in
    String.iteri
      (fun i c ->
        if i < offset && c = '\n' then begin
          incr line;
          bol := i + 1
        end)
      content;
    (!line, !bol)
  in
  try
    let offset = Str.search_forward (Str.regexp_string needle) content 0 in
    let line, bol = line_at offset in
    {
      Lexing.pos_fname = filename;
      pos_lnum = line;
      pos_bol = bol;
      pos_cnum = max bol offset;
    }
  with Not_found -> {
        Lexing.pos_fname = filename;
        pos_lnum = 1;
        pos_bol = 0;
        pos_cnum = 0;
      }

let copy_error_result filename content diagnostic_code needle message =
  let pos = locate_copy_stmt filename content needle in
  (* [Result.Error]: the stdlib result constructor — [Ok]/[Error] bare
     resolve to the custom [parse_result] variant in this module. *)
  Result.Error (make_error ~diagnostic_code filename pos message)

(** Read a whole file, always closing the channel (ERROR-2: the old
    straight-line close was skipped when the read failed, leaking the
    descriptor). Read errors propagate to the caller. *)
let read_file_content filename =
  let channel = open_in filename in
  Fun.protect
    ~finally:(fun () -> close_in_noerr channel)
    (fun () -> really_input_string channel (in_channel_length channel))

(** Parse a file containing CABOL source code (with preprocessing) *)
let parse_file ?(copy_dirs = []) filename =
  try
    (* Read file content *)
    let content = read_file_content filename in

    (* Preprocess to expand COPY statements. DEF-C-06/C-08: COPY
       resolution and REPLACING/SUPPRESSING failures become located
       [Error] diagnostics with CABOL-COPY-* codes instead of escaping
       as [Failure] — parse_file's contract is a [parse_result], and
       every handler above (CLI, LSP indexer) keys off that result. *)
    let preprocessed =
      match
        Preprocessor.preprocess_file_with_origins ~copy_dirs ~filename
          ~content
      with
      | preprocessed -> Result.Ok preprocessed
      | exception Preprocessor.CopyFileNotFound name ->
          copy_error_result filename content "CABOL-COPY-NOT-FOUND"
            ("COPY " ^ name)
            (Printf.sprintf "Copybook not found: %s" name)
      | exception Preprocessor.CircularCopy files ->
          copy_error_result filename content "CABOL-COPY-CIRCULAR" "COPY "
            (Printf.sprintf "Circular COPY dependency: %s"
               (String.concat " -> " files))
      | exception Preprocessor.InvalidReplacingClause message ->
          let name =
            try
              ignore
                (Str.search_forward
                   (Str.regexp "COPY \\([^ ]+\\) declares")
                   message 0);
              Some (Str.matched_group 1 message)
            with Not_found -> None
          in
          copy_error_result filename content "CABOL-COPY-REPLACING"
            (match name with Some n -> "COPY " ^ n | None -> "COPY ")
            message
    in
    match preprocessed with
    | Result.Error e -> Error e
    | Result.Ok preprocessed ->
        (* Parse preprocessed content *)
        let result = parse_preprocessed preprocessed in
        (* Expand blockchain types after parsing *)
        match result with
        | Ok program -> Ok (Type_expansion.expand_program program)
        | Error _ as e -> e
  with Sys_error msg ->
    Error
      {
        filename;
        line = 0;
        column = 0;
        diagnostic_code = Some "CABOL-FILE-ERROR";
        message = "File error: " ^ msg;
        source_line = None;
      }
  | End_of_file ->
      (* The file shrank between sizing and reading (ERROR-2). *)
      Error
        {
          filename;
          line = 0;
          column = 0;
          diagnostic_code = Some "CABOL-FILE-ERROR";
          message = "File error: unexpected end of file while reading";
          source_line = None;
        }
  | e ->
      (* parse_file's contract is a [parse_result], never a raise
         (ERROR-2: COPY failures outside the three converted above, and
         type-expansion failures, used to escape here). Mirrors the
         unexpected arm of [parse_string]. *)
      Error
        (make_error ~diagnostic_code:"CABOL-PARSE-UNEXPECTED" filename
           {
             Lexing.pos_fname = filename;
             pos_lnum = 0;
             pos_bol = 0;
             pos_cnum = 0;
           }
           ("Unexpected error: " ^ Printexc.to_string e))

(** Parse a file, raising ParseError on failure *)
let parse_file_exn filename =
  match parse_file filename with
  | Ok program -> program
  | Error err -> raise (ParseError err)

(** Parse a string, raising ParseError on failure *)
let parse_string_exn ?filename source =
  match parse_string ?filename source with
  | Ok program -> program
  | Error err -> raise (ParseError err)

(** Format error message for display *)
let format_error (err : parse_error) : string =
  let error_info =
    Error_report.
      {
        filename = err.filename;
        line = err.line;
        column = err.column;
        message = err.message;
      }
  in
  (* R1: hand the buffer snapshot to the single renderer; it prefers
     the snapshot to re-reading the file. *)
  Error_report.format_error_with_context ?source_line:err.source_line
    error_info

(** Print error to stderr *)
let print_error (err : parse_error) : unit =
  (match err.diagnostic_code with
   | Some code ->
       (* D4: the printed column is 1-based; [err.column] stays 0-based. *)
       Printf.eprintf "error: [%s] %s:%d:%d\n%!" code err.filename err.line
         (err.column + 1)
   | None -> ());
  let error_info =
    Error_report.
      {
        filename = err.filename;
        line = err.line;
        column = err.column;
        message = err.message;
      }
  in
  Error_report.print_error_enhanced
    ?source_line:err.source_line error_info

(** Print all errors in a list. Useful when validation accumulates
    multiple diagnostics — the caller still receives a single
    [parse_error] for type-compatibility, but the user sees the full
    set on stderr. *)
let print_errors (errs : parse_error list) : unit =
  List.iter print_error errs

(** Pretty-print a program (basic version) *)
let pp_program fmt program =
  Format.fprintf fmt "Contract: %s@."
    program.Ast.identification.node.contract_id;
  Format.fprintf fmt "Paragraphs: %d@."
    (List.length program.Ast.procedure.node.paragraphs);
  Format.fprintf fmt "Entry points: %d@."
    (List.length program.Ast.procedure.node.entry_points)

(** Get all identifiers used in a program *)
let collect_identifiers program =
  let open Ast in
  let ids = ref [] in

  (* Collect from data division *)
  let collect_from_data_entry entry =
    match entry.node with
    | DataDescription desc -> ids := desc.name :: !ids
    | ConditionName cond -> ids := cond.cn_name :: !ids
  in

  List.iter collect_from_data_entry program.data.node.working_storage;
  List.iter collect_from_data_entry program.data.node.ledger_storage;
  List.iter collect_from_data_entry program.data.node.witness_storage;
  List.iter (fun (_, _, entries) ->
    List.iter collect_from_data_entry entries
  ) program.data.node.linkage_records;

  (* Return unique identifiers *)
  List.sort_uniq String.compare !ids

(** Collect all validation errors for [program] without short-circuiting.
    Returns the empty list when the program is well-formed. Callers that
    need the [parse_result] shape should wrap this and pick the first
    error after printing the full list. *)
let validate_program_all program =
  let open Ast in
  let errors = ref [] in

  (* Check that end contract name matches *)
  if program.identification.node.contract_id <> program.end_contract_name then
    errors :=
      make_error program.identification.loc.filename Lexing.dummy_pos
        (Printf.sprintf "Contract ID '%s' does not match END CONTRACT name '%s'"
           program.identification.node.contract_id program.end_contract_name)
      :: !errors;

  (* Check for at least one paragraph *)
  if List.length program.procedure.node.paragraphs = 0
     && List.length program.procedure.node.entry_points = 0 then
    errors :=
      make_error program.procedure.loc.filename Lexing.dummy_pos
        "PROCEDURE DIVISION must contain at least one paragraph or entry point"
      :: !errors;

  List.rev !errors

(** Validate a parsed program. Accumulates all diagnostics, prints them
    on stderr, and surfaces the first as the conventional [parse_result]
    error so existing callers continue to work without code changes. *)
let validate_program program =
  match validate_program_all program with
  | [] -> Ok program
  | first :: rest ->
      (* Print the trailing errors so the user gets the full picture;
         the first is returned via parse_result and printed by the
         normal Parse.print_error path at the call site. *)
      print_errors rest;
      Error first

(** Parse and validate a file *)
let parse_and_validate_file ?(copy_dirs = []) filename =
  match parse_file ~copy_dirs filename with
  | Ok program -> validate_program program
  | Error _ as err -> err

type contract_metadata = {
  name : string;
  author : string option;
  version : string option;
  date : string option;
  contract_hash : string option;
  minting_policy : string option;
}
(** Get contract metadata from a program *)

let get_metadata program =
  let open Ast in
  let id_node = program.identification.node in
  {
    name = id_node.contract_id;
    author = id_node.author;
    version = id_node.version;
    date = id_node.date_written;
    contract_hash = id_node.contract_hash;
    minting_policy = id_node.minting_policy;
  }
