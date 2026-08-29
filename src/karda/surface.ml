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
      raise (Invalid_argument (Typed.string_of_error error))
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

let canonical_route (program : Syntax.program) : canonical_route =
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
            raise (Invalid_argument (Typed.string_of_error default_error))

(** A [Diagnostic.loc] for a statement's span, for warnings that point into
    the source the caller compiled. *)
let statement_primary path (statement : Syntax.statement Syntax.located) :
    Diagnostic.loc =
  { Diagnostic.filename = path;
    line_start = statement.Syntax.span.Syntax.start_pos.Syntax.line;
    line_end = statement.Syntax.span.Syntax.end_pos.Syntax.line;
    col_start = statement.Syntax.span.Syntax.start_pos.Syntax.column - 1;
    col_end = statement.Syntax.span.Syntax.end_pos.Syntax.column - 1 }

(** The older routes, unchanged: no declaration header was present. Split out
    so the header dispatch in {!compile_auto} is one decision rather than an
    interleaving.

    Prefer the bounded, semantically recognized canonical FC01/FC03/FC05 plan
    and route it through the existing live teaching-ScriptContext residual.
    FC01 and FC05 require explicit compile-time teaching specialization; remaining
    well-typed canonical programs retain the exact K1B fail-closed diagnostic.
    Otherwise preserve the vector residual SC → TABLE/SCHEMA residual path. A
    source containing a vector candidate never falls back after a vector
    diagnostic. Fixture residual demos stamp Fixture_residual. *)
let compile_without_header ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization
    ?fc05_specialization ?residual_mode (src : string) :
    Compile.compile_outcome =
  match Syntax.parse src with
  | Ok ((_ :: _) as program)
    when Semantic_specialization.classify program = None
         && family_policy_of program <> None ->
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
                     raise (Invalid_argument (Typed.string_of_error error))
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
                       raise (Invalid_argument (Typed.string_of_error error)))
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
  | Ok ((first_statement :: _) as program) ->
      (* The enrolled always-accept policy reached this arm, so the family
         recogniser declined the program: something sits beside the policy
         statement. Dead code or a second policy next to "no condition" says
         something different from "no condition" -- refuse it where it was
         written rather than lowering a program only partly understood. *)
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
              raise (Invalid_argument (Typed.string_of_error error))
          | _ -> ())
        program;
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
                     ~specialization src
                 with
                 | Error error ->
                     raise (Invalid_argument (Fc01_live.string_of_error error))
                 | Ok plan ->
                     (match Fc01_live.compile plan with
                      | Error error ->
                          raise (Invalid_argument (Fc01_live.string_of_error error))
                      | Ok compiled ->
                          (* Baking is never silent: the paid leg still takes
                             the beneficiary and the minimum as compile-time
                             constants where the source reads
                             datum.beneficiary / datum.amount (no
                             bound-variable paid fragment exists in the shared
                             backend yet). The deadline IS read from the
                             datum, and the artifact was cross-validated
                             against the stated specialization -- but the
                             artifact says so, loudly. *)
                          { artifacts = Some (Fc01_live.artifact compiled);
                            diagnostics =
                              [ Diagnostic.warning ~code:"KARD-W2401"
                                  ~message:
                                    ("FC01 live residual bakes the compile-time \
                                     beneficiary and minimum into the paid-output \
                                     leg where the source reads the datum; the \
                                     deadline is enforced from the datum. The \
                                     baked values were cross-validated against \
                                     the compiled program at compile time.")
                                  ~primary:(statement_primary path first_statement)
                                  ~origin:Diagnostic.Lowering ~language_id:"karda" ()
                              ] })))
       | `Fc03 ->
        (match
           Fc03_live.lower_source ~path ~guard_id:public_fc03_guard_id
             ~maximum:(Z.of_int 8) src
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
                     ~specialization src
                 with
                 | Error error ->
                     raise (Invalid_argument (Fc05_live.string_of_error error))
                 | Ok plan ->
                     (match Fc05_live.compile plan with
                      | Error error ->
                          raise (Invalid_argument (Fc05_live.string_of_error error))
                      | Ok compiled ->
                          (* Same honesty note as FC01, plus the signer keys:
                             the shared signer fragment enforces the declared
                             signer bound only in its literal-key form, so the
                             beneficiary/custodian signer legs and the paid
                             leg bake the CLI values. The deadline is datum
                             read; the baked values were cross-validated. *)
                          { artifacts = Some (Fc05_live.artifact compiled);
                            diagnostics =
                              [ Diagnostic.warning ~code:"KARD-W2450"
                                  ~message:
                                    ("FC05 live residual bakes the compile-time \
                                     beneficiary, custodian and minimum into the \
                                     signer and paid-output legs where the source \
                                     reads the datum; the deadline is enforced \
                                     from the datum. The baked values were \
                                     cross-validated against the compiled program \
                                     at compile time.")
                                  ~primary:(statement_primary path first_statement)
                                  ~origin:Diagnostic.Lowering ~language_id:"karda" ()
                              ] })))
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
                 raise (Invalid_argument (Array_live.string_of_error error))
             | Ok compiled ->
                 { artifacts = Some (Array_live.artifact compiled);
                   diagnostics = [] })
         | Error error ->
             raise (Invalid_argument (Array_live.string_of_error error)))
       | `Unsupported ->
        let error : Typed.error =
          { code = "KARD-E2213";
            span = first_statement.Syntax.span;
            message =
              "canonical lowering through Surface.compile_auto is not yet supported" }
        in
        raise (Invalid_argument (Typed.string_of_error error)))
  | Ok [] | Error _ ->
      match parse_vector_sc_legs src with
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
                raise (Invalid_argument (Typed.string_of_error error))
          in
          compile_vector_sc_legs ~name ~residual_mode ~path legs
      | Error vec_err ->
          (* R5: fail closed. There is no fallback into the retired table
             parser, so a malformed array program keeps its own located array
             diagnostic instead of being misread as migration input.

             Which of the two failures to report matters. The vector scanner
             is tried second and refuses anything it does not recognise with
             one generic sentence that names no line. For a canonical array
             program with a syntax error that sentence is actively
             misleading: it answers a question the source never asked, and it
             buries the array parser's own message, which does say where the
             program went wrong. So when the vector scanner's complaint is
             merely "this is not a vector program", defer to the array
             parser's located error. Sources that really are vector-leg form
             fail some other way and keep their own specific message. *)
          let vector_shape_rejected =
            vec_err = vector_shape_error
          in
          (match Syntax.parse src with
           | Error parse_error when vector_shape_rejected ->
               raise
                 (Invalid_argument (Syntax.string_of_parse_error parse_error))
           | _ -> raise (Invalid_argument vec_err))

(** The whole-source entry: the migration gate, then the narrowing surface,
    then the script-argument header, then the older routes.

    A source that names the one argument and narrows it (see [Narrowing])
    takes that route alone. A source with the previous round's declaration
    header (see [Script_argument]) keeps it, unchanged. A source with no
    declaration lines at all keeps the older routes. The dispatch is decided
    by signature: the narrowing surface's signatures are an argument
    declaration (`ctx: ScriptContext`), a record declaration, or a `$`
    narrowing line, any of which before the program; the previous round's
    signatures are its `purpose:`/`datum:`/`redeemer:` keywords. *)
let compile_auto ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization
    ?fc05_specialization ?residual_mode (src : string) :
    Compile.compile_outcome =
  (* R5: the retired tabular dialect is not Karda. Decide this first, so a
     tabular source is reported at its first significant tabular token rather
     than as a downstream array-syntax error. Sources the array language still
     owns are unaffected and keep their own located diagnostics. *)
  (match Migration.detect src with
   | Some hit -> raise (Invalid_argument (Migration.located ~path hit))
   | None -> ());
  match Narrowing.split src with
  | Error error -> raise (Invalid_argument (Typed.string_of_error error))
  | Ok (Some split) when Constr_case.owns split ->
      Constr_case.compile ~path split
  | Ok (Some split) -> Narrowing.compile ~path split
  | Ok None -> (
      match Script_argument.split src with
      | Error error -> raise (Invalid_argument (Typed.string_of_error error))
      | Ok (Some split) -> Script_argument.compile ~path split
      | Ok None ->
          compile_without_header ~name ~path ?fc01_specialization
            ?fc05_specialization ?residual_mode src)

(** {1 The same route, without the exception}

    [compile_auto] reports every rejection by raising [Invalid_argument] with
    a formatted message. That is its established contract and a good deal of
    the suite pins it, so it is left alone; changing it is a breaking change
    to a public API and belongs in its own reviewed step.

    It is still the wrong shape for a compiler entry point. An exception is
    not a diagnostic: it carries no code, no severity and no span that a
    caller can act on, so an editor or a build tool gets a string it must
    parse or an unhandled failure it must guess at. The other three family
    surfaces return [compile_outcome] with a located [Diagnostic], and the
    qualification ladder asks the same of Karda.

    So this route runs exactly the same compilation and converts the
    rejection back into the diagnostic it should have been. The location is
    recovered from the message because that is where it currently lives --
    [Typed.string_of_error] writes "line L, column C", [Migration.located]
    writes "path:L:C". Recovering it is salvage, not design: when
    [compile_auto] is migrated to return diagnostics directly, the spans
    should be carried structurally and this parsing should be deleted. *)

let recover_line (message : string) : int option =
  let len = String.length message in
  (* "line 12, column 4" -- what the typed checker and the parser emit. *)
  let rec find_word i =
    if i + 5 > len then None
    else if String.sub message i 5 = "line " then
      let rec digits j acc =
        if j < len && message.[j] >= '0' && message.[j] <= '9' then
          digits (j + 1) ((acc * 10) + (Char.code message.[j] - 48))
        else if j > i + 5 then Some acc
        else None
      in
      match digits (i + 5) 0 with Some n when n > 0 -> Some n | _ -> find_word (i + 1)
    else find_word (i + 1)
  in
  (* "some/path.karda:12:4:" -- what the migration guard emits. *)
  let rec find_colon i =
    if i >= len then None
    else if message.[i] = ':' then
      let rec digits j acc seen =
        if j < len && message.[j] >= '0' && message.[j] <= '9' then
          digits (j + 1) ((acc * 10) + (Char.code message.[j] - 48)) true
        else if seen && j < len && message.[j] = ':' && acc > 0 then Some acc
        else None
      in
      match digits (i + 1) 0 false with
      | Some n -> Some n
      | None -> find_colon (i + 1)
    else find_colon (i + 1)
  in
  match find_word 0 with Some n -> Some n | None -> find_colon 0

let contains_sub (hay : string) (needle : string) : bool =
  let nh = String.length hay and nn = String.length needle in
  let rec scan i =
    if i + nn > nh then false
    else if String.sub hay i nn = needle then true
    else scan (i + 1)
  in
  nn = 0 || scan 0

let recover_code (message : string) : string =
  let len = String.length message in
  let rec scan i =
    if i + 6 > len then "KARD-E0000"
    else if String.sub message i 6 = "KARD-E" then
      let rec digits j =
        if j < len && message.[j] >= '0' && message.[j] <= '9' then digits (j + 1)
        else j
      in
      let stop = digits (i + 6) in
      if stop > i + 6 then String.sub message i (stop - i) else scan (i + 1)
    else scan (i + 1)
  in
  scan 0

let compile_located ?(name = "Karda-surface-residual")
    ?(path = public_fc03_default_path) ?fc01_specialization ?fc05_specialization
    ?residual_mode (src : string) : Compile.compile_outcome =
  (* Constr-case owns structural Typed.error spans: never recover_line. *)
  (match Migration.detect src with
   | Some hit -> raise (Invalid_argument (Migration.located ~path hit))
   | None -> ());
  match Narrowing.split src with
  | Error error -> Constr_case.outcome_of_error path error
  | Ok (Some split) when Constr_case.owns split ->
      Constr_case.compile ~path split
  | Ok (Some split) -> (
      match
        try Ok (Narrowing.compile ~path split) with
        | Invalid_argument message -> Error message
      with
      | Ok outcome -> outcome
      | Error message ->
          let code = recover_code message in
          let origin =
            if String.length code > 7 && String.sub code 0 7 = "KARD-E2" then
              Cabol_backend.Diagnostic.Typing
            else Cabol_backend.Diagnostic.Parser
          in
          let primary =
            Option.map
              (fun line : Cabol_backend.Diagnostic.loc ->
                { filename = (if contains_sub message path then path else "");
                  line_start = line; line_end = line; col_start = 1;
                  col_end = 1 })
              (recover_line message)
          in
          { artifacts = None;
            diagnostics =
              [ Cabol_backend.Diagnostic.error ~code ~message ?primary
                  ~language_id:"karda" ~origin () ] })
  | Ok None -> (
      match
        try
          Ok
            (compile_auto ~name ~path ?fc01_specialization ?fc05_specialization
               ?residual_mode src)
        with Invalid_argument message -> Error message
      with
      | Ok outcome -> outcome
      | Error message ->
          let code = recover_code message in
          let origin =
            if String.length code > 7 && String.sub code 0 7 = "KARD-E2" then
              Cabol_backend.Diagnostic.Typing
            else Cabol_backend.Diagnostic.Parser
          in
          let primary =
            Option.map
              (fun line : Cabol_backend.Diagnostic.loc ->
                { filename = (if contains_sub message path then path else "");
                  line_start = line; line_end = line; col_start = 1;
                  col_end = 1 })
              (recover_line message)
          in
          { artifacts = None;
            diagnostics =
              [ Cabol_backend.Diagnostic.error ~code ~message ?primary
                  ~language_id:"karda" ~origin () ] })
