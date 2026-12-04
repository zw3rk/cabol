(** Karda surface — the public array-language source route.

    Karda is an APL/K/q-inspired on-chain array language. A source is a
    composition of vector legs over the [ScriptContext]; the accept/reject
    outcome is decided by RESIDUAL UPLC, never by a host boolean.

    Legs (one per line; blank lines and [%]/[//] comments ignored, including
    a trailing comment after leg text; statements carry no trailing period,
    unlike CardaLog):

      {v
      ASSERT <value> IN SIGNERS      signer membership
      SIGNER <value>                 signer membership leg
      SIGNER-COUNT <n> OF <v> …      at least n distinct members of a fixed set
      VALID-LOWER >= <n>             validity interval lower bound
      PAID-TO <value> >= <n>         address-filtered fold over output values
      v}

    Multiple [SIGNER] / [ASSERT … IN SIGNERS] legs accumulate as a conjunction;
    [VALID-LOWER] and [PAID-TO] are singleton legs. [SIGNER-COUNT] is a
    standalone leg and cannot be combined with the others. All legs compile
    into one residual program.

    One directive is not a leg but changes the artifact's honesty stamp:
    [MODE RESIDUAL] or [MODE FIXTURE-RESIDUAL] (at most one, anywhere among
    the legs). It is a real element of the vector grammar, parsed by the
    scanner -- the stamp is never selected by comment text. (The
    historical [karda compile --mode] flag that used to disagree with the
    source's [MODE] line is deleted in lane 90 r26 with the vector route;
    with no directive, the stamp is [Residual].)

    {2 R5: the tabular dialect is retired}

    The old line-oriented [TABLE] / [ROW] / [SCHEMA] / [THRESHOLD] /
    [CONSTRAINT] reader is gone. Its parser and compiler no longer exist in
    this module, so no public function can parse or compile a table program.
    {!compile_auto} decides the boundary first and fails closed, reporting the
    retired forms through {!Migration} as [KARD-E1008]; a malformed array
    program keeps its own located array diagnostic instead. A SQL-like
    CardaSQL is separate future work in its own package.

    This is a thin text entry point over the residual builders; it is not a
    full Karda grammar (no map/filter/group surface — see [AUDIT-FREEZE.md]). *)

open Cabol_backend

module Structured_refuse = Typed_schema.Structured_refuse

(** Owned parse/check/lowering refusal with a structural {!Typed.error}.
    [compile_located] turns this into a native diagnostic; [compile_auto]
    rewrites it to the legacy [Invalid_argument] string at the public
    boundary only. *)
let refuse (error : Typed.error) = raise (Typed.Refuse error)



(** {1 Lexing helpers} *)

let is_digit c = c >= '0' && c <= '9'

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

(** Cut a line at the first [%] (or [//]) comment marker that sits outside a
    double-quoted string. The canonical lexer stops the same way, so a
    trailing comment after a leg -- [SIGNER "ben" % the custodian] -- is legal
    canonical syntax and must be legal vector-leg syntax too; the vector
    scanner used to keep the marker and its text as tokens and reject the leg
    as malformed. A [%] inside a quoted value ([REDEEMER-IS "50% off"]) is
    content, not a comment. Like the canonical lexer, the scan is
    escape-aware: a backslash inside a string escapes the next character
    (the canonical escaped-quote and escaped-backslash forms), so a message
    with an escaped quote still ends before the comment, and an escaped
    backslash cannot leave the string open for a marker to cut. *)
let strip_line_comment (line : string) : string =
  let n = String.length line in
  let rec scan index quoted =
    if index >= n then line
    else
      match line.[index] with
      | '\\' when quoted && index + 1 < n -> scan (index + 2) quoted
      | '"' -> scan (index + 1) (not quoted)
      | '%' when not quoted -> String.sub line 0 index
      | '/' when not quoted && index + 1 < n && line.[index + 1] = '/' ->
          String.sub line 0 index
      | _ -> scan (index + 1) quoted
  in
  scan 0 false

(** Unescape a vector-leg quoted value with the canonical lexer's table
    (syntax.ml): the escaped quote and the escaped backslash only. Returns
    [None] on any other backslash escape, or a trailing backslash, so the
    vector route refuses the same sources the canonical lexer refuses
    instead of baking raw escape bytes into the contract. *)
let unescape_quoted (content : string) : string option =
  let n = String.length content in
  let buffer = Buffer.create n in
  let rec loop index =
    if index >= n then Some (Buffer.contents buffer)
    else
      match content.[index] with
      | '\\' when index + 1 >= n -> None
      | '\\' ->
          (match content.[index + 1] with
           | '"' | '\\' as c -> Buffer.add_char buffer c; loop (index + 2)
           | _ -> None)
      | c -> Buffer.add_char buffer c; loop (index + 1)
  in
  loop 0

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

(** Significant vector lines: original indent retained for column spans;
    [text] is the trimmed content the tokenizer matches. A trailing [%]/[//]
    comment after leg text is stripped first (quote-aware, see
    {!strip_line_comment}). *)
type vector_line = { lineno : int; raw : string; text : string }

let vector_noncomment_lines_numbered (src : string) : vector_line list =
  src |> String.split_on_char '\n'
  |> List.mapi (fun index line ->
         let raw = strip_line_comment line in
         { lineno = index + 1; raw; text = trim raw })
  |> List.filter (fun (vl : vector_line) ->
         vl.text <> ""
         && not (is_comment vl.text)
         && not (String.length vl.text > 0 && vl.text.[0] = '/'))

let vector_noncomment_lines (src : string) : string list =
  List.map (fun (vl : vector_line) -> vl.text) (vector_noncomment_lines_numbered src)

let span_of_vector_line (vl : vector_line) : Structured_refuse.span =
  Structured_refuse.span_of_line ~line:vl.lineno ~text:vl.raw

(** Half-open span of the first case-insensitive [token] on [raw], retaining
    leading-whitespace column offsets. Falls back to the whole significant line. *)
let token_span_on_raw ~(lineno : int) ~(raw : string) ~(token : string) :
    Structured_refuse.span =
  let upper_raw = String.uppercase_ascii raw in
  let upper_tok = String.uppercase_ascii token in
  let tok_len = String.length upper_tok in
  let n = String.length upper_raw in
  let is_boundary i =
    i = 0
    ||
    let c = upper_raw.[i - 1] in
    c = ' ' || c = '\t' || c = '\r'
  in
  let rec find i =
    if i + tok_len > n then
      Structured_refuse.span_of_line ~line:lineno ~text:raw
    else if is_boundary i && String.sub upper_raw i tok_len = upper_tok then
      Structured_refuse.span ~start_line:lineno ~start_col:(i + 1)
        ~end_line:lineno ~end_col:(i + 1 + tok_len)
    else find (i + 1)
  in
  find 0

(** Does this line look like a residual-vector leg?

    W10-D009: this list is what makes an unknown or malformed line a hard error
    rather than a silently ignored one. EVERY leg keyword must appear here. A
    leg added to the parser but omitted from this list reopens the defect for
    any source that uses only that leg: a typo in a neighbouring line is then
    skipped instead of refused, and the program compiles missing a guard. *)
let is_vector_candidate_line (line : string) : bool =
  match List.map String.uppercase_ascii (tokenize line) with
  | "SIGNER" :: _ | "SIGNER-COUNT" :: _ | "VALID-LOWER" :: _
  | "PAID-TO" :: _
  (* FC02 / FC06 redeemer legs. *)
  | "REDEEMER-IS" :: _ | "REDEEMER-SHA256" :: _
  (* FC04 minting legs. *)
  | "MINT-ONE" :: _ | "AUTHORITY" :: _ ->
      true
  | [ "ASSERT"; _; "IN"; "SIGNERS" ] -> true
  (* Malformed vector ASSERT near-miss (FL-W2-07): ends with IN SIGNERS. *)
  | "ASSERT" :: rest
    when (match List.rev rest with
          | "SIGNERS" :: "IN" :: _ -> true
          | _ -> false) ->
      true
  (* FC00: the empty and-reduction, whitespace-insensitive. *)
  | _ when String.concat "" (tokenize line) = "&/()" -> true
  | _ -> false

let has_vector_candidate (src : string) : bool =
  List.exists is_vector_candidate_line (vector_noncomment_lines src)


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
  redeemer_message : string option;
      (** FC02 leg: [REDEEMER-IS "<message>"], exact redeemer bytes. *)
  redeemer_sha256 : string option;
      (** FC06 leg: [REDEEMER-SHA256 "<hex>"], the frozen hashlock. *)
  valid_from_datum : bool;
      (** FC01 leg: [VALID-LOWER >= DATUM-DEADLINE], the deadline projected
          from the Spending datum instead of written into the source. *)
  mint_one : (int * string) option;
      (** FC04 mint leg: [MINT-ONE], with its source line and text. *)
  authority : (int * string * string * int) option;
      (** FC04 authority leg: [AUTHORITY "<tx-id>" <index>], with its source
          line and text. *)
  vacuous : bool;
      (** The [&/ ()] leg: the and-reduction of an empty guard vector, which is
          vacuously true. It is the whole program when present and cannot be
          combined with a guard, since a conjunction that constrains nothing
          and a conjunction that constrains something are different programs. *)
  mode : (Backend_artifacts.residual_mode * int) option;
      (** The [MODE RESIDUAL] / [MODE FIXTURE-RESIDUAL] directive, with the
          1-based line it was stated on. A real parsed directive of the vector
          grammar -- the artifact honesty stamp is never again selected by
          sniffing comment substrings. [None] means the source stated no
          mode and the caller decides. *)
}

let sr_span (s : Syntax.span) : Structured_refuse.span =
  Structured_refuse.span
    ~start_line:s.Syntax.start_pos.Syntax.line
    ~start_col:s.Syntax.start_pos.Syntax.column
    ~end_line:s.Syntax.end_pos.Syntax.line
    ~end_col:s.Syntax.end_pos.Syntax.column

let of_typed ~(origin : Diagnostic.origin) (error : Typed.error) =
  Structured_refuse.make ~code:error.Typed.code ~span:(sr_span error.Typed.span)
    ~message:error.Typed.message ~origin
    ~legacy_invalid_argument:(Typed.string_of_error error) ()

(** Decode a lowercase/uppercase hex digest into bytes; [None] if malformed. *)
let raise_typed ?(origin = Diagnostic.Typing) (error : Typed.error) =
  raise (Structured_refuse.Controlled (of_typed ~origin error))

(** Refusals raise [Structured_refuse.Controlled] so [compile_located] keeps
    a native diagnostic alongside the legacy [Invalid_argument] text. *)
let raise_legacy ~(code : string) ~(span : Structured_refuse.span)
    ~(message : string) ~(origin : Diagnostic.origin) ~(legacy : string) =
  raise
    (Structured_refuse.Controlled
       (Structured_refuse.make ~code ~span ~message ~origin
          ~legacy_invalid_argument:legacy ()))

(* Canonical decoder (empty/odd-length/non-hex all reject). Used by the
   vector recogniser for REDEEMER-SHA256 digests. *)
let decode_hex (value : string) : bytes option = Cabol_common.Hex.decode value

(** The vector scanner's "you are not one of mine" refusal. Named because
    [compile_auto] has to tell this apart from a real vector-leg failure: it
    is the one case where the array parser has the better answer. *)
let vector_shape_error =
  "karda vector: expected SIGNER|PAID-TO|VALID-LOWER|ASSERT \xe2\x80\xa6 IN SIGNERS"

(** Parse the residual-vector legs of a source.

    W10-D003 follow-up: the retirement gate lives here as well as in
    {!compile_auto}. [Surface] has no [.mli] and is re-exported wholesale by
    [Karda], so a library caller can reach this function directly; gating only
    the CLI's entry point left tabular sources compiling through the library
    whenever they were mixed with a leg that ignores unknown lines. *)
type vector_scan =
  | Vector_legs of vector_sc_legs * Structured_refuse.span option
  | Vector_refuse of Structured_refuse.t
  | Vector_not_mine

type vector_pending_refusal = {
  message : string;
  origin : Diagnostic.origin;
}

let parse_vector_sc_legs_unguarded (src : string) : vector_scan =
  Compile_stage_probe.emit Vector_parse;
  let numbered = vector_noncomment_lines_numbered src in
  let lines = List.map (fun (vl : vector_line) -> vl.text) numbered in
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
  (* Empty significant source is a located vector refuse (not shape-error, not
     a fabricated 1:1-1:2 span from span_of_line on a short message). *)
  if lines = [] then
    let msg = "karda vector: empty" in
    Vector_refuse
      (Structured_refuse.make ~code:"KARD-E2400"
         ~span:Structured_refuse.eof_span ~message:msg
         ~origin:Diagnostic.Parser ~legacy_invalid_argument:msg ())
  else
  let signers = ref [] in
  let valid = ref None in
  let paid = ref None in
  let signer_count = ref None in
  let vacuous = ref false in
  let redeemer_message = ref None in
  let redeemer_sha256 = ref None in
  let valid_from_datum = ref false in
  let mint_one = ref None in
  let authority = ref None in
  let mode = ref None in
  let hit = ref false in
  let refuse = ref (None : vector_pending_refusal option) in
    (* Every branch below is guarded by [!refuse = None], so the last line the
       scanner looked at is the line it refused. Recording it lets the
       rejection say where, which the vector route previously could not: it
       named the offending text but never its position. *)
    let refuse_line = ref None in
    let refuse_line_text = ref "" in
    let refuse_span = ref None in
    let hit_span = ref None in
    let refuse_is_assert = ref false in
    let note_refuse ~origin message =
      if !refuse = None then refuse := Some { message; origin }
    in
    let parser_refuse message = note_refuse ~origin:Diagnostic.Parser message in
    let lowering_refuse message =
      note_refuse ~origin:Diagnostic.Lowering message
    in
    (* Local only: VALID-LOWER / PAID-TO / SIGNER-COUNT token span for the
       redeemer+validity refuse. Not part of the public [vector_sc_legs]. *)
    let validity_conj_span = ref None in
    let builder_span = ref None in
    let note_hit (vl : vector_line) =
      hit := true;
      hit_span := Some (span_of_vector_line vl)
    in
    let note_validity_conj ~(token : string) (vl : vector_line) =
      validity_conj_span :=
        Some (token_span_on_raw ~lineno:vl.lineno ~raw:vl.raw ~token)
    in
    let note_builder ~(token : string) (vl : vector_line) =
      builder_span :=
        Some (token_span_on_raw ~lineno:vl.lineno ~raw:vl.raw ~token)
    in
    let first_significant_refuse_span (vl : vector_line) =
      match tokenize vl.raw with
      | tok :: _ -> token_span_on_raw ~lineno:vl.lineno ~raw:vl.raw ~token:tok
      | [] -> span_of_vector_line vl
    in
    let vacuous_mix_legacy =
      "karda vector `&/ ()`: the empty reduction constrains nothing and \
       cannot be combined with a guard leg"
    in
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
    (* FC04 legs claim the Minting purpose, so they cannot share a program with
       Spending legs; the two guard different ScriptInfo shapes. *)
    let has_minting_legs () = !mint_one <> None || !authority <> None in
    let has_redeemer_leg () =
      !redeemer_message <> None || !redeemer_sha256 <> None
    in
    let mint_mix_error () =
      "karda vector MINT-ONE/AUTHORITY: minting legs cannot be combined with \
       SIGNER, ASSERT ... IN SIGNERS, SIGNER-COUNT, VALID-LOWER, PAID-TO, or \
       `&/ ()`"
    in
    (* `&/ ()` — the and-reduction of an empty guard vector. Whitespace inside
       the form is irrelevant, so `&/()`, `&/ ()`, and `&/ ( )` are one leg. *)
    let is_empty_and_reduce line =
      String.concat "" (toks line) = "&/()"
    in
    List.iter
      (fun (vl : vector_line) ->
        let lineno = vl.lineno in
        let line = vl.text in
        if !refuse = None then begin
          refuse_line := Some lineno;
          refuse_line_text := vl.raw;
          refuse_span := Some (first_significant_refuse_span vl)
        end;
        if !refuse = None then
          let t = List.map upper (toks line) in
          let raw = toks line in
          if is_empty_and_reduce line then begin
            note_hit vl;
            if !vacuous then
              lowering_refuse
                "karda vector `&/ ()`: multiple empty-reduction clauses"
            else if has_other_legs () || !signer_count <> None then
              lowering_refuse vacuous_mix_legacy
            else vacuous := true
          end
          else if (match t with "MODE" :: _ -> true | _ -> false) then begin
            (* The honesty stamp as a real directive of the vector grammar:
               [MODE RESIDUAL] or [MODE FIXTURE-RESIDUAL]. Before this
               existed, the stamp was chosen by sniffing the whole source
               (comments included) for substrings like "fixture-residual" --
               a copied comment could flip an artifact's class with no
               source-level marker. A MODE line is not itself a leg: it
               changes no policy, only the stamp, so it does not set [hit]
               and a source of MODE lines alone is not a vector program. *)
            if !mode <> None then
              lowering_refuse "karda vector MODE: multiple MODE directives"
            else
              match t with
              | [ _; "RESIDUAL" ] ->
                  mode := Some (Backend_artifacts.Residual, lineno)
              | [ _; "FIXTURE-RESIDUAL" ] ->
                  mode := Some (Backend_artifacts.Fixture_residual, lineno)
              | _ ->
                  parser_refuse
                    "karda vector MODE: expected `MODE RESIDUAL` or `MODE \
                     FIXTURE-RESIDUAL`"
          end
          else if (match t with "REDEEMER-SHA256" :: _ -> true | _ -> false)
          then begin
            note_hit vl;
            if !redeemer_sha256 <> None then
              lowering_refuse
                "karda vector REDEEMER-SHA256: multiple hashlock clauses"
            else if has_minting_legs () then lowering_refuse (mint_mix_error ())
            else
              match raw with
              | [ _; quoted ] -> (
                  let hex = strip_q quoted in
                  match decode_hex hex with
                  | Some bytes when Bytes.length bytes = 32 ->
                      note_builder ~token:"REDEEMER-SHA256" vl;
                      redeemer_sha256 := Some hex
                  | Some _ ->
                      parser_refuse
                        (Printf.sprintf
                           "karda vector REDEEMER-SHA256: a sha256 digest is \
                            32 bytes; expected 64 hex characters, got %d (%S)"
                           (String.length hex / 2) hex)
                  | None ->
                      parser_refuse
                        (Printf.sprintf
                           "karda vector REDEEMER-SHA256: expected 64 hex \
                            characters, got %S" hex))
              | _ ->
                  parser_refuse
                    "karda vector REDEEMER-SHA256: expected `REDEEMER-SHA256 \
                     \"<hex>\"`"
          end
          else if (match t with "REDEEMER-IS" :: _ -> true | _ -> false) then begin
            note_hit vl;
            if !redeemer_message <> None then
              lowering_refuse
                "karda vector REDEEMER-IS: multiple redeemer clauses"
            else if has_minting_legs () then lowering_refuse (mint_mix_error ())
            else
              (* The message is a quoted string that may contain spaces, so it
                 is taken from the raw line rather than from whitespace
                 tokens. The content unescapes with the canonical lexer's
                 table so both routes record the same bytes for the same
                 source (DEF-J-02: the vector route used to keep the raw
                 escape bytes). *)
              let after =
                trim
                  (String.sub line 11 (String.length line - 11))
              in
              let n = String.length after in
              if n >= 2 && after.[0] = '"' && after.[n - 1] = '"' then begin
                match unescape_quoted (String.sub after 1 (n - 2)) with
                | Some message ->
                    note_builder ~token:"REDEEMER-IS" vl;
                    redeemer_message := Some message
                | None ->
                    parser_refuse
                      "karda vector REDEEMER-IS: only \\\" and \\\\ escapes \
                       are supported inside a quoted message"
              end else
                parser_refuse
                  "karda vector REDEEMER-IS: expected `REDEEMER-IS \
                   \"<message>\"` with a quoted message"
          end
          else if t = [ "MINT-ONE" ] then begin
            note_hit vl;
            if !mint_one <> None then
              lowering_refuse "karda vector MINT-ONE: multiple mint clauses"
            else if has_other_legs () || !signer_count <> None || !vacuous
                    || has_redeemer_leg () then
              lowering_refuse (mint_mix_error ())
            else mint_one := Some (lineno, line)
          end
          else if (match t with "AUTHORITY" :: _ -> true | _ -> false) then begin
            note_hit vl;
            if !authority <> None then
              lowering_refuse
                "karda vector AUTHORITY: multiple authority clauses"
            else if has_other_legs () || !signer_count <> None || !vacuous
                    || has_redeemer_leg () then
              lowering_refuse (mint_mix_error ())
            else
              match raw with
              | [ _; quoted; index ] -> (
                  let tx_id = strip_q quoted in
                  match parse_uint index with
                  | Some value when tx_id <> "" ->
                      authority := Some (lineno, line, tx_id, value)
                  | _ ->
                      parser_refuse
                        "karda vector AUTHORITY: expected `AUTHORITY \
                         \"<tx-id>\" <index>` with a non-empty id and a \
                         non-negative index")
              | _ ->
                  parser_refuse
                    "karda vector AUTHORITY: expected `AUTHORITY \
                     \"<tx-id>\" <index>`"
          end
          else
          match (t, raw) with
          | "SIGNER-COUNT" :: _, _ ->
              note_hit vl;
              if !signer_count <> None then
                lowering_refuse
                  "karda vector SIGNER-COUNT: multiple signer-count clauses"
              else if has_other_legs () then
                lowering_refuse (signer_count_mix_error ())
              else
                (match raw with
                 | _ :: threshold :: of_word :: authorized ->
                     if upper of_word <> "OF" then
                       parser_refuse
                         "karda vector SIGNER-COUNT: expected `SIGNER-COUNT \
                          <N> OF <authorized PKH> ...`"
                     else
                       (match parse_signer_count_int threshold with
                      | None ->
                          parser_refuse
                            "karda vector SIGNER-COUNT: threshold must be an \
                             integer"
                      | Some n when n <= 0 ->
                          lowering_refuse
                            "karda vector SIGNER-COUNT: threshold must be \
                             greater than zero"
                      | Some _n when authorized = [] ->
                          lowering_refuse
                            "karda vector SIGNER-COUNT: missing authorized \
                             PKHs after OF"
                      | Some n ->
                          if
                            List.exists
                              (fun token -> not (valid_authorized_token token))
                              authorized
                          then
                            parser_refuse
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
                              parser_refuse
                                "karda vector SIGNER-COUNT: authorized PKH \
                                 cannot be a reserved or operator token"
                            else if List.exists (( = ) "") authorized then
                              lowering_refuse
                                "karda vector SIGNER-COUNT: authorized PKH \
                                 must not be empty"
                            else if
                              List.length
                                (List.sort_uniq String.compare authorized)
                              <> List.length authorized
                            then
                              lowering_refuse
                                "karda vector SIGNER-COUNT: duplicate \
                                 authorized PKH"
                            else if n > List.length authorized then
                              lowering_refuse
                                "karda vector SIGNER-COUNT: threshold exceeds \
                                 authorized PKH count"
                            else begin
                              note_validity_conj ~token:"SIGNER-COUNT" vl;
                              note_builder ~token:"SIGNER-COUNT" vl;
                              signer_count := Some (n, authorized)
                            end)
                 | _ ->
                     parser_refuse
                       "karda vector SIGNER-COUNT: expected `SIGNER-COUNT \
                         <N> OF <authorized PKH> ...`")
          | [ "JOIN" ], _ | "JOIN" :: _, _ ->
              lowering_refuse
                "karda: JOIN is not residual product (use vector paid/signer)"
          | [ "GROUP"; "BY" ], _ | "GROUP" :: "BY" :: _, _ ->
              lowering_refuse
                "karda: GROUP BY is not residual product (use column residual \
                 SCHEMA or vector PAID-TO)"
          | "SIGNER" :: _, _ ->
              note_hit vl;
              (match raw with
               | [ _; pkh ] ->
                   if !signer_count <> None then
                     lowering_refuse (signer_count_mix_error ())
                   else signers := strip_q pkh :: !signers
               | _ ->
                   if !signer_count <> None then
                     lowering_refuse (signer_count_malformed_error line)
                   else
                     parser_refuse
                       "karda vector SIGNER: expected `SIGNER <pkh>`")
          | [ "ASSERT"; _; "IN"; "SIGNERS" ], [ _; pkh; _; _ ] ->
              note_hit vl;
              if !signer_count <> None then
                lowering_refuse (signer_count_mix_error ())
              else signers := strip_q pkh :: !signers
          | "ASSERT" :: _, _ ->
              (* FL-W2-07: any other ASSERT … IN SIGNERS near-miss stays on the
                 unified vector diagnostic surface (not Migration KARD-E1008).
                 Span starts at ASSERT (preserving indent) and ends at the
                 half-open end of the raw line content. *)
              note_hit vl;
              refuse_is_assert := true;
              let tok =
                token_span_on_raw ~lineno ~raw:vl.raw ~token:"ASSERT"
              in
              let full = span_of_vector_line vl in
              refuse_span :=
                Some
                  (Structured_refuse.span ~start_line:lineno
                     ~start_col:tok.start_pos.column ~end_line:lineno
                     ~end_col:full.end_pos.column);
              parser_refuse
                "karda vector ASSERT: expected `ASSERT <value> IN SIGNERS`"
          | "PAID-TO" :: _, _ -> (
              note_hit vl;
              match (t, raw) with
              | [ "PAID-TO"; _; ">="; _ ], [ _; addr; _; n ] -> (
                  match parse_uint n with
                  | Some need ->
                      if !signer_count <> None then
                        lowering_refuse (signer_count_mix_error ())
                      else if !paid <> None then
                        lowering_refuse
                          "karda vector PAID-TO: multiple PAID-TO clauses"
                      else begin
                        note_validity_conj ~token:"PAID-TO" vl;
                        note_builder ~token:"PAID-TO" vl;
                        paid := Some (strip_q addr, need)
                      end
                  | None ->
                      if !signer_count <> None then
                        lowering_refuse (signer_count_malformed_error line)
                      else
                        parser_refuse
                          "karda vector PAID-TO: need non-negative int")
              | _ ->
                  if !signer_count <> None then
                    lowering_refuse (signer_count_malformed_error line)
                  else
                    parser_refuse
                      "karda vector PAID-TO: expected \
                       `PAID-TO <address> >= <lovelace>`")
          | "VALID-LOWER" :: _, _ -> (
              note_hit vl;
              match (t, raw) with
              | [ "VALID-LOWER"; ">="; "DATUM-DEADLINE" ], _ ->
                  if !signer_count <> None then
                    lowering_refuse (signer_count_mix_error ())
                  else if !valid <> None || !valid_from_datum then
                    lowering_refuse
                      "karda vector VALID-LOWER: multiple VALID-LOWER clauses"
                  else begin
                    note_validity_conj ~token:"VALID-LOWER" vl;
                    note_builder ~token:"VALID-LOWER" vl;
                    valid_from_datum := true
                  end
              | [ "VALID-LOWER"; ">="; _ ], [ _; _; n ] -> (
                  match parse_uint n with
                  | Some d ->
                      if !signer_count <> None then
                        lowering_refuse (signer_count_mix_error ())
                      else if !valid <> None then
                        lowering_refuse
                          "karda vector VALID-LOWER: multiple \
                           VALID-LOWER clauses"
                      else if !valid_from_datum then
                        lowering_refuse
                          "karda vector VALID-LOWER: multiple VALID-LOWER \
                           clauses"
                      else begin
                        note_validity_conj ~token:"VALID-LOWER" vl;
                        valid := Some d
                      end
                  | None ->
                      if !signer_count <> None then
                        lowering_refuse (signer_count_malformed_error line)
                      else parser_refuse "karda vector VALID-LOWER: need int")
              | _ ->
                  if !signer_count <> None then
                    lowering_refuse (signer_count_malformed_error line)
                  else
                    parser_refuse
                      "karda vector VALID-LOWER: expected \
                       `VALID-LOWER >= <slot>`")
          | _ when !hit || source_has_vector_candidate ->
              if !signer_count <> None then
                lowering_refuse (signer_count_malformed_error line)
              else
                parser_refuse
                  (Printf.sprintf
                     "karda vector: unknown line (not ignored): %s" line)
          | _ -> ())
      numbered;
    (* Scan-time refusals carry explicit [origin]. End-of-scan vacuous/mint mixes
       that historically raised an unprefixed exact string set [legacy] so the
       auto wrapper does not add a line prefix. *)
    let vector_refuse ~code ~origin ?legacy span message =
      Vector_refuse
        (Structured_refuse.make ~code ~span ~message ~origin
           ?legacy_invalid_argument:legacy ())
    in
    match !refuse with
    | Some { message = msg; origin } -> (
        match (!refuse_line, !refuse_span) with
        | None, _ | _, None -> Vector_not_mine
        | Some _lineno, Some span ->
            let code =
              if !refuse_is_assert then "KARD-E2410" else "KARD-E2400"
            in
            vector_refuse ~code ~origin span msg)
    | None ->
        if not !hit then Vector_not_mine
        else if
          has_minting_legs ()
          && (has_other_legs () || !signer_count <> None || !vacuous)
        then (
          match !hit_span with
          | None -> Vector_not_mine
          | Some span ->
              let msg = mint_mix_error () in
              vector_refuse ~code:"KARD-E2400" ~origin:Diagnostic.Lowering
                ~legacy:msg span msg)
        else if !vacuous && (has_other_legs () || !signer_count <> None) then (
          match !hit_span with
          | None -> Vector_not_mine
          | Some span ->
              vector_refuse ~code:"KARD-E2400" ~origin:Diagnostic.Lowering
                ~legacy:vacuous_mix_legacy span vacuous_mix_legacy)
        else if
          has_redeemer_leg ()
          && (!paid <> None || !signer_count <> None)
        then (
          let msg =
            "karda vector redeemer: REDEEMER-IS composes with ASSERT ... IN \
             SIGNERS and VALID-LOWER; PAID-TO and SIGNER-COUNT are not yet \
             wired to this route"
          in
          let span =
            match !validity_conj_span with
            | Some s -> s
            | None ->
                Option.value !hit_span ~default:Structured_refuse.eof_span
          in
          vector_refuse ~code:"KARD-E2400" ~origin:Diagnostic.Lowering
            ~legacy:msg span msg)
        else
          Vector_legs
            ( {
                signers = List.rev !signers;
                valid = !valid;
                paid = !paid;
                signer_count = !signer_count;
                redeemer_message = !redeemer_message;
                redeemer_sha256 = !redeemer_sha256;
                valid_from_datum = !valid_from_datum;
                mint_one = !mint_one;
                authority = !authority;
                vacuous = !vacuous;
                mode = !mode;
              },
              !builder_span )

(** Format a vector refusal the way [compile_auto] historically raised it. *)
let format_vector_refusal (r : Structured_refuse.t) =
  let line = r.span.start_pos.line in
  Printf.sprintf "karda vector line %d, column 1: %s" line r.message

(** The retirement gate lives here as well as in {!compile_auto}. *)
let parse_vector_sc_legs (src : string) : (vector_sc_legs, string) result =
  match Migration.detect src with
  | Some hit -> Error (Typed.string_of_error (Migration.error hit))
  | None -> (
      match parse_vector_sc_legs_unguarded src with
      | Vector_legs (legs, _) -> Ok legs
      | Vector_refuse r ->
          Error
            (match r.legacy_invalid_argument with
             | Some s -> s
             | None -> format_vector_refusal r)
      | Vector_not_mine -> Error vector_shape_error)

(** Single-leg view for tests that still use [parse_vector_sc]. *)
let parse_vector_sc (src : string) : (vector_sc, string) result =
  match parse_vector_sc_legs src with
  | Error e -> Error e
  | Ok { signers; valid; paid; signer_count; vacuous; mint_one; authority;
         redeemer_message; redeemer_sha256; valid_from_datum; mode = _ } -> (
      match (signer_count, paid, valid, signers) with
      | _ when vacuous -> Error "karda vector `&/ ()`: no single-leg view"
      | _ when mint_one <> None || authority <> None ->
          Error "karda vector MINT-ONE/AUTHORITY: no single-leg view"
      | _ when redeemer_message <> None ->
          Error "karda vector REDEEMER-IS: no single-leg view"
      | _ when redeemer_sha256 <> None ->
          Error "karda vector REDEEMER-SHA256: no single-leg view"
      | _ when valid_from_datum ->
          Error "karda vector VALID-LOWER >= DATUM-DEADLINE: no single-leg view"
      | Some (threshold, authorized), _, _, _ ->
          Ok (Vec_signer_count { threshold; authorized })
      | None, Some (a, n), _, _ -> Ok (Vec_paid (a, n))
      | None, None, Some d, _ -> Ok (Vec_valid d)
      | None, None, None, p :: _ -> Ok (Vec_signer p)
      | None, None, None, [] -> Error "karda vector: no legs")

(** Public guard identities and default output path, pinned by the CLI
    honesty checks and the installed API. *)
let public_fc03_guard_id = "karda-public-fc03"
let public_fc03_default_path = "karda-surface.karda"
let public_fc01_guard_id = "karda-public-fc01"
let public_fc05_output_guard_id = "karda-public-fc05-outputs"
let public_fc05_signer_guard_id = "karda-public-fc05-signers"

(** GEN-10: a declared [purpose:] must match the legs being lowered.
    Always-accept uses the declared purpose instead of this check. *)


(** Projections that exist only on {!Typed.minting_array_schema}, not on
    {!Typed.default_schema}. Mentions claim Array_live ownership so minting-
    schema diagnostics surface (including malformed uses). *)
let rec expr_mentions_minting_array (expression : Syntax.expr Syntax.located) =
  let go = expr_mentions_minting_array in
  match expression.Syntax.node with
  | Syntax.Projection path ->
      path = [ "script_info"; "current_policy" ]
      || path = [ "tx"; "mint"; "policy" ]
      || path = [ "tx"; "mint"; "token_name" ]
  | Syntax.String_literal _ | Syntax.Integer_literal _ | Syntax.Name _ -> false
  | Syntax.Array_literal values -> List.exists go values
  | Syntax.Int_each value
  | Syntax.Credential_each value
  | Syntax.Lovelace_of value
  | Syntax.Sha256_of value
  | Syntax.Reduction (_, value)
  | Syntax.Scan value -> go value
  | Syntax.Generic_each (_, values) -> List.exists go values
  | Syntax.Equality_each (a, b)
  | Syntax.Mask_where (a, b)
  | Syntax.Membership (a, b)
  | Syntax.Greater_equal (a, b)
  | Syntax.Greater_than (a, b)
  | Syntax.Mul (a, b)
  | Syntax.Div (a, b)
  | Syntax.Mod (a, b)
  | Syntax.Boolean_and (a, b)
  | Syntax.Boolean_or (a, b) -> go a || go b
  | Syntax.Alignment { left; right; on; missing } ->
      go left || go right || go on || go missing
  | Syntax.Value_view _ -> false
  | Syntax.Lookup (a, b, None) -> go a || go b
  | Syntax.Lookup (a, b, Some c) -> go a || go b || go c

let program_mentions_minting_array (program : Syntax.program) =
  List.exists
    (fun (statement : Syntax.statement Syntax.located) ->
      match statement.Syntax.node with
      | Syntax.Binding b -> expr_mentions_minting_array b.value
      | Syntax.Require r -> expr_mentions_minting_array r.predicate
      | Syntax.Purpose _ | Syntax.Params _ | Syntax.Require_always_accept _ ->
          false)
    program

type canonical_route =
  [ `Fc01 | `Fc03 | `Fc05 | `Array_live | `Value_view | `Unsupported ]

(** G2 (class 5): first [Boolean_and]/[Boolean_or] node in required positions,
    if any. Conjunctions/disjunctions that no route owns (family, value-view,
    and the live graphs all missed) otherwise fall through to the default
    schema, whose E2001 blames a projection that checks fine alone. Naming
    the combination at its own span states the real problem. *)
let rec find_boolean_combinator_expr (expression : Syntax.expr Syntax.located) :
    (Syntax.span * string) option =
  let join (left : Syntax.expr Syntax.located) (right : Syntax.expr Syntax.located) =
    match find_boolean_combinator_expr left with
    | Some found -> Some found
    | None -> find_boolean_combinator_expr right
  in
  match expression.Syntax.node with
  | Syntax.Boolean_and _ ->
      Some (expression.Syntax.span, "conjunction (`&`)")
  | Syntax.Boolean_or _ ->
      Some (expression.Syntax.span, "disjunction (`|`)")
  | Syntax.Int_each operand
  | Syntax.Credential_each operand
  | Syntax.Lovelace_of operand
  | Syntax.Sha256_of operand
  | Syntax.Reduction (_, operand)
  | Syntax.Scan operand ->
      find_boolean_combinator_expr operand
  | Syntax.Equality_each (left, right)
  | Syntax.Mask_where (left, right)
  | Syntax.Membership (left, right)
  | Syntax.Greater_equal (left, right)
  | Syntax.Greater_than (left, right)
  | Syntax.Mul (left, right)
  | Syntax.Div (left, right)
  | Syntax.Mod (left, right) ->
      join left right
  | Syntax.Array_literal elements ->
      List.find_map find_boolean_combinator_expr elements
  | Syntax.Generic_each (_, operands) ->
      List.find_map find_boolean_combinator_expr operands
  | Syntax.Alignment alignment ->
      (match
         find_boolean_combinator_expr alignment.Syntax.left
       with
       | Some found -> Some found
       | None -> (
           match find_boolean_combinator_expr alignment.Syntax.right with
           | Some found -> Some found
           | None ->
               find_boolean_combinator_expr alignment.Syntax.missing
               |> (function
                   | Some found -> Some found
                   | None ->
                       find_boolean_combinator_expr alignment.Syntax.on)))
  | Syntax.Lookup (left, middle, right) ->
      (match find_boolean_combinator_expr left with
       | Some found -> Some found
       | None -> (
           match find_boolean_combinator_expr middle with
           | Some found -> Some found
           | None -> (
               match right with
               | None -> None
               | Some operand -> find_boolean_combinator_expr operand)))
  | Syntax.Value_view _ | Syntax.String_literal _ | Syntax.Integer_literal _
  | Syntax.Name _ | Syntax.Projection _ ->
      None

let find_boolean_combinator_span (program : Syntax.program) :
    (Syntax.span * string) option =
  List.find_map
    (fun (statement : Syntax.statement Syntax.located) ->
      match statement.Syntax.node with
      | Syntax.Binding binding -> find_boolean_combinator_expr binding.Syntax.value
      | Syntax.Require require ->
          find_boolean_combinator_expr require.Syntax.predicate
      | Syntax.Require_always_accept _ | Syntax.Purpose _ | Syntax.Params _ ->
          None)
    program

let boolean_combinator_message (name : string) : string =
  Printf.sprintf
    "%s of guard legs has no lowering on the canonical route; sequence the \
     legs as separate require[\"msg\"; cond] guards ending 1b (KRD-07)"
    name



let canonical_route_raw (program : Syntax.program) : canonical_route =
  (* KRD-29 ownership law, as {!canonical_route_unguarded}: a parameter
     block claims the value-view route. *)
  if Syntax.declared_params program <> None then `Value_view
  else
  match Semantic_specialization.classify program with
  | Some Semantic_specialization.Fc01 -> `Fc01
  | Some Semantic_specialization.Fc03 -> `Fc03
  | Some Semantic_specialization.Fc05 -> `Fc05
  | None ->
      (* Minting-array ownership before default_schema: mention of
         minting-only projections (including malformed uses), or full
         Array_live recognition (check + lower + fuse). Unrelated programs
         keep the K1B default-schema diagnostic. *)
      if
        program_mentions_minting_array program
        || Array_live.recognises_program program
      then `Array_live
      else if Value_view.mentions program then `Value_view
      else
        match Typed.check_program program with
        | Ok _ -> `Unsupported
        | Error default_error -> (
            (* As above: family-classified programs keep their owning
               route's diagnostic; only unclassified combinations are
               named here. *)
            match find_boolean_combinator_span program with
            | Some (span, name)
              when String.equal default_error.Typed.code "KARD-E2001"
                   && Semantic_specialization.classify program = None ->
                refuse
                  { Typed.code = "KARD-E2213";
                    span;
                    message = boolean_combinator_message name }
            | Some _ | None -> refuse default_error)

(** Public classifier. Owned default-schema refusals stay as the legacy
    [Invalid_argument] string; compile paths use {!canonical_route_raw} so
    [compile_located] can keep structured [Typed.Refuse]. *)
let canonical_route (program : Syntax.program) : canonical_route =
  try canonical_route_raw program with
  | Typed.Refuse error ->
      raise (Invalid_argument (Typed.string_of_error error))

(** A [Diagnostic.loc] for a statement's span, for warnings that point into
    the source the caller compiled. *)

type expected_route = [ `Fc01 | `Fc03 | `Fc05 ]



(* FAM-1 RETIREMENT (ADDENDUM 12(3)(7), lane 90 r26): the older routes are
   deleted — narrowing, constr-case, script-argument, vector and canonical
   routes (including [purpose:] headers) never produce an artifact and no
   switch, env var, flag or test hook can re-enable them. KARD-SURFACE-RETIRED
   fires on every retired route at once. *)

(** FAM-1 retirement: the locked module form is the one forward surface.
    Narrowing, constr-case, script-argument, vector and canonical routes
    (including [purpose:] headers) are retired: they never produce an
    artifact. {!retired_surface_error} recognizes each retired shape in the
    old dispatch order and reports the located KARD-SURFACE-RETIRED
    diagnostic naming the forward form with rewrite guidance; a source
    matching no retired shape is not the locked module form either and
    reports the generic guidance. The old splitters stay as recognition
    readers only. *)
let retired_code = "KARD-SURFACE-RETIRED"

let retired_line_span (line : int) : Syntax.span =
  { Syntax.start_pos = { line; column = 1 }; end_pos = { line; column = 1 } }

let locked_forward_guidance =
  "Karda's one forward surface is the locked module form: an imports: \
   header (imports:`PlutusV3 plus the datum module), a policy lambda over \
   checked values ({[tx;datum]}), the purpose combinator for the script's \
   purpose (PlutusV3.spendingValidator / mintingValidator / \
   certifyingValidator / rewardingValidator / votingValidator / \
   proposingValidator, or validator / anyValidator), and a \
   PlutusV3.exportValidator entry. The locked FC01 fixture \
   (test/family/locked_fc01/family_vesting_claim.karda) shows the shape. \
   Rewrite the policy on the locked surface, keeping the accept/reject \
   verdicts; a payment key hash spells 0x followed by 56 hex characters \
   (FAM-2)."

let retired_surface_error (src : string) : Typed.error =
  let generic span =
    { Typed.code = retired_code; span;
      message =
        "this source is not the locked module form. " ^ locked_forward_guidance
    }
  in
  match Narrowing.split src with
  | Error error ->
      { error with Typed.code = retired_code;
        message =
          Printf.sprintf
            "this source opens with the retired narrowing surface, and its \
             header is malformed (%s). %s" error.Typed.message
            locked_forward_guidance }
  | Ok (Some split) ->
      let span = retired_line_span split.Narrowing.first_line in
      if Constr_case.owns split then
        { Typed.code = retired_code; span;
          message =
            "this source uses the retired constr-case surface (the plutus: \
             header with on Claim:/on Mint: legs). " ^ locked_forward_guidance
        }
      else
        { Typed.code = retired_code; span;
          message =
            "this source uses the retired narrowing surface (argument \
             declaration with narrowing lines). " ^ locked_forward_guidance }
  | Ok None -> (
      match Script_argument.split src with
      | Error error ->
          { error with Typed.code = retired_code;
            message =
              Printf.sprintf
                "this source opens with the retired script-argument \
                 surface, and its header is malformed (%s). %s"
                error.Typed.message locked_forward_guidance }
      | Ok (Some split) ->
          { Typed.code = retired_code;
            span = retired_line_span split.Script_argument.first_line;
            message =
              "this source uses the retired script-argument surface (one \
               declared argument with paths from it). " ^ locked_forward_guidance
          }
      | Ok None -> (
          match Syntax.parse src with
          | Ok program -> (
              match Syntax.declared_purpose program with
              | Some (purpose, span) ->
                  let combinator =
                    match purpose with
                    | Cabol_kernel.Script_context.Spending ->
                        "PlutusV3.spendingValidator"
                    | Cabol_kernel.Script_context.Minting ->
                        "PlutusV3.mintingValidator"
                    | Cabol_kernel.Script_context.Rewarding ->
                        "PlutusV3.rewardingValidator"
                    | Cabol_kernel.Script_context.Certifying ->
                        "PlutusV3.certifyingValidator"
                    | Cabol_kernel.Script_context.Voting ->
                        "PlutusV3.votingValidator"
                    | Cabol_kernel.Script_context.Proposing ->
                        "PlutusV3.proposingValidator"
                  in
                  { Typed.code = retired_code; span;
                    message =
                      Printf.sprintf
                        "the purpose: header is retired: purpose comes from \
                         the combinator, not a header line — this policy's \
                         purpose selects %s. %s" combinator
                        locked_forward_guidance }
              | None -> (
                  match program with
                  | [] -> generic (retired_line_span 1)
                  | first :: _ ->
                      { Typed.code = retired_code; span = first.Syntax.span;
                        message =
                          "this source uses the retired canonical array \
                           route (bindings, projections, reductions, \
                           require guards). " ^ locked_forward_guidance }))
          | Error _ -> (
              match
                List.find_opt
                  (fun (vl : vector_line) -> is_vector_candidate_line vl.text)
                  (vector_noncomment_lines_numbered src)
              with
              | Some vl ->
                  { Typed.code = retired_code;
                    span = retired_line_span vl.lineno;
                    message =
                      "this source uses the retired residual-vector route \
                       (datalog-style legs). " ^ locked_forward_guidance }
              | None -> generic (retired_line_span 1))))

(** The legacy [Invalid_argument] rendering of a retired refusal: the same
    code, span and text the located outcome carries. Shared by the raising
    entries ([compile_auto], [compile_without_header], [compile_expected_route])
    so every retired route reports identically. *)
let raise_legacy_refusal ~path (error : Typed.error) =
  (* G2 (class 5, DEBT-DEFECTS-4): the legacy CLI string names the source
     file. The default sentinel is not a real file, so it keeps the
     historical rendering. *)
  let legacy_path =
    if String.equal path public_fc03_default_path then "" else path
  in
  let legacy =
    if String.equal error.Typed.code "KARD-E2000" then
      Syntax.string_of_parse_error ~path:legacy_path
        { Syntax.span = error.Typed.span; message = error.Typed.message }
    else Typed.string_of_error ~path:legacy_path error
  in
  raise (Invalid_argument legacy)

(** Installed-API contract (gate r88): the legacy [Invalid_argument] strings on
    the public routes keep their exact historical rendering with no filename
    prefix. Filenames travel in the structured diagnostics
    ([compile_located]) and the pre-existing [Typed.Refuse] G2 rendering. *)

(** Public headerless compile — unchanged signature. The route is retired:
    every non-locked source refuses with the located KARD-SURFACE-RETIRED
    diagnostic (same code, span and text as before). *)
let compile_without_header_with ?requested_optimization ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization
    ?fc05_specialization ?residual_mode
    ?(params_sidecar : (string * string) option) (src : string) :
    Compile.compile_outcome =
  ignore
    ( requested_optimization,
      name,
      fc01_specialization,
      fc05_specialization,
      residual_mode,
      params_sidecar );
  raise_legacy_refusal ~path (retired_surface_error src)

(** Shared compilation body. Owned parse/check/lowering failures raise
    {!Typed.Refuse} with a structural {!Typed.error}. [compile_auto] rewrites
    that to the legacy [Invalid_argument] string; [compile_located] keeps the
    structure. Migration is handled at the public entry points so
    [compile_auto] can emit [Migration.located ~path] while [compile_located]
    keeps a structured [Migration.error]. *)
let compile_without_header ?name ?path ?fc01_specialization ?fc05_specialization ?residual_mode ?params_sidecar __p1 =
  compile_without_header_with ?name ?path ?fc01_specialization ?fc05_specialization ?residual_mode ?params_sidecar __p1

(** The CLI offers a policy it has already warned about. Library compiles
    scan the source themselves and warn once. *)
let offered_check_policy : Cabol_common.Check_policy.t option ref = ref None

let with_check_policy policy f =
  let saved = !offered_check_policy in
  offered_check_policy := Some policy;
  Fun.protect ~finally:(fun () -> offered_check_policy := saved) f

let other_route_name (src : string) : string =
  match Narrowing.split src with
  | Ok (Some split) when Constr_case.owns split -> "constr"
  | Ok (Some _) -> "narrowing"
  | Ok None | Error _ -> (
      match Script_argument.split src with
      | Ok (Some _) -> "script-argument"
      | Ok None | Error _ -> "canonical")

let refusal_span (policy : Cabol_common.Check_policy.t) : Syntax.span =
  let located =
    List.find_map
      (fun (_, origin) ->
        match origin with
        | Cabol_common.Check_policy.Source { line; column; _ } ->
            (* D4 (lane 36 R3): the stored column is 0-based; karda
               spans are 1-based. *)
            Some (Locked_ast.point_span ~line ~col:(column + 1))
        | Cabol_common.Check_policy.Command_line -> None)
      policy.suppressed
  in
  match located with
  | Some span -> span
  | None -> Locked_ast.point_span ~line:1 ~col:1

let refusal_text ~filename policy message =
  (* D4 (lane 36 R3): a stored directive column is 0-based — print it
     1-based; the no-directive default is already the 1-based 1:1. *)
  match
    List.find_map
      (fun (_, origin) ->
        match origin with
        | Cabol_common.Check_policy.Source directive ->
            Some
              ( directive.file,
                directive.line,
                directive.column + 1 )
        | Cabol_common.Check_policy.Command_line -> None)
      policy.Cabol_common.Check_policy.suppressed
  with
  | Some (file, line, column) ->
      Printf.sprintf "%s:%d:%d: %s: %s" file line column
        Locked_ast.code_check_route message
  | None ->
      Printf.sprintf "%s:1:1: %s: %s" filename
        Locked_ast.code_check_route message

let resolve_check_policy ~filename src cli =
  match Locked_parse.scan_unchecked ~filename src with
  | Error (span, message) ->
      Error
        (Printf.sprintf "KARD-E2801 %s: %s" (Syntax.string_of_span span)
           message)
  | Ok directives ->
      let policy = Cabol_common.Check_policy.merge ~cli ~source:directives in
      let refusal =
        if
          Cabol_common.Check_policy.any_off policy
          && not (Locked_surface.owns src)
        then
          Cabol_common.Check_policy.refusal ~route:(other_route_name src)
            policy
        else None
      in
      Ok (policy, refusal)

let prepare_check_policy ~path src : Cabol_common.Check_policy.t =
  match !offered_check_policy with
  | Some policy -> policy
  | None -> (
      match Locked_parse.scan_unchecked ~filename:path src with
      | Error (span, message) ->
          Locked_ast.refuse Locked_ast.code_parse span message
      | Ok directives ->
          let policy =
            Cabol_common.Check_policy.merge
              ~cli:Cabol_common.Check_policy.empty_cli ~source:directives
          in
          Cabol_common.Check_policy.report policy;
          (match
             if
               Cabol_common.Check_policy.any_off policy
               && not (Locked_surface.owns src)
             then
               Cabol_common.Check_policy.refusal
                 ~route:(other_route_name src) policy
             else None
           with
           | None -> ()
           | Some message ->
               Locked_ast.refuse Locked_ast.code_check_route
                 (refusal_span policy) message);
          policy)

let compile_body ?requested_optimization
    ?(path = public_fc03_default_path) ?output_file (src : string) :
    Compile.compile_outcome =
  let check_policy = prepare_check_policy ~path src in
  (* WO-QR-karda route landing: a source using the locked-surface spellings
     (the q-shaped module form) owns the locked route.  The gate is per-form
     and comment-aware, so every program that parsed before keeps its exact
     route. *)
  if Locked_surface.owns src then
    Locked_surface.compile_with ?requested_optimization ?output_file ~path
      ~check_policy src
  (* FAM-1 retirement (ADDENDUM 12): every non-locked route refuses. *)
  else refuse (retired_surface_error src)

let compile_auto_with ?requested_optimization ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization
    ?fc05_specialization ?residual_mode
    ?(params_sidecar : (string * string) option) (src : string) :
    Compile.compile_outcome =
  (* FAM-1 retirement (ADDENDUM 12): the older-route specializations and
     sidecars are retired — accepted by the installed signature, ignored. *)
  ignore (name, fc01_specialization, fc05_specialization, residual_mode, params_sidecar);
  match Migration.detect src with
  | Some hit -> raise (Invalid_argument (Migration.located ~path hit))
  | None -> (
      try compile_body ?requested_optimization ~path src
      with
      | Typed.Refuse error -> raise_legacy_refusal ~path error
      | Structured_refuse.Controlled error ->
          Structured_refuse.raise_invalid_argument error)

(** Whether the source declares a KRD-29 parameter block. Route-honesty helper
    for the CLI verbs that cannot value parameters ([eval] / [cost] / the
    public compile profile): a parse failure is [false] — the source's own
    error surfaces on its normal route. *)
let compile_auto ?name ?path ?fc01_specialization ?fc05_specialization ?residual_mode ?params_sidecar __p1 =
  compile_auto_with ?name ?path ?fc01_specialization ?fc05_specialization ?residual_mode ?params_sidecar __p1

let source_declares_params (src : string) : bool =
  match Syntax.parse src with
  | Ok program -> Syntax.declared_params program <> None
  | Error _ -> false

(** True only when the migration hit is the empty ASSERT vector itself. *)
let empty_assert_hit (src : string) (hit : Migration.hit) : bool =
  String.equal hit.Migration.token "ASSERT"
  &&
  let lines = String.split_on_char '\n' src in
  List.exists
    (fun (index, line) ->
      let lineno = index + 1 in
      let stripped = strip_line_comment line in
      lineno = hit.Migration.line
      && List.map String.uppercase_ascii (tokenize stripped)
         = [ "ASSERT"; "IN"; "SIGNERS" ]
      &&
      let length = String.length stripped in
      let start = ref 0 in
      while
        !start < length
        && (stripped.[!start] = ' ' || stripped.[!start] = '\t'
           || stripped.[!start] = '\r')
      do
        incr start
      done;
      !start + 1 = hit.Migration.column)
    (List.mapi (fun index line -> index, line) lines)

(** Additive structured entry. It uses the private facades so no controlled
    error is projected through the legacy Invalid_argument API. *)
let compile_located_common ?requested_optimization
    ?(path = public_fc03_default_path) ?output_file (src : string) :
    Compile.compile_outcome =
  try
    (match Migration.detect src with
     | Some hit when empty_assert_hit src hit -> ()
     | Some hit ->
         raise_legacy ~code:Migration.code
           ~span:(sr_span (Migration.error hit).span)
           ~message:(Migration.message hit) ~origin:Diagnostic.Parser
           ~legacy:(Migration.located ~path hit)
     | None -> ());
    (* WO-QR-karda route landing: the locked q-surface route (per-form
       ownership, see [compile_body]). *)
    let check_policy = prepare_check_policy ~path src in
    if Locked_surface.owns src then
      Locked_surface.compile_with ?requested_optimization ?output_file ~path
        ~check_policy src
    else raise_typed ~origin:Diagnostic.Parser (retired_surface_error src)
  with Structured_refuse.Controlled error ->
    Structured_refuse.outcome ~path error

let compile_located_with ?requested_optimization ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization ?fc05_specialization
    ?residual_mode (src : string) : Compile.compile_outcome =
  (* FAM-1 retirement (ADDENDUM 12): the older-route specializations are
     retired — accepted by the installed signature, ignored. *)
  ignore (name, fc01_specialization, fc05_specialization, residual_mode);
  compile_located_common ?requested_optimization ~path src

(** Narrow additive public-profile entry: same structured diagnostics as
    {!compile_located}, with owning Source Map [file] stamped to [output_file].
    M42: both entries are one shared body; only [output_file] differs. *)
let compile_located ?name ?path ?fc01_specialization ?fc05_specialization ?residual_mode __p1 =
  compile_located_with ?name ?path ?fc01_specialization ?fc05_specialization ?residual_mode __p1

let compile_located_for_output_with ?requested_optimization ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization ?fc05_specialization
    ?residual_mode ~output_file (src : string) : Compile.compile_outcome =
  (* FAM-1 retirement (ADDENDUM 12): the older-route specializations are
     retired — accepted by the installed signature, ignored. *)
  ignore (name, fc01_specialization, fc05_specialization, residual_mode);
  compile_located_common ?requested_optimization ~path ~output_file src

(** Thin additive flagship entry (FAM-1 retired): the flagship expected route
    refuses every non-locked source with the located KARD-SURFACE-RETIRED
    diagnostic, like {!compile_auto}. Tabular sources still report the
    migration diagnostic first. *)
let compile_located_for_output ?name ?path ?fc01_specialization ?fc05_specialization ?residual_mode ~output_file __p1 =
  compile_located_for_output_with ?name ?path ?fc01_specialization ?fc05_specialization ?residual_mode ~output_file __p1

let compile_expected_route_with ?requested_optimization ~expected_route
    ?(path = public_fc03_default_path) ?fc01_specialization
    ?fc05_specialization (src : string) : Compile.compile_outcome =
  match Migration.detect src with
  | Some hit -> raise (Invalid_argument (Migration.located ~path hit))
  | None ->
      (* FAM-1 retirement (ADDENDUM 12): the flagship expected route is
         retired — every non-locked source refuses with the located
         KARD-SURFACE-RETIRED diagnostic (same code, span and text). *)
      ignore (requested_optimization, expected_route, fc01_specialization, fc05_specialization);
      raise_legacy_refusal ~path (retired_surface_error src)
let compile_expected_route ~expected_route ?path ?fc01_specialization ?fc05_specialization __p1 =
  compile_expected_route_with ~expected_route ?path ?fc01_specialization ?fc05_specialization __p1

