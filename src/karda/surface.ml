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
    scanner -- the stamp is never selected by comment text. A [karda compile
    --mode …] flag that disagrees with the source's [MODE] line is a located
    refusal; with neither, the stamp is [Residual].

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

let refuse_parse (parse_error : Syntax.parse_error) =
  refuse
    { Typed.code = "KARD-E2000";
      span = parse_error.Syntax.span;
      message = parse_error.message }

(** Exact 56-hex PaymentKeyHash literals → 28 bytes on family-policy
    authorized lists (shared_signer, FC02/FC06 signer legs, N-of-M). Teaching
    labels stay unchanged; near-width hex refuses via {!Hex_literal}. *)
let decode_family_authorized_keys ?authorized_spans authorized =
  List.mapi
    (fun index raw ->
      let span =
        match Option.bind authorized_spans (fun spans -> List.nth_opt spans index)
        with
        | Some span -> span
        | None ->
            { Syntax.start_pos = { line = 1; column = 1 };
              end_pos = { line = 1; column = max 1 (String.length raw) } }
      in
      match Hex_literal.decode_payment_key_hash ~span raw with
      | Ok decoded -> decoded
      | Error error -> refuse error)
    authorized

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

(** Vector-leg compile raises [Structured_refuse.Controlled] so
    [compile_located] keeps a native diagnostic. Family routes that already
    sit under [Typed.Refuse] keep {!decode_family_authorized_keys}. *)
let decode_vector_authorized_keys keys =
  try decode_family_authorized_keys keys with
  | Typed.Refuse error -> raise_typed ~origin:Diagnostic.Lowering error

(** Exact 56-hex paid addresses → 28-byte payment credentials; teaching
    labels such as ["ben"] stay unchanged. Near-width hex is KARD-E2501. *)
let decode_paid_address ?(line = 1) addr =
  let span =
    { Syntax.start_pos = { line; column = 1 };
      end_pos = { line; column = max 1 (String.length addr) } }
  in
  match Hex_literal.decode_payment_key_hash ~span addr with
  | Ok decoded -> decoded
  | Error error -> raise_typed ~origin:Diagnostic.Lowering error

let decode_vector_txid ~line tx_id =
  let span =
    { Syntax.start_pos = { line; column = 1 };
      end_pos = { line; column = max 1 (String.length tx_id) } }
  in
  match Hex_literal.decode_txid ~span tx_id with
  | Ok decoded -> decoded
  | Error error -> raise_typed ~origin:Diagnostic.Lowering error

(** Native [span] for [compile_located]; [legacy_span] drives the historical
    [compile_auto] / [Invalid_argument] text via [Typed.string_of_error]. *)
let raise_typed_with_legacy ~(origin : Diagnostic.origin)
    ~(native_span : Structured_refuse.span)
    ~(legacy_span : Syntax.span) (error : Typed.error) =
  let legacy_error = { error with Typed.span = legacy_span } in
  raise
    (Structured_refuse.Controlled
       (Structured_refuse.make ~code:error.Typed.code ~span:native_span
          ~legacy_span:(sr_span legacy_span) ~message:error.Typed.message
          ~origin
          ~legacy_invalid_argument:(Typed.string_of_error legacy_error) ()))

let raise_legacy ~(code : string) ~(span : Structured_refuse.span)
    ~(message : string) ~(origin : Diagnostic.origin) ~(legacy : string) =
  raise
    (Structured_refuse.Controlled
       (Structured_refuse.make ~code ~span ~message ~origin
          ~legacy_invalid_argument:legacy ()))

(* M56: canonical decoder (empty/odd-length/non-hex all reject) — the
   last family copy still owning its own implementation. *)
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

(** Compile vector residual SC directives via [Residual_sc_pred] compile-only
    API (artifacts stamped [Residual] / CLI [RESIDUAL-SC]). Multi-leg uses
    W9 residual compose (single UPLC). *)
let compile_vector_sc_with ?requested_optimization ?(name = "Karda-vector-sc")
    ?(residual_mode = Backend_artifacts.Residual) (v : vector_sc) :
    Compile.compile_outcome =
  let _ = name in
  match v with
  | Vec_signer pkh ->
      let pkh =
        match
          Hex_literal.decode_payment_key_hash
            ~span:
              { Syntax.start_pos = { line = 1; column = 1 };
                end_pos = { line = 1; column = max 1 (String.length pkh) } }
            pkh
        with
        | Ok decoded -> decoded
        | Error error -> refuse error
      in
      Residual_sc_pred.compile_signer_member_with ?requested_optimization ~residual_mode ~pkh ()
  | Vec_paid (addr, need) ->
      let addr =
        match
          Hex_literal.decode_payment_key_hash
            ~span:
              { Syntax.start_pos = { line = 1; column = 1 };
                end_pos = { line = 1; column = max 1 (String.length addr) } }
            addr
        with
        | Ok decoded -> decoded
        | Error error -> refuse error
      in
      Residual_sc_pred.compile_value_paid_to_ge_with ?requested_optimization ~residual_mode ~addr ~need ()
  | Vec_valid deadline ->
      Residual_sc_pred.compile_validity_lower_ok_with ?requested_optimization ~residual_mode ~deadline ()
  | Vec_signer_count { threshold; authorized } ->
      let authorized = decode_family_authorized_keys authorized in
      Residual_sc_pred.compile_signer_count_ge_with ?requested_optimization ~residual_mode ~authorized
        ~threshold ()

let compile_vector_sc ?name ?residual_mode __p1 =
  compile_vector_sc_with ?name ?residual_mode __p1

module Fragment = Cabol_backend.Residual_sc_fragment
module Enrolled = Cabol_backend.Enrolled_sc_fragment

(** Prefer a real source line from [legs] over message-length spans. *)
let span_from_legs ?(builder_span = None) (legs : vector_sc_legs) :
    Structured_refuse.span =
  match legs.mint_one with
  | Some (line, text) -> Structured_refuse.span_of_line ~line ~text
  | None -> (
      match legs.authority with
      | Some (line, text, _, _) -> Structured_refuse.span_of_line ~line ~text
      | None -> (
          match builder_span with
          | Some s -> s
          | None -> Structured_refuse.eof_span))

(** Compile a fragment with an owning Source Map v3 stamped to [output_file]. *)
let compile_owned_fragment ?requested_optimization ~path ~output_file ~program_name ~purpose
    ~residual_mode ~get ?(payload : bool = false) fragment =
  let locs = get (Fragment.to_source_map_locs ~output_file fragment) in
  (* Lane 63: with [payload] the discharged guard proves the unread
     ScriptInfo payload in its own walk, instead of a separate pre-walk
     ahead of it. The fused gate is unconditional; only routes that
     refuse [--unchecked] outright may pass [true]. *)
  let term = Fragment.term ~payload fragment in
  let program =
    Cps_builder.program ~name:program_name ~params:[ "ctx" ] ~body:term ()
  in
  let config =
    let c = Backend_config.default () in
    { c with language_id = "karda"; language_version = "0.0.0"; pretty = true;
      emit_source_map = true; residual_mode = Some residual_mode }
  in
  let input : Backend_input.t =
    { program; source_files = [ { path; content = None } ];
      field_strategy = No_fields; language_id = "karda";
      language_version = "0.0.0"; purpose; source_map_locs = Some { locs with use_locs = []; use_site_names = [] } }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** Compile the FC04 minting legs into one residual.

    The legs compose through the fragment success continuation, so
    [AUTHORITY] wraps [MINT-ONE] and a program with both proves both. The
    purpose gate comes from the fragment API, so a Spending context cannot
    satisfy either leg. *)
let compile_minting_legs_impl ?requested_optimization ~path ~output_file ~residual_mode
    ?(builder_span = None) (legs : vector_sc_legs) : Compile.compile_outcome =
  let fail message =
    let legacy = "karda vector minting: " ^ message in
    raise_legacy ~code:"KARD-E2400" ~span:(span_from_legs ~builder_span legs)
      ~message:legacy ~origin:Diagnostic.Lowering ~legacy
  in
  let loc line =
    { Cabol_common.Ast.filename = path; line_start = line; line_end = line;
      col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function
    | Ok value -> value
    | Error error -> fail (Fragment.error_message error)
  in
  let scope = get (Fragment.scope "karda-fc04-mint") in
  let success =
    get (Fragment.unit_success ~scope ~site:(site "fc04-accept" 1))
  in
  let with_mint inner =
    match legs.mint_one with
    | None -> inner
    | Some (line, _) ->
        get
          (Enrolled.minting_exactly_one_token ~bounds:Enrolled.bounds ~scope ~context_var:"ctx"
              ~site:(site "fc04-mint-one" line)
             ~reject:"karda: policy must mint exactly one token"
             ~success:inner)
  in
  let with_authority inner =
    match legs.authority with
    | None -> inner
    | Some (line, _, tx_id, index) ->
        let tx_id = decode_vector_txid ~line tx_id in
        get
          (Enrolled.minting_authority_input_spent ~bounds:Enrolled.bounds ~scope ~context_var:"ctx"
             ~tx_id:(Bytes.of_string tx_id) ~index
             ~site:(site "fc04-authority" line)
             ~reject:"karda: authority reference must be spent exactly once"
             ~success:inner)
  in
  let fragment = with_authority (with_mint success) in
  compile_owned_fragment ?requested_optimization ~path ~output_file ~program_name:"karda-fc04-mint"
    ~purpose:(Some Cabol_kernel.Script_context.Minting) ~residual_mode ~get
    fragment

(** Compile the FC02 legs: exact redeemer message, conjoined with the signer
    legs. Spending purpose, so the ScriptInfo gate proves Constr 1. *)
let compile_redeemer_legs_impl ?requested_optimization ~path ~output_file ~residual_mode
    ?(builder_span = None) (legs : vector_sc_legs) : Compile.compile_outcome =
  let fail message =
    let legacy = "karda vector redeemer: " ^ message in
    raise_legacy ~code:"KARD-E2400" ~span:(span_from_legs ~builder_span legs)
      ~message:legacy ~origin:Diagnostic.Lowering ~legacy
  in
  let loc line =
    { Cabol_common.Ast.filename = path; line_start = line; line_end = line;
      col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function
    | Ok value -> value
    | Error error -> fail (Fragment.error_message error)
  in
  if legs.paid <> None || legs.signer_count <> None then
    fail
      "REDEEMER-IS composes with ASSERT ... IN SIGNERS and VALID-LOWER; \
       PAID-TO and SIGNER-COUNT are not yet wired to this route";
  let signers = decode_vector_authorized_keys legs.signers in
  let scope = get (Fragment.scope "karda-fc02-redeemer") in
  let success =
    get (Fragment.unit_success ~scope ~site:(site "fc02-accept" 1))
  in
  let with_valid inner =
    match legs.valid with
    | None -> inner
    | Some deadline ->
        get
          (Fragment.validity_starts_at_or_after ~scope ~context_var:"ctx"
             ~deadline ~site:(site "fc02-validity" 1)
             ~reject:"karda: validity lower bound is before the deadline"
             ~success:inner)
  in
  let with_signers inner =
    List.fold_left
      (fun (acc, index) pkh ->
        ( get
            (Enrolled.signer_present ~bounds:Enrolled.bounds ~scope ~context_var:"ctx"
               ~overflow_site:(site (Printf.sprintf "fc02-signer-overflow-%d" index) (index + 1))
               ~overflow_reject:"tx.signatories length exceeds the enrolled bound"
               ~pkh:(Bytes.of_string pkh)
               ~site:(site (Printf.sprintf "fc02-signer-%d" index) (index + 1))
               ~reject:"karda: required signer is absent" ~success:acc),
          index + 1 ))
      (inner, 0) signers
    |> fst
  in
  let inner = with_signers (with_valid success) in
  let fragment =
    match (legs.redeemer_message, legs.redeemer_sha256) with
    | Some _, Some _ ->
        fail "REDEEMER-IS and REDEEMER-SHA256 cannot be combined"
    | Some message, None ->
        get
          (Fragment.redeemer_message_is ~scope ~context_var:"ctx"
             ~message:(Bytes.of_string message)
             ~site:(site "fc02-redeemer" 1)
             ~reject:"karda: redeemer message does not match" ~success:inner)
    | None, Some hex ->
        let digest =
          match decode_hex hex with
          | Some value -> value
          | None -> fail "REDEEMER-SHA256 digest is not valid hex"
        in
        get
          (Fragment.redeemer_hash_is ~scope ~context_var:"ctx" ~digest
             ~site:(site "fc06-hashlock" 1)
             ~reject:"karda: preimage does not open the hashlock" ~success:inner)
    | None, None -> inner
  in
  compile_owned_fragment ?requested_optimization ~path ~output_file
    ~program_name:"karda-fc02-redeemer"
    ~purpose:(Some Cabol_kernel.Script_context.Spending) ~residual_mode ~get
    fragment

(** Compile sha256' wrapped with a datum-field validity bound.

    Constr 0 index is the first unique [datum.<name>] in [legs.datum_fields]
    ([unlock] is field 0 when it is the only datum field). Bindings sit
    outermost ([with_datum_field]); [redeemer_hash_is] wraps
    [validity_starts_at_or_after_bound] so both enrolled legs stay
    load-bearing. No FC06 catalog names. *)
let compile_sha256_with_datum_validity_impl ?requested_optimization ~path ~output_file ~residual_mode
    ~digest_hex ?(signers = []) (legs : Family_policy.legs) :
    Compile.compile_outcome =
  let fail message =
    let legacy = "karda sha256 datum validity: " ^ message in
    raise_legacy ~code:"KARD-E2400" ~span:Structured_refuse.eof_span
      ~message:legacy ~origin:Diagnostic.Lowering ~legacy
  in
  let loc line =
    { Cabol_common.Ast.filename = path; line_start = line; line_end = line;
      col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function
    | Ok value -> value
    | Error error -> fail (Fragment.error_message error)
  in
  let validity_name =
    match legs.Family_policy.validity_datum_field with
    | Some name -> name
    | None -> fail "missing datum validity field"
  in
  let fields =
    match legs.Family_policy.datum_fields with
    | _ :: _ as named -> named
    | [] -> [ validity_name ]
  in
  let index_of name =
    let rec loop i = function
      | [] ->
          fail (Printf.sprintf "no Constr 0 index for datum.%s" name)
      | field :: rest ->
          if String.equal field name then i else loop (i + 1) rest
    in
    loop 0 fields
  in
  let index = index_of validity_name in
  let digest =
    match decode_hex digest_hex with
    | Some value -> value
    | None -> fail "sha256 digest is not valid hex"
  in
  let scope = get (Fragment.scope "karda-sha256-datum-validity") in
  let success =
    get (Fragment.unit_success ~scope ~site:(site "sha256-datum-accept" 1))
  in
  let with_signers inner =
    List.fold_left
      (fun (acc, signer_index) pkh ->
        ( get
            (Enrolled.signer_present ~bounds:Enrolled.bounds ~scope
               ~context_var:"ctx"
               ~overflow_site:
                 (site
                    (Printf.sprintf "sha256-datum-signer-overflow-%d" signer_index)
                    (signer_index + 1))
               ~overflow_reject:
                 "tx.signatories length exceeds the enrolled bound"
               ~pkh:(Bytes.of_string pkh)
               ~site:
                 (site
                    (Printf.sprintf "sha256-datum-signer-%d" signer_index)
                    (signer_index + 1))
               ~reject:"karda: required signer is absent" ~success:acc),
          signer_index + 1 ))
      (inner, 0) signers
    |> fst
  in
  let fragment =
    get
      (Fragment.with_datum_field ~scope ~context_var:"ctx" ~index
         ~element:Fragment.Datum_int
         ~site:(site ("datum-" ^ validity_name) 1)
         ~reject:(Printf.sprintf "karda: datum %s unreadable" validity_name)
         ~body:(fun deadline_var ->
           let after_validity =
             get
               (Fragment.validity_starts_at_or_after_bound ~scope
                  ~context_var:"ctx" ~deadline_var
                  ~site:(site ("datum-validity-" ^ validity_name) 1)
                  ~reject:
                    (Printf.sprintf
                       "karda: validity lower bound is before the datum %s"
                       validity_name)
                  ~success)
           in
           Fragment.redeemer_hash_is ~scope ~context_var:"ctx" ~digest
             ~site:(site "sha256-digest" 1)
             ~reject:"karda: preimage does not match the digest"
             ~success:(with_signers after_validity)))
  in
  compile_owned_fragment ?requested_optimization ~path ~output_file
    ~program_name:"karda-sha256-datum-validity"
    ~purpose:(Some Cabol_kernel.Script_context.Spending) ~residual_mode ~get
    fragment

(** Compile the FC01 datum-projected deadline leg, conjoined with the signer
    legs. The deadline comes from the Spending datum, not from this source. *)
let compile_datum_deadline_legs_impl ?requested_optimization ~path ~output_file ~residual_mode
    ?(builder_span = None) (legs : vector_sc_legs) : Compile.compile_outcome =
  let fail message =
    let legacy = "karda vector datum deadline: " ^ message in
    raise_legacy ~code:"KARD-E2400" ~span:(span_from_legs ~builder_span legs)
      ~message:legacy ~origin:Diagnostic.Lowering ~legacy
  in
  let loc line =
    { Cabol_common.Ast.filename = path; line_start = line; line_end = line;
      col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function
    | Ok value -> value
    | Error error -> fail (Fragment.error_message error)
  in
  if legs.paid <> None || legs.signer_count <> None then
    fail
      "VALID-LOWER >= DATUM-DEADLINE composes with ASSERT ... IN SIGNERS only; \
       PAID-TO and SIGNER-COUNT are not yet wired to this route";
  let signers = decode_vector_authorized_keys legs.signers in
  let scope = get (Fragment.scope "karda-fc01-datum-deadline") in
  let success = get (Fragment.unit_success ~scope ~site:(site "fc01-accept" 1)) in
  let with_signers inner =
    List.fold_left
      (fun (acc, index) pkh ->
        ( get
            (Enrolled.signer_present ~bounds:Enrolled.bounds ~scope ~context_var:"ctx"
               ~overflow_site:(site (Printf.sprintf "fc01-signer-overflow-%d" index) (index + 1))
               ~overflow_reject:"tx.signatories length exceeds the enrolled bound"
               ~pkh:(Bytes.of_string pkh)
               ~site:(site (Printf.sprintf "fc01-signer-%d" index) (index + 1))
               ~reject:"karda: required signer is absent" ~success:acc),
          index + 1 ))
      (inner, 0) signers
    |> fst
  in
  let fragment =
    get
      (Fragment.validity_lower_at_least_datum_deadline ~scope ~context_var:"ctx"
         ~site:(site "fc01-datum-deadline" 1)
         ~reject:"karda: validity lower bound is before the datum deadline"
         ~success:(with_signers success))
  in
  compile_owned_fragment ?requested_optimization ~path ~output_file
    ~program_name:"karda-fc01-datum-deadline"
    ~purpose:(Some Cabol_kernel.Script_context.Spending) ~residual_mode ~get
    fragment

(** Compile signer ∧ optional validity ∧ optional paid with an owning map. *)
let compile_family_sc_legs_impl ?requested_optimization ~path ~output_file ~residual_mode ~signers
    ?deadline ?paid () : Compile.compile_outcome =
  let fail message =
    let legacy = "karda family sc legs: " ^ message in
    raise_legacy ~code:"KARD-E2400" ~span:Structured_refuse.eof_span
      ~message:legacy ~origin:Diagnostic.Lowering ~legacy
  in
  let loc line =
    { Cabol_common.Ast.filename = path; line_start = line; line_end = line;
      col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function
    | Ok value -> value
    | Error error -> fail (Fragment.error_message error)
  in
  if signers = [] && deadline = None && paid = None then
    fail "empty legs (need signer(s)|validity|paid)";
  let scope = get (Fragment.scope "karda-family-sc-legs") in
  let success =
    get (Fragment.unit_success ~scope ~site:(site "family-sc-accept" 1))
  in
  (* One decoded context per multi-leg conjunction: the baseline called the
     scope/context-var readers once per leg, and each call re-decoded
     ScriptContext on its way to TxInfo. The legs now read the decoded
     signatories, validity range and outputs instead of re-walking
     ScriptContext per read. Order is unchanged — the purpose gate and the
     ScriptContext/TxInfo shape checks run once up front, then signers,
     then validity, then paid, then accept — and every leg's own check stays
     on the path. The shared decode rejects with the outermost leg's message,
     so a malformed context reports exactly what the baseline reported.
     A single context read keeps the baseline's direct per-leg readers: the
     full decode costs more than one direct read (fc01 refund_custodian). *)
  let leg_count =
    List.length signers
    + (match deadline with None -> 0 | Some _ -> 1)
    + (match paid with None -> 0 | Some _ -> 1)
  in
  let shared_reject =
    if signers <> [] then "karda: required signer is absent"
    else
      match deadline with
      | Some _ -> "karda: validity lower bound is before the deadline"
      | None -> "karda: value paid to beneficiary is below the required minimum"
  in
  let projection_site = site "family-sc-projection" 1 in
  let with_paid_shared context inner =
    match paid with
    | None -> inner
    | Some (addr, need) ->
        (* Owning Fragment map path for value-paid-to ≥ need (same builder as
           FC05 claim / family ports). [need] remains [int] on the family-policy
           surface; the Fragment fold still walks arbitrary-precision lovelace.
           56-hex payment credentials decode like SIGNER; teaching labels stay. *)
        let addr = decode_paid_address addr in
        get
          (Enrolled.bounded_value_paid_to_at_least_in_context ~bounds:Enrolled.bounds ~context
             ~beneficiary_credential:(Bytes.of_string addr) ~minimum:need

             ~loop_site:(site "family-sc-paid-loop" 1)
             ~projection_site:(site "family-sc-paid-projection" 1)
             ~filter_site:(site "family-sc-paid-filter" 1)
             ~sum_site:(site "family-sc-paid-sum" 1)
             ~threshold_site:(site "family-sc-paid-threshold" 1)
             ~overflow_site:(site "family-sc-paid-overflow" 1)
             ~reject:
               "karda: value paid to beneficiary is below the required minimum"
             ~overflow_reject:"tx.outputs length exceeds the checked bound"
             ~success:inner)
  in
  let with_valid_shared context inner =
    match deadline with
    | None -> inner
    | Some deadline ->
        get
          (Fragment.validity_starts_at_or_after_in_context ~context
             ~deadline ~site:(site "family-sc-validity" 1)
             ~reject:"karda: validity lower bound is before the deadline"
             ~success:inner)
  in
  let with_signers_shared context inner =
    List.fold_left
      (fun (acc, index) pkh ->
        ( get
            (Enrolled.signer_present_in_context ~bounds:Enrolled.bounds ~context
               ~overflow_site:(site (Printf.sprintf "family-sc-signer-overflow-%d" index) (index + 1))
               ~overflow_reject:"tx.signatories length exceeds the enrolled bound"
               ~pkh:(Bytes.of_string pkh)
               ~site:(site (Printf.sprintf "family-sc-signer-%d" index) (index + 1))
               ~reject:"karda: required signer is absent" ~success:acc ()),
          index + 1 ))
      (inner, 0) signers
    |> fst
  in
  (* Baseline direct per-leg readers, kept byte-identical for the single-leg
     route. Only reached when [leg_count <= 1]; multi-leg conjunctions use
     the shared decoded context below. *)
  let with_paid_direct inner =
    match paid with
    | None -> inner
    | Some (addr, need) ->
        (* Owning Fragment map path for value-paid-to ≥ need (same builder as
           FC05 claim / family ports). [need] remains [int] on the family-policy
           surface; the Fragment fold still walks arbitrary-precision lovelace.
           56-hex payment credentials decode like SIGNER; teaching labels stay. *)
        let addr = decode_paid_address addr in
        get
          (Enrolled.bounded_value_paid_to_at_least ~bounds:Enrolled.bounds ~scope ~context_var:"ctx"
             ~beneficiary_credential:(Bytes.of_string addr) ~minimum:need

             ~loop_site:(site "family-sc-paid-loop" 1)
             ~projection_site:(site "family-sc-paid-projection" 1)
             ~filter_site:(site "family-sc-paid-filter" 1)
             ~sum_site:(site "family-sc-paid-sum" 1)
             ~threshold_site:(site "family-sc-paid-threshold" 1)
             ~overflow_site:(site "family-sc-paid-overflow" 1)
             ~reject:
               "karda: value paid to beneficiary is below the required minimum"
             ~overflow_reject:"tx.outputs length exceeds the checked bound"
             ~success:inner)
  in
  let with_valid_direct inner =
    match deadline with
    | None -> inner
    | Some deadline ->
        get
          (Fragment.validity_starts_at_or_after ~scope ~context_var:"ctx"
             ~deadline ~site:(site "family-sc-validity" 1)
             ~reject:"karda: validity lower bound is before the deadline"
             ~success:inner)
  in
  let with_signers_direct inner =
    List.fold_left
      (fun (acc, index) pkh ->
        ( get
            (Enrolled.signer_present ~bounds:Enrolled.bounds ~scope ~context_var:"ctx"
               ~overflow_site:(site (Printf.sprintf "family-sc-signer-overflow-%d" index) (index + 1))
               ~overflow_reject:"tx.signatories length exceeds the enrolled bound"
               ~pkh:(Bytes.of_string pkh)
               ~site:(site (Printf.sprintf "family-sc-signer-%d" index) (index + 1))
               ~reject:"karda: required signer is absent" ~success:acc),
          index + 1 ))
      (inner, 0) signers
    |> fst
  in
  let fragment =
    if leg_count <= 1 then
      with_signers_direct (with_valid_direct (with_paid_direct success))
    else
      get
        (Fragment.with_decoded_context ~purpose:Fragment.Guard_spending ~scope
           ~context_var:"ctx" ~decoder_use_site:projection_site
           ~stable_projection_site:(Some projection_site) ~reject:shared_reject
           ~body:(fun context ->
             Ok
               (with_signers_shared context
                  (with_valid_shared context (with_paid_shared context success)))))
  in
  compile_owned_fragment ?requested_optimization ~path ~output_file
    ~program_name:"karda-family-sc-legs"
    ~purpose:(Some Cabol_kernel.Script_context.Spending) ~residual_mode ~get
    fragment

(** Genuine N-of-M conjoined with a literal validity lower bound.

    [compile_signer_count_ge] alone would drop the bound. Compose
    [Enrolled.bounded_authorized_signer_count_at_least] with
    [Fragment.validity_starts_at_or_after] so both legs stay load-bearing. *)
let compile_threshold_with_validity_impl ?requested_optimization ~path ~output_file ~residual_mode
    ~signers ~threshold ~deadline () : Compile.compile_outcome =
  let fail message =
    let legacy = "karda family threshold validity: " ^ message in
    raise_legacy ~code:"KARD-E2400" ~span:Structured_refuse.eof_span
      ~message:legacy ~origin:Diagnostic.Lowering ~legacy
  in
  let loc line =
    { Cabol_common.Ast.filename = path; line_start = line; line_end = line;
      col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function
    | Ok value -> value
    | Error error -> fail (Fragment.error_message error)
  in
  let scope = get (Fragment.scope "karda-family-threshold-validity") in
  let success =
    get
      (Fragment.unit_success ~scope ~site:(site "family-threshold-accept" 1))
  in
  let with_valid =
    get
      (Fragment.validity_starts_at_or_after ~scope ~context_var:"ctx" ~deadline
         ~site:(site "family-threshold-validity" 1)
         ~reject:"karda: validity lower bound is before the deadline"
         ~success)
  in
  let fragment =
    get
      (Enrolled.bounded_authorized_signer_count_at_least ~bounds:Enrolled.bounds
         ~scope ~context_var:"ctx"
         ~authorized:(List.map Bytes.of_string signers) ~threshold
         ~loop_site:(site "family-threshold-loop" 1)
         ~membership_site:(site "family-threshold-membership" 1)
         ~sum_site:(site "family-threshold-sum" 1)
         ~threshold_site:(site "family-threshold-enough" 1)
         ~overflow_site:(site "family-threshold-overflow" 1)
         ~reject:"karda: authorized signer count is below the threshold"
         ~overflow_reject:"tx.signatories length exceeds the enrolled bound"
         ~success:with_valid)
  in
  compile_owned_fragment ?requested_optimization ~path ~output_file
    ~program_name:"karda-family-threshold-validity"
    ~purpose:(Some Cabol_kernel.Script_context.Spending) ~residual_mode ~get
    fragment

let guard_of_purpose = function
  | Cabol_kernel.Script_context.Spending -> Fragment.Guard_spending
  | Minting -> Fragment.Guard_minting
  | Rewarding -> Fragment.Guard_rewarding
  | Certifying -> Fragment.Guard_certifying
  | Voting -> Fragment.Guard_voting
  | Proposing -> Fragment.Guard_proposing

(** Compile the enrolled always-accept policy with a genuine Source Map v3.

    Headerless (and [purpose: spending]) still purpose-gates Spending via
    the shared decoded-context residual (FC00 / S-02). GEN-10 remaining
    purposes wrap unit success in [declare_purpose] — matching ScriptInfo
    accepts, every other purpose rejects. [emit_source_map=true] plus
    fragment locs own the map for the public compile profile. *)
let compile_family_always_accept_impl ?requested_optimization
    ?(residual_mode = Backend_artifacts.Residual) ~path ~output_file
    ~(purpose : Cabol_kernel.Script_context.purpose)
    ~(purpose_span : Syntax.span) ~(accept_span : Syntax.span) () :
    Compile.compile_outcome =
  Compile_stage_probe.emit Lower_family;
  let fail message =
    let legacy = "karda family always accept: " ^ message in
    raise_legacy ~code:"KARD-E2400" ~span:(sr_span accept_span) ~message:legacy
      ~origin:Diagnostic.Lowering ~legacy
  in
  let ast_loc (span : Syntax.span) : Cabol_common.Ast.loc =
    { filename = path;
      line_start = span.Syntax.start_pos.line;
      line_end = span.Syntax.end_pos.line;
      col_start = max 0 (span.Syntax.start_pos.column - 1);
      col_end = max 0 (span.Syntax.end_pos.column - 1) }
  in
  let site name span : Fragment.site =
    { Fragment.stable_name = name; loc = ast_loc span }
  in
  let get = function
    | Ok value -> value
    | Error error -> fail (Fragment.error_message error)
  in
  let scope = get (Fragment.scope "karda-fc00-accept") in
  let success =
    get (Fragment.unit_success ~scope ~site:(site "fc00-accept" accept_span))
  in
  let fragment =
    match purpose with
    | Cabol_kernel.Script_context.Spending ->
        get
          (Fragment.with_decoded_context ~purpose:Fragment.Guard_spending ~scope
             ~context_var:"ctx"
             ~decoder_use_site:(site "fc00-purpose" purpose_span)
             ~stable_projection_site:None
             ~reject:"S-02: script purpose is not Spending"
             ~body:(fun _ -> Ok success))
    | _ ->
        get
          (Fragment.declare_purpose ~purpose:(guard_of_purpose purpose) ~scope
             ~context_var:"ctx"
             ~site:(site "family-purpose" purpose_span)
             ~reject:"karda: the script does not run for this purpose"
             ~success)
  in
  let locs =
    get (Fragment.to_source_map_locs ~output_file fragment)
  in
  (* Lane 63: the discharged guard proves the TxInfo envelope (tag 0, 16
     fields) and the ScriptInfo payload shapes in its own walk,
     identically on both branches. The non-spending branch otherwise
     checks neither; the spending decoded-context branch checks no
     payload shapes itself. *)
  let term1 = Fragment.term ~payload:true fragment in
  let program =
    Cps_builder.program ~name:"karda-fc00-accept" ~params:[ "ctx" ]
      ~body:term1 ()
  in
  let config =
    let c = Backend_config.default () in
    { c with language_id = "karda"; language_version = "0.0.0"; pretty = true;
      emit_source_map = true;
      optimization = Cabol_common.Optimization_level.O3;
      residual_mode = Some residual_mode }
  in
  let input : Backend_input.t =
    { program;
      source_files = [ { path; content = None } ];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some purpose;
      source_map_locs = Some { locs with use_locs = []; use_site_names = [] } }
  in
  Compile.compile_from_cps ?requested_optimization config input

let compile_family_always_accept ?requested_optimization ?residual_mode ~path ~output_file ~purpose
    ~purpose_span ~accept_span () =
  try
    compile_family_always_accept_impl ?requested_optimization ?residual_mode ~path ~output_file
      ~purpose ~purpose_span ~accept_span ()
  with Structured_refuse.Controlled error ->
    Structured_refuse.raise_invalid_argument error

(** Compile the datum-bound vesting shape: a signer field (and, when stated,
    a validity field) is read from the Spending datum at run time, so one
    artifact serves every agreement.

    Constr 0 field index is the position of each unique [datum.<name>] in
    [legs.datum_fields] (first unique appearance in the program). Typical
    [datum.beneficiary] then [datum.deadline] stays 0 then 1 by that rule,
    not a compiler table. Composition follows the fragment API's contract:
    bindings outermost in index order, legs innermost (validity, then the
    signer membership). The route carries the S-02 spending purpose gate, so
    a Minting context fails closed. *)
let compile_family_datum_bound_impl ?requested_optimization
    ?(residual_mode = Backend_artifacts.Residual)
    ~path ~output_file (legs : Family_policy.legs) :
    Compile.compile_outcome =
  let fail message =
    let legacy = "karda family datum bound: " ^ message in
    raise_legacy ~code:"KARD-E2400" ~span:Structured_refuse.eof_span
      ~message:legacy ~origin:Diagnostic.Lowering ~legacy
  in
  let loc line =
    { Cabol_common.Ast.filename = path; line_start = line; line_end = line;
      col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  let get = function
    | Ok value -> value
    | Error error -> fail (Fragment.error_message error)
  in
  let scope = get (Fragment.scope "karda-datum-vesting") in
  let success =
    get (Fragment.unit_success ~scope ~site:(site "datum-vesting-accept" 1))
  in
  let signer_name = legs.Family_policy.signer_datum_field in
  let validity_name = legs.Family_policy.validity_datum_field in
  let fields =
    match legs.Family_policy.datum_fields with
    | _ :: _ as named -> named
    | [] ->
        List.filter_map
          (fun x -> x)
          [ signer_name;
            (match validity_name with
             | Some name when signer_name <> Some name -> Some name
             | _ -> None) ]
  in
  let index_of name =
    let rec loop i = function
      | [] ->
          fail
            (Printf.sprintf "no Constr 0 index for datum.%s" name)
      | field :: rest ->
          if String.equal field name then i else loop (i + 1) rest
    in
    loop 0 fields
  in
  let needed =
    let acc =
      match signer_name with
      | Some name -> [ (index_of name, Fragment.Datum_bytes, name) ]
      | None -> []
    in
    match validity_name with
    | Some name ->
        List.sort
          (fun (left, _, _) (right, _, _) -> compare left right)
          ((index_of name, Fragment.Datum_int, name) :: acc)
    | None -> acc
  in
  (* One datum walk and one context decode per path. [with_datum_field]
     re-walked ScriptContext/ScriptInfo/Maybe per field and the signer and
     validity legs each re-decoded ScriptContext/TxInfo, so the vesting paths
     paid one unConstrData per envelope level and one fstPair/sndPair per
     pair value per read. [with_spending_datum_unchecked] runs that walk
     once -- like [with_datum_field] it rejects a [Nothing] datum (once,
     shared, with the first field's reject) and checks no constructor tag
     or arity, so a datum with extra fields still accepts exactly as the
     baseline did (B1, ledger-shape review r1: this array route declares no
     datum type, so no width may be pinned; datum contents are user data).
     The spent TxOutRef / Maybe payload gate below (not the datum walk)
     is what proves the ledger-built ScriptInfo payload. Every stated
     field projects from the one decoded field list. The signer and
     validity legs then read the one [with_decoded_context] instead of
     decoding again. Binder names, sites, rejects, order (envelope, then
     context decode, then legs) and the non-strict validity comparison
     are unchanged. *)
  let envelope_site = site "datum-vesting-envelope" 1 in
  let context_site = site "datum-vesting-context" 1 in
  let envelope_reject =
    match needed with
    | (_, _, name) :: _ -> Printf.sprintf "karda: datum %s unreadable" name
    | [] -> "karda: datum field unreadable"
  in
  (* B1 (ledger-shape review r1): [arity] feeds only the bounds check
     for the projected indices -- one more than the highest projected
     index -- never a pinned width. *)
  let arity =
    List.fold_left (fun acc (index, _, _) -> max acc (index + 1)) 1 needed
  in
  let context_reject =
    match validity_name with
    | Some name ->
        Printf.sprintf "karda: validity lower bound is before the datum %s"
          name
    | None -> (
        match legs.Family_policy.deadline with
        | Some _ -> "karda: validity lower bound is before the deadline"
        | None -> (
            match signer_name with
            | Some name -> Printf.sprintf "karda: the datum %s did not sign" name
            | None -> "karda: datum field unreadable"))
  in
  let rec project_fields datum remaining binders_rev cont =
    match remaining with
    | [] -> cont (List.rev binders_rev)
    | (index, element, name) :: rest ->
        Fragment.with_datum_field_in_decoded ~datum ~index ~element
          ~site:(site ("datum-" ^ name) 1)
          ~reject:(Printf.sprintf "karda: datum %s unreadable" name)
          ~body:(fun var ->
            project_fields datum rest ((name, var) :: binders_rev) cont)
  in
  let legs_in_context context lookup =
    let after_validity =
      match validity_name with
      | Some name ->
          get
            (Fragment.validity_starts_at_or_after_bound_in_context ~context
               ~deadline_var:(lookup name)
               ~site:(site ("datum-vesting-validity-" ^ name) 1)
               ~reject:
                 (Printf.sprintf
                    "karda: validity lower bound is before the datum %s" name)
               ~success)
      | None -> (
          match legs.Family_policy.deadline with
          | None -> success
          | Some deadline ->
              get
                (Fragment.validity_starts_at_or_after_in_context ~context
                   ~deadline
                   ~site:(site "datum-vesting-validity" 1)
                   ~reject:
                     "karda: validity lower bound is before the deadline"
                   ~success))
    in
    (match signer_name with
     | Some name ->
         Enrolled.signer_present_bound_in_context ~bounds:Enrolled.bounds
           ~overflow_site:(site "datum-vesting-signers-overflow" 1)
           ~overflow_reject:
             "tx.signatories length exceeds the enrolled bound"
           ~context ~pkh_var:(lookup name)
           ~site:(site ("datum-vesting-signer-" ^ name) 1)
           ~reject:(Printf.sprintf "karda: the datum %s did not sign" name)
           ~success:after_validity ()
     | None -> Ok after_validity)
  in
  let vesting_legs =
    get
      (Fragment.with_spending_datum_unchecked ~scope ~context_var:"ctx" ~arity
         ~site:envelope_site ~reject:envelope_reject
         ~body:(fun datum ->
           project_fields datum needed [] (fun binders ->
             let lookup name = List.assoc name binders in
             Fragment.with_decoded_context ~purpose:Fragment.Guard_spending
               ~scope ~context_var:"ctx" ~decoder_use_site:context_site
               ~stable_projection_site:None ~reject:context_reject
               ~body:(fun context -> legs_in_context context lookup))))
  in
  let fragment =
    match (signer_name, validity_name, needed) with
    | None, None, [] ->
        (* Public empty-legs compile: still a datum-bytes field-0 residual.
           The envelope walk and the field-0 projection need distinct sites:
           both feed generated/source-map names, which must be unique per
           program (the vesting route already splits them as
           "datum-vesting-envelope" vs "datum-<name>"). *)
        get
          (Fragment.with_spending_datum_unchecked ~scope ~context_var:"ctx"
             ~arity:1 ~site:(site "datum-field-envelope" 1)
             ~reject:"karda: datum field unreadable"
             ~body:(fun datum ->
               Fragment.with_datum_field_in_decoded ~datum ~index:0
                 ~element:Fragment.Datum_bytes ~site:(site "datum-field" 1)
                 ~reject:"karda: datum field unreadable"
                 ~body:(fun pkh ->
                   Fragment.with_decoded_context
                     ~purpose:Fragment.Guard_spending ~scope
                     ~context_var:"ctx" ~decoder_use_site:context_site
                     ~stable_projection_site:None
                     ~reject:"karda: the datum field did not sign"
                     ~body:(fun context ->
                       Enrolled.signer_present_bound_in_context
                         ~bounds:Enrolled.bounds
                         ~overflow_site:
                           (site "datum-vesting-signers-overflow" 1)
                         ~overflow_reject:
                           "tx.signatories length exceeds the enrolled bound"
                         ~context ~pkh_var:pkh
                         ~site:(site "datum-vesting-signer" 1)
                         ~reject:"karda: the datum field did not sign"
                         ~success ()))))
    | _ -> vesting_legs
  in
  (* Lane 63: the legs may leave the ScriptInfo payload unread, so the
     discharged guard proves the Spending payload shape (spent TxOutRef
     subtree and Maybe envelope) in its own walk. The array vesting
     route refuses [--unchecked] outright, so the unconditional fused
     gate matches the route contract. Datum contents inside Just stay
     readers' business. *)
  compile_owned_fragment ?requested_optimization ~path ~output_file
    ~program_name:"karda-datum-vesting"
    ~purpose:(Some Cabol_kernel.Script_context.Spending) ~residual_mode ~get
    ~payload:true
    fragment

let compile_minting_legs_with ?requested_optimization ~path ~residual_mode legs =
  try
    compile_minting_legs_impl ?requested_optimization ~path ~output_file:(path ^ ".uplc") ~residual_mode
      legs
  with Structured_refuse.Controlled error ->
    Structured_refuse.raise_invalid_argument error

let compile_minting_legs ~path ~residual_mode __p1 =
  compile_minting_legs_with ~path ~residual_mode __p1

let compile_redeemer_legs_with ?requested_optimization ~path ~residual_mode legs =
  try
    compile_redeemer_legs_impl ?requested_optimization ~path ~output_file:(path ^ ".uplc") ~residual_mode
      legs
  with Structured_refuse.Controlled error ->
    Structured_refuse.raise_invalid_argument error

let compile_redeemer_legs ~path ~residual_mode __p1 =
  compile_redeemer_legs_with ~path ~residual_mode __p1

let compile_datum_deadline_legs_with ?requested_optimization ~path ~residual_mode legs =
  try
    compile_datum_deadline_legs_impl ?requested_optimization ~path ~output_file:(path ^ ".uplc")
      ~residual_mode legs
  with Structured_refuse.Controlled error ->
    Structured_refuse.raise_invalid_argument error

let compile_datum_deadline_legs ~path ~residual_mode __p1 =
  compile_datum_deadline_legs_with ~path ~residual_mode __p1

let compile_family_datum_bound_with ?requested_optimization ?residual_mode ~path legs =
  try
    compile_family_datum_bound_impl ?requested_optimization ?residual_mode ~path
      ~output_file:(path ^ ".uplc") legs
  with Structured_refuse.Controlled error ->
    Structured_refuse.raise_invalid_argument error

(** Compile the FC05 two-arm redeemer-action dispatch.

    The claim arm is the frozen literal policy — every authorized key signs,
    the validity lower bound holds, the paid fold reaches its minimum — and it
    is selected by the redeemer tag the teaching ABI gives "CLAIM" (1). The
    cancel arm is its signer threshold alone, selected by "CANCEL" (2). Any
    other redeemer tag, or a redeemer that is not an integer, rejects at the
    dispatch: that is the unknown-action refusal, and it is executable rather
    than stated. The legs are the source's own literals read by
    {!Family_policy.recognise}; nothing is baked that the source does not say.

    Composition mirrors the FC05 flagship: the context decodes once, the paid
    fold wraps the signer legs, validity runs innermost, and the two finished
    branches hand off to [dispatch_redeemer_int_in_context] under the shared
    S-02 Spending gate. *)
let compile_family_datum_bound ?residual_mode ~path __p1 =
  compile_family_datum_bound_with ?residual_mode ~path __p1

let compile_family_fc05_dispatch ?requested_optimization ?(residual_mode = Backend_artifacts.Residual)
    ~path ~output_file ~message ?claim_tag_literal_span ?cancel_tag_literal_span
    (claim : Family_policy.action_branch) (cancel : Family_policy.action_branch)
    : Compile.compile_outcome =
  let fail what =
    let legacy = "karda family FC05 dispatch: " ^ what in
    raise_legacy ~code:"KARD-E2400"
      ~span:(sr_span claim.Family_policy.tag_span)
      ~message:legacy ~origin:Diagnostic.Lowering ~legacy
  in
  let get = function
    | Ok value -> value
    | Error error -> fail (Fragment.error_message error)
  in
  (* The selectors must state the canonical association: the teaching ABI
     fixes CLAIM=1 and CANCEL=2, so any other literal would compile to a tag
     the artifact never compares against a name the source never enrolled.
     Refused at the selector's own span, which [recognise] carried for
     exactly this. *)
  let canonical_tag expected (branch : Family_policy.action_branch)
      native_tag_span =
    if String.equal branch.Family_policy.tag expected then ()
    else
      let message =
        Printf.sprintf
          "the FC05 action dispatch selects its first arm with \"CLAIM\" \
           and its second with \"CANCEL\"; this selector states %S"
          branch.Family_policy.tag
      in
      let error : Typed.error =
        { code = "KARD-E2217"; span = branch.Family_policy.tag_span; message }
      in
      (match native_tag_span with
       | Some native ->
           raise_typed_with_legacy ~origin:Diagnostic.Lowering
             ~native_span:(sr_span native)
             ~legacy_span:branch.Family_policy.tag_span error
       | None -> raise_typed ~origin:Diagnostic.Lowering error)
  in
  canonical_tag "CLAIM" claim claim_tag_literal_span;
  canonical_tag "CANCEL" cancel cancel_tag_literal_span;
  let span_loc (span : Syntax.span) =
    { Cabol_common.Ast.filename = path;
      line_start = span.Syntax.start_pos.Syntax.line;
      line_end = span.Syntax.end_pos.Syntax.line;
      col_start = span.Syntax.start_pos.Syntax.column - 1;
      col_end = span.Syntax.end_pos.Syntax.column - 1 }
  in
  let fuse left right =
    let earlier = left.Family_policy.tag_span in
    let later = right.Family_policy.tag_span in
    let position (a : Syntax.position) (b : Syntax.position) pick =
      if pick (a.line, a.column) (b.line, b.column) then a else b
    in
    { Syntax.start_pos =
        position earlier.Syntax.start_pos later.Syntax.start_pos (fun a b -> a <= b);
      end_pos =
        position earlier.Syntax.end_pos later.Syntax.end_pos (fun a b -> a >= b) }
  in
  let site name span : Fragment.site =
    { Fragment.stable_name = name; loc = span_loc span }
  in
  let line_site name : Fragment.site =
    { Fragment.stable_name = name;
      loc = { Cabol_common.Ast.filename = path; line_start = 1; line_end = 1;
              col_start = 0; col_end = 0 } }
  in
  let claim_action_site =
    site "claim-action-branch" claim.Family_policy.tag_span
  in
  let cancel_action_site =
    site "cancel-action-branch" cancel.Family_policy.tag_span
  in
  let dispatch_span = fuse claim cancel in
  let dispatch_site = site "dispatch" dispatch_span in
  (* The decoded-context route retains a stable projection site for the
     in-context legs; the dispatcher requires one to exist. It must be its
     own name: the dispatch site is already "dispatch", and two generated
     names cannot collide in one artifact. *)
  let redeemer_projection_site = site "redeemer-projection" dispatch_span in
  let scope = get (Fragment.scope "karda-fc05-dispatch") in
  (* Both branches are peers in one artifact, so every generated name must be
     distinct across them: the signer legs are namespaced per branch or the
     fragment builder refuses the duplicate. *)
  let signer_legs context prefix inner keys =
    List.fold_left
      (fun (acc, index) key ->
        ( get
            (Enrolled.signer_present_in_context ~bounds:Enrolled.bounds ~context
               ~pkh:(Bytes.of_string key)
               ~site:(line_site (Printf.sprintf "%s-signer-%d" prefix index))
               ~reject:message ~success:acc ()),
          index + 1 ))
      (inner, 0) keys
    |> fst
  in
  let fragment =
    get
      (Fragment.with_decoded_context ~purpose:Fragment.Guard_spending ~scope
         ~context_var:"ctx" ~decoder_use_site:redeemer_projection_site
         ~stable_projection_site:(Some redeemer_projection_site) ~reject:message
         ~body:(fun context ->
           let claim_finish =
             get (Fragment.unit_success ~scope ~site:(line_site "claim-finish"))
           in
           let validity =
             match claim.Family_policy.deadline with
             | None -> claim_finish
             | Some deadline ->
                 get
                   (Fragment.validity_starts_at_or_after_in_context ~context
                      ~deadline ~site:(line_site "fc05-validity") ~reject:message
                      ~success:claim_finish)
           in
           let after_signers =
             signer_legs context "fc05-claim" validity
               (decode_family_authorized_keys claim.Family_policy.authorized)
           in
           let claim_branch =
             match claim.Family_policy.paid with
             | None -> after_signers
             | Some (addr, need) ->
                 let addr = decode_paid_address addr in
                 get
                   (Enrolled.bounded_value_paid_to_at_least_in_context ~bounds:Enrolled.bounds ~context

                      ~beneficiary_credential:(Bytes.of_string addr) ~minimum:need
                      ~loop_site:(line_site "fc05-output-loop")
                      ~projection_site:(line_site "fc05-output-projection")
                      ~filter_site:(line_site "fc05-output-filter")
                      ~sum_site:(line_site "fc05-paid-sum")
                      ~threshold_site:(line_site "fc05-paid-enough")
                      ~overflow_site:(line_site "fc05-output-overflow")
                      ~reject:message
                      ~overflow_reject:"tx.outputs length exceeds the checked bound"
                      ~success:after_signers)
           in
           let cancel_finish =
             get (Fragment.unit_success ~scope ~site:(line_site "cancel-finish"))
           in
           let cancel_branch =
             signer_legs context "fc05-cancel" cancel_finish
               (decode_family_authorized_keys cancel.Family_policy.authorized)
           in
           Fragment.dispatch_redeemer_int_in_context ~context ~first_tag:1
             ~first_branch_site:claim_action_site ~first_branch:claim_branch
             ~second_tag:2 ~second_branch_site:cancel_action_site
             ~second_branch:cancel_branch ~dispatch_site:dispatch_site
             ~reject:message))
  in
  compile_owned_fragment ?requested_optimization ~path ~output_file
    ~program_name:"karda-fc05-dispatch"
    ~purpose:(Some Cabol_kernel.Script_context.Spending) ~residual_mode ~get
    fragment

(** The [require] message of a family program, for reject strings that name
    the policy the source stated. *)
let family_require_message (program : Syntax.program) =
  let rec loop = function
    | [] -> "vault action unauthorized"
    | statement :: rest -> (
        match statement.Syntax.node with
        | Syntax.Require { message; _ } -> message.Syntax.node
        | _ -> loop rest)
  in
  loop program

let compile_vector_sc_legs_impl ?requested_optimization ?(name = "Karda-vector-sc")
    ?(residual_mode = Backend_artifacts.Residual)
    ?(path = "karda-surface.karda") ?(builder_span = None)
    (legs : vector_sc_legs) : Compile.compile_outcome =
  let _ = name in
  let output_file = path ^ ".uplc" in
  if legs.mint_one <> None || legs.authority <> None then
    compile_minting_legs_impl ?requested_optimization ~path ~output_file ~residual_mode ~builder_span
      legs
  else if legs.redeemer_message <> None || legs.redeemer_sha256 <> None then
    compile_redeemer_legs_impl ?requested_optimization ~path ~output_file ~residual_mode ~builder_span
      legs
  else if legs.valid_from_datum then
    compile_datum_deadline_legs_impl ?requested_optimization ~path ~output_file ~residual_mode
      ~builder_span legs
  else
  if legs.vacuous then
    if legs.signers <> [] || legs.valid <> None || legs.paid <> None
       || legs.signer_count <> None
    then
      let legacy =
        "karda vector `&/ ()`: the empty reduction constrains nothing and \
         cannot be combined with a guard leg"
      in
      raise_legacy ~code:"KARD-E2400" ~span:Structured_refuse.eof_span
        ~message:legacy ~origin:Diagnostic.Lowering ~legacy
    else Residual_sc_pred.compile_accept_all_with ?requested_optimization ~residual_mode ()
  else
  match legs.signer_count with
  | Some (threshold, authorized) ->
      if legs.signers <> [] || legs.valid <> None || legs.paid <> None then
        let legacy =
          "karda vector SIGNER-COUNT: cannot mix signer-count with SIGNER, \
           ASSERT ... IN SIGNERS, VALID-LOWER, or PAID-TO"
        in
        raise_legacy ~code:"KARD-E2400" ~span:Structured_refuse.eof_span
          ~message:legacy ~origin:Diagnostic.Lowering ~legacy
      else
        Residual_sc_pred.compile_signer_count_ge_with ?requested_optimization ~residual_mode
          ~authorized:(decode_vector_authorized_keys authorized) ~threshold ()
  | None ->
      Residual_sc_pred.compile_residual_sc_legs_with ?requested_optimization ~residual_mode
        ~signers:(decode_vector_authorized_keys legs.signers)
        ?deadline:legs.valid
        ?paid:
          (Option.map
             (fun (addr, need) -> (decode_paid_address addr, need))
             legs.paid)
        ()

let compile_vector_sc_legs_with ?requested_optimization ?name ?residual_mode ?path legs =
  try compile_vector_sc_legs_impl ?requested_optimization ?name ?residual_mode ?path legs with
  | Structured_refuse.Controlled error ->
      Structured_refuse.raise_invalid_argument error

let compile_vector_sc_legs ?name ?residual_mode ?path __p1 =
  compile_vector_sc_legs_with ?name ?residual_mode ?path __p1

let public_fc03_guard_id = "karda-public-fc03"
let public_fc03_default_path = "karda-surface.karda"
let public_fc01_guard_id = "karda-public-fc01"
let public_fc05_output_guard_id = "karda-public-fc05-outputs"
let public_fc05_signer_guard_id = "karda-public-fc05-signers"

type canonical_route =
  [ `Fc01 | `Fc03 | `Fc05 | `Array_live | `Value_view | `Unsupported ]

(** Bridge private [Family_policy_impl.legs] onto the sealed public
    [Family_policy.legs] (same pattern as [narrowing_split_of_impl]). *)
let family_policy_action_branch_of_impl (branch : Family_policy_impl.action_branch)
    : Family_policy.action_branch =
  {
    Family_policy.tag = branch.Family_policy_impl.tag;
    tag_span = branch.Family_policy_impl.tag_span;
    authorized = branch.Family_policy_impl.authorized;
    threshold = branch.Family_policy_impl.threshold;
    deadline = branch.Family_policy_impl.deadline;
    paid = branch.Family_policy_impl.paid;
  }

let family_policy_legs_of_impl (legs : Family_policy_impl.legs) :
    Family_policy.legs =
  {
    Family_policy.authorized = legs.Family_policy_impl.authorized;
    threshold = legs.Family_policy_impl.threshold;
    deadline = legs.Family_policy_impl.deadline;
    signer_datum_field = legs.Family_policy_impl.signer_datum_field;
    validity_datum_field = legs.Family_policy_impl.validity_datum_field;
    datum_fields = legs.Family_policy_impl.datum_fields;
    message = legs.Family_policy_impl.message;
    sha256 = legs.Family_policy_impl.sha256;
    authority = legs.Family_policy_impl.authority;
    mints_one = legs.Family_policy_impl.mints_one;
    paid = legs.Family_policy_impl.paid;
    always = legs.Family_policy_impl.always;
    dispatch =
      Option.map
        (fun (claim, cancel) ->
          ( family_policy_action_branch_of_impl claim,
            family_policy_action_branch_of_impl cancel ))
        legs.Family_policy_impl.dispatch;
  }

(** Private selected-leg locator: typed check + one semantic recogniser in
    [Family_policy_impl]. Spans name the conjuncts that recogniser selected. *)
type family_policy_located = {
  legs : Family_policy.legs;
  signer_threshold_span : Syntax.span option;
  authorized_spans : Syntax.span list option;
  validity_span : Syntax.span option;
  sha256_span : Syntax.span option;
  claim_tag_literal_span : Syntax.span option;
  cancel_tag_literal_span : Syntax.span option;
}

let family_policy_recognition_of (program : Syntax.program) :
    family_policy_located option =
  match
    Typed.family_policy_schema ~guard_id:"karda-family-policy"
      ~source:"tx.signatories length"
  () with
  | Error _ -> None
  | Ok schema -> (
      match Typed.check_program ~schema program with
      | Error _ -> None
      | Ok _ -> (
          match Family_policy_impl.recognise_located program with
          | None -> None
          | Some r ->
              Some
                {
                  legs = family_policy_legs_of_impl r.Family_policy_impl.legs;
                  signer_threshold_span =
                    r.Family_policy_impl.signer_threshold_span;
                  authorized_spans = r.Family_policy_impl.authorized_spans;
                  validity_span = r.Family_policy_impl.validity_span;
                  sha256_span = r.Family_policy_impl.sha256_span;
                  claim_tag_literal_span =
                    r.Family_policy_impl.claim_tag_literal_span;
                  cancel_tag_literal_span =
                    r.Family_policy_impl.cancel_tag_literal_span;
                }))

let family_policy_of (program : Syntax.program) : Family_policy.legs option =
  Option.map (fun (r : family_policy_located) -> r.legs)
    (family_policy_recognition_of program)

(** GEN-10: a declared [purpose:] must match the legs being lowered.
    Always-accept uses the declared purpose instead of this check. *)
let refuse_declared_purpose_mismatch
    ~(inferred : Cabol_kernel.Script_context.purpose) program =
  match Syntax.declared_purpose program with
  | None -> ()
  | Some (declared, _)
    when Cabol_kernel.Script_context.purpose_equal declared inferred -> ()
  | Some (declared, span) ->
      let message =
        Printf.sprintf
          "declared purpose `%s` cannot lower %s legs; refusing rather than \
           dropping a purpose or a leg"
          (Syntax.source_purpose_name declared)
          (Syntax.source_purpose_name inferred)
      in
      refuse { Typed.code = "KARD-E2216"; span; message }

let selected_leg_span (span : Syntax.span option) : Structured_refuse.span =
  match span with
  | Some s -> sr_span s
  | None -> Structured_refuse.eof_span

let refuse_family_signer_count_args ~span ~authorized_spans ~authorized
    ~threshold =
  let fail ?at message =
    let use =
      match at with
      | Some source_span -> sr_span source_span
      | None -> selected_leg_span span
    in
    raise_legacy ~code:"KARD-E2218" ~span:use ~message
      ~origin:Diagnostic.Lowering ~legacy:message
  in
  if threshold <= 0 then
    fail
      (Printf.sprintf
         "signer count threshold must be greater than 0 (got %d)" threshold);
  if authorized = [] then fail "authorized signer list must not be empty";
  List.iteri
    (fun index signer ->
      if String.trim signer = "" then
        let at = Option.bind authorized_spans (fun spans -> List.nth_opt spans index) in
        fail ?at
          (Printf.sprintf
             "authorized signer at index %d must not be empty or whitespace-only"
             index))
    authorized;
  let rec check_duplicates seen index = function
    | [] -> ()
    | signer :: rest ->
        if List.mem signer seen then
          let at =
            Option.bind authorized_spans (fun spans -> List.nth_opt spans index)
          in
          fail ?at
            (Printf.sprintf
               "authorized signer at index %d duplicates an earlier signer: %S"
               index signer)
        else check_duplicates (signer :: seen) (index + 1) rest
  in
  check_duplicates [] 0 authorized;
  let count = List.length authorized in
  if threshold > count then
    fail
      (Printf.sprintf
         "signer count threshold %d exceeds number of authorized signers M=%d"
         threshold count)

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

(** M37: the located route carries the result of its one Array semantic pass
    from classification into compilation as an explicit value — there is no
    process-global staged carrier left to leak across compiles. *)
let array_route_staged ~path ~source (program : Syntax.program) :
    [ `Array_live_staged of Array_live_impl.staged_result | `Not_mine ] =
  if program_mentions_minting_array program then
    `Array_live_staged
      (Array_live_impl.lower_program_staged ~path ~source
         ~guard_id:"karda-array-live" program)
  else
    match Array_live_impl.classify_program_staged program with
    | Ok classified ->
        `Array_live_staged
          (Ok
             (Array_live_impl.plan_of_classify ~path ~source
                ~guard_id:"karda-array-live" classified))
    | Error _ -> `Not_mine

type canonical_route_located =
  [ canonical_route
  | `Array_live_staged of Array_live_impl.staged_result ]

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

let canonical_route_unguarded ?(path = "") ?(source = "")
    (program : Syntax.program) : canonical_route_located =
  (* KRD-29 ownership law: a parameter block lowers ONLY through the
     parameter-aware route. Without this, a params program shaped like a
     flagship/family/minting program could be owned by a route that cannot
     carry the declaration and would compile with the parameters silently
     dropped — the FL-W2 "silently ignored" defect class. *)
  if Syntax.declared_params program <> None then `Value_view
  else
  match Semantic_specialization.classify program with
  | Some Semantic_specialization.Fc01 -> `Fc01
  | Some Semantic_specialization.Fc03 -> `Fc03
  | Some Semantic_specialization.Fc05 -> `Fc05
  | None -> (
      match array_route_staged ~path ~source program with
      | `Array_live_staged staged -> `Array_live_staged staged
      | `Not_mine -> (
          (* WO-VK: the checked value-view route owns the tx[...] idiom
             (by mention, so malformed views reach the view diagnostics). *)
          if Value_view.mentions program then `Value_view
          else
            match Typed.check_program program with
            | Ok _ -> `Unsupported
            | Error default_error -> (
                (* A family-classified program misses on configuration or
                   ownership (a missing specialization, a dispatch mismatch),
                   never on its `&`/`|` alone: keep the owning route's
                   diagnostic for those. Only an unclassified program's
                   combination genuinely has no owner. *)
                match find_boolean_combinator_span program with
                | Some (span, name)
                  when String.equal default_error.Typed.code "KARD-E2001"
                       && Semantic_specialization.classify program = None ->
                    raise_typed ~origin:Diagnostic.Lowering
                      { Typed.code = "KARD-E2213";
                        span;
                        message = boolean_combinator_message name }
                | Some _ | None -> raise_typed default_error)))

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

type route_control = Auto | Expected of expected_route

(** Shared headerless compilation. [route_control] is the internal prepared-route
    control used by {!compile_expected_route}: parse once, then force the matching
    {!compile_owned_fc01} / FC03 / {!compile_owned_fc05} path. Only [Expected]
    suppresses vector fallback. Not part of the public {!compile_without_header}
    signature. *)
(* M42: the three vector-leg MODE-conflict call sites share one span and
   one message so a conflict reports identically at every public entry. *)
let mode_conflict_span line =
  { Syntax.start_pos = { line; column = 1 }; end_pos = { line; column = 1 } }

let mode_conflict_message ~declared ~line ~requested =
  Printf.sprintf
    "the source declares MODE %s (line %d) but the caller requested mode %s; remove one of them"
    (Backend_artifacts.string_of_residual_mode declared) line
    (Backend_artifacts.string_of_residual_mode requested)

let resolve_vector_mode ~refuse ?residual_mode
    (declared : (Backend_artifacts.residual_mode * int) option) :
    Backend_artifacts.residual_mode =
  match (residual_mode, declared) with
  | (None, None) -> Backend_artifacts.Residual
  | (Some mode, None) -> mode
  | (None, Some (mode, _)) -> mode
  | (Some mode, Some (declared_mode, _)) when mode = declared_mode -> mode
  | (Some mode, Some (declared_mode, line)) ->
      refuse
        { Typed.code = "KARD-E2470";
          span = mode_conflict_span line;
          message = mode_conflict_message ~declared:declared_mode ~line ~requested:mode }

(* FAM-1 PARITY GATE (lane 90 r6): the retirement below is armed only
   when the locked forward surface expresses every older-route capability.
   Keep [false] until then; flipping it re-arms KARD-SURFACE-RETIRED on
   every route at once. While [false], older routes compile exactly as on
   main.
   This stays a process-global [ref] (rather than a constant or a per-call
   flag) so the parity flip is exactly one line — the default below — with
   no call-site or signature churn. Only the controller's parity commit
   flips the default; no test or installed client may set it at runtime
   (flipping it per-process would change what every other caller in the
   process compiles). At re-arm, prefer an immutable constant if the flip
   lands together with signature changes anyway. Tests pin both states
   against this one switch: with the default [false] they assert the
   older-route BASE behaviour; with the default flipped to [true] locally
   they assert the KARD-SURFACE-RETIRED diagnostic. *)
let retirement_enabled = ref false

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

(** Installed-API contract (gate r88): the legacy [Invalid_argument] strings on
    the public routes keep their exact historical rendering with no filename
    prefix. Filenames travel in the structured diagnostics
    ([compile_located]) and the pre-existing [Typed.Refuse] G2 rendering. *)

let compile_without_header_impl ?requested_optimization ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization
    ?fc05_specialization ?residual_mode ?(route_control = Auto)
    ?(located_diagnostics = false) ?output_file
    ?(params_sidecar : (string * string) option) ?program (src : string) :
    Compile.compile_outcome =
  (if !retirement_enabled then (
    (* FAM-1 retirement: the headerless canonical/vector routes are retired
       — they never produce an artifact. (Locked sources never reach this
       entry: both internal callers gate on ownership first.) *)
    ignore
      ( requested_optimization,
        name,
        path,
        fc01_specialization,
        fc05_specialization,
        residual_mode,
        route_control,
        located_diagnostics,
        output_file,
        params_sidecar,
        program );
    if located_diagnostics then
      raise_typed ~origin:Diagnostic.Parser (retired_surface_error src)
    else refuse (retired_surface_error src))
  else ());
  let output_file = Option.value output_file ~default:(path ^ ".uplc") in
  let core_spec_fc01 (specialization : Fc01_live.specialization) :
      Fc01_live_core.specialization =
    { beneficiary = specialization.Fc01_live.beneficiary;
      minimum = specialization.Fc01_live.minimum;
      deadline = specialization.Fc01_live.deadline }
  in
  let core_spec_fc05 (specialization : Fc05_live.specialization) :
      Fc05_live_core.specialization =
    { beneficiary = specialization.Fc05_live.beneficiary;
      custodian = specialization.Fc05_live.custodian;
      minimum = specialization.Fc05_live.minimum;
      deadline = specialization.Fc05_live.deadline }
  in
  let route_miss ~(first_statement : Syntax.statement Syntax.located)
      ~(program : Syntax.program) =
    match route_control with
    | Expected route ->
        let label =
          match route with
          | `Fc01 -> "FC01"
          | `Fc03 -> "FC03"
          | `Fc05 -> "FC05"
        in
        { Typed.code = "KARD-E2400";
          span = first_statement.Syntax.span;
          message =
            Printf.sprintf "checked program is not the canonical %s plan" label
        }
    | Auto ->
        (* G2 (class 5, M36 pattern): the blanket "not yet supported" is
           unactionable. Name the distinguishable shapes: a program with no
           require guard, and a guard-leg conjunction/disjunction no route
           owns. Anything else keeps the generic text. *)
        let has_require =
          List.exists
            (fun (statement : Syntax.statement Syntax.located) ->
              match statement.Syntax.node with
              | Syntax.Require _ | Syntax.Require_always_accept _ -> true
              | Syntax.Purpose _ | Syntax.Params _ | Syntax.Binding _ -> false)
            program
        in
        if not has_require then
          { Typed.code = "KARD-E2213";
            span = first_statement.Syntax.span;
            message =
              "no require guard: the policy states bindings but no condition \
               to enforce; end the policy with require[\"msg\"; cond] and 1b \
               (KRD-07)"
          }
        else
          (match find_boolean_combinator_span program with
           | Some (span, name)
             when Semantic_specialization.classify program = None ->
               { Typed.code = "KARD-E2213";
                 span;
                 message = boolean_combinator_message name }
           | Some _ | None ->
               { Typed.code = "KARD-E2213";
                 span = first_statement.Syntax.span;
                 message =
                   "canonical lowering through Surface.compile_auto is not yet \
                    supported"
               })
  in
  (* After exact checked recognition succeeds, lower/compile failure is final.
     Pass the original checked program into lower_checked: those cores save the
     argument as source_checked before normalizing internally. normalize_checked
     is recognition proof only — never feed its result as source_checked. *)
  let finish_owned_fc01 ~program specialization checked =
    let core_spec = core_spec_fc01 specialization in
    match
      Fc01_live_core.lower_checked ~path ~guard_id:public_fc01_guard_id
        ~specialization:core_spec ~source:src program checked
    with
    | Error error -> refuse error
    | Ok plan ->
        (match Fc01_live_core.compile_with ?requested_optimization ~output_file plan with
         | Error error -> refuse error
         | Ok compiled ->
             ({ artifacts = Some (Fc01_live_core.artifact compiled);
                diagnostics = [] } : Compile.compile_outcome))
  in
  let finish_owned_fc05 ~program specialization checked =
    let core_spec = core_spec_fc05 specialization in
    match
      Fc05_live_core.lower_checked ~path
        ~output_guard_id:public_fc05_output_guard_id
        ~signer_guard_id:public_fc05_signer_guard_id
        ~specialization:core_spec ~source:src program checked
    with
    | Error error -> refuse error
    | Ok plan ->
        (match Fc05_live_core.compile_with ?requested_optimization ~output_file plan with
         | Error error -> refuse error
         | Ok compiled ->
             ({ artifacts = Some (Fc05_live_core.artifact compiled);
                diagnostics = [] } : Compile.compile_outcome))
  in
  let finish_owned_fc03 ~program checked =
    match
      (* No author maximum: the signatory walk reads the whole list.
         Limit removal, 2026-10-14. *)
      Fc03_live_core.lower_checked ~path ~guard_id:public_fc03_guard_id
        ~source:src program checked
    with
    | Error error -> refuse error
    | Ok plan ->
        (match Fc03_live_core.compile_with ?requested_optimization ~output_file plan with
         | Error error -> refuse error
         | Ok compiled ->
             ({ artifacts = Some (Fc03_live_core.artifact compiled);
                diagnostics = [] } : Compile.compile_outcome))
  in
  (* Exact-route ownership after {!canonical_route_raw}: refuse on any miss. *)
  let compile_owned_fc01 ~(first_statement : Syntax.statement Syntax.located)
      program specialization =
    match
      Typed.fc01_scalar_schema ~guard_id:public_fc01_guard_id
        ~source:"tx.outputs length" ()
    with
    | Error schema ->
        refuse
          { Typed.code = schema.code;
            span = first_statement.Syntax.span;
            message = schema.message }
    | Ok schema ->
        (match Typed.check_program ~schema program with
         | Error error -> refuse error
         | Ok checked ->
             (match
                Semantic_specialization.normalize_checked
                  Semantic_specialization.Fc01 checked
              with
              | None -> refuse (route_miss ~first_statement ~program)
              | Some _ ->
                  finish_owned_fc01 ~program specialization checked))
  in
  let compile_owned_fc05 ~(first_statement : Syntax.statement Syntax.located)
      program specialization =
    match
      Typed.fc05_schema ~output_guard_id:public_fc05_output_guard_id
        ~signer_guard_id:public_fc05_signer_guard_id
        ~output_source:"tx.outputs length" ~signer_source:"tx.signatories length"
        ()
    with
    | Error schema ->
        refuse
          { Typed.code = schema.code;
            span = first_statement.Syntax.span;
            message = schema.message }
    | Ok schema ->
        (match Typed.check_program ~schema program with
         | Error error -> refuse error
         | Ok checked ->
             (match
                Semantic_specialization.normalize_checked
                  Semantic_specialization.Fc05 checked
              with
              | None -> refuse (route_miss ~first_statement ~program)
              | Some _ ->
                  finish_owned_fc05 ~program specialization checked))
  in
  let compile_owned_fc03 ~(first_statement : Syntax.statement Syntax.located)
      program =
    match
      Typed.fc03_schema ~guard_id:public_fc03_guard_id
        ~source:"tx.signatories length" ()
    with
    | Error schema ->
        refuse
          { Typed.code = schema.code;
            span = first_statement.Syntax.span;
            message = schema.message }
    | Ok schema ->
        (match Typed.check_program ~schema program with
         | Error error -> refuse error
         | Ok checked ->
             (match
                Semantic_specialization.normalize_checked
                  Semantic_specialization.Fc03 checked
              with
              | None -> refuse (route_miss ~first_statement ~program)
              | Some _ -> finish_owned_fc03 ~program checked))
  in
  (* Coarse hint only: schema/check/exact recognition miss → None (fall through). *)
  let attempt_hinted_fc01 program specialization =
    match
      Typed.fc01_scalar_schema ~guard_id:public_fc01_guard_id
        ~source:"tx.outputs length" ()
    with
    | Error _ -> None
    | Ok schema ->
        (match Typed.check_program ~schema program with
         | Error _ -> None
         | Ok checked ->
             (match
                Semantic_specialization.normalize_checked
                  Semantic_specialization.Fc01 checked
              with
              | None -> None
              | Some _ ->
                  Some (finish_owned_fc01 ~program specialization checked)))
  in
  let attempt_hinted_fc05 program specialization =
    match
      Typed.fc05_schema ~output_guard_id:public_fc05_output_guard_id
        ~signer_guard_id:public_fc05_signer_guard_id
        ~output_source:"tx.outputs length" ~signer_source:"tx.signatories length"
        ()
    with
    | Error _ -> None
    | Ok schema ->
        (match Typed.check_program ~schema program with
         | Error _ -> None
         | Ok checked ->
             (match
                Semantic_specialization.normalize_checked
                  Semantic_specialization.Fc05 checked
              with
              | None -> None
              | Some _ ->
                  Some (finish_owned_fc05 ~program specialization checked)))
  in
  let attempt_hinted_fc03 program =
    match
      Typed.fc03_schema ~guard_id:public_fc03_guard_id
        ~source:"tx.signatories length" ()
    with
    | Error _ -> None
    | Ok schema ->
        (match Typed.check_program ~schema program with
         | Error _ -> None
         | Ok checked ->
             (match
                Semantic_specialization.normalize_checked
                  Semantic_specialization.Fc03 checked
              with
              | None -> None
              | Some _ -> Some (finish_owned_fc03 ~program checked)))
  in
  let parse_result =
    match program with
    | Some prepared -> Ok prepared
    | None -> Syntax.parse src
  in
  match parse_result with
  | Ok ((_ :: _) as program) ->
      let first_statement = List.hd program in
      let compile_fallback () =
        (* Family-policy structure owns Auto fallback even when a coarse
           FC01/FC03/FC05 binding-count hint fired. Those hints are not
           ownership: exact classifiers still get the first attempt via
           [attempt_hinted_*], and exact FC01/FC05 graphs are not family
           (datum paid-fold / datum dispatch). Skipping family here used
           to turn a renamed signer threshold into KARD-E2213. *)
        (* KRD-29: a parameter block is never a family policy — the family
           recogniser cannot carry the declaration, so recognizing one would
           compile with the parameters silently dropped. Params programs fall
           straight to the canonical dispatch below, whose route law sends
           them to the parameter-aware value-view route. *)
        let recognized_family =
          if Syntax.declared_params program <> None then None
          else family_policy_recognition_of program
        in
        match recognized_family with
         | Some ({ legs; _ } as family) when legs.Family_policy.dispatch <> None -> (
             (* FC05: the two-arm redeemer-action dispatch. The recogniser owns
                this shape alone (every other leg field is empty when the
                dispatch is set), so this case cannot half-capture another
                policy. The legs are the source's own literals; the selectors
                must state CLAIM/CANCEL and the lowering refuses anything else
                at the selector's span. *)
             match legs.Family_policy.dispatch with
             | Some (claim, cancel) ->
                 refuse_declared_purpose_mismatch
                   ~inferred:Cabol_kernel.Script_context.Spending program;
                 compile_family_fc05_dispatch ?requested_optimization ~path ~output_file
                   ~residual_mode:
                     (Option.value ~default:Backend_artifacts.Residual residual_mode)
                   ~message:(family_require_message program)
                   ?claim_tag_literal_span:family.claim_tag_literal_span
                   ?cancel_tag_literal_span:family.cancel_tag_literal_span
                   claim cancel
             (* M37: the guard proves dispatch is [Some _]; if a future
                recogniser change breaks that invariant, refuse with a typed
                internal error at the program instead of crashing with
                [assert false]. *)
             | None ->
                 raise_typed ~origin:Diagnostic.Lowering
                   { Typed.code = "KARD-E2019";
                     Typed.span = first_statement.Syntax.span;
                     Typed.message =
                       "internal: dispatch recognition matched without \
                        CLAIM/CANCEL arms" })
         | Some { legs; _ } when legs.Family_policy.always ->
             (* FC00 / GEN-10: the enrolled unconditional policy. The
                recogniser accepts [require_always_accept["..."]] as the whole
                program, optionally with a leading [purpose:] header. Remaining
                purposes use [declare_purpose]; Spending keeps the shared
                decoded-context residual. *)
             let accept_span =
               List.find_map
                 (function
                   | { Syntax.node = Syntax.Require_always_accept message; _ } ->
                       Some message.span
                   | _ -> None)
                 program
               |> Option.value ~default:
                    (match program with
                     | { Syntax.span; _ } :: _ -> span
                     | [] ->
                         { Syntax.start_pos = { line = 1; column = 1 };
                           end_pos = { line = 1; column = 1 } })
             in
             let purpose, purpose_span =
               match Syntax.declared_purpose program with
               | Some (p, span) -> (p, span)
               | None -> (Cabol_kernel.Script_context.Spending, accept_span)
             in
             compile_family_always_accept ?requested_optimization ~path ~output_file
               ~residual_mode:
                 (Option.value ~default:Backend_artifacts.Residual residual_mode)
               ~purpose ~purpose_span ~accept_span ()
         | Some { legs; _ } when legs.Family_policy.signer_datum_field <> None ->
             (* Datum-bound vesting: a datum field (and a validity field, when
                stated) is read from the datum, not baked into the artifact.
                Constr 0 indices follow first unique [datum.<name>] use. The
                recogniser refuses every other combination, so this case owns
                the shape alone. *)
             refuse_declared_purpose_mismatch
               ~inferred:Cabol_kernel.Script_context.Spending program;
             compile_family_datum_bound_impl ?requested_optimization
               ~residual_mode:
                 (Option.value ~default:Backend_artifacts.Residual residual_mode)
               ~path ~output_file legs
         | Some { legs; _ } when legs.Family_policy.authority <> None
                          || legs.Family_policy.mints_one ->
             (* Minting residual: GEN-5 mint-exactly-one and GEN-7
                authority-spent (with or without mint-one). Binding names
                stay free; no FC04 English catalog is required. The
                ScriptInfo purpose gate is Minting, not Spending.
                GEN-10: [purpose: minting] is allowed; [purpose: spending]
                beside mint/authority fail-closes rather than dropping a
                leg. *)
             refuse_declared_purpose_mismatch
               ~inferred:Cabol_kernel.Script_context.Minting program;
             (* Verified blocker (WO-FC03-FC04-KARDA §4): the typed schema only
                exposes [tx.mint.quantity]; there is no general typed projection
                for mint policy / token-name / ScriptInfo CurrencySymbol, and
                [Mask_where] is Output-only. This route still lowers via the
                shared ScriptInfo-dynamic residual for the recognised proxy
                shape — it does not qualify L2 exact mint-by-current-policy. *)
             let authority =
               match legs.Family_policy.authority with
               | None -> None
               | Some (tx_id, index, span) -> (
                   match Hex_literal.decode_txid ~span tx_id with
                   | Error error ->
                       refuse error
                   | Ok decoded -> Some (decoded, index))
             in
             let residual_mode =
               Option.value ~default:Backend_artifacts.Residual residual_mode
             in
             let authority_leg =
               match authority with
               | None -> None
               | Some (tx_id, index) ->
                   Some (1, "authority", tx_id, index)
             in
             compile_minting_legs_impl ?requested_optimization ~path ~output_file ~residual_mode
               {
                 signers = [];
                 valid = None;
                 paid = None;
                 signer_count = None;
                 redeemer_message = None;
                 redeemer_sha256 = None;
                 valid_from_datum = false;
                 mint_one =
                   (if legs.Family_policy.mints_one then Some (1, "mint-one")
                    else None);
                 authority = authority_leg;
                 vacuous = false;
                 mode = None;
               }
         | Some { legs; signer_threshold_span; authorized_spans; validity_span;
                  sha256_span; _ }
           when legs.Family_policy.message <> None
                          || legs.Family_policy.sha256 <> None ->
             refuse_declared_purpose_mismatch
               ~inferred:Cabol_kernel.Script_context.Spending program;
             (* Redeemer policy (exact message / enrolled sha256 hashlock).
                GEN leftover: a literal validity lower bound composes through
                the same shared builder as family signer+validity. A datum-
                projected deadline beside sha256 wraps the hashlock with
                with_datum_field rather than dropping a stated leg. Exact
                message + datum validity, or sha256 + a genuine N-of-M
                threshold, stay KARD-E2216. No FC06 catalog names. *)
             let digest_hex =
               Option.map
                 (fun (hex, public_span) ->
                   (* A sha256 digest is exactly 32 bytes, so anything that is
                      not 64 hex characters can never equal the digest of any
                      preimage: compiling it would silently produce a
                      never-true comparison. Refuse it here, located at the
                      conjunct that stated it, instead of crashing out of
                      [int_of_string] (or compiling a dead check). *)
                   match decode_hex hex with
                   | Some bytes when Bytes.length bytes = 32 -> hex
                   | Some _ | None ->
                       let error : Typed.error =
                         { code = "KARD-E2215";
                           span = public_span;
                           message =
                             Printf.sprintf
                               "sha256' digest must be 64 hex characters \
                                (32 bytes), got %S"
                               hex }
                       in
                       let native_span =
                         Option.value sha256_span ~default:public_span
                       in
                       raise_typed_with_legacy ~origin:Diagnostic.Lowering
                         ~native_span:(sr_span native_span)
                         ~legacy_span:public_span error)
                 legs.Family_policy.sha256
             in
             let residual_mode =
               Option.value ~default:Backend_artifacts.Residual residual_mode
             in
             let authorized_len = List.length legs.Family_policy.authorized in
             if legs.Family_policy.validity_datum_field <> None then
               (match digest_hex with
                | Some hex when legs.Family_policy.threshold = authorized_len ->
                    compile_sha256_with_datum_validity_impl ?requested_optimization ~path ~output_file
                      ~residual_mode ~digest_hex:hex
                      ~signers:
                        (decode_family_authorized_keys ?authorized_spans
                           legs.Family_policy.authorized)
                      legs
                | Some _ ->
                    (* M43 hole, named: sha256' + datum deadline + N-of-M. *)
                    let legacy =
                      "karda: a redeemer leg with a signer threshold is not yet lowered; \
                       this program composes sha256' + a datum-projected deadline + an \
                       N-of-M threshold, which has no lowering - lower sha256' with the \
                       datum deadline and the all-authorized threshold, or lower the \
                       threshold alone"
                    in
                    raise_legacy ~code:"KARD-E2216"
                      ~span:(selected_leg_span signer_threshold_span)
                      ~message:legacy ~origin:Diagnostic.Lowering ~legacy
                | None ->
                    (* M43 hole, named: exact redeemer message + datum deadline. *)
                    let legacy =
                      "karda: a redeemer leg with a datum validity field is not yet lowered; \
                       this program composes an exact redeemer message + a datum-projected \
                       deadline, which has no lowering - pair the datum deadline with \
                       sha256' instead, or state the message leg alone"
                    in
                    raise_legacy ~code:"KARD-E2216"
                      ~span:(selected_leg_span validity_span) ~message:legacy
                      ~origin:Diagnostic.Lowering ~legacy)
             else if legs.Family_policy.threshold <> authorized_len then
               (* M43 hole, named: redeemer message/sha256' + N-of-M threshold. *)
               let legacy =
                 "karda: a redeemer leg with a signer threshold is not yet lowered; \
                  this program composes a redeemer message or sha256' leg with an N-of-M \
                  threshold, which has no lowering - the threshold lowers alone (or with \
                  a literal validity bound), without a redeemer leg beside it"
               in
               raise_legacy ~code:"KARD-E2216"
                 ~span:(selected_leg_span signer_threshold_span) ~message:legacy
                 ~origin:Diagnostic.Lowering ~legacy
             else
               compile_redeemer_legs_impl ?requested_optimization ~path ~output_file ~residual_mode
                 {
                   signers =
                     decode_family_authorized_keys ?authorized_spans
                       legs.Family_policy.authorized;
                   valid = legs.Family_policy.deadline;
                   paid = None;
                   signer_count = None;
                   redeemer_message = legs.Family_policy.message;
                   redeemer_sha256 = digest_hex;
                   valid_from_datum = false;
                   mint_one = None;
                   authority = None;
                   vacuous = false;
                   mode = None;
                 }
         | Some { legs; authorized_spans; _ }
           when legs.Family_policy.validity_datum_field <> None ->
             refuse_declared_purpose_mismatch
               ~inferred:Cabol_kernel.Script_context.Spending program;
             compile_datum_deadline_legs_impl ?requested_optimization ~path ~output_file
               ~residual_mode:
                 (Option.value ~default:Backend_artifacts.Residual residual_mode)
               {
                 signers =
                   decode_family_authorized_keys ?authorized_spans
                     legs.Family_policy.authorized;
                 valid = None;
                 paid = None;
                 signer_count = None;
                 redeemer_message = None;
                 redeemer_sha256 = None;
                 valid_from_datum = true;
                 mint_one = None;
                 authority = None;
                 vacuous = false;
                 mode = None;
               }
         | Some { legs; signer_threshold_span; authorized_spans; _ } ->
             refuse_declared_purpose_mismatch
               ~inferred:Cabol_kernel.Script_context.Spending program;
             let signers =
               decode_family_authorized_keys ?authorized_spans
                 legs.Family_policy.authorized
             in
             let deadline = legs.Family_policy.deadline in
             let paid = legs.Family_policy.paid in
             let residual_mode =
               Option.value ~default:Backend_artifacts.Residual residual_mode
             in
             if legs.Family_policy.threshold = List.length signers then
               (* Every enrolled conjunctive family-policy route (signer /
                  validity / paid, including paid-only) lowers through the
                  owning Fragment map path so public-profile Source Map v3
                  names the emitted --out. *)
               compile_family_sc_legs_impl ?requested_optimization ~path ~output_file ~residual_mode
                 ~signers ?deadline ?paid ()
             else (
               refuse_family_signer_count_args
                 ~span:signer_threshold_span ~authorized_spans
                 ~authorized:signers ~threshold:legs.Family_policy.threshold;
               match deadline with
               | Some deadline ->
                   (* Genuine N-of-M plus a literal validity bound: compose
                      both enrolled legs. Do not call compile_signer_count_ge
                      alone — that drops the bound. *)
                   compile_threshold_with_validity_impl ?requested_optimization ~path ~output_file
                     ~residual_mode ~signers
                     ~threshold:legs.Family_policy.threshold ~deadline ()
               | None ->
                   Cabol_backend.Residual_sc_pred.compile_signer_count_ge_with ?requested_optimization
                     ~authorized:signers
                     ~threshold:legs.Family_policy.threshold ())
         | None ->
        (* Canonical FC01/FC03/FC05 / Array_live / unsupported path. *)
        (* The enrolled always-accept policy reached this arm, so the family
           recogniser declined the program: something sits beside the policy
           statement. Dead code or a second policy next to "no condition" says
           something different from "no condition" -- refuse it where it was
           written rather than lowering a program only partly understood. *)
        let () =
          List.iter
            (fun (statement : Syntax.statement Syntax.located) ->
              match statement.Syntax.node with
              | Syntax.Require_always_accept _ ->
                  let error : Typed.error =
                    { code = "KARD-E2216";
                      span = statement.Syntax.span;
                      message =
                        "the enrolled always-accept policy is the whole program: \
                         no binding or further require may sit beside it" }
                  in
                  raise_typed ~origin:Diagnostic.Lowering error
              | _ -> ())
            program
        in
        (match
           if located_diagnostics then
             canonical_route_unguarded ~path ~source:src program
           else (canonical_route_raw program :> canonical_route_located)
         with
         | `Fc01 ->
             (match fc01_specialization with
              | None -> refuse (route_miss ~first_statement ~program)
              | Some specialization ->
                  refuse_declared_purpose_mismatch
                    ~inferred:Cabol_kernel.Script_context.Spending program;
                  compile_owned_fc01 ~first_statement:first_statement program specialization)

         | `Fc03 ->
             refuse_declared_purpose_mismatch
               ~inferred:Cabol_kernel.Script_context.Spending program;
             compile_owned_fc03 ~first_statement:first_statement program
         | `Fc05 ->
             (match fc05_specialization with
              | None ->
                  refuse (route_miss ~first_statement ~program)
              | Some specialization ->
                  refuse_declared_purpose_mismatch
                    ~inferred:Cabol_kernel.Script_context.Spending program;
                  compile_owned_fc05 ~first_statement:first_statement program specialization)

         | `Array_live_staged staged ->
          (* Generic Array-IR fusion: typed Input/Asset idioms via
             Residual_sc_fragment. Owns well-typed minting-array programs and
             malformed uses of minting-only projections; preserve located
             Typed.error from Array_live. M37: the staged carrier arrives in
             the route value itself, so the compile arm reads exactly the
             classification that selected this route — no process-global to
             go stale and no [assert false] on a missing carrier. *)
          refuse_declared_purpose_mismatch
            ~inferred:
              (if program_mentions_minting_array program then
                 Cabol_kernel.Script_context.Minting
               else Cabol_kernel.Script_context.Spending)
            program;
          (match staged with
           | Ok plan -> (
               match Array_live_impl.compile_with ?requested_optimization ~output_file plan with
               | Error error -> raise_typed ~origin:Diagnostic.Lowering error
               | Ok compiled ->
                   { artifacts = Some (Array_live_impl.artifact compiled);
                     diagnostics = [] })
           | Error (error, `Parser) -> raise_typed ~origin:Diagnostic.Parser error
           | Error (error, `Typing) -> raise_typed error
           | Error (error, `Lowering) ->
               raise_typed ~origin:Diagnostic.Lowering error)
         | `Array_live ->
          (* Raw (non-located-diagnostics) route: lower here and erase the
             error, same observable string as the located path. *)
          refuse_declared_purpose_mismatch
            ~inferred:
              (if program_mentions_minting_array program then
                 Cabol_kernel.Script_context.Minting
               else Cabol_kernel.Script_context.Spending)
            program;
          (match
               Array_live_impl.lower_source ~path ~guard_id:"karda-array-live"
                 src
             with
           | Ok plan -> (
               match Array_live_impl.compile_with ?requested_optimization ~output_file plan with
               | Error error -> refuse error
               | Ok compiled ->
                   { artifacts = Some (Array_live_impl.artifact compiled);
                     diagnostics = [] })
           | Error error -> refuse error)
         | `Value_view ->
          (* WO-VK: checked TxInfo value views fuse to one residual of
             no-cap ledger walks. Views read TxInfo only, so there is no
             declared-purpose leg to mismatch here. KRD-29: the parameter
             block (when present) becomes the program's leading entry
             binders, valued from the deployment sidecar per SUB-PARAM-1. *)
          (match Value_view.compile_with ?requested_optimization ?params_sidecar ~path ~source:src program with
           | Error error ->
               if located_diagnostics then
                 raise_typed ~origin:Diagnostic.Lowering error
               else refuse error
           | Ok outcome -> outcome)
         | `Unsupported ->
          let error = route_miss ~first_statement ~program in
          if located_diagnostics then
            raise_typed ~origin:Diagnostic.Lowering error
          else refuse error)

      in
      (* Expected-route ownership: one check/lower via compile_owned_*.
         Otherwise coarse hint only for one-pass FC01/FC03/FC05; exact
         classify miss falls through to family-policy structure then the
         canonical route. Schema/check/normalize miss must not become route
         ownership. *)
      (match route_control with
       | Expected `Fc01 ->
           if Syntax.declared_params program <> None then
             (* KRD-29: the flagship plans cannot carry a parameter block —
                refuse rather than lower one with the declaration dropped. *)
             refuse (route_miss ~first_statement ~program)
           else
           (match fc01_specialization with
            | None -> refuse (route_miss ~first_statement ~program)
            | Some specialization ->
                compile_owned_fc01 ~first_statement:first_statement program
                  specialization)
       | Expected `Fc03 ->
           if Syntax.declared_params program <> None then
             refuse (route_miss ~first_statement ~program)
           else compile_owned_fc03 ~first_statement:first_statement program
       | Expected `Fc05 ->
           if Syntax.declared_params program <> None then
             refuse (route_miss ~first_statement ~program)
           else
           (match fc05_specialization with
            | None -> refuse (route_miss ~first_statement ~program)
            | Some specialization ->
                compile_owned_fc05 ~first_statement:first_statement program
                  specialization)
       | Auto ->
           if Syntax.declared_params program <> None then
             (* KRD-29: the coarse flagship hints cannot carry a parameter
                block either; the fallback's route law sends the program to
                the parameter-aware route. *)
             compile_fallback ()
           else
           (match Semantic_specialization.classify_coarse program with
            | Some Semantic_specialization.Fc01 ->
                (match fc01_specialization with
                 | None -> compile_fallback ()
                 | Some specialization ->
                     (match attempt_hinted_fc01 program specialization with
                      | Some outcome -> outcome
                      | None -> compile_fallback ()))
            | Some Semantic_specialization.Fc05 ->
                (match fc05_specialization with
                 | None -> compile_fallback ()
                 | Some specialization ->
                     (match attempt_hinted_fc05 program specialization with
                      | Some outcome -> outcome
                      | None -> compile_fallback ()))
            | Some Semantic_specialization.Fc03 ->
                (match attempt_hinted_fc03 program with
                 | Some outcome -> outcome
                 | None -> compile_fallback ())
            | None -> compile_fallback ()))

  | Error parse_error ->
      (match route_control with
       | Expected _ ->
           (* Only Expected suppresses vector fallback; keep the first error. *)
           refuse_parse parse_error
       | Auto ->
           (match parse_vector_sc_legs src with
            | Ok legs ->
                let residual_mode =
                  resolve_vector_mode ~refuse ?residual_mode legs.mode
                in
                compile_vector_sc_legs_with ?requested_optimization ~name ~residual_mode ~path legs
            | Error vec_err ->
                (* Keep the first canonical parse error; do not reparse. *)
                if vec_err = vector_shape_error then refuse_parse parse_error
                else raise (Invalid_argument vec_err)))

  | Ok [] ->
      (match route_control with
       | Expected _ ->
           refuse
             { Typed.code = "KARD-E2000";
               span =
                 { Syntax.start_pos = { line = 1; column = 1 };
                   end_pos = { line = 1; column = 1 } };
               message = "empty program" }
       | Auto ->
           (match parse_vector_sc_legs src with
      | Ok legs ->
          let residual_mode =
            resolve_vector_mode ~refuse ?residual_mode legs.mode
          in
          compile_vector_sc_legs_with ?requested_optimization ~name ~residual_mode ~path legs
      | Error vec_err -> raise (Invalid_argument vec_err)))


(** Public headerless compile — unchanged signature. *)
let compile_without_header_with ?requested_optimization ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization
    ?fc05_specialization ?residual_mode
    ?(params_sidecar : (string * string) option) (src : string) :
    Compile.compile_outcome =
  compile_without_header_impl ?requested_optimization ~name ~path ?fc01_specialization
    ?fc05_specialization ?residual_mode ?params_sidecar ~route_control:Auto src

(** Shared compilation body. Owned parse/check/lowering failures raise
    {!Typed.Refuse} with a structural {!Typed.error}. [compile_auto] rewrites
    that to the legacy [Invalid_argument] string; [compile_located] keeps the
    structure. Migration is handled at the public entry points so
    [compile_auto] can emit [Migration.located ~path] while [compile_located]
    keeps a structured [Migration.error].

    Narrowing / Script_argument public [compile] calls are wrapped in
    {!Typed_refusal_boundary.with_structured} so Surface keeps {!Typed.Refuse}
    while installed clients still see [Invalid_argument]. *)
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

let compile_body ?requested_optimization ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization
    ?fc05_specialization ?residual_mode ?(route_control = Auto) ?output_file
    ?params_sidecar (src : string) : Compile.compile_outcome =
  let check_policy = prepare_check_policy ~path src in
  let expected = match route_control with Expected _ -> true | Auto -> false in
  (* WO-QR-karda route landing: a source using the locked-surface spellings
     (the q-shaped module form) owns the locked route.  The gate is per-form
     and comment-aware, so every program that parsed before keeps its exact
     route; Expected (flagship) control is never rerouted. *)
  if (not expected) && Locked_surface.owns src then
    Locked_surface.compile_with ?requested_optimization ?output_file ~path
      ~check_policy src
  else if !retirement_enabled then
    (* FAM-1 retirement: the locked module form owns the one forward route
       (the gate is per-form and comment-aware); narrowing, constr-case,
       script-argument, vector and canonical routes (including purpose:
       headers) are retired — they never produce an artifact. *)
    refuse (retired_surface_error src)
  else
  match Narrowing.split src with
  | Error error -> refuse error
  | Ok (Some _) when expected ->
      refuse
        { Typed.code = "KARD-E2400";
          span =
            { Syntax.start_pos = { line = 1; column = 1 };
              end_pos = { line = 1; column = 1 } };
          message = "checked program is not the canonical flagship plan" }
  | Ok (Some split) when Constr_case.owns split -> (
      match output_file with
      | Some output_file ->
          Constr_case_impl.compile_for_output_with ?requested_optimization ~path ~output_file split
      | None -> Constr_case.compile_with ?requested_optimization ~path split)
  | Ok (Some split) ->
      Typed_refusal_boundary.with_structured (fun () ->
          Narrowing.compile_with ?requested_optimization ~path split)
  | Ok None -> (
      match Script_argument.split src with
      | Error error -> refuse error
      | Ok (Some _) when expected ->
          refuse
            { Typed.code = "KARD-E2400";
              span =
                { Syntax.start_pos = { line = 1; column = 1 };
                  end_pos = { line = 1; column = 1 } };
              message = "checked program is not the canonical flagship plan" }
      | Ok (Some split) ->
          Typed_refusal_boundary.with_structured (fun () ->
              Script_argument.compile_with ?requested_optimization ~path split)
      | Ok None ->
          compile_without_header_impl ?requested_optimization ~name ~path ?fc01_specialization
            ?fc05_specialization ?residual_mode ?output_file ?params_sidecar
            ~route_control src)

let compile_auto_with ?requested_optimization ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization
    ?fc05_specialization ?residual_mode
    ?(params_sidecar : (string * string) option) (src : string) :
    Compile.compile_outcome =
  match Migration.detect src with
  | Some hit -> raise (Invalid_argument (Migration.located ~path hit))
  | None -> (
      try
        compile_body ?requested_optimization ~name ~path ?fc01_specialization ?fc05_specialization
          ?residual_mode ?params_sidecar ~route_control:Auto src
      with
      | Typed.Refuse error ->
          (* G2 (class 5, DEBT-DEFECTS-4): the legacy CLI string names the
             source file. The default sentinel is not a real file, so it
             keeps the historical rendering. *)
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

(** Bridge the private located narrowing value into Constr_case's public API. *)
let narrowing_split_of_impl (split : Narrowing_impl.split) : Narrowing.split =
  let target : Narrowing.target =
    match split.Narrowing_impl.target with
    | Narrowing_impl.Decl_v1 -> Narrowing.Decl_v1
    | Narrowing_impl.Decl_v2 -> Narrowing.Decl_v2
    | Narrowing_impl.Decl_v3 -> Narrowing.Decl_v3
  in
  let rfield (field : Narrowing_impl.rfield) : Narrowing.rfield =
    { Narrowing.name = field.Narrowing_impl.name;
      element = field.Narrowing_impl.element;
      line = field.Narrowing_impl.line;
      column = field.Narrowing_impl.column }
  in
  let record_decl (record : Narrowing_impl.record_decl) :
      Narrowing.record_decl =
    { Narrowing.record_name = record.Narrowing_impl.record_name;
      fields = List.map rfield record.Narrowing_impl.fields;
      line = record.Narrowing_impl.line }
  in
  let constr_decl (constr : Narrowing_impl.constr_decl) :
      Narrowing.constr_decl =
    { Narrowing.constr_name = constr.Narrowing_impl.constr_name;
      tag = constr.Narrowing_impl.tag;
      constr_fields = List.map rfield constr.Narrowing_impl.constr_fields;
      line = constr.Narrowing_impl.line }
  in
  let arg_narrowing (narrowing : Narrowing_impl.arg_narrowing) :
      Narrowing.arg_narrowing =
    { Narrowing.bound = narrowing.Narrowing_impl.bound;
      record = record_decl narrowing.Narrowing_impl.record;
      subject = narrowing.Narrowing_impl.subject;
      line = narrowing.Narrowing_impl.line }
  in
  { Narrowing.target;
    arg_name = split.Narrowing_impl.arg_name;
    arg_line = split.Narrowing_impl.arg_line;
    records = List.map record_decl split.Narrowing_impl.records;
    constrs = List.map constr_decl split.Narrowing_impl.constrs;
    script_variant = split.Narrowing_impl.script_variant;
    script_bind = split.Narrowing_impl.script_bind;
    script_line = split.Narrowing_impl.script_line;
    arg_narrowings = List.map arg_narrowing split.Narrowing_impl.arg_narrowings;
    body = split.Narrowing_impl.body;
    first_line = split.Narrowing_impl.first_line }

let located_typed_outcome ~path ?(origin = Diagnostic.Typing)
    (error : Typed.error) =
  Structured_refuse.outcome ~path (of_typed ~origin error)

(** Structured headerless fallback over the source-truth route. Vector errors
    stay native; canonical refusals retain their structural Typed error. *)
let compile_without_header_located ?requested_optimization ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization ?fc05_specialization
    ?residual_mode ?output_file ?(params_sidecar : (string * string) option)
    (src : string) : Compile.compile_outcome =
  let canonical program =
    try
      compile_without_header_impl ?requested_optimization ~name ~path ?fc01_specialization
        ?fc05_specialization ?residual_mode ?output_file ?params_sidecar
        ~route_control:Auto ~located_diagnostics:true ~program src
    with
    | Typed.Refuse error -> located_typed_outcome ~path error
    | Structured_refuse.Controlled error ->
        Structured_refuse.outcome ~path error
  in
  match Syntax.parse src with
  | Ok ((_ :: _) as program) -> canonical program
  | parse_result -> (
      match parse_vector_sc_legs_unguarded src with
      | Vector_legs (legs, builder_span) ->
          let residual_mode =
            match residual_mode, legs.mode with
            | None, None -> Backend_artifacts.Residual
            | Some mode, None -> mode
            | None, Some (mode, _) -> mode
            | Some mode, Some (declared, _) when mode = declared -> mode
            | Some mode, Some (declared, line) ->
                (* M42: the conflict span and message come from the shared
                   helpers, as at the other two call sites. *)
                let raw =
                  Option.value
                    (List.nth_opt (String.split_on_char '\n' src) (line - 1))
                    ~default:""
                in
                let native = token_span_on_raw ~lineno:line
                    ~raw:(strip_line_comment raw) ~token:"MODE" in
                let legacy_span = mode_conflict_span line in
                let message =
                  mode_conflict_message ~declared ~line ~requested:mode
                in
                raise_typed_with_legacy ~origin:Diagnostic.Lowering
                  ~native_span:native ~legacy_span
                  { Typed.code = "KARD-E2470"; span = legacy_span; message }
          in
          (try
             compile_vector_sc_legs_impl ?requested_optimization ~name ~residual_mode ~path
               ~builder_span legs
           with Structured_refuse.Controlled error ->
             Structured_refuse.outcome ~path error)
      | Vector_refuse error -> Structured_refuse.outcome ~path error
      | Vector_not_mine ->
          (match parse_result with
           | Error parse_error ->
               Structured_refuse.outcome ~path
                 (Structured_refuse.make ~code:"KARD-E2001"
                    ~span:(sr_span parse_error.Syntax.span)
                    ~message:parse_error.message ~origin:Diagnostic.Parser ())
           | Ok _ ->
               Structured_refuse.outcome ~path
                 (Structured_refuse.make ~code:"KARD-E2400"
                    ~span:Structured_refuse.eof_span
                    ~message:vector_shape_error ~origin:Diagnostic.Parser ())))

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
let compile_located_common ?requested_optimization ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization ?fc05_specialization
    ?residual_mode ?output_file ?(params_sidecar : (string * string) option)
    (src : string) : Compile.compile_outcome =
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
    else if !retirement_enabled then
      (* FAM-1 retirement (see [compile_body]): every non-locked route
         reports KARD-SURFACE-RETIRED. *)
      raise_typed ~origin:Diagnostic.Parser (retired_surface_error src)
    else
    match Narrowing_impl.split_structured src with
    | Some located_split ->
        let public_split = narrowing_split_of_impl located_split.split in
        let outcome =
          match output_file with
          | Some output_file ->
              if Constr_case.owns public_split then
                Constr_case_impl.compile_for_output_with ?requested_optimization ~path ~output_file
                  public_split
              else
                Narrowing_impl.compile_from_located_with ?requested_optimization ~path ~output_file
                  located_split
          | None ->
              if Constr_case.owns public_split then
                Constr_case.compile_with ?requested_optimization ~path public_split
              else Narrowing_impl.compile_from_located_with ?requested_optimization ~path located_split
        in
        Narrowing_impl.enrich_be_e011 ~path
          ~plutus_span:located_split.plutus_span outcome
    | None -> (
        match Script_argument_impl.split_structured src with
        | Some structured ->
            Script_argument_impl.compile_from_structured_with ?requested_optimization ~path structured
        | None ->
            compile_without_header_located ?requested_optimization ~name ~path ?fc01_specialization
              ?fc05_specialization ?residual_mode ?output_file ?params_sidecar
              src)
  with Structured_refuse.Controlled error ->
    Structured_refuse.outcome ~path error

let compile_located_with ?requested_optimization ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization ?fc05_specialization
    ?residual_mode (src : string) : Compile.compile_outcome =
  compile_located_common ?requested_optimization ~name ~path ?fc01_specialization ?fc05_specialization
    ?residual_mode src

(** Narrow additive public-profile entry: same structured diagnostics as
    {!compile_located}, with owning Source Map [file] stamped to [output_file].
    M42: both entries are one shared body; only [output_file] differs. *)
let compile_located ?name ?path ?fc01_specialization ?fc05_specialization ?residual_mode __p1 =
  compile_located_with ?name ?path ?fc01_specialization ?fc05_specialization ?residual_mode __p1

let compile_located_for_output_with ?requested_optimization ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization ?fc05_specialization
    ?residual_mode ~output_file (src : string) : Compile.compile_outcome =
  compile_located_common ?requested_optimization ~name ~path ?fc01_specialization ?fc05_specialization
    ?residual_mode ~output_file src

(** Thin additive flagship entry: threads [Expected expected_route] through
    {!compile_body} / {!compile_without_header_impl}. Raises [Invalid_argument]
    like {!compile_auto}. Does not take [name] or [residual_mode]: Expected
    ownership never reaches the vector residual that consumes them. *)
let compile_located_for_output ?name ?path ?fc01_specialization ?fc05_specialization ?residual_mode ~output_file __p1 =
  compile_located_for_output_with ?name ?path ?fc01_specialization ?fc05_specialization ?residual_mode ~output_file __p1

let compile_expected_route_with ?requested_optimization ~expected_route
    ?(path = public_fc03_default_path) ?fc01_specialization
    ?fc05_specialization (src : string) : Compile.compile_outcome =
  match Migration.detect src with
  | Some hit -> raise (Invalid_argument (Migration.located ~path hit))
  | None -> (
      try
        compile_body ?requested_optimization ~path ?fc01_specialization ?fc05_specialization
          ~route_control:(Expected expected_route) src
      with Typed.Refuse error ->
        raise (Invalid_argument (Typed.string_of_error error)))
let compile_expected_route ~expected_route ?path ?fc01_specialization ?fc05_specialization __p1 =
  compile_expected_route_with ~expected_route ?path ?fc01_specialization ?fc05_specialization __p1

