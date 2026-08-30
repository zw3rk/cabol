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
    content, not a comment. *)
let strip_line_comment (line : string) : string =
  let n = String.length line in
  let rec scan index quoted =
    if index >= n then line
    else
      match line.[index] with
      | '"' -> scan (index + 1) (not quoted)
      | '%' when not quoted -> String.sub line 0 index
      | '/' when not quoted && index + 1 < n && line.[index + 1] = '/' ->
          String.sub line 0 index
      | _ -> scan (index + 1) quoted
  in
  scan 0 false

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

(** Non-comment, non-blank lines paired with their 1-based source line number,
    so a leg that needs a real source location (the minting legs, which build
    source-mapped fragments) can carry one instead of a synthetic guess.

    A trailing [%]/[//] comment after leg text is stripped first (quote-aware,
    see {!strip_line_comment}), so whole-line comments still vanish by the
    blank filter below while inline comments no longer corrupt the leg's
    tokens. *)
let vector_noncomment_lines_numbered (src : string) : (int * string) list =
  src |> String.split_on_char '\n'
  |> List.mapi (fun index line -> (index + 1, trim (strip_line_comment line)))
  |> List.filter (fun (_, s) ->
         s <> ""
         && not (is_comment s)
         && not (String.length s > 0 && s.[0] = '/'))

let vector_noncomment_lines (src : string) : string list =
  List.map snd (vector_noncomment_lines_numbered src)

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
          line it was stated on. A real parsed directive of the vector
          grammar -- the artifact honesty stamp is never again selected by
          sniffing comment substrings. [None] means the source stated no
          mode and the caller decides. *)
}

(** Decode a lowercase/uppercase hex digest into bytes; [None] if malformed. *)
let decode_hex (value : string) : bytes option =
  let n = String.length value in
  if n = 0 || n mod 2 <> 0 then None
  else
    try
      Some
        (Bytes.init (n / 2) (fun index ->
             Char.chr (int_of_string ("0x" ^ String.sub value (index * 2) 2))))
    with _ -> None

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
let parse_vector_sc_legs_unguarded (src : string) :
    (vector_sc_legs, string) result =
  Compile_stage_probe.emit Vector_parse;
  let numbered = vector_noncomment_lines_numbered src in
  let lines = List.map snd numbered in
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
  let vacuous = ref false in
  let redeemer_message = ref None in
  let redeemer_sha256 = ref None in
  let valid_from_datum = ref false in
  let mint_one = ref None in
  let authority = ref None in
  let mode = ref None in
  let hit = ref false in
  let refuse = ref None in
    (* Every branch below is guarded by [!refuse = None], so the last line the
       scanner looked at is the line it refused. Recording it lets the
       rejection say where, which the vector route previously could not: it
       named the offending text but never its position. *)
    let refuse_line = ref None in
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
      (fun (lineno, line) ->
        if !refuse = None then refuse_line := Some lineno;
        if !refuse = None then
          let t = List.map upper (toks line) in
          let raw = toks line in
          if is_empty_and_reduce line then begin
            hit := true;
            if !vacuous then
              refuse :=
                Some "karda vector `&/ ()`: multiple empty-reduction clauses"
            else if has_other_legs () || !signer_count <> None then
              refuse :=
                Some
                  "karda vector `&/ ()`: the empty reduction constrains \
                   nothing and cannot be combined with a guard leg"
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
              refuse :=
                Some "karda vector MODE: multiple MODE directives"
            else
              match t with
              | [ _; "RESIDUAL" ] ->
                  mode := Some (Backend_artifacts.Residual, lineno)
              | [ _; "FIXTURE-RESIDUAL" ] ->
                  mode := Some (Backend_artifacts.Fixture_residual, lineno)
              | _ ->
                  refuse :=
                    Some
                      "karda vector MODE: expected `MODE RESIDUAL` or `MODE \
                       FIXTURE-RESIDUAL`"
          end
          else if (match t with "REDEEMER-SHA256" :: _ -> true | _ -> false)
          then begin
            hit := true;
            if !redeemer_sha256 <> None then
              refuse := Some "karda vector REDEEMER-SHA256: multiple hashlock clauses"
            else if has_minting_legs () then refuse := Some (mint_mix_error ())
            else
              match raw with
              | [ _; quoted ] -> (
                  let hex = strip_q quoted in
                  match decode_hex hex with
                  | Some bytes when Bytes.length bytes = 32 ->
                      redeemer_sha256 := Some hex
                  | Some _ ->
                      refuse :=
                        Some
                          (Printf.sprintf
                             "karda vector REDEEMER-SHA256: a sha256 digest is \
                              32 bytes; expected 64 hex characters, got %d (%S)"
                             (String.length hex / 2) hex)
                  | None ->
                      refuse :=
                        Some
                          (Printf.sprintf
                             "karda vector REDEEMER-SHA256: expected 64 hex \
                              characters, got %S" hex))
              | _ ->
                  refuse :=
                    Some
                      "karda vector REDEEMER-SHA256: expected `REDEEMER-SHA256 \
                       \"<hex>\"`"
          end
          else if (match t with "REDEEMER-IS" :: _ -> true | _ -> false) then begin
            hit := true;
            if !redeemer_message <> None then
              refuse := Some "karda vector REDEEMER-IS: multiple redeemer clauses"
            else if has_minting_legs () then refuse := Some (mint_mix_error ())
            else
              (* The message is a quoted string that may contain spaces, so it
                 is taken from the raw line rather than from whitespace
                 tokens. *)
              let after =
                trim
                  (String.sub line 11 (String.length line - 11))
              in
              let n = String.length after in
              if n >= 2 && after.[0] = '"' && after.[n - 1] = '"' then
                redeemer_message := Some (String.sub after 1 (n - 2))
              else
                refuse :=
                  Some
                    "karda vector REDEEMER-IS: expected `REDEEMER-IS \
                     \"<message>\"` with a quoted message"
          end
          else if t = [ "MINT-ONE" ] then begin
            hit := true;
            if !mint_one <> None then
              refuse := Some "karda vector MINT-ONE: multiple mint clauses"
            else if has_other_legs () || !signer_count <> None || !vacuous
                    || has_redeemer_leg () then
              refuse := Some (mint_mix_error ())
            else mint_one := Some (lineno, line)
          end
          else if (match t with "AUTHORITY" :: _ -> true | _ -> false) then begin
            hit := true;
            if !authority <> None then
              refuse := Some "karda vector AUTHORITY: multiple authority clauses"
            else if has_other_legs () || !signer_count <> None || !vacuous
                    || has_redeemer_leg () then
              refuse := Some (mint_mix_error ())
            else
              match raw with
              | [ _; quoted; index ] -> (
                  let tx_id = strip_q quoted in
                  match parse_uint index with
                  | Some value when tx_id <> "" ->
                      authority := Some (lineno, line, tx_id, value)
                  | _ ->
                      refuse :=
                        Some
                          "karda vector AUTHORITY: expected `AUTHORITY \
                           \"<tx-id>\" <index>` with a non-empty id and a \
                           non-negative index")
              | _ ->
                  refuse :=
                    Some
                      "karda vector AUTHORITY: expected `AUTHORITY \
                       \"<tx-id>\" <index>`"
          end
          else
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
              | [ "VALID-LOWER"; ">="; "DATUM-DEADLINE" ], _ ->
                  if !signer_count <> None then
                    refuse := Some (signer_count_mix_error ())
                  else if !valid <> None || !valid_from_datum then
                    refuse :=
                      Some
                        "karda vector VALID-LOWER: multiple VALID-LOWER clauses"
                  else valid_from_datum := true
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
                      else if !valid_from_datum then
                        refuse :=
                          Some
                            "karda vector VALID-LOWER: multiple VALID-LOWER \
                             clauses"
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
      numbered;
    match !refuse with
    | Some msg ->
        (* Same "line L, column C" shape the array parser and typed checker
           use, so one recovery rule serves all three and a reader sees one
           format. Column 1 rather than a guess: the scanner matches whole
           lines and does not know where within one the fault lies. *)
        Error
          (match !refuse_line with
          | Some line ->
              Printf.sprintf "karda vector line %d, column 1: %s" line msg
          | None -> msg)
    | None ->
        if not !hit then Error vector_shape_error
        else if has_minting_legs () && (has_other_legs () || !signer_count <> None || !vacuous)
        then Error (mint_mix_error ())
        else if !vacuous && (has_other_legs () || !signer_count <> None) then
          (* Caught here as well as at the leg, so source order cannot matter. *)
          Error
            "karda vector `&/ ()`: the empty reduction constrains nothing and \
             cannot be combined with a guard leg"
        else
          Ok
            {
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
            }

(** The retirement gate lives here as well as in {!compile_auto}.

    [Surface] has no [.mli] and [Karda] re-exports it wholesale, so a library
    caller can reach this directly; gating only the CLI's entry point left
    tabular sources compiling through the library whenever they were mixed
    with a leg that ignores unknown lines. *)
let parse_vector_sc_legs (src : string) : (vector_sc_legs, string) result =
  match Migration.detect src with
  | Some hit -> Error (Typed.string_of_error (Migration.error hit))
  | None -> parse_vector_sc_legs_unguarded src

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

module Fragment = Cabol_backend.Residual_sc_fragment

(** Compile the FC04 minting legs into one residual.

    The legs compose through the fragment success continuation, so
    [AUTHORITY] wraps [MINT-ONE] and a program with both proves both. The
    purpose gate comes from the fragment API, so a Spending context cannot
    satisfy either leg. *)
let compile_minting_legs ~path ~residual_mode (legs : vector_sc_legs) :
    Compile.compile_outcome =
  let fail message = invalid_arg ("karda vector minting: " ^ message) in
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
          (Fragment.minting_exactly_one_token ~scope ~context_var:"ctx"
             ?max_policies:None ~site:(site "fc04-mint-one" line)
             ~reject:"karda: policy must mint exactly one token"
             ~success:inner)
  in
  let with_authority inner =
    match legs.authority with
    | None -> inner
    | Some (line, _, tx_id, index) ->
        get
          (Fragment.minting_authority_input_spent ~scope ~context_var:"ctx"
             ~tx_id:(Bytes.of_string tx_id) ~index ?max_inputs:None
             ~site:(site "fc04-authority" line)
             ~reject:"karda: authority reference must be spent exactly once"
             ~success:inner)
  in
  let fragment = with_authority (with_mint success) in
  let program =
    Cps_builder.program ~name:"karda-fc04-mint" ~params:[ "ctx" ]
      ~body:(Fragment.term fragment) ()
  in
  let config =
    let c = Backend_config.default () in
    { c with language_id = "karda"; language_version = "0.0.0"; pretty = true;
      emit_source_map = false; residual_mode = Some residual_mode }
  in
  let input : Backend_input.t =
    { program; source_files = [ { path; content = None } ];
      field_strategy = No_fields; language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Cabol_kernel.Script_context.Minting;
      source_map_locs = None }
  in
  Compile.compile_from_cps config input

(** Compile the FC02 legs: exact redeemer message, conjoined with the signer
    legs. Spending purpose, so the ScriptInfo gate proves Constr 1. *)
let compile_redeemer_legs ~path ~residual_mode (legs : vector_sc_legs) :
    Compile.compile_outcome =
  let fail message = invalid_arg ("karda vector redeemer: " ^ message) in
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
  if legs.valid <> None || legs.paid <> None || legs.signer_count <> None then
    fail
      "REDEEMER-IS composes with ASSERT ... IN SIGNERS only; VALID-LOWER, \
       PAID-TO, and SIGNER-COUNT are not yet wired to this route";
  let scope = get (Fragment.scope "karda-fc02-redeemer") in
  let success =
    get (Fragment.unit_success ~scope ~site:(site "fc02-accept" 1))
  in
  let with_signers inner =
    List.fold_left
      (fun (acc, index) pkh ->
        ( get
            (Fragment.signer_present ~scope ~context_var:"ctx"
               ~pkh:(Bytes.of_string pkh)
               ~site:(site (Printf.sprintf "fc02-signer-%d" index) (index + 1))
               ~reject:"karda: required signer is absent" ~success:acc),
          index + 1 ))
      (inner, 0) legs.signers
    |> fst
  in
  let inner = with_signers success in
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
  let program =
    Cps_builder.program ~name:"karda-fc02-redeemer" ~params:[ "ctx" ]
      ~body:(Fragment.term fragment) ()
  in
  let config =
    let c = Backend_config.default () in
    { c with language_id = "karda"; language_version = "0.0.0"; pretty = true;
      emit_source_map = false; residual_mode = Some residual_mode }
  in
  let input : Backend_input.t =
    { program; source_files = [ { path; content = None } ];
      field_strategy = No_fields; language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None }
  in
  Compile.compile_from_cps config input

(** Compile the FC01 datum-projected deadline leg, conjoined with the signer
    legs. The deadline comes from the Spending datum, not from this source. *)
let compile_datum_deadline_legs ~path ~residual_mode (legs : vector_sc_legs) :
    Compile.compile_outcome =
  let fail message = invalid_arg ("karda vector datum deadline: " ^ message) in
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
  let scope = get (Fragment.scope "karda-fc01-datum-deadline") in
  let success = get (Fragment.unit_success ~scope ~site:(site "fc01-accept" 1)) in
  let with_signers inner =
    List.fold_left
      (fun (acc, index) pkh ->
        ( get
            (Fragment.signer_present ~scope ~context_var:"ctx"
               ~pkh:(Bytes.of_string pkh)
               ~site:(site (Printf.sprintf "fc01-signer-%d" index) (index + 1))
               ~reject:"karda: required signer is absent" ~success:acc),
          index + 1 ))
      (inner, 0) legs.signers
    |> fst
  in
  let fragment =
    get
      (Fragment.validity_lower_at_least_datum_deadline ~scope ~context_var:"ctx"
         ~site:(site "fc01-datum-deadline" 1)
         ~reject:"karda: validity lower bound is before the datum deadline"
         ~success:(with_signers success))
  in
  let program =
    Cps_builder.program ~name:"karda-fc01-datum-deadline" ~params:[ "ctx" ]
      ~body:(Fragment.term fragment) ()
  in
  let config =
    let c = Backend_config.default () in
    { c with language_id = "karda"; language_version = "0.0.0"; pretty = true;
      emit_source_map = false; residual_mode = Some residual_mode }
  in
  let input : Backend_input.t =
    { program; source_files = [ { path; content = None } ];
      field_strategy = No_fields; language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None }
  in
  Compile.compile_from_cps config input

(** Compile the datum-bound vesting shape: the beneficiary (and, when stated,
    the deadline) are read from the Spending datum at run time, so one
    artifact serves every agreement.

    Composition follows the fragment API's contract: bindings outermost (the
    beneficiary at field 0, then the deadline at field 1), legs innermost
    (validity, then the signer membership). The route carries the S-02
    spending purpose gate, so a Minting context fails closed. *)
let compile_family_datum_bound ?(residual_mode = Backend_artifacts.Residual)
    ~path (legs : Family_policy.legs) :
    Compile.compile_outcome =
  let fail message = invalid_arg ("karda family datum bound: " ^ message) in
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
  (* The deadline leg is innermost: it runs only when the beneficiary binder
     is in scope, which is the whole point of the binding. *)
  let deadline_leg inner =
    if legs.Family_policy.deadline_datum then
      get
        (Fragment.with_datum_field ~scope ~context_var:"ctx" ~index:1
           ~element:Fragment.Datum_int ~site:(site "datum-deadline" 1)
           ~reject:"karda: datum deadline unreadable"
           ~body:(fun deadline ->
             Fragment.validity_starts_at_or_after_bound ~scope
               ~context_var:"ctx" ~deadline_var:deadline
               ~site:(site "datum-vesting-validity" 1)
               ~reject:"karda: validity lower bound is before the datum deadline"
               ~success:inner))
    else
      match legs.Family_policy.deadline with
      | None -> inner
      | Some deadline ->
          get
            (Fragment.validity_starts_at_or_after ~scope ~context_var:"ctx"
               ~deadline ~site:(site "datum-vesting-validity" 1)
               ~reject:"karda: validity lower bound is before the deadline"
               ~success:inner)
  in
  let fragment =
    get
      (Fragment.with_datum_field ~scope ~context_var:"ctx" ~index:0
         ~element:Fragment.Datum_bytes ~site:(site "datum-beneficiary" 1)
         ~reject:"karda: datum beneficiary unreadable"
         ~body:(fun beneficiary ->
           let valid = deadline_leg success in
           Fragment.signer_present_bound ~scope ~context_var:"ctx"
             ~pkh_var:beneficiary ~site:(site "datum-vesting-signer" 1)
             ~reject:"karda: the datum beneficiary did not sign" ~success:valid))
  in
  let program =
    Cps_builder.program ~name:"karda-datum-vesting" ~params:[ "ctx" ]
      ~body:(Fragment.term fragment) ()
  in
  let config =
    let c = Backend_config.default () in
    { c with language_id = "karda"; language_version = "0.0.0"; pretty = true;
      emit_source_map = false; residual_mode = Some residual_mode }
  in
  let input : Backend_input.t =
    { program; source_files = [ { path; content = None } ];
      field_strategy = No_fields; language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None }
  in
  Compile.compile_from_cps config input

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
let compile_family_fc05_dispatch ?(residual_mode = Backend_artifacts.Residual)
    ~path ~message (claim : Family_policy.action_branch)
    (cancel : Family_policy.action_branch) : Compile.compile_outcome =
  let fail what = invalid_arg ("karda family FC05 dispatch: " ^ what) in
  let get = function
    | Ok value -> value
    | Error error -> fail (Fragment.error_message error)
  in
  (* The selectors must state the canonical association: the teaching ABI
     fixes CLAIM=1 and CANCEL=2, so any other literal would compile to a tag
     the artifact never compares against a name the source never enrolled.
     Refused at the selector's own span, which [recognise] carried for
     exactly this. *)
  let canonical_tag expected (branch : Family_policy.action_branch) =
    if String.equal branch.Family_policy.tag expected then ()
    else
      let error : Typed.error =
        { code = "KARD-E2217"; span = branch.Family_policy.tag_span;
          message =
            Printf.sprintf
              "the FC05 action dispatch selects its first arm with \"CLAIM\" \
               and its second with \"CANCEL\"; this selector states %S"
              branch.Family_policy.tag }
      in
      refuse error
  in
  canonical_tag "CLAIM" claim;
  canonical_tag "CANCEL" cancel;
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
            (Fragment.signer_present_in_context ~context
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
             signer_legs context "fc05-claim" validity claim.Family_policy.authorized
           in
           let claim_branch =
             match claim.Family_policy.paid with
             | None -> after_signers
             | Some (addr, need) ->
                 get
                   (Fragment.bounded_value_paid_to_at_least_in_context ~context
                      ?max_outputs:None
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
               cancel.Family_policy.authorized
           in
           Fragment.dispatch_redeemer_int_in_context ~context ~first_tag:1
             ~first_branch_site:claim_action_site ~first_branch:claim_branch
             ~second_tag:2 ~second_branch_site:cancel_action_site
             ~second_branch:cancel_branch ~dispatch_site:dispatch_site
             ~reject:message))
  in
  let program =
    Cps_builder.program ~name:"karda-fc05-dispatch" ~params:[ "ctx" ]
      ~body:(Fragment.term fragment) ()
  in
  let config =
    let c = Backend_config.default () in
    { c with language_id = "karda"; language_version = "0.0.0"; pretty = true;
      emit_source_map = false; residual_mode = Some residual_mode }
  in
  let input : Backend_input.t =
    { program; source_files = [ { path; content = None } ];
      field_strategy = No_fields; language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None }
  in
  Compile.compile_from_cps config input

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

let compile_vector_sc_legs ?(name = "Karda-vector-sc")
    ?(residual_mode = Backend_artifacts.Residual)
    ?(path = "karda-surface.karda") (legs : vector_sc_legs) :
    Compile.compile_outcome =
  let _ = name in
  if legs.mint_one <> None || legs.authority <> None then
    compile_minting_legs ~path ~residual_mode legs
  else if legs.redeemer_message <> None || legs.redeemer_sha256 <> None then
    compile_redeemer_legs ~path ~residual_mode legs
  else if legs.valid_from_datum then
    compile_datum_deadline_legs ~path ~residual_mode legs
  else
  if legs.vacuous then
    if legs.signers <> [] || legs.valid <> None || legs.paid <> None
       || legs.signer_count <> None
    then
      invalid_arg
        "karda vector `&/ ()`: the empty reduction constrains nothing and \
         cannot be combined with a guard leg"
    else Residual_sc_pred.compile_accept_all ~residual_mode ()
  else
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

let public_fc03_guard_id = "karda-public-fc03"
let public_fc03_default_path = "karda-surface.karda"
let public_fc01_guard_id = "karda-public-fc01"
let public_fc05_output_guard_id = "karda-public-fc05-outputs"
let public_fc05_signer_guard_id = "karda-public-fc05-signers"

type canonical_route = [ `Fc01 | `Fc03 | `Fc05 | `Array_live | `Unsupported ]

(** The family policy shape, gated on the typed check under its own schema.

    The typed check is what proves the projections legal and makes this an L2
    route rather than a surface pattern match; [Family_policy.recognise] then
    reads the legs off the syntax, where they are literals. *)
let family_policy_of (program : Syntax.program) : Family_policy.legs option =
  match
    Typed.family_policy_schema ~guard_id:"karda-family-policy"
      ~source:"tx.signatories length"
  () with
  | Error _ -> None
  | Ok schema -> (
      match Typed.check_program ~schema program with
      | Error _ -> None
      | Ok _ -> Family_policy.recognise program)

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
  | Syntax.Boolean_and (a, b)
  | Syntax.Boolean_or (a, b) -> go a || go b
  | Syntax.Alignment { left; right; on; missing } ->
      go left || go right || go on || go missing
  | Syntax.Lookup (a, b, None) -> go a || go b
  | Syntax.Lookup (a, b, Some c) -> go a || go b || go c

let program_mentions_minting_array (program : Syntax.program) =
  List.exists
    (fun (statement : Syntax.statement Syntax.located) ->
      match statement.Syntax.node with
      | Syntax.Binding b -> expr_mentions_minting_array b.value
      | Syntax.Require r -> expr_mentions_minting_array r.predicate
      | Syntax.Require_always_accept _ -> false)
    program

let canonical_route_raw (program : Syntax.program) : canonical_route =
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
      else
        match Typed.check_program program with
        | Ok _ -> `Unsupported
        | Error default_error ->
            refuse default_error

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
let compile_without_header_impl ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization
    ?fc05_specialization ?residual_mode ?(route_control = Auto) (src : string) :
    Compile.compile_outcome =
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
  let route_miss ~(first_statement : Syntax.statement Syntax.located) =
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
        { Typed.code = "KARD-E2213";
          span = first_statement.Syntax.span;
          message =
            "canonical lowering through Surface.compile_auto is not yet supported"
        }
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
        (match Fc01_live_core.compile plan with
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
        (match Fc05_live_core.compile plan with
         | Error error -> refuse error
         | Ok compiled ->
             ({ artifacts = Some (Fc05_live_core.artifact compiled);
                diagnostics = [] } : Compile.compile_outcome))
  in
  let finish_owned_fc03 ~program checked =
    match
      Fc03_live_core.lower_checked ~path ~guard_id:public_fc03_guard_id
        ~maximum:(Z.of_int 8) ~source:src program checked
    with
    | Error error -> refuse error
    | Ok plan ->
        (match Fc03_live_core.compile plan with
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
              | None -> refuse (route_miss ~first_statement)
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
              | None -> refuse (route_miss ~first_statement)
              | Some _ ->
                  finish_owned_fc05 ~program specialization checked))
  in
  let compile_owned_fc03 ~(first_statement : Syntax.statement Syntax.located)
      program =
    match
      Typed.fc03_schema ~guard_id:public_fc03_guard_id
        ~source:"tx.signatories length" ~maximum:(Z.of_int 8) ()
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
              | None -> refuse (route_miss ~first_statement)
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
        ~source:"tx.signatories length" ~maximum:(Z.of_int 8) ()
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
  match Syntax.parse src with
  | Ok ((_ :: _) as program) ->
      let first_statement = List.hd program in
      let compile_fallback () =
        if
          Semantic_specialization.classify program = None
          && family_policy_of program <> None
        then
        (* The shared family policy shape, which none of the FC01/FC03/FC05
           recognisers matches: they want richer contracts (FC01 additionally
           requires paid_enough >= datum.amount, which no family port states).
           Tried only when those routes decline, so FC00/FC03/FC07 keep the
           canonical lowering they already have. *)
        (match family_policy_of program with
         | Some legs when legs.Family_policy.dispatch <> None -> (
             (* FC05: the two-arm redeemer-action dispatch. The recogniser owns
                this shape alone (every other leg field is empty when the
                dispatch is set), so this case cannot half-capture another
                policy. The legs are the source's own literals; the selectors
                must state CLAIM/CANCEL and the lowering refuses anything else
                at the selector's span. *)
             match legs.Family_policy.dispatch with
             | Some (claim, cancel) ->
                 compile_family_fc05_dispatch ~path
                   ~residual_mode:
                     (Option.value ~default:Backend_artifacts.Residual residual_mode)
                   ~message:(family_require_message program) claim cancel
             | None -> assert false)
         | Some legs when legs.Family_policy.always ->
             (* FC00: the enrolled unconditional policy. The recogniser accepts
                [require_always_accept["..."]] only as the whole program, so
                this case owns the shape alone. It lowers to the same shared,
                purpose-gated accept-all residual the other three family
                languages use: the program reads the ScriptContext, refuses a
                non-Spending purpose through the S-02 gate at the shared
                boundary, and imposes no condition of its own. *)
             Residual_sc_pred.compile_accept_all
               ~residual_mode:
                 (Option.value ~default:Backend_artifacts.Residual residual_mode)
               ()
         | Some legs when legs.Family_policy.beneficiary ->
             (* Datum-bound vesting: the beneficiary (and deadline, when stated)
                are read from the datum, not baked into the artifact. The
                recogniser refuses every other combination, so this case owns
                the shape alone. *)
             compile_family_datum_bound ~path legs
         | Some legs when legs.Family_policy.authority <> None
                          || legs.Family_policy.mints_one ->
             (* FC04: a MINTING validator, so it carries the Minting purpose
                gate rather than the Spending one.

                Verified blocker (WO-FC03-FC04-KARDA §4): the typed schema only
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
             Cabol_backend.Residual_sc_pred.compile_minting_legs
               ~scope_name:"karda-fc04-mint" ~accept_site:"fc04-accept"
               ~mint_site:"fc04-mint-one" ~authority_site:"fc04-authority"
               ~mint_one:legs.Family_policy.mints_one
               ?authority ()
         | Some legs when legs.Family_policy.message <> None
                          || legs.Family_policy.sha256 <> None ->
             (* Redeemer policy (FC02 / FC06). Composes with signer membership
                only, which is what the shared builder supports, so a validity
                bound alongside is declined rather than dropped. *)
             if legs.Family_policy.deadline <> None then
               raise
                 (Invalid_argument
                    "karda: a redeemer leg with a validity bound is not yet lowered")
             else if legs.Family_policy.threshold <> List.length legs.Family_policy.authorized
             then
               raise
                 (Invalid_argument
                    "karda: a redeemer leg with a signer threshold is not yet lowered")
             else
               let digest =
                 Option.map
                   (fun (hex, span) ->
                     (* A sha256 digest is exactly 32 bytes, so anything that is
                        not 64 hex characters can never equal the digest of any
                        preimage: compiling it would silently produce a
                        never-true comparison. Refuse it here, located at the
                        conjunct that stated it, instead of crashing out of
                        [int_of_string] (or compiling a dead check). *)
                     match decode_hex hex with
                     | Some bytes when Bytes.length bytes = 32 -> bytes
                     | Some _ | None ->
                         let error : Typed.error =
                           { code = "KARD-E2215";
                             span;
                             message =
                               Printf.sprintf
                                 "sha256' digest must be 64 hex characters \
                                  (32 bytes), got %S"
                                 hex }
                         in
                         refuse error)
                   legs.Family_policy.sha256
               in
               Cabol_backend.Residual_sc_pred.compile_redeemer_legs
                 ~scope_name:"karda-fc02-redeemer" ~accept_site:"fc02-accept"
                 ~signer_site:"fc02-signer" ~message_site:"fc02-redeemer"
                 ~digest_site:"fc06-hashlock" ?message:legs.Family_policy.message
                 ?digest ~signers:legs.Family_policy.authorized ()
         | Some legs when legs.Family_policy.deadline_datum ->
             compile_datum_deadline_legs ~path
               ~residual_mode:
                 (Option.value ~default:Backend_artifacts.Residual residual_mode)
               {
                 signers = legs.Family_policy.authorized;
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
         | Some legs ->
             let signers = legs.Family_policy.authorized in
             let deadline = legs.Family_policy.deadline in
             let paid = legs.Family_policy.paid in
             let residual_mode =
               Option.value ~default:Backend_artifacts.Residual residual_mode
             in
             if signers = [] && deadline <> None && paid = None then
               (match deadline with
                | Some slot ->
                    Residual_sc_pred.compile_validity_lower_ok ~residual_mode
                      ~deadline:slot ()
                | None -> assert false)
             else if signers = [] && deadline = None && paid <> None then
               (match paid with
                | Some (addr, need) ->
                    Residual_sc_pred.compile_value_paid_to_ge ~residual_mode ~addr
                      ~need ()
                | None -> assert false)
             else if legs.Family_policy.threshold = List.length signers then
               Cabol_backend.Residual_sc_pred.compile_residual_sc_legs ~signers
                 ?deadline ?paid ()
             else
               (* A genuine N-of-M threshold cannot be conjoined with a validity
                  bound by the shared builders, so decline rather than drop the
                  bound. *)
               (match deadline with
                | Some _ -> raise (Invalid_argument "karda: signer threshold with a validity bound is not yet lowered")
                | None ->
                    Cabol_backend.Residual_sc_pred.compile_signer_count_ge
                      ~authorized:signers ~threshold:legs.Family_policy.threshold ())
         | None -> assert false)
        else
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
                  refuse error
              | _ -> ())
            program
        in
        (match canonical_route_raw program with
         | `Fc01 ->
             (match fc01_specialization with
              | None -> refuse (route_miss ~first_statement)
              | Some specialization ->
                  compile_owned_fc01 ~first_statement:first_statement program specialization)

         | `Fc03 ->
             compile_owned_fc03 ~first_statement:first_statement program
         | `Fc05 ->
             (match fc05_specialization with
              | None ->
                  refuse (route_miss ~first_statement)
              | Some specialization ->
                  compile_owned_fc05 ~first_statement:first_statement program specialization)

         | `Array_live ->
          (* Generic Array-IR fusion: typed Input/Asset idioms via
             Residual_sc_fragment. Owns well-typed minting-array programs and
             malformed uses of minting-only projections; preserve located
             Typed.error from Array_live. *)
          (match
             Array_live.lower_source ~path ~guard_id:"karda-array-live" src
           with
           | Ok plan -> (
               match Array_live.compile plan with
               | Error error ->
                   refuse error
               | Ok compiled ->
                   { artifacts = Some (Array_live.artifact compiled);
                     diagnostics = [] })
           | Error error ->
               refuse error)
         | `Unsupported ->
          refuse (route_miss ~first_statement))

      in
      (* Expected-route ownership: one check/lower via compile_owned_*.
         Otherwise coarse hint only for one-pass FC01/FC03/FC05; exact classify
         stays on fallback. Schema/check/normalize miss must not become route
         ownership — fall through. *)
      (match route_control with
       | Expected `Fc01 ->
           (match fc01_specialization with
            | None -> refuse (route_miss ~first_statement)
            | Some specialization ->
                compile_owned_fc01 ~first_statement:first_statement program
                  specialization)
       | Expected `Fc03 ->
           compile_owned_fc03 ~first_statement:first_statement program
       | Expected `Fc05 ->
           (match fc05_specialization with
            | None -> refuse (route_miss ~first_statement)
            | Some specialization ->
                compile_owned_fc05 ~first_statement:first_statement program
                  specialization)
       | Auto ->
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
                  match residual_mode, legs.mode with
                  | None, None -> Backend_artifacts.Residual
                  | Some mode, None -> mode
                  | None, Some (mode, _) -> mode
                  | Some mode, Some (declared, _) when mode = declared -> mode
                  | Some mode, Some (declared, line) ->
                      let span =
                        { Syntax.start_pos = { line; column = 1 };
                          end_pos = { line; column = 1 } }
                      in
                      let error : Typed.error =
                        { code = "KARD-E2470";
                          span;
                          message =
                            Printf.sprintf
                              "the source declares MODE %s (line %d) but the caller \
                               requested mode %s; remove one of them"
                              (Backend_artifacts.string_of_residual_mode declared)
                              line
                              (Backend_artifacts.string_of_residual_mode mode) }
                      in
                      refuse error
                in
                compile_vector_sc_legs ~name ~residual_mode ~path legs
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
            (* The honesty stamp is selected by explicit directives only: the
               caller's flag (a CLI [--mode]), the source's own [MODE ...]
               line, or the general default. The old behavior -- sniffing the
               whole source, comments included, for "fixture-residual" /
               "mode: fixture" substrings -- is gone: a copied comment must
               not flip an artifact's class. A flag and a directive that
               disagree is a located refusal, never a silent pick. *)
            match residual_mode, legs.mode with
            | None, None -> Backend_artifacts.Residual
            | Some mode, None -> mode
            | None, Some (mode, _) -> mode
            | Some mode, Some (declared, _) when mode = declared -> mode
            | Some mode, Some (declared, line) ->
                let span =
                  { Syntax.start_pos = { line; column = 1 };
                    end_pos = { line; column = 1 } }
                in
                let error : Typed.error =
                  { code = "KARD-E2470";
                    span;
                    message =
                      Printf.sprintf
                        "the source declares MODE %s (line %d) but the caller \
                         requested mode %s; remove one of them"
                        (Backend_artifacts.string_of_residual_mode declared)
                        line
                        (Backend_artifacts.string_of_residual_mode mode) }
                in
                refuse error
          in
          compile_vector_sc_legs ~name ~residual_mode ~path legs
      | Error vec_err -> raise (Invalid_argument vec_err)))


(** Public headerless compile — unchanged signature. *)
let compile_without_header ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization
    ?fc05_specialization ?residual_mode (src : string) :
    Compile.compile_outcome =
  compile_without_header_impl ~name ~path ?fc01_specialization
    ?fc05_specialization ?residual_mode ~route_control:Auto src

(** Shared compilation body. Owned parse/check/lowering failures raise
    {!Typed.Refuse} with a structural {!Typed.error}. [compile_auto] rewrites
    that to the legacy [Invalid_argument] string; [compile_located] keeps the
    structure. Migration is handled at the public entry points so
    [compile_auto] can emit [Migration.located ~path] while [compile_located]
    keeps a structured [Migration.error].

    Narrowing / Script_argument public [compile] calls are wrapped in
    {!Typed_refusal_boundary.with_structured} so Surface keeps {!Typed.Refuse}
    while installed clients still see [Invalid_argument]. *)
let compile_body ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization
    ?fc05_specialization ?residual_mode ?(route_control = Auto) (src : string) :
    Compile.compile_outcome =
  let expected = match route_control with Expected _ -> true | Auto -> false in
  match Narrowing.split src with
  | Error error -> refuse error
  | Ok (Some _) when expected ->
      refuse
        { Typed.code = "KARD-E2400";
          span =
            { Syntax.start_pos = { line = 1; column = 1 };
              end_pos = { line = 1; column = 1 } };
          message = "checked program is not the canonical flagship plan" }
  | Ok (Some split) when Constr_case.owns split ->
      Constr_case.compile ~path split
  | Ok (Some split) ->
      Typed_refusal_boundary.with_structured (fun () ->
          Narrowing.compile ~path split)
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
              Script_argument.compile ~path split)
      | Ok None ->
          compile_without_header_impl ~name ~path ?fc01_specialization
            ?fc05_specialization ?residual_mode ~route_control src)

let compile_auto ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization
    ?fc05_specialization ?residual_mode (src : string) :
    Compile.compile_outcome =
  match Migration.detect src with
  | Some hit -> raise (Invalid_argument (Migration.located ~path hit))
  | None -> (
      try
        compile_body ~name ~path ?fc01_specialization ?fc05_specialization
          ?residual_mode ~route_control:Auto src
      with Typed.Refuse error ->
        raise (Invalid_argument (Typed.string_of_error error)))

(** Additive structured entry. Same route as [compile_auto], but owned
    refusals stay as native diagnostics with exact spans — no
    span-from-message salvage. *)
let compile_located ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization ?fc05_specialization
    ?residual_mode (src : string) : Compile.compile_outcome =
  match Migration.detect src with
  | Some hit -> Constr_case.outcome_of_error path (Migration.error hit)
  | None -> (
      try
        compile_body ~name ~path ?fc01_specialization ?fc05_specialization
          ?residual_mode ~route_control:Auto src
      with Typed.Refuse error -> Constr_case.outcome_of_error path error)

(** Thin additive flagship entry: threads [Expected expected_route] through
    {!compile_body} / {!compile_without_header_impl}. Raises [Invalid_argument]
    like {!compile_auto}. Does not take [name] or [residual_mode]: Expected
    ownership never reaches the vector residual that consumes them. *)
let compile_expected_route ~expected_route
    ?(path = public_fc03_default_path) ?fc01_specialization
    ?fc05_specialization (src : string) : Compile.compile_outcome =
  match Migration.detect src with
  | Some hit -> raise (Invalid_argument (Migration.located ~path hit))
  | None -> (
      try
        compile_body ~path ?fc01_specialization ?fc05_specialization
          ~route_control:(Expected expected_route) src
      with Typed.Refuse error ->
        raise (Invalid_argument (Typed.string_of_error error)))
