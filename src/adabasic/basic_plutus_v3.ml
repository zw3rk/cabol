(** EP-ADABASIC M4: the Plutus V3 primitive surface as a source module.

    The shipped [src/adabasic/lib/PlutusV3.abas] (embedded in the binary
    by [Basic_embedded_lib], imported by [TARGET PlutusV3]) declares the
    6 context fields and the 36 intrinsics. Each declaration names its
    types, the compiler primitive it is bound to, and the purpose it
    requires:

    {[
      DECLARE FIELD Signers AS LIST OF PaymentKeyHash PRIMITIVE signers
        READS TRANSACTION
      DECLARE INTRINSIC SIGNER_PRESENT(Signers AS LIST OF PaymentKeyHash,
        Signer AS PaymentKeyHash) AS Boolean PRIMITIVE signer_present
        READS NOTHING
    ]}

    The DECLARE form is provisional and lives in this module alone.
    Declaration keywords are soft (matched as words, any case). The
    declared types are descriptive — the bespoke OCaml checkers stay
    authoritative for operand laws — but every type word must come from
    a fixed vocabulary, so a misspelled type breaks the table loudly.
    The source NAMES and the REQUIREMENTS live here alone: the checker
    dispatches and gates through [find_intrinsic] and [find_field].

    The shipped text is a constant, so a parse failure is an internal
    defect ([Shipped_module_defect], ABAS-E2313 — the M1 reservation of
    ABAS-E2313..14, spent here), guarded by the M4 suite: every
    declared name must dispatch to its checker and gate on its class. *)

module Core = Basic_core

(* The read requirement each declaration carries. Canonical home of
   the M1 read-table requirement ([Basic_purpose_read] aliases it). *)
type requirement =
  | No_context
  | Transaction
  | Redeemer
  | Named of Core.purpose

type intrinsic =
  | Signer_present
  | Has_signer
  | Validity_starts_at_or_after
  | Output_paid_to
  | Transaction_signed_by
  | Transaction_redeemer_message
  | Transaction_authority_spent
  | Transaction_mints_exactly_one
  | Transaction_validity_starts_at_or_after
  | Transaction_validity_starts_after
  | Value_paid_to_at_least
  | Sha2_256_eq
  | Outputs_pay_asset_at_least
  | Inputs_pay_asset_at_least
  | Mints_asset_at_least
  (* Residual-closure 2026-10-05 stage R4 lane R4MV: the spending-side
     exact-quantity mint read (the equality twin of Mints_asset_at_least). *)
  | Mints_asset_exactly
  | Output_paid_any_asset
  | Continuation_datum_int_at_least
  | Continuation_datum_bytes_equal
  | Own_script_credential_eq
  | Outputs_pay_asset_at_least_own_script
  | Output_paid_any_asset_own_script
  | Reward_credential_eq
  | Reward_pays_to_key
  | Reward_withdrawn_present
  | Reward_withdrawn_at_least
  | Mints_own_asset_at_least
  | Mints_own_asset_present
  | Mints_own_assets_exactly
  | Cert_at_index
  | Cert_credential_is
  | Voter_is_committee
  | Voter_is_drep
  | Voter_is_stake_pool
  | Voter_credential_is
  | Proposal_deposit_at_least
  | Proposal_action_is

type field =
  | Script
  | Redeemer
  | Validity_end
  | Signers
  | Validity_start
  | Datum

type primitive =
  | Intrinsic of intrinsic
  | Field of field

type entry = {
  name : string;
  requirement : requirement;
  primitive : primitive;
  params : (string * string) list;
  return_type : string;
}

type error = Syntax.error

let malformed = "ABAS-E2313"
let key = String.lowercase_ascii

let error_at span message = Error { Syntax.code = malformed; message; span }

exception Shipped_module_defect of string

(* ------------------------------------------------------------------ *)
(* Atoms: one logical line as matchable words                           *)

type atom = {
  text : string;
  span : Syntax.span;
  is_punct : bool;
}

let atoms_of_line (line : Syntax.logical_line) =
  List.map
    (fun token ->
      let span = Syntax.token_span token in
      match Syntax.token_kind token with
      | Syntax.Punctuation Syntax.LParen ->
          { text = "("; span; is_punct = true }
      | Syntax.Punctuation Syntax.RParen ->
          { text = ")"; span; is_punct = true }
      | Syntax.Punctuation Syntax.Comma -> { text = ","; span; is_punct = true }
      | Syntax.Identifier text | Syntax.Integer text ->
          { text; span; is_punct = false }
      | Syntax.Keyword keyword ->
          { text = Syntax.keyword_name keyword; span; is_punct = false }
      | Syntax.String text -> { text; span; is_punct = false }
      | Syntax.Punctuation _ | Syntax.Operator _ ->
          { text = "?"; span; is_punct = true })
    (Syntax.logical_tokens line)

let word_at (atoms : atom list) =
  match atoms with
  | atom :: _ when not atom.is_punct -> Some atom
  | _ -> None

let expect_word (atoms : atom list) expected what line_span =
  match atoms with
  | atom :: rest
    when (not atom.is_punct) && String.equal (key atom.text) expected ->
      Ok rest
  | atom :: _ ->
      error_at atom.span
        (Printf.sprintf "PlutusV3 module: expected %s, found %S" what
           atom.text)
  | [] ->
      error_at line_span
        (Printf.sprintf "PlutusV3 module: expected %s" what)

let expect_punct (atoms : atom list) expected what line_span =
  match atoms with
  | atom :: rest when atom.is_punct && String.equal atom.text expected ->
      Ok rest
  | atom :: _ ->
      error_at atom.span
        (Printf.sprintf "PlutusV3 module: expected %s, found %S" what
           atom.text)
  | [] ->
      error_at line_span
        (Printf.sprintf "PlutusV3 module: expected %s" what)

let take_word (atoms : atom list) what line_span =
  match atoms with
  | atom :: rest when not atom.is_punct -> Ok (atom, rest)
  | atom :: _ ->
      error_at atom.span
        (Printf.sprintf "PlutusV3 module: expected %s, found %S" what
           atom.text)
  | [] ->
      error_at line_span
        (Printf.sprintf "PlutusV3 module: expected %s" what)

(* ------------------------------------------------------------------ *)
(* Types, requirements, primitives                                      *)

(* Every type word must come from this vocabulary: the builtin type
   spellings, LIST (only as LIST OF <element>), and three conceptual
   words the declarations need (ScriptContext projections, the Datum
   sugar whose record type varies, the governance kind word). *)
let known_type_word = function
  | "integer" | "int" | "boolean" | "bool" | "bytestring" | "bytes"
  | "posixtime" | "lovelace" | "paymentkeyhash" | "pubkeyhash" | "txid"
  | "credential" | "txoutput" | "scriptcontext" | "datum"
  | "governanceaction" | "list" ->
      true
  | _ -> false

(* One alternative: <word> [OF <word>]. Renders with source spacing. *)
let parse_type_alternative (atoms : atom list) line_span =
  match take_word atoms "a type" line_span with
  | Error _ as error -> error
  | Ok (head, rest) ->
      if not (known_type_word (key head.text)) then
        error_at head.span
          (Printf.sprintf "PlutusV3 module: unknown type %S" head.text)
      else
        let is_list = String.equal (key head.text) "list" in
        let is_of = function
          | atom :: _ when (not atom.is_punct)
                            && String.equal (key atom.text) "of" ->
              true
          | _ -> false
        in
        if is_list && not (is_of rest) then
          error_at head.span
            "PlutusV3 module: LIST takes an element type (LIST OF <type>)"
        else if (not is_list) && is_of rest then
          error_at head.span
            (Printf.sprintf "PlutusV3 module: only LIST takes OF (%S does not)"
               head.text)
        else if not (is_of rest) then Ok (head.text, rest)
        else
          match rest with
          | _ :: after_of -> (
              match take_word after_of "an element type" line_span with
              | Error _ as error -> error
              | Ok (element, rest) ->
                  if not (known_type_word (key element.text)) then
                    error_at element.span
                      (Printf.sprintf "PlutusV3 module: unknown type %S"
                         element.text)
                  else if String.equal (key element.text) "list" then
                    error_at element.span
                      "PlutusV3 module: nested LIST types are not declared"
                  else Ok (head.text ^ " OF " ^ element.text, rest))
          | [] -> error_at line_span "PlutusV3 module: expected an element type"

let parse_type (atoms : atom list) line_span =
  let rec alternatives reversed atoms =
    match parse_type_alternative atoms line_span with
    | Error _ as error -> error
    | Ok (alternative, rest) -> (
        match rest with
        | atom :: after_or
          when (not atom.is_punct) && String.equal (key atom.text) "or" -> (
            match word_at after_or with
            | None -> error_at line_span "PlutusV3 module: expected a type"
            | Some _ ->
                alternatives (alternative :: reversed) after_or)
        | _ -> Ok (String.concat " OR " (List.rev (alternative :: reversed)), rest))
  in
  alternatives [] atoms

let requirement_of_text text =
  match key text with
  | "nothing" -> Some No_context
  | "transaction" -> Some Transaction
  | "redeemer" -> Some Redeemer
  | "spending" -> Some (Named Core.Spending)
  | "minting" -> Some (Named Core.Minting)
  | "rewarding" -> Some (Named Core.Rewarding)
  | "certifying" -> Some (Named Core.Certifying)
  | "voting" -> Some (Named Core.Voting)
  | "proposing" -> Some (Named Core.Proposing)
  | _ -> None

let primitive_of_text text =
  let intrinsic primitive = Some (Intrinsic primitive) in
  match key text with
  | "signer_present" -> intrinsic Signer_present
  | "has_signer" -> intrinsic Has_signer
  | "validity_starts_at_or_after" -> intrinsic Validity_starts_at_or_after
  | "output_paid_to" -> intrinsic Output_paid_to
  | "transaction_signed_by" -> intrinsic Transaction_signed_by
  | "transaction_redeemer_message" -> intrinsic Transaction_redeemer_message
  | "transaction_authority_spent" -> intrinsic Transaction_authority_spent
  | "transaction_mints_exactly_one" -> intrinsic Transaction_mints_exactly_one
  | "transaction_validity_starts_at_or_after" ->
      intrinsic Transaction_validity_starts_at_or_after
  | "transaction_validity_starts_after" ->
      intrinsic Transaction_validity_starts_after
  | "value_paid_to_at_least" -> intrinsic Value_paid_to_at_least
  | "sha2_256_eq" -> intrinsic Sha2_256_eq
  | "outputs_pay_asset_at_least" -> intrinsic Outputs_pay_asset_at_least
  | "inputs_pay_asset_at_least" -> intrinsic Inputs_pay_asset_at_least
  | "mints_asset_at_least" -> intrinsic Mints_asset_at_least
  | "mints_asset_exactly" -> intrinsic Mints_asset_exactly
  | "output_paid_any_asset" -> intrinsic Output_paid_any_asset
  | "continuation_datum_int_at_least" ->
      intrinsic Continuation_datum_int_at_least
  | "continuation_datum_bytes_equal" ->
      intrinsic Continuation_datum_bytes_equal
  | "own_script_credential_eq" -> intrinsic Own_script_credential_eq
  | "outputs_pay_asset_at_least_own_script" ->
      intrinsic Outputs_pay_asset_at_least_own_script
  | "output_paid_any_asset_own_script" ->
      intrinsic Output_paid_any_asset_own_script
  | "reward_credential_eq" -> intrinsic Reward_credential_eq
  | "reward_pays_to_key" -> intrinsic Reward_pays_to_key
  | "reward_withdrawn_present" -> intrinsic Reward_withdrawn_present
  | "reward_withdrawn_at_least" -> intrinsic Reward_withdrawn_at_least
  | "mints_own_asset_at_least" -> intrinsic Mints_own_asset_at_least
  | "mints_own_asset_present" -> intrinsic Mints_own_asset_present
  | "mints_own_assets_exactly" -> intrinsic Mints_own_assets_exactly
  | "cert_at_index" -> intrinsic Cert_at_index
  | "cert_credential_is" -> intrinsic Cert_credential_is
  | "voter_is_committee" -> intrinsic Voter_is_committee
  | "voter_is_drep" -> intrinsic Voter_is_drep
  | "voter_is_stake_pool" -> intrinsic Voter_is_stake_pool
  | "voter_credential_is" -> intrinsic Voter_credential_is
  | "proposal_deposit_at_least" -> intrinsic Proposal_deposit_at_least
  | "proposal_action_is" -> intrinsic Proposal_action_is
  | "script" -> Some (Field Script)
  | "redeemer" -> Some (Field Redeemer)
  | "validity_end" -> Some (Field Validity_end)
  | "signers" -> Some (Field Signers)
  | "validity_start" -> Some (Field Validity_start)
  | "datum" -> Some (Field Datum)
  | _ -> None

(* ------------------------------------------------------------------ *)
(* Declarations                                                         *)

type declaration = {
  name : string;
  span : Syntax.span;
  params : (string * string) list;
  return_type : string;
  primitive : primitive;
  requirement : requirement;
  is_field : bool;
}

let ( let* ) = Result.bind

let parse_requirement (atoms : atom list) line_span =
  let* word, rest = take_word atoms "a READS requirement" line_span in
  match requirement_of_text word.text with
  | Some requirement -> Ok (requirement, rest)
  | None ->
      error_at word.span
        (Printf.sprintf
           "PlutusV3 module: READS takes NOTHING, TRANSACTION, REDEEMER \
            or a purpose; %S is none of those" word.text)

let parse_primitive (atoms : atom list) line_span =
  let* word, rest = take_word atoms "a PRIMITIVE name" line_span in
  match primitive_of_text word.text with
  | Some primitive -> Ok (primitive, rest)
  | None ->
      error_at word.span
        (Printf.sprintf "PlutusV3 module: unknown primitive %S" word.text)

let parse_params (atoms : atom list) line_span =
  let rec params reversed atoms =
    let* name, rest = take_word atoms "a parameter name" line_span in
    let* rest = expect_word rest "as" "AS" line_span in
    let* typ, rest = parse_type rest line_span in
    let param = (name.text, typ) in
    match rest with
    | atom :: after when atom.is_punct && String.equal atom.text "," ->
        params (param :: reversed) after
    | _ -> Ok (List.rev (param :: reversed), rest)
  in
  match atoms with
  | atom :: _ when atom.is_punct && String.equal atom.text ")" ->
      Ok ([], atoms)
  | _ -> params [] atoms

let parse_field (atoms : atom list) line_span =
  let* name, rest = take_word atoms "a field name" line_span in
  let* rest = expect_word rest "as" "AS" line_span in
  let* typ, rest = parse_type rest line_span in
  let* rest = expect_word rest "primitive" "PRIMITIVE" line_span in
  let* primitive, rest = parse_primitive rest line_span in
  let* rest = expect_word rest "reads" "READS" line_span in
  let* requirement, rest = parse_requirement rest line_span in
  match primitive with
  | Field _ ->
      Ok
        ({ name = name.text; span = name.span; params = []; return_type = typ;
           primitive; requirement; is_field = true }, rest)
  | Intrinsic _ ->
      error_at name.span
        "PlutusV3 module: a FIELD binds a field primitive, not an intrinsic"

let parse_intrinsic (atoms : atom list) line_span =
  let* name, rest = take_word atoms "an intrinsic name" line_span in
  let* rest = expect_punct rest "(" "'('" line_span in
  let* params, rest = parse_params rest line_span in
  let* rest = expect_punct rest ")" "')'" line_span in
  let* rest = expect_word rest "as" "AS" line_span in
  let* typ, rest = parse_type rest line_span in
  let* rest = expect_word rest "primitive" "PRIMITIVE" line_span in
  let* primitive, rest = parse_primitive rest line_span in
  let* rest = expect_word rest "reads" "READS" line_span in
  let* requirement, rest = parse_requirement rest line_span in
  match primitive with
  | Intrinsic _ ->
      Ok
        ({ name = name.text; span = name.span; params; return_type = typ;
           primitive; requirement; is_field = false }, rest)
  | Field _ ->
      error_at name.span
        "PlutusV3 module: an INTRINSIC binds an intrinsic primitive, not a field"

let line_span filename line (atoms : atom list) =
  match atoms with
  | atom :: _ -> atom.span
  | [] -> (
      match Syntax.logical_tokens line with
      | token :: _ -> Syntax.token_span token
      | [] ->
          let position = { Syntax.filename; line = 0; column = 0 } in
          { Syntax.start = position; stop = position })

type line_kind =
  | Blank
  | Header
  | Footer
  | Declare of declaration

let parse_line filename (line : Syntax.logical_line) =
  let atoms = atoms_of_line line in
  let span = line_span filename line atoms in
  match atoms with
  | [] -> Ok Blank
  | { text; _ } :: rest when String.equal (key text) "module" -> (
      (* MODULE <name>: the wrapper; the name is cosmetic. *)
      match rest with
      | [ name ] when not name.is_punct -> Ok Header
      | _ -> error_at span "PlutusV3 module: expected MODULE <name>")
  | { text; _ } :: rest when String.equal (key text) "end" -> (
      match rest with
      | [ name ] when String.equal (key name.text) "module" -> Ok Footer
      | _ -> error_at span "PlutusV3 module: expected END MODULE")
  | { text; _ } :: rest when String.equal (key text) "declare" -> (
      match rest with
      | { text = kind; _ } :: after when String.equal (key kind) "field" -> (
          match parse_field after span with
          | Error _ as error -> error
          | Ok (declaration, []) -> Ok (Declare declaration)
          | Ok (_, atom :: _) ->
              error_at atom.span
                (Printf.sprintf "PlutusV3 module: trailing %S" atom.text))
      | { text = kind; _ } :: after
        when String.equal (key kind) "intrinsic" -> (
          match parse_intrinsic after span with
          | Error _ as error -> error
          | Ok (declaration, []) -> Ok (Declare declaration)
          | Ok (_, atom :: _) ->
              error_at atom.span
                (Printf.sprintf "PlutusV3 module: trailing %S" atom.text))
      | _ -> error_at span "PlutusV3 module: DECLARE takes FIELD or INTRINSIC")
  | atom :: _ ->
      error_at atom.span
        (Printf.sprintf
           "PlutusV3 module: expected MODULE, DECLARE or END MODULE; found %S"
           atom.text)

let parse ~filename source =
  match Syntax.lex ~filename source with
  | Error error -> Error error
  | Ok lines -> (
      let rec walk reversed = function
        | [] -> Ok (List.rev reversed)
        | line :: rest -> (
            match parse_line filename line with
            | Error _ as error -> error
            | Ok Blank -> walk reversed rest
            | Ok kind -> walk (kind :: reversed) rest)
      in
      match walk [] lines with
      | Error _ as error -> error
      | Ok kinds -> (
          let declarations =
            List.filter_map
              (function Declare declaration -> Some declaration | _ -> None)
              kinds
          in
          let without_blanks = kinds in
          match without_blanks with
          | Header :: rest -> (
              match List.rev rest with
              | Footer :: _ -> Ok declarations
              | _ ->
                  let span =
                    match lines with
                    | [] ->
                        let position =
                          { Syntax.filename; line = 1; column = 1 }
                        in
                        { Syntax.start = position; stop = position }
                    | _ ->
                        let last = List.nth lines (List.length lines - 1) in
                        line_span filename last (atoms_of_line last)
                  in
                  error_at span "PlutusV3 module: expected END MODULE")
          | _ ->
              error_at
                (match lines with
                | line :: _ -> line_span filename line (atoms_of_line line)
                | [] ->
                    let position =
                      { Syntax.filename; line = 1; column = 1 }
                    in
                    { Syntax.start = position; stop = position })
                "PlutusV3 module: expected MODULE <name>"))

(* ------------------------------------------------------------------ *)
(* The table                                                            *)

module String_map = Map.Make (String)

type table = entry String_map.t

let build declarations =
  let rec walk table = function
    | [] -> Ok table
    | (declaration : declaration) :: rest ->
        let name_key = key declaration.name in
        if String_map.mem name_key table then
          error_at declaration.span
            (Printf.sprintf "PlutusV3 module: duplicate declaration %S"
               declaration.name)
        else
          let entry =
            { name = declaration.name;
              requirement = declaration.requirement;
              primitive = declaration.primitive;
              params = declaration.params;
              return_type = declaration.return_type }
          in
          walk (String_map.add name_key entry table) rest
  in
  walk String_map.empty declarations

let defect message = raise (Shipped_module_defect message)

let shipped_source () =
  match Basic_embedded_lib.find "PlutusV3" with
  | Some text -> text
  | None ->
      defect
        (Printf.sprintf "[%s] the shipped PlutusV3.abas is missing from the \
                         embedded library" malformed)

let table_lazy : table Lazy.t =
  lazy
    (match parse ~filename:"PlutusV3.abas" (shipped_source ()) with
    | Error error -> defect (Syntax.error_to_string error)
    | Ok declarations -> (
        match build declarations with
        | Error error -> defect (Syntax.error_to_string error)
        | Ok table -> table))

let table () = Lazy.force table_lazy

(* TARGET PlutusV3 imports this module: forcing the table at check
   entry ties the primitive surface to the target. *)
let require_target () = ignore (table ())

let find name = String_map.find_opt (key name) (table ())

let find_intrinsic name =
  match find name with
  | Some ({ primitive = Intrinsic _; _ } as entry) -> Some entry
  | _ -> None

let find_field name =
  match find name with
  | Some ({ primitive = Field _; _ } as entry) -> Some entry
  | _ -> None
