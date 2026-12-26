(** Unified 13-language dispatch seam — see the [.mli]. CABOL is
    delegated to its existing modules; the sibling frontends
    (PasCard, AdaBasic, CardaLog, Karda, CardaQL, uplC, SPADA, Forthano,
    LamAda, LinAda, AdaTalk, Obj-uplC) are served here
    through their real parse/check/lower routes. *)

include Frontend_kind

open Lsp.Types

module D = Cabol_backend.Diagnostic
module IR = Cabol_backend.Cardano_ir

type symbol = {
  name : string;
  kind : SymbolKind.t;
  kind_text : string;
  detail : string;
  range : Range.t;
  selection_range : Range.t;
  parent : string option;
}

let frontend_of_filename = of_filename
let frontend_of_language_id = of_language_id

(* ── Position conversion ─────────────────────────────────────────── *)

(** Every frontend now stores 0-based columns (Wave P0 canonical
    [Diagnostic.loc]) as UTF-8 byte columns, so LSP conversion is
    uniform: 1-based lines become 0-based, and content-aware forms
    convert byte columns to UTF-16 code units against the document
    line. The plain forms remain the legacy byte passthrough for
    content-less callers. *)
let pos_of (_f : frontend) ~(line : int) ~(col : int) : Position.t =
  Position.create ~line:(max 0 (line - 1)) ~character:(max 0 col)

(** Sanitized internal-error text for an unexpected exception: the
    bare [Failure]/[Invalid_argument] payload or a fixed phrase —
    never a raw [Printexc.to_string] constructor dump. *)
let internal_error_message = function
  | Failure msg -> "internal error: " ^ msg
  | Invalid_argument msg -> "internal error: " ^ msg
  | Assert_failure _ -> "internal error: assertion failure"
  | _ -> "internal error"

(** Backend message enriched with its [notes] and [help], so nothing
    the CLI prints is dropped on the LSP path. *)
let enriched_message (d : D.t) : string =
  let with_notes =
    List.fold_left
      (fun acc n -> acc ^ "\nnote: " ^ n)
      d.D.message d.D.notes
  in
  match d.D.help with
  | None -> with_notes
  | Some h -> with_notes ^ "\nhelp: " ^ h

let range_of_loc (f : frontend) (loc : D.loc) : Range.t =
  Range.create
    ~start:(pos_of f ~line:loc.D.line_start ~col:loc.D.col_start)
    ~end_:(pos_of f ~line:loc.D.line_end ~col:loc.D.col_end)

let range_of_span_f (f : frontend) (line1 : int)
    (col1 : int) (line2 : int) (col2 : int) : Range.t =
  Range.create
    ~start:(pos_of f ~line:line1 ~col:col1)
    ~end_:(pos_of f ~line:line2 ~col:col2)

let pos_of_in_content (content : string) ~(line : int) ~(col : int)
    : Position.t =
  let line0 = max 0 (line - 1) in
  Position.create ~line:line0
    ~character:
      (Lsp_protocol.utf16_col_of_utf8_byte_col
         (Lsp_protocol.line_at content line0) (max 0 col))

let range_of_loc_in_content_f (content : string) (loc : D.loc) : Range.t =
  Range.create
    ~start:(pos_of_in_content content ~line:loc.D.line_start ~col:loc.D.col_start)
    ~end_:(pos_of_in_content content ~line:loc.D.line_end ~col:loc.D.col_end)

let range_of_span_f_in_content (content : string) (line1 : int)
    (col1 : int) (line2 : int) (col2 : int) : Range.t =
  Range.create
    ~start:(pos_of_in_content content ~line:line1 ~col:col1)
    ~end_:(pos_of_in_content content ~line:line2 ~col:col2)

(** Convert a range whose columns are UTF-8 byte columns (as built
    by the legacy [pos_of] paths) to UTF-16 code units against
    [content]. Applied once at the public boundary so per-frontend
    builders keep their internal byte arithmetic. *)
let utf16_range_of_byte_range (content : string) (r : Range.t) : Range.t =
  let conv (pos : Position.t) =
    Position.create ~line:pos.line
      ~character:
        (Lsp_protocol.utf16_col_of_utf8_byte_col
           (Lsp_protocol.line_at content pos.line) pos.character)
  in
  Range.create ~start:(conv r.start) ~end_:(conv r.end_)

(** LSP [relatedInformation] from backend secondary spans. *)
let related_information_c (content_opt : string option) (f : frontend) (d : D.t) =
  let range_of loc =
    match content_opt with
    | None -> range_of_loc f loc
    | Some c -> range_of_loc_in_content_f c loc
  in
  List.map
    (fun (r : D.related_span) ->
      DiagnosticRelatedInformation.create
        ~location:
          (Location.create
             ~uri:(DocumentUri.of_path r.D.loc.D.filename)
             ~range:(range_of r.D.loc))
        ~message:r.D.message)
    d.D.related


(** LSP diagnostic from a backend diagnostic, honouring the
    frontend's column base. *)
let diag_of_backend_c (content_opt : string option) (f : frontend) (d : D.t) : Diagnostic.t =
  let severity =
    match d.D.severity with
    | D.Error -> DiagnosticSeverity.Error
    | D.Warning -> DiagnosticSeverity.Warning
    | D.Info -> DiagnosticSeverity.Information
    | D.Hint -> DiagnosticSeverity.Hint
  in
  let range =
    match d.D.primary with
    | Some loc ->
        (match content_opt with
         | None -> range_of_loc f loc
         | Some c -> range_of_loc_in_content_f c loc)
    | None ->
        Range.create
          ~start:(Position.create ~line:0 ~character:0)
          ~end_:(Position.create ~line:0 ~character:0)
  in
  let related = related_information_c content_opt f d in
  Diagnostic.create () ~range ~severity
    ~source:(language_id f)
    ~code:(`String d.D.code)
    ~message:(enriched_message d)
    ?relatedInformation:(match related with [] -> None | _ -> Some related)

let diag_of_backend f d = diag_of_backend_c None f d

let synth_diag (f : frontend) (message : string) : Diagnostic.t =
  let range =
    Range.create
      ~start:(Position.create ~line:0 ~character:0)
      ~end_:(Position.create ~line:0 ~character:0)
  in
  Diagnostic.create () ~range ~severity:DiagnosticSeverity.Error
    ~source:(language_id f) ~message

let synth_backend_diag (f : frontend) (message : string) : D.t =
  D.error ~code:"LSP-FRONTEND" ~message ~origin:D.Backend
    ~language_id:(language_id f) ()

(* ── Word scanning ───────────────────────────────────────────────── *)

let is_word_char (f : frontend) (c : char) : bool =
  let base =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9') || c = '_'
  in
  base
  || (match f with
      | Karda | Linada -> c = '.'
      | Forthano -> c = '-' || c = '?'
      | Lamada -> c = '-' || c = '?' || c = '!'
      | Adatalk -> c = ':'
      | Obj_uplc -> c = ':'
      | _ -> false)

(* R2: CRLF / lone-CR aware line splitting (shared with the CABOL
   protocol helpers) so sibling hover/completion/word extraction
   agree on line boundaries for every line-ending style. *)
let lines_of content = Lsp_protocol.split_lines content

let word_at (f : frontend) ~content ~line ~character : string option =
  if line < 0 || character < 0 then None
  else
    let lines = Array.of_list (lines_of content) in
    if line >= Array.length lines then None
    else
      let s = lines.(line) in
      (* [character] is an LSP UTF-16 code-unit column; the document
         is UTF-8 bytes — convert first (a column inside a surrogate
         pair clamps to that codepoint's start byte). *)
      let character =
        Lsp_protocol.utf8_byte_col_of_utf16_col s character
      in
      if character >= String.length s || not (is_word_char f s.[character])
      then None
      else begin
        let start = ref character in
        let finish = ref character in
        while !start > 0 && is_word_char f s.[!start - 1] do decr start done;
        while !finish < String.length s && is_word_char f s.[!finish] do
          incr finish
        done;
        if !start < !finish then
          Some (String.sub s !start (!finish - !start))
        else None
      end

(** Every whole-word occurrence of [name] in [content], as LSP
    ranges. Equality follows the frontend's case rules. *)
let occurrences (f : frontend) ~content (name : string) : Range.t list =
  let eq a b =
    if case_insensitive f
    then String.lowercase_ascii a = String.lowercase_ascii b
    else a = b
  in
  let acc = ref [] in
  List.iteri
    (fun li line ->
      let n = String.length line in
      let i = ref 0 in
      while !i < n do
        if is_word_char f line.[!i]
           && (!i = 0 || not (is_word_char f line.[!i - 1]))
        then begin
          let start = !i in
          while !i < n && is_word_char f line.[!i] do incr i done;
          let word = String.sub line start (!i - start) in
          if eq word name then
            acc :=
              Range.create
                ~start:(Position.create ~line:li ~character:start)
                ~end_:
                  (Position.create ~line:li ~character:(start + String.length word))
              :: !acc
        end else incr i
      done)
    (lines_of content);
  List.rev !acc

(** Range of the first occurrence of [name] at or after the given
    1-based source line (used to pin a decl's name token when the
    frontend loc points at the keyword). Falls back to [fallback]. *)
let name_range_at_or_after (f : frontend) ~content ~(from_line1 : int)
    (name : string) (fallback : Range.t) : Range.t =
  match occurrences f ~content name with
  | [] -> fallback
  | occs ->
      let from0 = max 0 (from_line1 - 1) in
      (match
         List.find_opt
           (fun (r : Range.t) -> r.start.line >= from0)
           occs
       with
       | Some r -> r
       | None -> fallback)

(** Symbol base name: CardaLog predicate symbols are [name/arity]. *)
let symbol_base_name (s : symbol) : string =
  match String.split_on_char '/' s.name with
  | base :: _ -> base
  | [] -> s.name

(* ── Keyword / builtin tables ────────────────────────────────────── *)
(* Curated from the frontends' own vocabularies: Pascard lex/check
   builtin names, Basic_v3.table keys + Basic lex keywords,
   Cardalog_vocab.builtin names, Karda_check PlutusV3.* names.    *)

let pascard_keywords =
  [
    ("program", "Program header");
    ("unit", "Library-unit header");
    ("uses", "Import a library unit");
    ("plutus", "Plutus version clause");
    ("begin", "Block start");
    ("end", "Block end");
    ("function", "Function declaration");
    ("procedure", "Procedure declaration");
    ("var", "Variable declarations");
    ("const", "Constant declarations");
    ("type", "Type declarations");
    ("record", "Record type");
    ("variant", "Variant (sum) type");
    ("case", "Case statement / variant type");
    ("of", "Of");
    ("for", "Bounded for loop");
    ("in", "In (collection membership)");
    ("do", "Do (loop body)");
    ("to", "To (bounded range loop)");
    ("downto", "Downto (bounded range loop)");
    ("if", "If statement");
    ("then", "Then branch");
    ("else", "Else branch");
    ("while", "While loop");
    ("repeat", "Repeat loop");
    ("until", "Until condition");
    ("require", "Require the validator to hold");
    ("accept", "Accept the transaction");
    ("reject", "Reject the transaction");
    ("list", "List type");
    ("option", "Option type");
    ("map", "Map type");
    ("fn", "Callback type");
    ("params", "Script parameters");
    ("constr", "Explicit constructor tag");
    ("fold", "Structural fold over Plutus Data");
    ("child", "Recursive fold child");
    ("children", "Recursive fold children");
    ("as", "Cast (as T)");
    ("div", "Integer division");
    ("mod", "Modulo");
    ("and", "Conjunction");
    ("or", "Disjunction");
    ("not", "Negation");
    ("interface", "Unit interface section");
    ("implementation", "Unit implementation section");
  ]

let pascard_builtins =
  [
    ("SignedBy", "Plutus builtin: key signed the transaction");
    ("AssetOf", "Plutus builtin: asset quantity in a Value");
    ("AdaOf", "Plutus builtin: lovelace in a Value");
    ("ValueLovelaceOf", "Plutus builtin: lovelace amount of a Value");
    ("ValuePaidToAtLeast", "Plutus builtin: outputs pay at least X to a key");
    ("ValueQtyOf", "Plutus builtin: quantity of an asset in a Value");
    ("OwnScriptHash", "Plutus builtin: the script's own currency symbol");
    ("Sha256Of", "Plutus builtin: SHA-256 of bytes");
    ("Sha256", "Plutus builtin: SHA-256 (Sha2_256)");
    ("Sha2_256", "Plutus builtin: SHA-2-256 hash");
    ("Sha3_256", "Plutus builtin: SHA-3-256 hash");
    ("Keccak_256", "Plutus builtin: Keccak-256 hash");
    ("Blake2b_256", "Plutus builtin: Blake2b-256 hash");
    ("Blake2b_224", "Plutus builtin: Blake2b-224 hash");
    ("Ripemd_160", "Plutus builtin: RIPEMD-160 hash");
    ("VerifyEd25519", "Plutus builtin: Ed25519 signature check");
    ("VerifyEcdsaSecp256k1", "Plutus builtin: ECDSA secp256k1 check");
    ("VerifySchnorrSecp256k1", "Plutus builtin: Schnorr secp256k1 check");
    ("ExpModInteger", "Plutus builtin: modular exponentiation");
    ("ConstrData", "Plutus builtin: build constructor Data");
    ("ListData", "Plutus builtin: build list Data");
    ("MapData", "Plutus builtin: build map Data");
    ("IData", "Plutus builtin: build integer Data");
    ("BData", "Plutus builtin: build bytes Data");
    ("UnConstrTag", "Plutus builtin: constructor index of Data");
    ("UnConstrFields", "Plutus builtin: fields of constructor Data");
    ("UnIData", "Plutus builtin: integer payload of Data");
    ("UnBData", "Plutus builtin: bytes payload of Data");
    ("UnListData", "Plutus builtin: list payload of Data");
    ("UnMapData", "Plutus builtin: map payload of Data");
    ("DatumByHash", "Plutus builtin: datum lookup by hash");
    ("TxDatumByHash", "Plutus builtin: TxInfo datum lookup");
    ("TxRedeemerOf", "Plutus builtin: redeemer lookup in TxInfo");
    ("RedeemerOf", "Plutus builtin: redeemer for a purpose");
    ("MintsExactlyOne", "Plutus builtin: mint exactly one token");
    ("MapEntries", "Plutus builtin: entries of a map");
    ("MapKeys", "Plutus builtin: keys of a map");
    ("MapAt", "Plutus builtin: lookup in a map");
    ("ListAt", "Plutus builtin: index into a list");
    ("ListRev", "Plutus builtin: reverse a list");
    ("Append", "Plutus builtin: append lists/bytes");
    ("Slice", "Plutus builtin: slice a byte string");
    ("ByteAt", "Plutus builtin: byte at index");
    ("ByteLength", "Plutus builtin: byte-string length");
    ("Length", "Plutus builtin: list length");
    ("Cons", "Plutus builtin: prepend to a list");
    ("MulDiv", "Plutus builtin: multiply-divide");
    ("IntegerToByteString", "Plutus builtin: integer to bytes");
    ("ByteStringToInteger", "Plutus builtin: bytes to integer");
    ("ShiftBytes", "Plutus builtin: shift a byte string");
    ("RotateBytes", "Plutus builtin: rotate a byte string");
    ("CountSetBits", "Plutus builtin: popcount");
    ("FindFirstSetBit", "Plutus builtin: first set bit");
    ("ReadBit", "Plutus builtin: read a bit");
    ("WriteBits", "Plutus builtin: write bits");
    ("ReplicateByte", "Plutus builtin: replicate a byte");
    ("ComplementBytes", "Plutus builtin: bitwise complement");
    ("BLSG1Add", "Plutus builtin: BLS G1 addition");
    ("BLSG1Neg", "Plutus builtin: BLS G1 negation");
    ("BLSG1ScalarMul", "Plutus builtin: BLS G1 scalar multiply");
    ("BLSG1Equal", "Plutus builtin: BLS G1 equality");
    ("BLSG1HashToGroup", "Plutus builtin: BLS hash to G1");
    ("BLSG1Compress", "Plutus builtin: BLS G1 compress");
    ("BLSG1Uncompress", "Plutus builtin: BLS G1 uncompress");
    ("BLSG2Add", "Plutus builtin: BLS G2 addition");
    ("BLSG2Neg", "Plutus builtin: BLS G2 negation");
    ("BLSG2ScalarMul", "Plutus builtin: BLS G2 scalar multiply");
    ("BLSG2Equal", "Plutus builtin: BLS G2 equality");
    ("BLSG2HashToGroup", "Plutus builtin: BLS hash to G2");
    ("BLSG2Compress", "Plutus builtin: BLS G2 compress");
    ("BLSG2Uncompress", "Plutus builtin: BLS G2 uncompress");
    ("BLSMillerLoop", "Plutus builtin: BLS Miller loop");
    ("BLSMulMlResult", "Plutus builtin: BLS ML multiplication");
    ("BLSFinalVerify", "Plutus builtin: BLS final verification");
  ]

let adabasic_keywords =
  [
    ("CONTRACT", "Contract header");
    ("TARGET", "Compilation target");
    ("END", "End of a block");
    ("VALIDATOR", "Validator subroutine");
    ("FUNCTION", "Function declaration");
    ("SUB", "Subroutine declaration");
    ("IMPORT", "Import a shared module");
    ("TYPE", "Record type declaration");
    ("ENUM", "Enumeration declaration");
    ("CONST", "Constant declaration");
    ("DIM", "Local variable declaration");
    ("AS", "Type ascription");
    ("LET", "Assignment");
    ("IF", "If statement");
    ("THEN", "Then branch");
    ("ELSEIF", "Else-if branch");
    ("ELSE", "Else branch");
    ("SELECT", "Select Case / Match List");
    ("CASE", "Case arm");
    ("FOR", "For loop");
    ("EACH", "For Each loop");
    ("NEXT", "Next iteration");
    ("TO", "To (loop bound)");
    ("STEP", "Step increment");
    ("IN", "In (membership / collection)");
    ("AT", "At (For Each index)");
    ("REQUIRE", "Require the validator to hold");
    ("INPUTS", "TxInfo inputs collection");
    ("OUTPUTS", "TxInfo outputs collection");
    ("SIGNERS", "TxInfo signers collection");
    ("ACCEPT", "Accept the transaction");
    ("REJECT", "Reject the transaction");
    ("RETURN", "Return from a function");
    ("CALL", "Call a subroutine");
    ("ADDRESSOF", "Address of a function (callback)");
    ("LIST", "List type");
    ("OPTION", "Option type");
    ("MAP", "Map type");
    ("OF", "Of (LIST OF / OPTION OF / MAP OF)");
    ("FOLD", "Fold over Plutus Data");
    ("CHILD", "Recursive fold child");
    ("CHILDREN", "Recursive fold children");
    ("PARAMETER", "Script parameter");
    ("CONTEXT", "Script context binding");
    ("SPENDING", "Spending purpose");
    ("MINTING", "Minting purpose");
    ("CERTIFYING", "Certifying purpose");
    ("REWARDING", "Rewarding purpose");
    ("VOTING", "Voting purpose");
    ("PROPOSING", "Proposing purpose");
    ("PRAGMA", "Compiler directive");
    ("SUPPRESS", "Suppress a check class");
    ("AND", "Conjunction");
    ("OR", "Disjunction");
    ("NOT", "Negation");
    ("MOD", "Modulo");
    ("TRUE", "Boolean true");
    ("FALSE", "Boolean false");
    ("NOTHING", "Nothing (empty option)");
    ("JUST", "Just (option value)");
  ]

let adabasic_builtins =
  [
    ("INT_TO_BYTES", "Plutus builtin: integer to bytes (sign, width, value)");
    ("BYTES_TO_INT", "Plutus builtin: bytes to integer");
    ("SHIFT_BYTES", "Plutus builtin: shift a byte string");
    ("ROTATE_BYTES", "Plutus builtin: rotate a byte string");
    ("READ_BIT", "Plutus builtin: read a bit");
    ("WRITE_BITS", "Plutus builtin: write bits");
    ("COUNT_SET_BITS", "Plutus builtin: popcount");
    ("FIND_FIRST_SET_BIT", "Plutus builtin: first set bit");
    ("REPLICATE_BYTE", "Plutus builtin: replicate a byte");
    ("RIPEMD_160", "Plutus builtin: RIPEMD-160 hash");
    ("EXP_MOD_INTEGER", "Plutus builtin: modular exponentiation");
    ("SHA2_256", "Plutus builtin: SHA-2-256 hash");
    ("SHA3_256", "Plutus builtin: SHA-3-256 hash");
    ("KECCAK_256", "Plutus builtin: Keccak-256 hash");
    ("BLAKE2B_256", "Plutus builtin: Blake2b-256 hash");
    ("BLAKE2B_224", "Plutus builtin: Blake2b-224 hash");
    ("VERIFY_ED25519", "Plutus builtin: Ed25519 signature check");
    ("VERIFY_ECDSA_SECP256K1", "Plutus builtin: ECDSA secp256k1 check");
    ("VERIFY_SCHNORR_SECP256K1", "Plutus builtin: Schnorr secp256k1 check");
    ("CONSTR_DATA", "Plutus builtin: build constructor Data");
    ("LIST_DATA", "Plutus builtin: build list Data");
    ("MAP_DATA", "Plutus builtin: build map Data");
    ("I_DATA", "Plutus builtin: build integer Data");
    ("B_DATA", "Plutus builtin: build bytes Data");
    ("UN_CONSTR_TAG", "Plutus builtin: constructor index of Data");
    ("UN_CONSTR_FIELDS", "Plutus builtin: fields of constructor Data");
    ("UN_I_DATA", "Plutus builtin: integer payload of Data");
    ("UN_B_DATA", "Plutus builtin: bytes payload of Data");
    ("UN_LIST_DATA", "Plutus builtin: list payload of Data");
    ("UN_MAP_DATA", "Plutus builtin: map payload of Data");
    ("BLS_G1_ADD", "Plutus builtin: BLS G1 addition");
    ("BLS_G1_NEG", "Plutus builtin: BLS G1 negation");
    ("BLS_G1_SCALAR_MUL", "Plutus builtin: BLS G1 scalar multiply");
    ("BLS_G1_EQUAL", "Plutus builtin: BLS G1 equality");
    ("BLS_G1_HASH_TO_GROUP", "Plutus builtin: BLS hash to G1");
    ("BLS_G1_COMPRESS", "Plutus builtin: BLS G1 compress");
    ("BLS_G1_UNCOMPRESS", "Plutus builtin: BLS G1 uncompress");
    ("BLS_G2_ADD", "Plutus builtin: BLS G2 addition");
    ("BLS_G2_NEG", "Plutus builtin: BLS G2 negation");
    ("BLS_G2_SCALAR_MUL", "Plutus builtin: BLS G2 scalar multiply");
    ("BLS_G2_EQUAL", "Plutus builtin: BLS G2 equality");
    ("BLS_G2_HASH_TO_GROUP", "Plutus builtin: BLS hash to G2");
    ("BLS_G2_COMPRESS", "Plutus builtin: BLS G2 compress");
    ("BLS_G2_UNCOMPRESS", "Plutus builtin: BLS G2 uncompress");
    ("BLS_MILLER_LOOP", "Plutus builtin: BLS Miller loop");
    ("BLS_MUL_ML_RESULT", "Plutus builtin: BLS ML multiplication");
    ("BLS_FINAL_VERIFY", "Plutus builtin: BLS final verification");
  ]

let cardalog_keywords =
  [
    (":-", "Directive / clause rule operator");
    ("is", "Arithmetic evaluation (X is Expr)");
    ("module", "Module declaration directive");
    ("use_module", "Import a library module directive");
    ("param", "Script parameter directive (:- param(Name, Type))");
    ("sum_all", "Aggregate: sum over all solutions");
    ("count_all", "Aggregate: count over all solutions");
    ("findall", "Meta-call (refused by the checker)");
    ("call", "Meta-call (refused by the checker)");
    ("just", "Option value constructor");
    ("nothing", "Empty option");
    ("spending_script", "Spending purpose payload");
    ("minting_script", "Minting purpose payload");
    ("certifying_script", "Certifying purpose payload");
    ("rewarding_script", "Rewarding purpose payload");
    ("voting_script", "Voting purpose payload");
    ("proposing_script", "Proposing purpose payload");
    ("script_context", "Plutus V3 ScriptContext");
    ("\\+", "Stratified negation as failure");
    ("true", "Always-true goal");
    ("fail", "Always-fail goal");
  ]

let cardalog_builtins =
  [
    ("tx_signed_by", "Plutus builtin: key signed TxInfo");
    ("tx_output", "Plutus builtin: enumerate TxInfo outputs");
    ("tx_signer", "Plutus builtin: enumerate TxInfo signers");
    ("tx_input", "Plutus builtin: enumerate TxInfo inputs");
    ("tx_ref_input", "Plutus builtin: enumerate reference inputs");
    ("tx_fee", "Plutus builtin: TxInfo fee");
    ("tx_validity", "Plutus builtin: TxInfo validity interval");
    ("validity_ends_before", "Plutus builtin: validity ends before bound");
    ("validity_ends_at_or_before", "Plutus builtin: validity ends at/before bound");
    ("validity_starts_at_or_after", "Plutus builtin: validity starts at/after bound");
    ("validity_starts_after", "Plutus builtin: validity starts after bound");
    ("tx_id", "Plutus builtin: TxInfo id");
    ("tx_mint", "Plutus builtin: enumerate minted assets");
    ("tx_cert", "Plutus builtin: enumerate certificates");
    ("tx_withdrawal", "Plutus builtin: enumerate withdrawals");
    ("tx_datum", "Plutus builtin: enumerate TxInfo datums");
    ("tx_datum_by_hash", "Plutus builtin: datum lookup by hash");
    ("tx_redeemer", "Plutus builtin: enumerate TxInfo redeemers");
    ("tx_redeemer_lookup", "Plutus builtin: redeemer lookup by purpose");
    ("tx_vote", "Plutus builtin: enumerate governance votes");
    ("tx_proposal", "Plutus builtin: enumerate governance actions");
    ("out_lovelace", "Plutus builtin: lovelace of an output");
    ("out_asset", "Plutus builtin: asset quantity of an output");
    ("out_pkh", "Plutus builtin: payment key hash of an output");
    ("out_script_hash", "Plutus builtin: script hash of an output");
    ("out_address", "Plutus builtin: address of an output");
    ("out_inline_datum", "Plutus builtin: inline datum of an output");
    ("out_datum_hash", "Plutus builtin: datum hash of an output");
    ("out_has_inline_datum", "Plutus builtin: output carries inline datum");
    ("out_value_data", "Plutus builtin: raw Value Data of an output");
    ("value_lovelace", "Plutus builtin: lovelace of a Value");
    ("value_qty", "Plutus builtin: asset quantity in a Value");
    ("own_script_hash", "Plutus builtin: the script's own currency symbol");
    ("own_out_ref", "Plutus builtin: the script's own out-ref");
    ("in_out_ref", "Plutus builtin: out-ref of an input");
    ("in_output", "Plutus builtin: output of an input");
    ("decode_data", "Plutus builtin: destructure opaque Data");
    ("serialise_data", "Plutus builtin: Data to bytes");
    ("constr_data", "Plutus builtin: build constructor Data");
    ("list_data", "Plutus builtin: build list Data");
    ("map_data", "Plutus builtin: build map Data");
    ("i_data", "Plutus builtin: build integer Data");
    ("b_data", "Plutus builtin: build bytes Data");
    ("un_constr_tag", "Plutus builtin: constructor index of Data");
    ("un_constr_fields", "Plutus builtin: fields of constructor Data");
    ("un_i_data", "Plutus builtin: integer payload of Data");
    ("un_b_data", "Plutus builtin: bytes payload of Data");
    ("un_list_data", "Plutus builtin: list payload of Data");
    ("un_map_data", "Plutus builtin: map payload of Data");
    ("map_lookup", "Plutus builtin: lookup in a Data map");
    ("map_keys", "Plutus builtin: keys of a Data map");
    ("map_entries", "Plutus builtin: entries of a Data map");
    ("map_entry", "Plutus builtin: one map entry");
    ("list_elem", "Plutus builtin: nth list element");
    ("member", "Plutus builtin: list membership");
    ("length", "Plutus builtin: list/Data length");
    ("reverse", "Plutus builtin: reverse a list");
    ("append_bytes", "Plutus builtin: append byte strings");
    ("byte_length", "Plutus builtin: byte-string length");
    ("index_byte", "Plutus builtin: byte at index");
    ("slice_bytes", "Plutus builtin: slice a byte string");
    ("cons_byte", "Plutus builtin: prepend a byte");
    ("complement_bytes", "Plutus builtin: bitwise complement");
    ("shift_bytes", "Plutus builtin: shift a byte string");
    ("rotate_bytes", "Plutus builtin: rotate a byte string");
    ("bit_and_bytes", "Plutus builtin: bitwise AND of bytes");
    ("bit_or_bytes", "Plutus builtin: bitwise OR of bytes");
    ("bit_xor_bytes", "Plutus builtin: bitwise XOR of bytes");
    ("read_bit", "Plutus builtin: read a bit");
    ("write_bits", "Plutus builtin: write bits");
    ("count_set_bits", "Plutus builtin: popcount");
    ("find_first_set_bit", "Plutus builtin: first set bit");
    ("replicate_byte", "Plutus builtin: replicate a byte");
    ("integer_to_bytestring", "Plutus builtin: integer to bytes");
    ("bytestring_to_integer", "Plutus builtin: bytes to integer");
    ("sha2_256", "Plutus builtin: SHA-2-256 hash");
    ("sha3_256", "Plutus builtin: SHA-3-256 hash");
    ("keccak_256", "Plutus builtin: Keccak-256 hash");
    ("blake2b_256", "Plutus builtin: Blake2b-256 hash");
    ("blake2b_224", "Plutus builtin: Blake2b-224 hash");
    ("ripemd_160", "Plutus builtin: RIPEMD-160 hash");
    ("verify_ed25519", "Plutus builtin: Ed25519 signature check");
    ("verify_ecdsa_secp256k1", "Plutus builtin: ECDSA secp256k1 check");
    ("verify_schnorr_secp256k1", "Plutus builtin: Schnorr secp256k1 check");
    ("exp_mod_integer", "Plutus builtin: modular exponentiation");
    ("between", "Plutus builtin: integer between bounds");
    ("bls_g1_add", "Plutus builtin: BLS G1 addition");
    ("bls_g1_neg", "Plutus builtin: BLS G1 negation");
    ("bls_g1_scalar_mul", "Plutus builtin: BLS G1 scalar multiply");
    ("bls_g1_equal", "Plutus builtin: BLS G1 equality");
    ("bls_g1_hash_to_group", "Plutus builtin: BLS hash to G1");
    ("bls_g1_compress", "Plutus builtin: BLS G1 compress");
    ("bls_g1_uncompress", "Plutus builtin: BLS G1 uncompress");
    ("bls_g2_add", "Plutus builtin: BLS G2 addition");
    ("bls_g2_neg", "Plutus builtin: BLS G2 negation");
    ("bls_g2_scalar_mul", "Plutus builtin: BLS G2 scalar multiply");
    ("bls_g2_equal", "Plutus builtin: BLS G2 equality");
    ("bls_g2_hash_to_group", "Plutus builtin: BLS hash to G2");
    ("bls_g2_compress", "Plutus builtin: BLS G2 compress");
    ("bls_g2_uncompress", "Plutus builtin: BLS G2 uncompress");
    ("bls_miller_loop", "Plutus builtin: BLS Miller loop");
    ("bls_mul_ml_result", "Plutus builtin: BLS ML multiplication");
    ("bls_final_verify", "Plutus builtin: BLS final verification");
    ("pkh", "Builtin constructor: payment key hash from bytes");
    ("policy_id", "Builtin constructor: policy id from bytes");
    ("asset_class", "Builtin constructor: asset class (policy, name)");
  ]

let karda_keywords =
  [
    ("imports", "Import modules (`PlutusV3)");
    ("PlutusV3", "Plutus V3 module (purposes, builtins, export)");
    ("validator", "Validator combinator");
    ("export", "Export a validator for deployment");
    ("spending", "Spending purpose");
    ("minting", "Minting purpose");
    ("certifying", "Certifying purpose");
    ("rewarding", "Rewarding purpose");
    ("voting", "Voting purpose");
    ("proposing", "Proposing purpose");
    ("accept", "Always-accept policy (1b)");
    ("dispatch", "Multi-purpose dispatch");
    ("foldTree", "Structural fold over Plutus Data");
    ("matchList", "Match a list (empty/cons)");
    ("mapFold", "Fold over a map");
    ("forRange", "Bounded range fold");
  ]

let karda_builtins =
  [
    ("PlutusV3.sha256", "Plutus builtin: SHA-256 (Sha2_256)");
    ("PlutusV3.sha2_256", "Plutus builtin: SHA-2-256 hash");
    ("PlutusV3.sha3_256", "Plutus builtin: SHA-3-256 hash");
    ("PlutusV3.keccak256", "Plutus builtin: Keccak-256 hash");
    ("PlutusV3.blake2b256", "Plutus builtin: Blake2b-256 hash");
    ("PlutusV3.blake2b224", "Plutus builtin: Blake2b-224 hash");
    ("PlutusV3.ripemd160", "Plutus builtin: RIPEMD-160 hash");
    ("PlutusV3.verifyEd25519", "Plutus builtin: Ed25519 signature check");
    ("PlutusV3.verifyEcdsa", "Plutus builtin: ECDSA secp256k1 check");
    ("PlutusV3.verifySchnorr", "Plutus builtin: Schnorr secp256k1 check");
    ("PlutusV3.expMod", "Plutus builtin: modular exponentiation");
    ("PlutusV3.intToBytes", "Plutus builtin: integer to bytes");
    ("PlutusV3.bytesToInt", "Plutus builtin: bytes to integer");
    ("PlutusV3.shift", "Plutus builtin: shift a byte string");
    ("PlutusV3.rotate", "Plutus builtin: rotate a byte string");
    ("PlutusV3.popcnt", "Plutus builtin: popcount (count set bits)");
    ("PlutusV3.ffs", "Plutus builtin: first set bit");
    ("PlutusV3.replicateByte", "Plutus builtin: replicate a byte");
    ("PlutusV3.slice", "Plutus builtin: slice a byte string");
    ("PlutusV3.len", "Plutus builtin: byte-string length");
    ("PlutusV3.bit", "Plutus builtin: read a bit");
    ("PlutusV3.cons", "Plutus builtin: prepend to a list");
    ("PlutusV3.consByte", "Plutus builtin: prepend a byte");
    ("PlutusV3.complement", "Plutus builtin: bitwise complement");
    ("PlutusV3.mulDiv", "Plutus builtin: multiply-divide");
    ("PlutusV3.valueOf", "Plutus builtin: asset quantity in a Value");
    ("PlutusV3.valueQty", "Plutus builtin: asset quantity in a Value");
    ("PlutusV3.valueLovelace", "Plutus builtin: lovelace of a Value");
    ("PlutusV3.valueEq", "Plutus builtin: Value equality");
    ("PlutusV3.valueGeq", "Plutus builtin: Value >= comparison");
    ("PlutusV3.listAt", "Plutus builtin: index into a list");
    ("PlutusV3.listRev", "Plutus builtin: reverse a list");
    ("PlutusV3.mapAt", "Plutus builtin: lookup in a map");
    ("PlutusV3.serialise", "Plutus builtin: Data to bytes");
    ("PlutusV3.serialize", "Plutus builtin: Data to bytes");
    ("PlutusV3.constr", "Plutus builtin: build constructor Data");
    ("PlutusV3.at", "Plutus builtin: application / indexing");
    ("PlutusV3.sortedConcat", "Plutus builtin: sorted concatenation");
    ("PlutusV3.takeConcat", "Plutus builtin: concatenated take");
  ]

let cardaql_keywords =
  [
    ("TARGET", "Compilation target declaration (CARDANO_UPLC_V3)");
    ("CREATE", "Declaration introducer (TYPE / VARIANT / VALIDATOR)");
    ("TYPE", "Record type declaration (CREATE TYPE)");
    ("VARIANT", "Variant type declaration (CREATE VARIANT)");
    ("VALIDATOR", "Validator declaration (CREATE VALIDATOR)");
    ("DATUM", "Datum parameter declaration");
    ("REDEEMER", "Redeemer parameter declaration");
    ("ASSERT", "Validator assertion (labelled predicate)");
    ("BLASTER", "Blaster invariant declaration");
    ("INVARIANT", "Blaster invariant body");
    ("WITH", "Non-recursive common table expressions");
    ("SELECT", "Query projection");
    ("FROM", "Query source relation");
    ("WHERE", "Query row predicate");
    ("GROUP", "Query grouping (GROUP BY)");
    ("ORDER", "Query ordering (ORDER BY)");
    ("LIMIT", "Query row bound");
    ("OFFSET", "Query row offset");
    ("JOIN", "Bounded join");
    ("ON", "Join condition");
    ("EXISTS", "Existence subquery predicate");
    ("CASE", "Searched CASE expression");
    ("WHEN", "CASE branch condition");
    ("THEN", "CASE branch result");
    ("ELSE", "CASE fallback result");
    ("END", "CASE terminator");
    ("AND", "Boolean conjunction");
    ("OR", "Boolean disjunction");
    ("NOT", "Boolean negation");
    ("IS", "IS NULL / IS arm predicate");
    ("NULL", "SQL null value");
    ("IN", "Membership predicate");
    ("AS", "Alias / validator body introducer");
  ]

let cardaql_builtins =
  [
    ("COALESCE", "SQL coalesce: first non-NULL argument");
    ("COUNT", "Aggregate: row count");
    ("SUM", "Aggregate: sum over rows");
    ("MIN", "Aggregate: minimum over rows");
    ("MAX", "Aggregate: maximum over rows");
    ("PAYS_PKH", "Plutus builtin: output pays a payment key hash");
    ("PAYS_SCRIPT", "Plutus builtin: output pays a script hash");
    ("VALIDITY_STARTS_AT_OR_AFTER", "Plutus builtin: validity lower bound");
    ("VALIDITY_STARTS_AFTER", "Plutus builtin: validity lower bound (strict)");
    ("VALIDITY_ENDS_AT_OR_BEFORE", "Plutus builtin: validity upper bound");
    ("VALIDITY_ENDS_BEFORE", "Plutus builtin: validity upper bound (strict)");
    ("HAS_DATUM_HASH", "Plutus builtin: output carries a datum hash");
    ("ENCODE_DATA", "Plutus builtin: serialise Plutus Data");
    ("SERIALISE_DATA", "Plutus builtin: serialise Plutus Data");
    ("LENGTH", "Plutus builtin: byte-string / list length");
  ]

let uplc_keywords =
  [
    ("auto", "ISO C storage class (automatic duration)");
    ("break", "Loop/switch exit");
    ("case", "Switch branch label");
    ("char", "Character type");
    ("const", "Read-only qualifier");
    ("continue", "Loop iteration skip");
    ("default", "Switch fallback label");
    ("do", "Do-while loop introducer");
    ("double", "Double-precision floating point type");
    ("else", "Conditional alternative");
    ("enum", "Enumeration declaration");
    ("extern", "External declaration (FFI entry point on uplcrane targets)");
    ("float", "Floating point type");
    ("for", "Bounded loop introducer");
    ("goto", "Jump to a labelled statement");
    ("if", "Conditional branch");
    ("inline", "Inline function specifier");
    ("int", "Integer type");
    ("long", "Long integer type");
    ("register", "Register storage class");
    ("restrict", "Restrict qualifier");
    ("return", "Function return");
    ("short", "Short integer type");
    ("signed", "Signed qualifier");
    ("sizeof", "Object size operator");
    ("static", "Static storage class");
    ("struct", "Structure type declaration");
    ("switch", "Multi-way branch");
    ("typedef", "Type alias declaration");
    ("union", "Union type declaration");
    ("unsigned", "Unsigned qualifier");
    ("void", "No value / empty parameter list");
    ("volatile", "Volatile qualifier");
    ("while", "Loop condition");
    ("_Atomic", "C11 atomic type qualifier");
    ("_Bool", "C11 Boolean type");
    ("_Complex", "C11 complex type");
    ("_Generic", "C11 generic selection");
    ("_Imaginary", "C11 imaginary type");
    ("_Noreturn", "C11 noreturn function specifier");
    ("_Static_assert", "C11 compile-time assertion");
    ("_Thread_local", "C11 thread-local storage");
    ("bool", "Boolean type (uplC Plutus Bool)");
    ("pragma", "Compiler directive (#pragma target/test/blaster)");
    ("validator", "Plutus validator attribute ([[plutus::validator(...)]])");
  ]

let uplc_builtins =
  [
    ("signed_by", "Ledger helper: a payment key hash signed the transaction");
    ("paid_lovelace", "Ledger helper: lovelace paid to an output");
    ("plutus_constr_tag", "Plutus builtin: constructor tag of Data");
    ("plutus_constr_fields", "Plutus builtin: constructor fields of Data");
    ("plutus_starts_at_or_after", "Plutus builtin: validity range lower bound");
    ("plutus_ends_at_or_before", "Plutus builtin: validity range upper bound");
    ("plutus_ends_before", "Plutus builtin: validity range upper bound (strict)");
    ("plutus_append_string", "Plutus builtin: concatenated strings");
    ("plutus_encode_utf8", "Plutus builtin: string to UTF-8 bytes");
    ("plutus_decode_utf8", "Plutus builtin: UTF-8 bytes to string");
    ("ffiAlloc", "uplcrane intrinsic: allocate FFI memory");
    ("ffiStore32", "uplcrane intrinsic: store a 32-bit word");
    ("ffiLoad32", "uplcrane intrinsic: load a 32-bit word");
    ("ffiFree", "uplcrane intrinsic: free FFI memory");
    ("ScriptContext", "Plutus type: script context (tx info and purpose)");
    ("data_t", "Plutus type: Plutus Data");
    ("bytes_t", "Plutus type: byte string");
    ("str_t", "Plutus type: string value");
    ("pkh_t", "Plutus type: payment key hash (28 bytes)");
    ("plutus_int_t", "Plutus type: arbitrary-precision integer");
  ]


let spada_keywords =
  [
    ("package", "Package declaration (SPARK spec/body unit)");
    ("body", "Package body introducer");
    ("is", "Declaration/body introducer");
    ("end", "Block terminator");
    ("type", "Type declaration");
    ("subtype", "Range-constrained subtype declaration");
    ("record", "Record type declaration");
    ("range", "Range constraint (lo .. hi)");
    ("function", "Function subprogram declaration");
    ("procedure", "Procedure subprogram declaration");
    ("return", "Subprogram result");
    ("begin", "Statement block introducer");
    ("if", "Conditional statement/expression");
    ("then", "Branch introducer");
    ("elsif", "Alternative conditional branch");
    ("else", "Fallback branch");
    ("case", "Multi-way branch");
    ("when", "Case branch label");
    ("for", "Bounded loop / quantified expression");
    ("all", "Universal quantified expression (for all)");
    ("some", "Existential quantified expression (for some)");
    ("of", "Collection quantifier source (for of)");
    ("in", "Input parameter mode / membership");
    ("out", "Output parameter mode");
    ("constant", "Constant declaration");
    ("with", "Aspect specification introducer (Pre/Post/Global/...)");
    ("null", "Empty record / no-op");
    ("and", "Boolean conjunction");
    ("or", "Boolean disjunction");
    ("not", "Boolean negation");
    ("mod", "Ada modulus (sign of divisor, UPLC ModInteger)");
    ("rem", "Ada remainder (sign of dividend, UPLC RemainderInteger)");
    ("reverse", "Reverse bounded range iteration");
    ("others", "Case fallback choice");
    ("pragma", "SPARK pragma");
  ]

let spada_builtins =
  [
    ("Signed_By", "Ledger helper: a payment key hash signed the transaction");
    ("Starts_After", "Ledger helper: validity starts strictly after a time");
    ("Starts_At_Or_After", "Ledger helper: validity lower bound (inclusive)");
    ("Ends_At_Or_Before", "Ledger helper: validity upper bound (inclusive)");
    ("Ends_Before", "Ledger helper: validity upper bound (strict)");
    ("Paid_To", "Ledger helper: lovelace paid to a payment key hash");
    ("Paid_To_Script", "Ledger helper: lovelace paid to a script hash");
    ("Tx_Fee_Amount", "Ledger helper: transaction fee in lovelace");
    ("Tx_Inputs", "Ledger atom: transaction inputs");
    ("Tx_Ref_Inputs", "Ledger atom: reference inputs");
    ("Tx_Outputs", "Ledger atom: transaction outputs");
    ("Tx_Signatories", "Ledger atom: transaction signatories");
    ("Tx_Mint", "Ledger atom: minted/burned value");
    ("Tx_Fee", "Ledger atom: transaction fee");
    ("Tx_Validity_Range", "Ledger atom: validity range");
    ("Tx_Id", "Ledger atom: transaction id");
    ("Own_Input", "Ledger atom: the spent script input");
    ("Own_Policy", "Ledger atom: own policy id (minting)");
    ("Own_Script_Hash", "Ledger atom: own script hash");
    ("Hex", "Byte-string literal helper (Hex(\"..\"))");
  ]

let forthano_keywords =
  [
    ("\\", "Line comment introducer");
    (":", "Word definition introducer");
    (";", "Word definition terminator");
    ("RECORD", "Record type declaration (Constr datum)");
    ("VARIANT", "Variant type declaration");
    ("ENUM", "Enum type declaration");
    ("END", "Declaration terminator");
    ("PARAM", "Parameter declaration");
    ("ENTRY", "Validator entry declaration");
    ("SPENDING", "Plutus V3 spending purpose");
    ("MINTING", "Plutus V3 minting purpose");
    ("CERTIFYING", "Plutus V3 certifying purpose");
    ("REWARDING", "Plutus V3 rewarding purpose");
    ("VOTING", "Plutus V3 voting purpose");
    ("PROPOSING", "Plutus V3 proposing purpose");
    ("CASE", "Stack-value dispatch");
    ("OF", "Case arm introducer");
    ("ENDOF", "Case arm terminator");
    ("ENDCASE", "Case terminator");
    ("IF", "Conditional word");
    ("ELSE", "Conditional fallback");
    ("THEN", "Conditional terminator (no-op)");
    ("DO", "Bounded loop introducer");
    ("LOOP", "Fold introducer");
    ("INVARIANT", "Blaster safety invariant declaration");
    ("INT", "Plutus integer type");
    ("LOV", "Lovelace amount type");
    ("PKH", "Payment key hash (28 bytes) type");
    ("POSIX", "POSIX time type");
    ("BOOL", "Boolean type");
    ("BYTES", "Byte string type");
    ("DATA", "Opaque Plutus Data type");
  ]

let forthano_builtins =
  [
    ("SIGNED-BY?", "Ledger helper: a payment key hash signed the transaction");
    ("PAID-TO", "Ledger helper: lovelace paid to a payment key hash");
    ("PAID-TO-SCRIPT", "Ledger helper: lovelace paid to a script hash");
    ("STARTS-AFTER?", "Ledger helper: validity starts strictly after a time");
    ("STARTS-AT-OR-AFTER?", "Ledger helper: validity lower bound (inclusive)");
    ("ENDS-BEFORE?", "Ledger helper: validity upper bound (strict)");
    ("ENDS-AT-OR-BEFORE?", "Ledger helper: validity upper bound (inclusive)");
    ("OWN-POLICY", "Ledger atom: own policy id (minting)");
    ("OWN-SCRIPT-HASH", "Ledger atom: own script hash");
    ("TX-INPUTS", "Ledger atom: transaction inputs");
    ("TX-OUTPUTS", "Ledger atom: transaction outputs");
    ("TX-MINT", "Ledger atom: minted/burned value");
    ("TX-SIGNATORIES", "Ledger atom: transaction signatories");
    ("TX-FEE", "Ledger atom: transaction fee");
    ("TX-ID", "Ledger atom: transaction id");
    ("MINT-QTY", "Minted quantity of an asset class");
    ("VALUE-LOVELACE", "Lovelace amount of a value");
    ("DUP", "Duplicate the top stack value");
    ("DROP", "Discard the top stack value");
    ("SWAP", "Swap the top two stack values");
    ("OVER", "Copy the second stack value to the top");
    ("ROT", "Rotate the top three stack values");
    ("CONSTR", "Build a Plutus Data constructor");
    ("DATA-KIND", "Kind of a Plutus Data value");
    ("VERIFY-SIG", "Verify an Ed25519 signature");
    ("BLAKE2B-256", "BLAKE2b-256 hash");
    ("SHA2-256", "SHA2-256 hash");
  ]

let lamada_keywords =
  [
    ("module", "Module form introducer");
    ("define-record", "Record type declaration (Constr datum)");
    ("define-variant", "Variant type declaration");
    ("define-validator", "Validator declaration");
    ("define", "Function/binding definition");
    ("define-syntax-rule", "Hygienic macro definition");
    ("defmacro", "Classic Lisp procedural macro (compile-time)");
    ("quasiquote", "Quasiquote template (defmacro bodies)");
    ("unquote", "Unquote inside a quasiquote template");
    ("unquote-splicing", "Splice a list inside a quasiquote template");
    ("gensym", "Fresh unspellable symbol (defmacro bodies)");
    ("lambda", "Lambda expression");
    ("let", "Local binding");
    ("let*", "Sequential local bindings");
    ("if", "Conditional expression");
    ("match", "Variant/record match");
    ("require!", "Assertion: refuse unless the predicate holds");
    ("begin", "Sequence expression");
    ("and", "Boolean conjunction");
    ("or", "Boolean disjunction");
    ("not", "Boolean negation");
    ("quote", "Quoted datum");
    ("spending", "Plutus V3 spending purpose");
    ("minting", "Plutus V3 minting purpose");
    ("certifying", "Plutus V3 certifying purpose");
    ("rewarding", "Plutus V3 rewarding purpose");
    ("voting", "Plutus V3 voting purpose");
    ("proposing", "Plutus V3 proposing purpose");
  ]

let lamada_builtins =
  [
    ("signed-by?", "Ledger helper: a payment key hash signed the transaction");
    ("paid-to", "Ledger helper: lovelace paid to a payment key hash");
    ("paid-to-script", "Ledger helper: lovelace paid to a script hash");
    ("starts-after?", "Ledger helper: validity starts strictly after a time");
    ("starts-at-or-after?", "Ledger helper: validity lower bound (inclusive)");
    ("ends-before?", "Ledger helper: validity upper bound (strict)");
    ("ends-at-or-before?", "Ledger helper: validity upper bound (inclusive)");
    ("own-policy", "Ledger atom: own policy id (minting)");
    ("own-script-hash", "Ledger atom: own script hash");
    ("own-tx-out-ref", "Ledger atom: the spent script input out-ref");
    ("tx-outputs", "Ledger atom: transaction outputs");
    ("tx-mint", "Ledger atom: minted/burned value");
    ("tx-signatories", "Ledger atom: transaction signatories");
    ("tx-fee", "Ledger atom: transaction fee");
    ("tx-id", "Ledger atom: transaction id");
    ("mint-qty", "Minted quantity of an asset class");
    ("value-lovelace", "Lovelace amount of a value");
    ("verify-ed25519", "Verify an Ed25519 signature");
    ("blake2b-256", "BLAKE2b-256 hash");
    ("sha2-256", "SHA2-256 hash");
    ("bls-g1-add", "BLS12-381 G1 addition");
    ("bls-miller-loop", "BLS12-381 Miller loop");
    ("bls-final-verify", "BLS12-381 final pairing verification");
    ("length", "List length");
    ("encode-utf8", "Encode a string as UTF-8 bytes");
    ("serialise-data", "Serialise Plutus Data to bytes");
  ]

let linada_keywords =
  [
    ("validator", "Validator declaration");
    ("params", "Parameter block introducer");
    ("spending", "Plutus V3 spending purpose");
    ("minting", "Plutus V3 minting purpose");
    ("certifying", "Plutus V3 certifying purpose");
    ("rewarding", "Plutus V3 rewarding purpose");
    ("voting", "Plutus V3 voting purpose");
    ("proposing", "Plutus V3 proposing purpose");
    ("record", "Record type declaration (Constr datum)");
    ("variant", "Variant type declaration");
    ("opaque", "Opaque type declaration");
    ("linear", "Linear (consume exactly once) capability");
    ("affine", "Affine (consume at most once) capability");
    ("copy", "Copy (freely duplicable) capability");
    ("let", "Local binding");
    ("mut", "Mutable binding");
    ("match", "Variant match");
    ("require", "Assertion: refuse unless the predicate holds");
    ("return", "Function result");
    ("for", "Bounded loop");
    ("in", "Loop/membership source");
    ("if", "Conditional statement/expression");
    ("else", "Fallback branch");
    ("fn", "Helper function declaration");
    ("const", "Constant declaration");
    ("type", "Type alias declaration");
    ("range", "Range-constrained subtype");
    ("invariant", "Blaster safety invariant declaration");
    ("as", "Type ascription");
    ("true", "Boolean true literal");
    ("false", "Boolean false literal");
  ]

let linada_builtins =
  [
    ("tx.signed_by", "Ledger helper: a payment key hash signed the transaction");
    ("tx.paid_to", "Ledger helper: lovelace paid to a payment key hash");
    ("tx.starts_strictly_after", "Validity starts strictly after a time");
    ("tx.starts_at_or_after", "Validity lower bound (inclusive)");
    ("tx.ends_strictly_before", "Validity upper bound (strict)");
    ("tx.ends_at_or_before", "Validity upper bound (inclusive)");
    ("tx.signatories", "Ledger atom: transaction signatories");
    ("tx.outputs", "Ledger atom: transaction outputs");
    ("tx.mint", "Ledger atom: minted/burned value");
    ("tx.fee", "Ledger atom: transaction fee");
    ("tx.id", "Ledger atom: transaction id");
    ("own_policy", "Ledger atom: own policy id (minting)");
    ("own_script_hash", "Ledger atom: own script hash");
    ("authorize_spend", "Discharge an OwnInput handle under a signatory");
    ("settle_lovelace", "Require payment of at least an amount to a PKH");
    ("reject", "Reject while consuming the OwnInput handle");
    ("sha2_256", "SHA2-256 hash");
    ("blake2b_256", "BLAKE2b-256 hash");
  ]

let adatalk_keywords =
  [
    ("Validator", "Validator class superclass");
    ("subclass:", "Class definition message");
    ("instanceVariableNames:", "Instance variable declaration");
    ("classVariableNames:", "Class variable declaration");
    ("poolDictionaries:", "Pool dictionary declaration");
    ("category:", "Method category declaration");
    ("methodsFor:", "Legacy method set introducer");
    ("datum", "Datum declaration in a modern class block");
    ("redeemer", "Redeemer declaration in a modern class block");
    ("params", "Script parameters declaration in a modern class block");
    ("opaque", "Opaque (uninterpreted) datum/redeemer declaration");
    ("tag:", "Constructor tag in a datum/redeemer declaration");
    ("field:", "Single redeemer-arm field declaration");
    ("fields:", "Redeemer-arm field list declaration");
    ("self", "The receiver");
    ("super", "Superclass send");
    ("true", "Boolean true literal");
    ("false", "Boolean false literal");
    ("nil", "The nil object");
  ]

let adatalk_builtins =
  [
    ("txInfo", "Ledger helper: the transaction info argument");
    ("checkSigner:", "Ledger helper: require a payment key hash signatory");
    ("checkPaidTo:atLeast:", "Ledger helper: require payment of at least an amount");
    ("checkPaidToScript:atLeast:", "Ledger helper: require payment to a script hash");
    ("startsStrictlyAfter:", "Validity starts strictly after a time");
    ("startsAtOrAfter:", "Validity lower bound (inclusive)");
    ("endsStrictlyBefore:", "Validity upper bound (strict)");
    ("endsAtOrBefore:", "Validity upper bound (inclusive)");
    ("signatories", "Ledger atom: transaction signatories");
    ("includes:", "Collection membership test");
    ("validityRange", "Ledger atom: transaction validity range");
    ("caseOf:", "Variant dispatch over Constru tags");
    ("RecordSpec", "Datum record specification");
    ("VariantSpec", "Redeemer variant specification");
    ("OpaqueSpec", "Opaque (uninterpreted) data specification");
  ]

let obj_uplc_keywords =
  [
    ("record", "Record declaration (Constr datum)");
    ("variant", "Variant declaration");
    ("opaque", "Opaque datum/redeemer declaration");
    ("params", "Script parameter sidecar block");
    ("validator", "Validator purpose declaration");
    ("implementation", "Method implementation block");
    ("end", "Implementation terminator");
    ("target", "Compilation target directive");
    ("ledger", "Midnight ledger declaration");
    ("argument", "Midnight argument declaration");
    ("spending", "Plutus V3 spending purpose");
    ("minting", "Plutus V3 minting purpose");
    ("certifying", "Plutus V3 certifying purpose");
    ("rewarding", "Plutus V3 rewarding purpose");
    ("voting", "Plutus V3 voting purpose");
    ("proposing", "Plutus V3 proposing purpose");
    ("self", "The receiver (txInfo/ownPolicy/ownScriptHash)");
    ("require", "Assertion: refuse unless the predicate holds");
    ("return", "Method result");
    ("if", "Conditional statement");
    ("else", "Fallback branch");
    ("switch", "Exhaustive variant dispatch");
    ("case", "Variant case arm (non-fall-through)");
    ("default", "Controlling default arm");
    ("for", "Fast-enumeration loop over a ledger collection");
    ("in", "Loop collection source");
    ("break", "Optional switch-arm terminator");
    ("continue", "Rejected in for-in loops");
    ("encode", "Data encoding directive (@encode)");
    ("decode", "Data decoding directive (@decode)");
    ("true", "Boolean true literal");
    ("false", "Boolean false literal");
    ("void", "Void return type");
  ]

let obj_uplc_builtins =
  [
    ("txInfo", "Ledger atom: the transaction info");
    ("ownPolicy", "Minting policy id (DecodeData of ScriptInfo subject)");
    ("ownScriptHash", "Own spending script hash");
    ("ownTxOutRef", "Own spending input reference");
    ("isSignedBy:", "True iff the PKH is among the signatories");
    ("paidLovelaceTo:", "Lovelace paid to a payment key hash");
    ("paidAssetTo:policy:token:", "Asset quantity paid to a PKH");
    ("uniqueOutputAtScript:", "The unique output at a script hash");
    ("validityStartsAfter:", "Validity starts strictly after a time");
    ("validityStartsAtOrAfter:", "Validity lower bound (inclusive)");
    ("validityEndsBefore:", "Validity upper bound (strict)");
    ("validityEndsAtOrBefore:", "Validity upper bound (inclusive)");
    ("outputs", "Ledger collection: transaction outputs");
    ("inputs", "Ledger collection: transaction inputs");
    ("mintFlattened", "Ledger collection: flattened mint entries");
    ("paysPkh:", "TxOut pays a payment key hash");
    ("paysScript:", "TxOut pays a script hash");
    ("lovelace", "TxOut lovelace quantity");
    ("assetPolicy:token:", "TxOut asset quantity");
    ("inlineDatum", "TxOut inline datum (Data)");
    ("hasInlineDatum", "TxOut carries an inline datum");
    ("policy", "MintEntry policy id");
    ("token", "MintEntry token name");
    ("qty", "MintEntry quantity");
  ]

let keywords = function
  | Cabol -> []
  | Pascard -> pascard_keywords
  | Adabasic -> adabasic_keywords
  | Cardalog -> cardalog_keywords
  | Karda -> karda_keywords
  | Cardaql -> cardaql_keywords
  | Uplc_c -> uplc_keywords
  | Spada -> spada_keywords
  | Forthano -> forthano_keywords
  | Lamada -> lamada_keywords
  | Linada -> linada_keywords
  | Adatalk -> adatalk_keywords
  | Obj_uplc -> obj_uplc_keywords

let builtins = function
  | Cabol -> []
  | Pascard -> pascard_builtins
  | Adabasic -> adabasic_builtins
  | Cardalog -> cardalog_builtins
  | Karda -> karda_builtins
  | Cardaql -> cardaql_builtins
  | Uplc_c -> uplc_builtins
  | Spada -> spada_builtins
  | Forthano -> forthano_builtins
  | Lamada -> lamada_builtins
  | Linada -> linada_builtins
  | Adatalk -> adatalk_builtins
  | Obj_uplc -> obj_uplc_builtins

let lookup_ci table word =
  let w = String.lowercase_ascii word in
  List.find_opt
    (fun (k, _) -> String.lowercase_ascii k = w) table

let lookup_exact_or_ci (f : frontend) table word =
  match List.find_opt (fun (k, _) -> k = word) table with
  | Some _ as hit -> hit
  | None -> if case_insensitive f then lookup_ci table word else None

(* ── Symbol extraction (parse-only, per frontend) ────────────────── *)

module PA = Cabol_pascard.Pascard_ast
module BA = Cabol_adabasic.Basic_ast
module CA = Cabol_cardalog.Cardalog_ast
module KA = Cabol_karda.Karda_ast
module QA = Cabol_cardaql.Cardaql_ast
module UA = Cabol_uplc_c.Uplc_c_ast
module SA = Cabol_spada.Spada.Ast
module F4 = Cabol_forthano.Forthano_ast
module LA = Cabol_lamada.Lamada_ast
module IA = Cabol_linada.Linada_ast
module TA = Cabol_adatalk.Adatalk_ast
module OA = Cabol_obj_uplc.Obj_uplc_ast

let mk_sym ~name ~kind ~kind_text ~detail ~range ~selection_range ?parent ()
    : symbol =
  { name; kind; kind_text; detail; range; selection_range; parent }

let pascard_range_of_span (s : PA.span) : Range.t =
  range_of_span_f Pascard s.PA.start_p.line s.PA.start_p.col
    s.PA.end_p.line s.PA.end_p.col

let rec pascard_ty_string : PA.ty_expr -> string = function
  | PA.T_name (ids, _) ->
      String.concat "." (List.map (fun (i : PA.ident) -> i.PA.text) ids)
  | PA.T_list (t, _) -> "list of " ^ (pascard_ty_string t)
  | PA.T_option (t, _) -> "option of " ^ (pascard_ty_string t)
  | PA.T_map (k, v, _) ->
      "map of " ^ pascard_ty_string k ^ " to " ^ pascard_ty_string v
  | PA.T_fn (params, ret, _) ->
      let ps =
        String.concat "; "
          (List.map
             (fun ((n, t) : PA.ident * PA.ty_expr) ->
               n.PA.text ^ ": " ^ pascard_ty_string t)
             params)
      in
      let r = match ret with Some t -> ": " ^ pascard_ty_string t | None -> "" in
      "fn(" ^ ps ^ ")" ^ r

let pascard_decl_symbols ~(parent : string) (decls : PA.decl list) : symbol list =
  let acc = ref [] in
  let add s = acc := s :: !acc in
  let ident_sym ?par ~kind ~kind_text ~detail (id : PA.ident) =
    let r = pascard_range_of_span id.PA.at in
    mk_sym ~name:id.PA.text ~kind ~kind_text ~detail ~range:r
      ~selection_range:r ?parent:par ()
  in
  List.iter
    (function
      | PA.D_type { t_name; t_def } ->
          let tname = t_name.PA.text in
          add
            (ident_sym ~par:parent ~kind:SymbolKind.Struct
               ~kind_text:"type"
               ~detail:("type " ^ tname)
               t_name);
          (match t_def with
          | PA.D_record { fields; _ } ->
              List.iter
                (fun (fld : PA.field) ->
                  add
                    (ident_sym ~par:tname ~kind:SymbolKind.Property
                       ~kind_text:"field"
                       ~detail:
                         (fld.PA.f_name.PA.text ^ ": "
                          ^ pascard_ty_string fld.PA.f_ty)
                       fld.PA.f_name))
                fields
          | PA.D_variant arms ->
              List.iter
                (fun (arm : PA.arm_decl) ->
                  add
                    (ident_sym ~par:tname ~kind:SymbolKind.EnumMember
                       ~kind_text:"constructor"
                       ~detail:("constructor " ^ arm.PA.a_name.PA.text)
                       arm.PA.a_name);
                  List.iter
                    (fun (fld : PA.field) ->
                      add
                        (ident_sym ~par:arm.PA.a_name.PA.text
                           ~kind:SymbolKind.Property ~kind_text:"field"
                           ~detail:
                             (fld.PA.f_name.PA.text ^ ": "
                              ^ pascard_ty_string fld.PA.f_ty)
                           fld.PA.f_name))
                    arm.PA.a_fields)
                arms
          | PA.D_alias ty ->
              ignore (pascard_ty_string ty))
      | PA.D_const { c_name; c_ty; _ } ->
          add
            (ident_sym ~par:parent ~kind:SymbolKind.Constant
               ~kind_text:"constant"
               ~detail:
                 ("const " ^ c_name.PA.text
                  ^ (match c_ty with
                    | Some t -> ": " ^ pascard_ty_string t
                    | None -> ""))
               c_name)
      | PA.D_var { v_name; v_ty } ->
          add
            (ident_sym ~par:parent ~kind:SymbolKind.Variable
               ~kind_text:"variable"
               ~detail:("var " ^ v_name.PA.text ^ ": " ^ pascard_ty_string v_ty)
               v_name)
      | PA.D_routine r ->
          let rname = r.PA.r_name.PA.text in
          let kw = match r.PA.r_ret with Some _ -> "function" | None -> "procedure" in
          let params_str =
            String.concat "; "
              (List.map
                 (fun (p : PA.param_decl) ->
                   p.PA.p_name.PA.text ^ ": " ^ pascard_ty_string p.PA.p_ty)
                 r.PA.r_params)
          in
          let ret_str =
            match r.PA.r_ret with
            | Some t -> ": " ^ pascard_ty_string t
            | None -> ""
          in
          let r_range = pascard_range_of_span r.PA.r_at in
          let r_sel = pascard_range_of_span r.PA.r_name.PA.at in
          add
            (mk_sym ~name:rname ~kind:SymbolKind.Function ~kind_text:kw
               ~detail:(kw ^ " " ^ rname ^ "(" ^ params_str ^ ")" ^ ret_str)
               ~range:r_range ~selection_range:r_sel ~parent ());
          List.iter
            (fun (p : PA.param_decl) ->
              add
                (ident_sym ~par:rname ~kind:SymbolKind.Variable
                   ~kind_text:"parameter"
                   ~detail:
                     ("parameter " ^ p.PA.p_name.PA.text ^ ": "
                      ^ pascard_ty_string p.PA.p_ty)
                   p.PA.p_name))
            r.PA.r_params;
          List.iter
            (fun (v : PA.var_decl) ->
              add
                (ident_sym ~par:rname ~kind:SymbolKind.Variable
                   ~kind_text:"variable"
                   ~detail:
                     ("var " ^ v.PA.v_name.PA.text ^ ": "
                      ^ pascard_ty_string v.PA.v_ty)
                   v.PA.v_name))
            r.PA.r_vars
      | PA.D_params params ->
          List.iter
            (fun (p : PA.param_decl) ->
              add
                (ident_sym ~par:parent ~kind:SymbolKind.Variable
                   ~kind_text:"script parameter"
                   ~detail:
                     ("script parameter " ^ p.PA.p_name.PA.text ^ ": "
                      ^ pascard_ty_string p.PA.p_ty)
                   p.PA.p_name))
            params)
    decls;
  List.rev !acc

let pascard_symbols ~filename content : symbol list =
  match Cabol_pascard.Pascard_parse.parse ~filename content with
  | Error _ -> []
  | Ok (PA.Program prog) ->
      let pname = prog.PA.name.PA.text in
      let root =
        mk_sym ~name:pname ~kind:SymbolKind.Module ~kind_text:"program"
          ~detail:("program " ^ pname)
          ~range:(pascard_range_of_span prog.PA.at)
          ~selection_range:(pascard_range_of_span prog.PA.name.PA.at) ()
      in
      root :: pascard_decl_symbols ~parent:pname prog.PA.decls
  | Ok (PA.Unit unit_) ->
      let uname = unit_.PA.u_name.PA.text in
      let sel = pascard_range_of_span unit_.PA.u_name.PA.at in
      let root =
        mk_sym ~name:uname ~kind:SymbolKind.Module ~kind_text:"unit"
          ~detail:("unit " ^ uname) ~range:sel ~selection_range:sel ()
      in
      root :: pascard_decl_symbols ~parent:uname unit_.PA.u_decls

let rec basic_ty_string : BA.tyref -> string = function
  | BA.TyName (n, _) -> n
  | BA.TyList (t, _) -> "LIST OF " ^ basic_ty_string t
  | BA.TyOption (t, _) -> "OPTION OF " ^ basic_ty_string t
  | BA.TyMap (k, v, _) -> "MAP OF " ^ basic_ty_string k ^ " TO " ^ basic_ty_string v
  | BA.TyCallback (ts, r, _) ->
      "CALLBACK(" ^ String.concat ", " (List.map basic_ty_string ts)
      ^ ") AS " ^ basic_ty_string r

let basic_symbols ~filename content : symbol list =
  match Cabol_adabasic.Adabasic.parse ~filename content with
  | Error _ -> []
  | Ok contract ->
      let cname = contract.BA.cname in
      let crange = range_of_loc Adabasic contract.BA.contract_loc in
      let cframe =
        mk_sym ~name:cname ~kind:SymbolKind.Module ~kind_text:"contract"
          ~detail:("CONTRACT " ^ cname)
          ~range:crange
          ~selection_range:
            (name_range_at_or_after Adabasic ~content
               ~from_line1:contract.BA.contract_loc.D.line_start cname crange)
          ()
      in
      let acc = ref [ cframe ] in
      let add s = acc := s :: !acc in
      let decl_sym ~name ~kind ~kind_text ~detail ?parent loc =
        let range = range_of_loc Adabasic loc in
        mk_sym ~name ~kind ~kind_text ~detail ~range
          ~selection_range:
            (name_range_at_or_after Adabasic ~content
               ~from_line1:loc.D.line_start name range)
          ?parent ()
      in
      let rec collect_dims parent stmts =
        List.iter
          (fun (st : BA.stmt) ->
            match st.BA.s with
            | BA.Dim (n, ty, _init) ->
                add
                  (decl_sym ~name:n ~kind:SymbolKind.Variable
                     ~kind_text:"variable"
                     ~detail:("DIM " ^ n ^ " AS " ^ basic_ty_string ty)
                     ~parent st.BA.sloc)
            | BA.If (branches, else_) ->
                List.iter (fun (_, body) -> collect_dims parent body) branches;
                (match else_ with
                | Some body -> collect_dims parent body
                | None -> ())
            | BA.Select (_, arms) ->
                List.iter (fun (a : BA.case_arm) -> collect_dims parent a.BA.body) arms
            | BA.For (_, _, _, _, body) | BA.ForEach (_, _, _, body) ->
                collect_dims parent body
            | BA.MatchList (_, arms) ->
                List.iter (fun (a : BA.list_arm) -> collect_dims parent a.BA.la_body) arms
            | _ -> ())
          stmts
      in
      List.iter
        (function
          | BA.Const (name, ty, _e, loc) ->
              add
                (decl_sym ~name ~kind:SymbolKind.Constant
                   ~kind_text:"constant"
                   ~detail:("CONST " ^ name ^ " AS " ^ basic_ty_string ty)
                   ~parent:cname loc)
          | BA.Type (name, tag, open_, fields, loc) ->
              add
                (decl_sym ~name ~kind:SymbolKind.Struct ~kind_text:"type"
                   ~detail:
                     (Printf.sprintf "TYPE %s CONSTR %d%s" name tag
                        (if open_ then " OPEN" else ""))
                   ~parent:cname loc);
              List.iter
                (fun (fd : BA.field_decl) ->
                  add
                    (decl_sym ~name:fd.BA.fname ~kind:SymbolKind.Property
                       ~kind_text:"field"
                       ~detail:(fd.BA.fname ^ " AS " ^ basic_ty_string fd.BA.fty)
                       ~parent:name fd.BA.floc))
                fields
          | BA.Enum (name, members, loc) ->
              add
                (decl_sym ~name ~kind:SymbolKind.Enum ~kind_text:"enum"
                   ~detail:("ENUM " ^ name) ~parent:cname loc);
              List.iter
                (fun (mname, _tag, mloc) ->
                  add
                    (decl_sym ~name:mname ~kind:SymbolKind.EnumMember
                       ~kind_text:"enum member"
                       ~detail:("enum member " ^ mname) ~parent:name mloc))
                members
          | BA.Choice (name, arms, loc) ->
              add
                (decl_sym ~name ~kind:SymbolKind.Enum ~kind_text:"choice type"
                   ~detail:("choice type " ^ name) ~parent:cname loc);
              List.iter
                (fun (arm : BA.choice_arm) ->
                  add
                    (decl_sym ~name:arm.BA.cname ~kind:SymbolKind.EnumMember
                       ~kind_text:"constructor"
                       ~detail:
                         (Printf.sprintf "constructor %s CONSTR %d" arm.BA.cname arm.BA.ctag)
                       ~parent:name arm.BA.cloc);
                  List.iter
                    (fun (fd : BA.field_decl) ->
                      add
                        (decl_sym ~name:fd.BA.fname ~kind:SymbolKind.Property
                           ~kind_text:"field"
                           ~detail:(fd.BA.fname ^ " AS " ^ basic_ty_string fd.BA.fty)
                           ~parent:arm.BA.cname fd.BA.floc))
                    arm.BA.cfields)
                arms
          | BA.Function { name; params; ret; body; loc } ->
              let params_str =
                String.concat ", "
                  (List.map
                     (fun (p : BA.param) -> p.BA.pname ^ " AS " ^ basic_ty_string p.BA.pty)
                     params)
              in
              let ret_str =
                match ret with Some t -> " AS " ^ basic_ty_string t | None -> ""
              in
              add
                (decl_sym ~name ~kind:SymbolKind.Function ~kind_text:"function"
                   ~detail:("FUNCTION " ^ name ^ "(" ^ params_str ^ ")" ^ ret_str)
                   ~parent:cname loc);
              List.iter
                (fun (p : BA.param) ->
                  add
                    (decl_sym ~name:p.BA.pname ~kind:SymbolKind.Variable
                       ~kind_text:"parameter"
                       ~detail:("parameter " ^ p.BA.pname ^ " AS " ^ basic_ty_string p.BA.pty)
                       ~parent:name p.BA.ploc))
                params;
              collect_dims name body
          | BA.Validator { name; purpose; script_params; body; loc; _ } ->
              let purpose_s =
                match purpose with Some p -> " " ^ p | None -> ""
              in
              add
                (decl_sym ~name ~kind:SymbolKind.Function ~kind_text:"validator"
                   ~detail:("VALIDATOR " ^ name ^ purpose_s)
                   ~parent:cname loc);
              List.iter
                (fun (p : BA.param) ->
                  add
                    (decl_sym ~name:p.BA.pname ~kind:SymbolKind.Variable
                       ~kind_text:"script parameter"
                       ~detail:
                         ("script parameter " ^ p.BA.pname ^ " AS "
                          ^ basic_ty_string p.BA.pty)
                       ~parent:name p.BA.ploc))
                script_params;
              collect_dims name body)
        contract.BA.decls;
      List.rev !acc

let cardalog_symbols ~filename content : symbol list =
  match Cabol_cardalog.Cardalog_parse.parse ~filename content with
  | Error _ -> []
  | Ok prog ->
      let acc = ref [] in
      let add s = acc := s :: !acc in
      (* Group clauses by predicate indicator (name/arity). *)
      let groups :
          ((string * int), CA.clause list) Hashtbl.t = Hashtbl.create 16 in
      List.iter
        (function
          | CA.Directive
              { CA.dname = "module";
                dargs = ({ CA.t = CA.Atom m; _ } :: _);
                dloc;
                _ } ->
              let range = range_of_loc Cardalog dloc in
              add
                (mk_sym ~name:m ~kind:SymbolKind.Module ~kind_text:"module"
                   ~detail:("module " ^ m)
                   ~range
                   ~selection_range:
                     (name_range_at_or_after Cardalog ~content
                        ~from_line1:dloc.D.line_start m range)
                   ());
              (* Module exports listed in the second arg keep their own
                 occurrence ranges via the references scan. *)
          | CA.Directive
              { CA.dname = "param";
                dargs = ({ CA.t = CA.Atom p; _ } :: _);
                dloc;
                _ } ->
              let range = range_of_loc Cardalog dloc in
              add
                (mk_sym ~name:p ~kind:SymbolKind.Variable
                   ~kind_text:"script parameter"
                   ~detail:("script parameter " ^ p ^ " (:- param)")
                   ~range
                   ~selection_range:
                     (name_range_at_or_after Cardalog ~content
                        ~from_line1:dloc.D.line_start p range)
                   ());
          | CA.Directive _ -> ()
          | CA.Clause cl ->
              (match CA.head_indicator cl.CA.head with
              | None -> ()
              | Some ind ->
                  let prev =
                    try Hashtbl.find groups ind with Not_found -> []
                  in
                  Hashtbl.replace groups ind (cl :: prev)))
        prog.CA.statements;
      let ind_list = Hashtbl.fold (fun k v acc -> (k, v) :: acc) groups [] in
      let ind_list =
        List.sort
          (fun ((n1, a1), _) ((n2, a2), _) ->
            let c = compare n1 n2 in
            if c <> 0 then c else compare a1 a2)
          ind_list
      in
      List.iter
        (fun ((pname, arity), clauses_rev) ->
          let clauses = List.rev clauses_rev in
          let first = List.hd clauses in
          let last = List.hd (List.rev clauses) in
          let range =
            Range.create
              ~start:(pos_of Cardalog ~line:first.CA.cloc.D.line_start
                        ~col:first.CA.cloc.D.col_start)
              ~end_:(pos_of Cardalog ~line:last.CA.cloc.D.line_end
                       ~col:last.CA.cloc.D.col_end)
          in
          let head_loc = first.CA.head.CA.tloc in
          let sel =
            let s = pos_of Cardalog ~line:head_loc.D.line_start ~col:head_loc.D.col_start in
            Range.create ~start:s
              ~end_:(Position.create ~line:s.line
                       ~character:(s.character + String.length pname))
          in
          let is_fact =
            List.for_all (fun (c : CA.clause) -> c.CA.body = []) clauses
          in
          let kind_text = if is_fact then "fact" else "predicate" in
          add
            (mk_sym ~name:(Printf.sprintf "%s/%d" pname arity)
               ~kind:SymbolKind.Function ~kind_text
               ~detail:
                 (Printf.sprintf "%s %s/%d (%d clause(s))" kind_text pname
                    arity (List.length clauses))
               ~range ~selection_range:sel ()))
        ind_list;
      List.rev !acc

let karda_symbols ~filename content : symbol list =
  let parse_or_empty () : KA.module_ option =
    try Some (Cabol_karda.Karda_parse.parse_module ~path:filename content)
    with
    | KA.Refuse _ -> None
    | _ -> None
  in
  match parse_or_empty () with
  | None -> []
  | Some m ->
      let acc = ref [] in
      let add s = acc := s :: !acc in
      let doc_range =
        Range.create
          ~start:(Position.create ~line:0 ~character:0)
          ~end_:(Position.create ~line:0 ~character:1)
      in
      List.iter
        (fun imp ->
          add
            (mk_sym ~name:imp ~kind:SymbolKind.Module ~kind_text:"import"
               ~detail:("imports:`" ^ imp)
               ~range:doc_range
               ~selection_range:
                 (name_range_at_or_after Karda ~content ~from_line1:1 imp
                    doc_range)
               ()))
        m.KA.imports;
      let rec walk_expr ~(parent : string option) (e : KA.expr) : unit =
        match e with
        | KA.Lambda (params, body, span) ->
            let range = range_of_loc Karda span in
            List.iter
              (fun p ->
                add
                  (mk_sym ~name:p ~kind:SymbolKind.Variable
                     ~kind_text:"parameter"
                     ~detail:("parameter " ^ p)
                     ~range
                     ~selection_range:
                       (name_range_at_or_after Karda ~content
                          ~from_line1:span.D.line_start p range)
                     ?parent ()))
              params;
            List.iter (walk_expr ~parent) body
        | KA.Assign (name, rhs, span) ->
            let range = range_of_loc Karda span in
            let is_lambda =
              match rhs with KA.Lambda _ -> true | _ -> false
            in
            add
              (mk_sym ~name
                 ~kind:(if is_lambda then SymbolKind.Function else SymbolKind.Variable)
                 ~kind_text:(if is_lambda then "function" else "variable")
                 ~detail:
                   (name ^ ": "
                    ^ (if is_lambda then "{[params] ...}" else "value"))
                 ~range
                 ~selection_range:
                   (name_range_at_or_after Karda ~content
                      ~from_line1:span.D.line_start name range)
                 ?parent ());
            walk_expr ~parent:(Some name) rhs
        | KA.App (f, args, _) ->
            walk_expr ~parent f;
            List.iter (walk_expr ~parent) args
        | KA.Monad (_, x, _) | KA.Each (x, _, _) -> walk_expr ~parent x
        | KA.Dyad (_, a, b, _) ->
            walk_expr ~parent a;
            walk_expr ~parent b
        | KA.Derived (_, _, x, _) -> walk_expr ~parent x
        | KA.Cond (xs, _) | KA.Block (xs, _) | KA.List (xs, _) ->
            List.iter (walk_expr ~parent) xs
        | KA.Int _ | KA.Bool _ | KA.Bytes _ | KA.Str _ | KA.Sym _ | KA.Name _
        | KA.Empty _ ->
            ()
      in
      List.iter (walk_expr ~parent:None) m.KA.stmts;
      List.rev !acc

let cardaql_symbols ~filename content : symbol list =
  let parse_or_empty () : QA.module_ option =
    try Some (Cabol_cardaql.Cardaql_parse.parse_module ~path:filename content)
    with _ -> None
  in
  match parse_or_empty () with
  | None -> []
  | Some m ->
      let acc = ref [] in
      let add s = acc := s :: !acc in
      List.iter
        (fun (t : QA.type_decl) ->
          let range = range_of_loc Cardaql t.QA.type_span in
          let (kind, kind_text) =
            match t.QA.type_body with
            | QA.Record _ -> (SymbolKind.Struct, "type")
            | QA.Variant _ -> (SymbolKind.Enum, "variant")
          in
          add
            (mk_sym ~name:t.QA.type_name ~kind ~kind_text
               ~detail:(kind_text ^ " " ^ t.QA.type_name)
               ~range
               ~selection_range:
                 (name_range_at_or_after Cardaql ~content
                    ~from_line1:t.QA.type_span.D.line_start t.QA.type_name range)
               ()))
        m.QA.types;
      let v = m.QA.validator in
      let vrange = range_of_loc Cardaql v.QA.validator_span in
      let purpose =
        match v.QA.purpose with
        | Cabol_kernel.Script_context.Spending -> "SPENDING"
        | Cabol_kernel.Script_context.Minting -> "MINTING"
        | Cabol_kernel.Script_context.Certifying -> "CERTIFYING"
        | Cabol_kernel.Script_context.Rewarding -> "REWARDING"
        | Cabol_kernel.Script_context.Voting -> "VOTING"
        | Cabol_kernel.Script_context.Proposing -> "PROPOSING"
      in
      add
        (mk_sym ~name:v.QA.validator_name ~kind:SymbolKind.Function
           ~kind_text:"validator"
           ~detail:
             (Printf.sprintf "validator %s (%s)" v.QA.validator_name purpose)
           ~range:vrange
           ~selection_range:
             (name_range_at_or_after Cardaql ~content
                ~from_line1:v.QA.validator_span.D.line_start
                v.QA.validator_name vrange)
           ());
      List.iter
        (fun ((cte_name, q) : string * QA.query) ->
          let range = range_of_loc Cardaql q.QA.query_span in
          add
            (mk_sym ~name:cte_name ~kind:SymbolKind.Variable
               ~kind_text:"cte"
               ~detail:("WITH " ^ cte_name ^ " AS ...")
               ~range
               ~selection_range:
                 (name_range_at_or_after Cardaql ~content
                    ~from_line1:q.QA.query_span.D.line_start cte_name range)
               ~parent:v.QA.validator_name ()))
        v.QA.ctes;
      List.iter
        (fun (a : QA.assertion) ->
          let range = range_of_loc Cardaql a.QA.assertion_span in
          add
            (mk_sym ~name:a.QA.label ~kind:SymbolKind.Variable
               ~kind_text:"assertion"
               ~detail:("ASSERT " ^ a.QA.label)
               ~range
               ~selection_range:
                 (name_range_at_or_after Cardaql ~content
                    ~from_line1:a.QA.assertion_span.D.line_start a.QA.label range)
               ~parent:v.QA.validator_name ()))
        (v.QA.assertions @ v.QA.invariants);
      List.rev !acc

let uplc_symbols ~filename content : symbol list =
  let parse_or_empty () : UA.program option =
    match Cabol_uplc_c.Uplc_c.parse_source ~filename content with
    | Ok p -> Some p
    | Error _ -> None
  in
  match parse_or_empty () with
  | None -> []
  | Some prog ->
      let acc = ref [] in
      let add s = acc := s :: !acc in
      let add_decl name kind kind_text detail (loc : D.loc) parent =
        let range = range_of_loc Uplc_c loc in
        add
          (mk_sym ~name ~kind ~kind_text ~detail ~range
             ~selection_range:
               (name_range_at_or_after Uplc_c ~content
                  ~from_line1:loc.D.line_start name range)
             ?parent ())
      in
      List.iter
        (function
          | UA.Typedef (name, _, loc) ->
              add_decl name SymbolKind.Class "typedef"
                ("typedef " ^ name) loc None
          | UA.Enum (name, _, loc) ->
              add_decl name SymbolKind.Enum "enum" ("enum " ^ name) loc None
          | UA.Global (_, name, _, loc) ->
              add_decl name SymbolKind.Variable "global"
                ("global " ^ name) loc None
          | UA.Function fn ->
              let detail =
                match fn.UA.purpose with
                | Some purpose ->
                    Printf.sprintf "validator %s (%s)" fn.UA.name purpose
                | None -> "function " ^ fn.UA.name
              in
              let kind_text =
                if fn.UA.purpose <> None then "validator" else "function"
              in
              add_decl fn.UA.name SymbolKind.Function kind_text detail
                fn.UA.at None;
              List.iter
                (fun (pname, _) ->
                  if pname <> "" then
                    add_decl pname SymbolKind.Variable "parameter"
                      ("parameter " ^ pname) fn.UA.at (Some fn.UA.name))
                fn.UA.params)
        prog.UA.declarations;
      List.rev !acc


let spada_purpose_name (sp : SA.subprogram) : string option =
  let found = ref None in
  List.iter
    (fun (a : SA.aspect) ->
      if a.SA.asp_name_lower = "validator_entry" then
        match a.SA.asp_value with
        | SA.A_named entries ->
            List.iter
              (fun (k, v, _) ->
                if SA.lower k = "purpose" && !found = None then
                  match v with
                  | SA.A_expr e -> (
                      match e.SA.e_node with
                      | SA.E_name n -> found := Some (String.uppercase_ascii n)
                      | _ -> ())
                  | _ -> ())
              entries
        | _ -> ())
    sp.SA.sp_aspects;
  !found

let spada_symbols ~filename content : symbol list =
  let parse_or_empty () : SA.package option =
    try Some (Cabol_spada.Spada_parse.parse_source ~path:filename content)
    with _ -> None
  in
  match parse_or_empty () with
  | None -> []
  | Some pkg ->
      let acc = ref [] in
      let add s = acc := s :: !acc in
      let add_decl name kind kind_text detail (loc : D.loc) parent =
        let range = range_of_loc Spada loc in
        add
          (mk_sym ~name ~kind ~kind_text ~detail ~range
             ~selection_range:
               (name_range_at_or_after Spada ~content
                  ~from_line1:loc.D.line_start name range)
             ?parent ())
      in
      let pkg_range = range_of_loc Spada pkg.SA.pkg_span in
      add
        (mk_sym ~name:pkg.SA.pkg_name ~kind:SymbolKind.Module
           ~kind_text:"package"
           ~detail:("package " ^ pkg.SA.pkg_name)
           ~range:pkg_range
           ~selection_range:
             (name_range_at_or_after Spada ~content
                ~from_line1:pkg.SA.pkg_span.D.line_start pkg.SA.pkg_name
                pkg_range)
           ());
      let add_sub (sp : SA.subprogram) =
        let detail =
          match spada_purpose_name sp with
          | Some purpose ->
              Printf.sprintf "validator %s (%s)" sp.SA.sp_name purpose
          | None -> "function " ^ sp.SA.sp_name
        in
        let kind_text =
          if spada_purpose_name sp <> None then "validator" else "function"
        in
        add_decl sp.SA.sp_name SymbolKind.Function kind_text detail
          sp.SA.sp_span None;
        List.iter
          (fun (param : SA.param) ->
            List.iter
              (fun pname ->
                add_decl pname SymbolKind.Variable "parameter"
                  ("parameter " ^ pname) sp.SA.sp_span (Some sp.SA.sp_name))
              param.SA.p_names)
          sp.SA.sp_params
      in
      let add_decl_item (d : SA.decl) =
        match d with
        | SA.Type_decl { t_name; t_def; t_span; _ } ->
            let kind, kind_text =
              match t_def with
              | SA.Enum_def _ -> (SymbolKind.Enum, "enum")
              | _ -> (SymbolKind.Struct, "type")
            in
            add_decl t_name kind kind_text
              (kind_text ^ " " ^ t_name)
              t_span None
        | SA.Subtype_decl { s_name; s_span; _ } ->
            add_decl s_name SymbolKind.Struct "subtype"
              ("subtype " ^ s_name)
              s_span None
        | SA.Const_decl { c_names; c_span; _ } ->
            List.iter
              (fun cname ->
                add_decl cname SymbolKind.Constant "constant"
                  ("constant " ^ cname)
                  c_span None)
              c_names
        | SA.Enum_use_decl _ -> ()
        | SA.Var_decl _ -> ()
        | SA.Subprogram sp -> add_sub sp
      in
      List.iter add_decl_item (pkg.SA.pkg_spec @ pkg.SA.pkg_body_decls);
      List.iter add_sub pkg.SA.pkg_body_subs;
      List.rev !acc

let forthano_symbols ~filename content : symbol list =
  let parse_or_empty () : F4.program option =
    try Some (Cabol_forthano.Forthano_parse.parse_source ~path:filename content)
    with _ -> None
  in
  match parse_or_empty () with
  | None -> []
  | Some prog ->
      let acc = ref [] in
      let add s = acc := s :: !acc in
      let add_decl name kind kind_text detail (loc : D.loc) parent =
        let range = range_of_loc Forthano loc in
        add
          (mk_sym ~name ~kind ~kind_text ~detail ~range
             ~selection_range:
               (name_range_at_or_after Forthano ~content
                  ~from_line1:loc.D.line_start name range)
             ?parent ())
      in
      List.iter
        (fun (t : F4.type_decl) ->
          let kind, kind_text =
            match t.F4.td_kind with
            | F4.Enum_kind -> (SymbolKind.Enum, "enum")
            | F4.Variant_kind -> (SymbolKind.Enum, "variant")
            | F4.Record_kind -> (SymbolKind.Struct, "record")
          in
          add_decl t.F4.td_name kind kind_text
            (kind_text ^ " " ^ t.F4.td_name ^ " (Constr " ^ string_of_int t.F4.td_tag ^ ")")
            t.F4.td_span None;
          List.iter
            (fun (fd : F4.field_decl) ->
              add_decl fd.F4.fd_name SymbolKind.Property "field"
                (fd.F4.fd_name ^ ": " ^ fd.F4.fd_ty_name)
                fd.F4.fd_span (Some t.F4.td_name))
            t.F4.td_fields;
          List.iter
            (fun (ad : F4.arm_decl) ->
              add_decl ad.F4.ad_name SymbolKind.EnumMember "arm"
                (ad.F4.ad_name ^ " (Constr " ^ string_of_int ad.F4.ad_tag ^ ")")
                ad.F4.ad_span (Some t.F4.td_name))
            t.F4.td_arms)
        prog.F4.prog_types;
      List.iter
        (fun (p : F4.param_decl) ->
          add_decl p.F4.pd_name SymbolKind.Constant "parameter"
            ("parameter " ^ p.F4.pd_name ^ ": " ^ p.F4.pd_ty_name)
            p.F4.pd_span None)
        prog.F4.prog_params;
      List.iter
        (fun (w : F4.word_def) ->
          let is_entry =
            match prog.F4.prog_entry with
            | Some (_, ename, _) ->
                String.lowercase_ascii ename
                = String.lowercase_ascii w.F4.wd_name
            | None -> false
          in
          let kind_text = if is_entry then "validator" else "word" in
          add_decl w.F4.wd_name SymbolKind.Function kind_text
            (kind_text ^ " " ^ w.F4.wd_name) w.F4.wd_span None)
        prog.F4.prog_words;
      List.rev !acc

let lamada_symbols ~filename content : symbol list =
  let parse_or_empty () : LA.program option =
    try Some (Cabol_lamada.Lamada_parse.parse_source ~path:filename content)
    with _ -> None
  in
  match parse_or_empty () with
  | None -> []
  | Some prog ->
      let acc = ref [] in
      let add s = acc := s :: !acc in
      let add_decl name kind kind_text detail (loc : D.loc) parent =
        let range = range_of_loc Lamada loc in
        add
          (mk_sym ~name ~kind ~kind_text ~detail ~range
             ~selection_range:
               (name_range_at_or_after Lamada ~content
                  ~from_line1:loc.D.line_start name range)
             ?parent ())
      in
      let prog_range = range_of_loc Lamada prog.LA.prog_span in
      add
        (mk_sym ~name:prog.LA.prog_name ~kind:SymbolKind.Module
           ~kind_text:"module" ~detail:("module " ^ prog.LA.prog_name)
           ~range:prog_range
           ~selection_range:
             (name_range_at_or_after Lamada ~content
                ~from_line1:prog.LA.prog_span.D.line_start prog.LA.prog_name
                prog_range)
           ());
      List.iter
        (fun (sx : LA.sx) ->
          match LA.list_of sx with
          | Some (head :: name_sx :: _) -> (
              match (LA.name_of head, LA.name_of name_sx) with
              | Some head_name, Some name ->
                  let span = sx.LA.sx_span in
                  (match head_name with
                  | "define-record" ->
                      add_decl name SymbolKind.Struct "record"
                        ("record " ^ name) span None
                  | "define-variant" ->
                      add_decl name SymbolKind.Enum "variant"
                        ("variant " ^ name) span None
                  | "define-validator" ->
                      add_decl name SymbolKind.Function "validator"
                        ("validator " ^ name) span None
                  | "define-syntax-rule" ->
                      add_decl name SymbolKind.Function "macro"
                        ("macro " ^ name) span None
                  | "define" ->
                      add_decl name SymbolKind.Function "function"
                        ("function " ^ name) span None
                  | _ -> ())
              | _ -> ())
          | _ -> ())
        prog.LA.prog_decls;
      List.rev !acc

let linada_symbols ~filename content : symbol list =
  let parse_or_empty () : IA.program option =
    try Some (Cabol_linada.Linada_parse.parse_source ~path:filename content)
    with _ -> None
  in
  match parse_or_empty () with
  | None -> []
  | Some prog ->
      let acc = ref [] in
      let add s = acc := s :: !acc in
      let add_decl name kind kind_text detail (loc : D.loc) parent =
        let range = range_of_loc Linada loc in
        add
          (mk_sym ~name ~kind ~kind_text ~detail ~range
             ~selection_range:
               (name_range_at_or_after Linada ~content
                  ~from_line1:loc.D.line_start name range)
             ?parent ())
      in
      let add_type (t : IA.type_decl) =
        let kind, kind_text =
          match t.IA.d_kind with
          | IA.DRecord _ -> (SymbolKind.Struct, "record")
          | IA.DVariant _ -> (SymbolKind.Enum, "variant")
          | IA.DAlias _ -> (SymbolKind.Interface, "type alias")
          | IA.DOpaque -> (SymbolKind.Struct, "opaque type")
        in
        add_decl t.IA.d_name kind kind_text
          (kind_text ^ " " ^ t.IA.d_name) t.IA.d_span None
      in
      let add_fn (parent : string option) (fn : IA.fn_decl) =
        add_decl fn.IA.fn_name SymbolKind.Function "function"
          ("function " ^ fn.IA.fn_name) fn.IA.fn_span parent;
        List.iter
          (fun (p : IA.param_decl) ->
            add_decl p.IA.p_name SymbolKind.Variable "parameter"
              ("parameter " ^ p.IA.p_name) p.IA.p_span (Some fn.IA.fn_name))
          fn.IA.fn_params
      in
      let add_const (c : IA.const_decl) =
        add_decl c.IA.c_name SymbolKind.Constant "const"
          ("const " ^ c.IA.c_name) c.IA.c_span None
      in
      List.iter
        (function
          | IA.TValidator v ->
              add_decl v.IA.v_name SymbolKind.Function "validator"
                ("validator " ^ v.IA.v_name) v.IA.v_span None;
              List.iter add_type v.IA.v_types;
              List.iter (add_fn (Some v.IA.v_name)) v.IA.v_fns;
              List.iter add_const v.IA.v_consts;
              List.iter
                (fun (e : IA.entry_decl) ->
                  add_decl e.IA.e_name SymbolKind.Function "validator entry"
                    (e.IA.e_purpose ^ " " ^ e.IA.e_name) e.IA.e_span
                    (Some v.IA.v_name);
                  List.iter
                    (fun (p : IA.param_decl) ->
                      add_decl p.IA.p_name SymbolKind.Variable "parameter"
                        ("parameter " ^ p.IA.p_name) p.IA.p_span
                        (Some e.IA.e_name))
                    e.IA.e_params)
                v.IA.v_entries
          | IA.TType t -> add_type t
          | IA.TFn fn -> add_fn None fn
          | IA.TConst c -> add_const c)
        prog.IA.prog_decls;
      List.rev !acc

let adatalk_symbols ~filename content : symbol list =
  let parse_or_empty () : TA.program option =
    try Some (Cabol_adatalk.Adatalk_parse.parse_source ~path:filename content)
    with _ -> None
  in
  match parse_or_empty () with
  | None -> []
  | Some prog ->
      let acc = ref [] in
      let add s = acc := s :: !acc in
      let add_decl name kind kind_text detail (loc : D.loc) parent =
        let range = range_of_loc Adatalk loc in
        add
          (mk_sym ~name ~kind ~kind_text ~detail ~range
             ~selection_range:
               (name_range_at_or_after Adatalk ~content
                  ~from_line1:loc.D.line_start name range)
             ?parent ())
      in
      List.iter
        (fun (c : TA.class_def) ->
          let detail =
            Printf.sprintf "Validator subclass: #%s" c.TA.c_name
          in
          add_decl c.TA.c_name SymbolKind.Module "class" detail
            c.TA.c_span None;
          List.iter
            (fun iv ->
              add_decl iv SymbolKind.Property "instance variable"
                ("instance variable " ^ iv) c.TA.c_span (Some c.TA.c_name))
            c.TA.c_ivars)
        prog.TA.prog_classes;
      List.iter
        (fun (m : TA.method_def) ->
          let detail =
            if m.TA.m_category = "" then
              Printf.sprintf "%s>>%s" m.TA.m_class m.TA.m_selector
            else
              Printf.sprintf "%s>>%s (%s)" m.TA.m_class m.TA.m_selector
                m.TA.m_category
          in
          add_decl m.TA.m_selector SymbolKind.Function "method" detail
            m.TA.m_span (Some m.TA.m_class))
        (TA.all_methods prog);
      List.rev !acc

let obj_uplc_symbols ~filename content : symbol list =
  let parse_or_empty () : OA.program option =
    try Some (Cabol_obj_uplc.Obj_uplc_parse.parse_source ~path:filename content)
    with _ -> None
  in
  match parse_or_empty () with
  | None -> []
  | Some prog ->
      let acc = ref [] in
      let add s = acc := s :: !acc in
      let add_decl name kind kind_text detail (loc : D.loc) parent =
        let range = range_of_loc Obj_uplc loc in
        add
          (mk_sym ~name ~kind ~kind_text ~detail ~range
             ~selection_range:
               (name_range_at_or_after Obj_uplc ~content
                  ~from_line1:loc.D.line_start name range)
             ?parent ())
      in
      let add_type (td : OA.type_decl) =
        let kind, kind_text =
          match td.OA.d_kind with
          | OA.DRecord _ -> (SymbolKind.Struct, "record")
          | OA.DVariant _ -> (SymbolKind.Enum, "variant")
          | OA.DOpaque -> (SymbolKind.Struct, "opaque type")
        in
        add_decl td.OA.d_name kind kind_text
          (kind_text ^ " " ^ td.OA.d_name) td.OA.d_span None
      in
      List.iter
        (function
          | OA.TType td -> add_type td
          | OA.TParams (fs, _sp) ->
              List.iter
                (fun (f : OA.field_decl) ->
                   add_decl f.OA.f_name SymbolKind.Variable "script parameter"
                     ("script parameter " ^ f.OA.f_name) f.OA.f_span None)
                fs
          | OA.TValidator v ->
              add_decl v.OA.v_name SymbolKind.Function "validator"
                ("validator " ^ v.OA.v_name) v.OA.v_span None;
              List.iter
                (fun (m : OA.method_decl) ->
                   let sel = OA.selector_of_method m in
                   add_decl sel SymbolKind.Function "method"
                     ("method " ^ sel) m.OA.m_span (Some v.OA.v_name);
                   List.iter
                     (fun (_pty, pname, pspan) ->
                        add_decl pname SymbolKind.Variable "parameter"
                          ("parameter " ^ pname) pspan (Some sel))
                     m.OA.m_params)
                v.OA.v_methods
          | OA.TImpl (name, ms, _sp) ->
              List.iter
                (fun (m : OA.method_decl) ->
                   let sel = OA.selector_of_method m in
                   add_decl sel SymbolKind.Function "method"
                     ("method " ^ sel) m.OA.m_span (Some name))
                ms)
        prog.OA.prog_decls;
      List.rev !acc

let extract_symbols_raw (f : frontend) ~filename content : symbol list =
  try
    match f with
    | Cabol -> []
    | Pascard -> pascard_symbols ~filename content
    | Adabasic -> basic_symbols ~filename content
    | Cardalog -> cardalog_symbols ~filename content
    | Karda -> karda_symbols ~filename content
    | Cardaql -> cardaql_symbols ~filename content
    | Uplc_c -> uplc_symbols ~filename content
    | Spada -> spada_symbols ~filename content
    | Forthano -> forthano_symbols ~filename content
    | Lamada -> lamada_symbols ~filename content
    | Linada -> linada_symbols ~filename content
    | Adatalk -> adatalk_symbols ~filename content
    | Obj_uplc -> obj_uplc_symbols ~filename content
  with _ -> []

let extract_symbols (f : frontend) ~filename content : symbol list =
  List.map
    (fun (sym : symbol) ->
      { sym with
        range = utf16_range_of_byte_range content sym.range;
        selection_range =
          utf16_range_of_byte_range content sym.selection_range })
    (extract_symbols_raw f ~filename content)

let document_symbols (f : frontend) ~filename content : DocumentSymbol.t list =
  let syms = extract_symbols f ~filename content in
  let rec build depth (s : symbol) : DocumentSymbol.t =
    let children =
      if depth >= 4 then []
      else
        List.filter_map
          (fun (c : symbol) ->
            if c.parent = Some s.name && c.name <> s.name then Some c
            else None)
          syms
        |> List.map (build (depth + 1))
    in
    (* A symbol whose range precedes/inverts is clamped to its
       selection range (outline clients reject inverted ranges). *)
    let range, sel =
      if s.range.end_.line < s.range.start.line
         || (s.range.end_.line = s.range.start.line
             && s.range.end_.character < s.range.start.character)
      then (s.selection_range, s.selection_range)
      else (s.range, s.selection_range)
    in
    DocumentSymbol.create () ~name:s.name ~kind:s.kind ~range
      ~selectionRange:sel ~detail:s.detail ~children
  in
  let roots =
    List.filter (fun (s : symbol) -> s.parent = None) syms
  in
  let roots =
    if roots = [] then
      List.filter
        (fun (s : symbol) ->
          match s.parent with
          | None -> true
          | Some p -> not (List.exists (fun (x : symbol) -> x.name = p) syms))
        syms
    else roots
  in
  List.map (build 0) roots

let workspace_symbols_of_source (f : frontend) ~filename content :
    SymbolInformation.t list =
  let uri = DocumentUri.of_path filename in
  extract_symbols f ~filename content
  |> List.map (fun (s : symbol) ->
         SymbolInformation.create () ~name:s.name ~kind:s.kind
           ~location:(Location.create ~uri ~range:s.selection_range))

let symbol_infos (f : frontend) ~filename content :
    Lsp_types.symbol_info list =
  let uri = DocumentUri.of_path filename in
  extract_symbols f ~filename content
  |> List.map (fun (s : symbol) ->
         let base = symbol_base_name s in
         {
           Lsp_types.name = base;
           kind = s.kind;
           definition_loc = Location.create ~uri ~range:s.selection_range;
           references =
             occurrences f ~content base
             |> List.map (utf16_range_of_byte_range content)
             |> List.map (fun range -> Location.create ~uri ~range);
         })

(* ── Diagnostics / IR / compile routes ───────────────────────────── *)

let adabasic_program ~filename content :
    (IR.program, D.t list) result =
  match Cabol_adabasic.Adabasic.check ~filename content with
  | Error ds -> Error ds
  | Ok g -> (
      match Cabol_adabasic.Adabasic.validators g with
      | [] -> Cabol_adabasic.Adabasic.to_program ~filename content
      | first :: _ ->
          Cabol_adabasic.Adabasic.to_program ~validator:first ~filename content)

let to_ir_program (f : frontend) ~filename content :
    (IR.program, D.t list) result =
  match f with
  | Cabol ->
      Error
        [ synth_backend_diag f
            "CABOL IR route is owned by Compile_helper, not Frontend_adapter" ]
  | Pascard -> (
      match Cabol_pascard.Pascard.lower_source ~filename content with
      | Ok prog -> Ok prog
      | Error d -> Error [ d ])
  | Adabasic -> adabasic_program ~filename content
  | Cardalog ->
      (match Cabol_cardalog.Cardalog.ir_of_source ~filename content with
      | Error ds -> Error ds
      | Ok (_, prog) -> Ok prog)
  | Karda -> Cabol_karda.Karda.program_of_source ~path:filename content
  | Cardaql -> Cabol_cardaql.Cardaql.program_of_source ~path:filename content
  | Uplc_c -> Cabol_uplc_c.Uplc_c.program_of_source ~path:filename content
  | Spada -> Cabol_spada.Spada.program_of_source ~path:filename content
  | Forthano -> Cabol_forthano.Forthano.program_of_source ~path:filename content
  | Lamada -> Cabol_lamada.Lamada.program_of_source ~path:filename content
  | Linada -> Cabol_linada.Linada.program_of_source ~path:filename content
  | Adatalk -> Cabol_adatalk.Adatalk.program_of_source ~path:filename content
  | Obj_uplc -> Cabol_obj_uplc.Obj_uplc.program_of_source ~path:filename content

(** Backend diagnostics for a successfully lowered program
    (validation + the unconditional-accept warning), mirroring the
    sibling CLI [check] routes. *)
let post_lower_diags (f : frontend) (prog : IR.program) : D.t list =
  match IR.validate prog with
  | Error ds -> ds
  | Ok () ->
      let extra =
        match f with
        | Pascard | Karda -> Option.to_list (IR.unconditional_accept_warning prog)
        | _ -> []
      in
      extra

let frontend_diagnostics (f : frontend) ~filename content : D.t list =
  (* Per-frontend check routes (parse + check + lower), matching the
     CLI [check] commands; for CardaLog the analysis warnings are
     included exactly as its CLI prints them. *)
  try
    match f with
    | Cabol -> []
    | Pascard -> Cabol_pascard.Pascard.check_source ~filename content
    | Adabasic -> (
        match to_ir_program f ~filename content with
        | Error ds -> ds
        | Ok prog -> post_lower_diags f prog)
    | Cardalog -> (
        match Cabol_cardalog.Cardalog.ir_of_source ~filename content with
        | Error ds -> ds
        | Ok (an, prog) ->
            post_lower_diags f prog
            @ an.Cabol_cardalog.Cardalog_check.warnings)
    | Karda -> Cabol_karda.Karda.check_source ~path:filename content
    | Cardaql -> Cabol_cardaql.Cardaql.check_source ~path:filename content
    | Uplc_c -> Cabol_uplc_c.Uplc_c.check_source ~filename content
    | Spada -> Cabol_spada.Spada.check_diags ~path:filename content
    | Forthano -> Cabol_forthano.Forthano.check_diags ~path:filename content
    | Lamada -> Cabol_lamada.Lamada.check_diags ~path:filename content
    | Linada -> Cabol_linada.Linada.check_diags ~path:filename content
    | Adatalk -> Cabol_adatalk.Adatalk.check_diags ~path:filename content
    | Obj_uplc -> Cabol_obj_uplc.Obj_uplc.check_diags ~path:filename content
  with e ->
    [ D.error ~code:"LSP-E-INTERNAL" ~message:(internal_error_message e)
        ~help:"internal compiler error — please report"
        ~origin:D.Backend ~language_id:(language_id f) () ]

(* ── Midnight admission (sibling frontends) ──────────────────────── *)
(* Mirrors the [Frontend_cli.run] dispatch order exactly:
   bounded-vector, then MapPrivacy composition, then Map, then
   Privacy, then the Checked (Boolean) route. Each family's own
   [claims_source] is the selector, so a claimed-but-invalid source
   fails on its own route with its own located diagnostics instead
   of falling through to another family. Prepared values come from
   the shared [Cabol_midnight.Product_service]. *)

module MCI = Cabol_midnight.Checked_input
module PS = Cabol_midnight.Product_service

let pascard_checked ~filename ~source =
  match Cabol_pascard.Midnight_syntax.parse ~filename source with
  | Ok program -> Cabol_pascard.Midnight_check.check program
  | Error diagnostics ->
      Error
        (List.map
           (fun (d : Cabol_pascard.Midnight_syntax.diagnostic) ->
             let span = d.span in
             {
               MCI.code = d.code;
               message = d.message;
               span =
                 {
                   MCI.filename = span.file;
                   line_start = span.start_p.line;
                   col_start = span.start_p.col;
                   line_end = span.end_p.line;
                   col_end = span.end_p.col;
                 };
             })
           diagnostics)

let claims_midnight (f : frontend) ~filename content : bool =
  try
    match f with
    | Cabol -> false
    | Pascard ->
        Cabol_pascard.Midnight_bounded_vector.claims_source ~filename
          ~source:content
        || Cabol_pascard.Midnight_map_check.claims_composition_source
             ~filename ~source:content
        || Cabol_pascard.Midnight_map_check.claims_source ~filename
             ~source:content
        || Cabol_pascard.Midnight_privacy_check.claims_source ~filename
             ~source:content
        || Cabol_pascard.Midnight_syntax.claims_source ~filename
             ~source:content
    | Adabasic ->
        Cabol_adabasic.Midnight_bounded_vector.claims_source ~filename
          ~source:content
        || Cabol_adabasic.Midnight_map_check.claims_composition_source
             ~filename ~source:content
        || Cabol_adabasic.Midnight_map_check.claims_source ~filename
             ~source:content
        || Cabol_adabasic.Midnight_privacy_check.claims_source ~filename
             ~source:content
        || Cabol_adabasic.Midnight_syntax.claims_source ~filename
             ~source:content
    | Cardalog ->
        Cabol_cardalog.Midnight_vector_check.claims_source ~filename
          ~source:content
        || Cabol_cardalog.Midnight_map_check.claims_composition_source
             ~filename ~source:content
        || Cabol_cardalog.Midnight_map_check.claims_source ~filename
             ~source:content
        || Cabol_cardalog.Midnight_privacy_check.claims_source ~filename
             ~source:content
        || Cabol_cardalog.Midnight_syntax.claims_source ~filename
             ~source:content
    | Cardaql ->
        Cabol_cardaql_midnight.Midnight_bounded_vector.claims_source ~filename
          ~source:content
        || Cabol_cardaql_midnight.Midnight_map_check.claims_source ~filename
             ~source:content
        || Cabol_cardaql_midnight.Midnight_privacy_check.claims_source ~filename
             ~source:content
        || Cabol_cardaql_midnight.Midnight_syntax.claims_source ~filename
             ~source:content
    | Uplc_c ->
        Cabol_uplc_c_midnight.Midnight_bounded_vector.claims_source ~filename
          ~source:content
        || Cabol_uplc_c_midnight.Midnight_map_check.claims_source ~filename
             ~source:content
        || Cabol_uplc_c_midnight.Midnight_privacy_check.claims_source ~filename
             ~source:content
        || Cabol_uplc_c_midnight.Midnight_syntax.claims_source ~filename
             ~source:content
    | Spada ->
        Cabol_spada_midnight.Midnight_bounded_vector.claims_source ~filename
          ~source:content
        || Cabol_spada_midnight.Midnight_map_check.claims_source ~filename
             ~source:content
        || Cabol_spada_midnight.Midnight_privacy_check.claims_source ~filename
             ~source:content
        || Cabol_spada_midnight.Midnight_syntax.claims_source ~filename
             ~source:content
    | Forthano ->
        Cabol_forthano_midnight.Midnight_bounded_vector.claims_source ~filename
          ~source:content
        || Cabol_forthano_midnight.Midnight_map_check.claims_source ~filename
             ~source:content
        || Cabol_forthano_midnight.Midnight_privacy_check.claims_source ~filename
             ~source:content
        || Cabol_forthano_midnight.Midnight_syntax.claims_source ~filename
             ~source:content
    | Lamada ->
        Cabol_lamada_midnight.Midnight_bounded_vector.claims_source ~filename
          ~source:content
        || Cabol_lamada_midnight.Midnight_map_check.claims_source ~filename
             ~source:content
        || Cabol_lamada_midnight.Midnight_privacy_check.claims_source ~filename
             ~source:content
        || Cabol_lamada_midnight.Midnight_syntax.claims_source ~filename
             ~source:content
    | Linada ->
        Cabol_linada_midnight.Midnight_bounded_vector.claims_source ~filename
          ~source:content
        || Cabol_linada_midnight.Midnight_map_check.claims_source ~filename
             ~source:content
        || Cabol_linada_midnight.Midnight_privacy_check.claims_source ~filename
             ~source:content
        || Cabol_linada_midnight.Midnight_syntax.claims_source ~filename
             ~source:content
    | Adatalk ->
        Cabol_adatalk_midnight.Midnight_bounded_vector.claims_source ~filename
          ~source:content
        || Cabol_adatalk_midnight.Midnight_map_check.claims_source ~filename
             ~source:content
        || Cabol_adatalk_midnight.Midnight_privacy_check.claims_source ~filename
             ~source:content
        || Cabol_adatalk_midnight.Midnight_syntax.claims_source ~filename
             ~source:content
    | Obj_uplc ->
        Cabol_obj_uplc_midnight.Midnight_bounded_vector.claims_source ~filename
          ~source:content
        || Cabol_obj_uplc_midnight.Midnight_map_check.claims_source ~filename
             ~source:content
        || Cabol_obj_uplc_midnight.Midnight_privacy_check.claims_source ~filename
             ~source:content
        || Cabol_obj_uplc_midnight.Midnight_syntax.claims_source ~filename
             ~source:content
    | Karda ->
        Cabol_karda.Midnight_vector_check.claims_source ~filename
          ~source:content
        || Cabol_karda.Midnight_map_check.claims_composition_source
             ~filename ~source:content
        || Cabol_karda.Midnight_map_check.claims_source ~filename
             ~source:content
        || Cabol_karda.Midnight_privacy_check.claims_source ~filename
             ~source:content
        || Cabol_karda.Midnight_frontend.claims_source ~filename
             ~source:content
  with _ -> false

let midnight_not_claimed_diag (f : frontend) ~filename : MCI.diagnostic =
  {
    MCI.code = "MIDNIGHT-PRODUCT-INPUT";
    message =
      Printf.sprintf
        "cabol.compileToMidnight requires a MIDNIGHT-ZKIR-V1 source; this \
         %s document does not claim a Midnight target. Use \
         cabol.compileToUplc for CARDANO-UPLC-V3 documents."
        (language_id f);
    span =
      {
        MCI.filename;
        line_start = 1;
        col_start = 0;
        line_end = 1;
        col_end = 0;
      };
  }

let prepare_midnight (f : frontend) ~filename content :
    (PS.prepared, MCI.diagnostic list) result =
  try
    match f with
    | Cabol ->
        Error
          [
            {
              MCI.code = "LSP-FRONTEND";
              message =
                "CABOL Midnight route is owned by Compile_helper, not \
                 Frontend_adapter";
              span =
                {
                  MCI.filename;
                  line_start = 1;
                  col_start = 0;
                  line_end = 1;
                  col_end = 0;
                };
            };
          ]
    | Pascard ->
        if
          Cabol_pascard.Midnight_bounded_vector.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_pascard.Midnight_bounded_vector.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_bounded_vector checked)
        else if
          Cabol_pascard.Midnight_map_check.claims_composition_source
            ~filename ~source:content
        then
          (match
             Cabol_pascard.Midnight_map_check.check_composition_source
               ~filename ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_map_privacy checked)
        else if
          Cabol_pascard.Midnight_map_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_pascard.Midnight_map_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_map checked)
        else if
          Cabol_pascard.Midnight_privacy_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_pascard.Midnight_privacy_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_privacy checked)
        else if
          Cabol_pascard.Midnight_syntax.claims_source ~filename
            ~source:content
        then
          (match pascard_checked ~filename ~source:content with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_checked checked)
        else Error [ midnight_not_claimed_diag f ~filename ]
    | Adabasic ->
        if
          Cabol_adabasic.Midnight_bounded_vector.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_adabasic.Midnight_bounded_vector.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_bounded_vector checked)
        else if
          Cabol_adabasic.Midnight_map_check.claims_composition_source
            ~filename ~source:content
        then
          (match
             Cabol_adabasic.Midnight_map_check.check_composition_source
               ~filename ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_map_privacy checked)
        else if
          Cabol_adabasic.Midnight_map_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_adabasic.Midnight_map_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_map checked)
        else if
          Cabol_adabasic.Midnight_privacy_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_adabasic.Midnight_privacy_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_privacy checked)
        else if
          Cabol_adabasic.Midnight_syntax.claims_source ~filename
            ~source:content
        then
          (match Cabol_adabasic.Midnight_check.check_source ~filename
                   ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_checked checked)
        else Error [ midnight_not_claimed_diag f ~filename ]
    | Cardalog ->
        if
          Cabol_cardalog.Midnight_vector_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_cardalog.Midnight_vector_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_bounded_vector checked)
        else if
          Cabol_cardalog.Midnight_map_check.claims_composition_source
            ~filename ~source:content
        then
          (match
             Cabol_cardalog.Midnight_map_check.check_composition_source
               ~filename ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_map_privacy checked)
        else if
          Cabol_cardalog.Midnight_map_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_cardalog.Midnight_map_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_map checked)
        else if
          Cabol_cardalog.Midnight_privacy_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_cardalog.Midnight_privacy_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_privacy checked)
        else if
          Cabol_cardalog.Midnight_syntax.claims_source ~filename
            ~source:content
        then
          (match Cabol_cardalog.Midnight_check.check_source ~filename
                   ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_checked checked)
        else Error [ midnight_not_claimed_diag f ~filename ]
    | Karda ->
        if
          Cabol_karda.Midnight_vector_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_karda.Midnight_vector_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_bounded_vector checked)
        else if
          Cabol_karda.Midnight_map_check.claims_composition_source
            ~filename ~source:content
        then
          (match
             Cabol_karda.Midnight_map_check.check_composition_source
               ~filename ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_map_privacy checked)
        else if
          Cabol_karda.Midnight_map_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_karda.Midnight_map_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_map checked)
        else if
          Cabol_karda.Midnight_privacy_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_karda.Midnight_privacy_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_privacy checked)
        else if
          Cabol_karda.Midnight_frontend.claims_source ~filename
            ~source:content
        then
          (match Cabol_karda.Midnight_frontend.check_source ~filename
                   ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_checked checked)
        else Error [ midnight_not_claimed_diag f ~filename ]
    | Cardaql ->
        if
          Cabol_cardaql_midnight.Midnight_bounded_vector.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_cardaql_midnight.Midnight_bounded_vector.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_bounded_vector checked)
        else if
          Cabol_cardaql_midnight.Midnight_map_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_cardaql_midnight.Midnight_map_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_map checked)
        else if
          Cabol_cardaql_midnight.Midnight_privacy_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_cardaql_midnight.Midnight_privacy_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_privacy checked)
        else if
          Cabol_cardaql_midnight.Midnight_syntax.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_cardaql_midnight.Midnight_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_checked checked)
        else Error [ midnight_not_claimed_diag f ~filename ]
    | Uplc_c ->
        if
          Cabol_uplc_c_midnight.Midnight_bounded_vector.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_uplc_c_midnight.Midnight_bounded_vector.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_bounded_vector checked)
        else if
          Cabol_uplc_c_midnight.Midnight_map_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_uplc_c_midnight.Midnight_map_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_map checked)
        else if
          Cabol_uplc_c_midnight.Midnight_privacy_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_uplc_c_midnight.Midnight_privacy_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_privacy checked)
        else if
          Cabol_uplc_c_midnight.Midnight_syntax.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_uplc_c_midnight.Midnight_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_checked checked)
        else Error [ midnight_not_claimed_diag f ~filename ]
    | Spada ->
        if
          Cabol_spada_midnight.Midnight_bounded_vector.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_spada_midnight.Midnight_bounded_vector.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_bounded_vector checked)
        else if
          Cabol_spada_midnight.Midnight_map_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_spada_midnight.Midnight_map_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_map checked)
        else if
          Cabol_spada_midnight.Midnight_privacy_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_spada_midnight.Midnight_privacy_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_privacy checked)
        else if
          Cabol_spada_midnight.Midnight_syntax.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_spada_midnight.Midnight_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_checked checked)
        else Error [ midnight_not_claimed_diag f ~filename ]
    | Forthano ->
        if
          Cabol_forthano_midnight.Midnight_bounded_vector.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_forthano_midnight.Midnight_bounded_vector.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_bounded_vector checked)
        else if
          Cabol_forthano_midnight.Midnight_map_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_forthano_midnight.Midnight_map_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_map checked)
        else if
          Cabol_forthano_midnight.Midnight_privacy_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_forthano_midnight.Midnight_privacy_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_privacy checked)
        else if
          Cabol_forthano_midnight.Midnight_syntax.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_forthano_midnight.Midnight_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_checked checked)
        else Error [ midnight_not_claimed_diag f ~filename ]
    | Lamada ->
        if
          Cabol_lamada_midnight.Midnight_bounded_vector.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_lamada_midnight.Midnight_bounded_vector.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_bounded_vector checked)
        else if
          Cabol_lamada_midnight.Midnight_map_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_lamada_midnight.Midnight_map_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_map checked)
        else if
          Cabol_lamada_midnight.Midnight_privacy_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_lamada_midnight.Midnight_privacy_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_privacy checked)
        else if
          Cabol_lamada_midnight.Midnight_syntax.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_lamada_midnight.Midnight_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_checked checked)
        else Error [ midnight_not_claimed_diag f ~filename ]
    | Linada ->
        if
          Cabol_linada_midnight.Midnight_bounded_vector.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_linada_midnight.Midnight_bounded_vector.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_bounded_vector checked)
        else if
          Cabol_linada_midnight.Midnight_map_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_linada_midnight.Midnight_map_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_map checked)
        else if
          Cabol_linada_midnight.Midnight_privacy_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_linada_midnight.Midnight_privacy_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_privacy checked)
        else if
          Cabol_linada_midnight.Midnight_syntax.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_linada_midnight.Midnight_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_checked checked)
        else Error [ midnight_not_claimed_diag f ~filename ]
    | Adatalk ->
        if
          Cabol_adatalk_midnight.Midnight_bounded_vector.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_adatalk_midnight.Midnight_bounded_vector.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_bounded_vector checked)
        else if
          Cabol_adatalk_midnight.Midnight_map_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_adatalk_midnight.Midnight_map_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_map checked)
        else if
          Cabol_adatalk_midnight.Midnight_privacy_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_adatalk_midnight.Midnight_privacy_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_privacy checked)
        else if
          Cabol_adatalk_midnight.Midnight_syntax.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_adatalk_midnight.Midnight_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_checked checked)
        else Error [ midnight_not_claimed_diag f ~filename ]
    | Obj_uplc ->
        if
          Cabol_obj_uplc_midnight.Midnight_bounded_vector.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_obj_uplc_midnight.Midnight_bounded_vector.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_bounded_vector checked)
        else if
          Cabol_obj_uplc_midnight.Midnight_map_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_obj_uplc_midnight.Midnight_map_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_map checked)
        else if
          Cabol_obj_uplc_midnight.Midnight_privacy_check.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_obj_uplc_midnight.Midnight_privacy_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_privacy checked)
        else if
          Cabol_obj_uplc_midnight.Midnight_syntax.claims_source ~filename
            ~source:content
        then
          (match
             Cabol_obj_uplc_midnight.Midnight_check.check_source ~filename
               ~source:content
           with
          | Error ds -> Error ds
          | Ok checked -> PS.prepare_checked checked)
        else Error [ midnight_not_claimed_diag f ~filename ]
  with e ->
    Error
      [
        {
          MCI.code = "LSP-E-INTERNAL";
          message = internal_error_message e;
          span =
            {
              MCI.filename;
              line_start = 1;
              col_start = 0;
              line_end = 1;
              col_end = 0;
            };
        };
      ]

let diag_of_checked_c (content_opt : string option) (f : frontend) (d : MCI.diagnostic) : Diagnostic.t =
  let span = d.MCI.span in
  Diagnostic.create ()
    ~range:
      (match content_opt with
       | None ->
           range_of_span_f f span.MCI.line_start span.MCI.col_start
             span.MCI.line_end span.MCI.col_end
       | Some c ->
           range_of_span_f_in_content c span.MCI.line_start span.MCI.col_start
             span.MCI.line_end span.MCI.col_end)
    ~severity:DiagnosticSeverity.Error
    ~source:(language_id f)
    ~code:(`String d.MCI.code)
    ~message:d.MCI.message

(** Code-lens command for a sibling document: Midnight when the
    source claims a Midnight target, UPLC otherwise. CABOL keeps its
    AST-target dispatch in the server ([Cabol] returns the UPLC
    command here as a placeholder). *)
let code_lens_command (f : frontend) ~filename content : string =
  if claims_midnight f ~filename content
  then "cabol.compileToMidnight"
  else "cabol.compileToUplc"

let code_lens_title (f : frontend) ~filename content : string =
  if claims_midnight f ~filename content
  then "$(zap) Show generated Midnight"
  else "$(zap) Show generated UPLC"

let diagnostics (f : frontend) ~filename content : Diagnostic.t list =
  try
    match f with
    | Cabol ->
        snd (Diagnostics.analyze_document ~filename content)
    | _ ->
        if claims_midnight f ~filename content then
          (* Midnight sources are admitted by their Midnight checkers,
             not the UPLC route: valid Midnight is diagnostic-free and
             invalid Midnight reports its own located diagnostics. *)
          (match prepare_midnight f ~filename content with
          | Ok _ -> []
          | Error ds -> List.map (diag_of_checked_c (Some content) f) ds)
        else
          List.map (diag_of_backend_c (Some content) f)
            (frontend_diagnostics f ~filename content)
  with e -> [ synth_diag f (internal_error_message e) ]

let analyze (f : frontend) ~filename content =
  (diagnostics f ~filename content, extract_symbols f ~filename content)

let compile_config (f : frontend) : Cabol_backend.Backend_config.t =
  let base = Cabol_backend.Backend_config.default () in
  { base with
    Cabol_backend.Backend_config.optimization =
      Cabol_common.Optimization_level.O1;
    pretty = true;
    validate_semantics = false;
    emit_source_map = true;
    language_id = language_id f;
  }

let compile_to_uplc (f : frontend) ~filename content :
    (string * string, D.t list) result =
  if is_cabol f then
    Error [ synth_backend_diag f "use Compile_helper for CABOL" ]
  else
    try
      match to_ir_program f ~filename content with
      | Error ds -> Error ds
      | Ok prog -> (
          match
            Cabol_backend.Cardano_ir_lower.compile
              ~requested_optimization:Cabol_common.Optimization_level.O1
              (compile_config f) prog
          with
          | Error ds -> Error ds
          | Ok outcome -> (
              match outcome.artifacts with
              | None -> Error outcome.diagnostics
              | Some artifacts -> (
                  match artifacts.source_map_v3 with
                  | Some sm -> Ok (artifacts.uplc_text, sm)
                  | None ->
                      Error
                        [ D.error ~code:"LSP-FRONTEND"
                            ~message:
                              "backend compile succeeded without source map"
                            ~origin:D.Backend
                            ~language_id:(language_id f) () ])))
    with e ->
      Error
        [ D.error ~code:"LSP-E-INTERNAL" ~message:(internal_error_message e)
            ~help:"internal compiler error — please report"
            ~origin:D.Backend ~language_id:(language_id f) () ]

(* ── Hover / definition / references / completion ────────────────── *)

let name_eq (f : frontend) a b =
  if case_insensitive f
  then String.lowercase_ascii a = String.lowercase_ascii b
  else a = b

let last_segment (word : string) : string =
  match List.rev (String.split_on_char '.' word) with
  | last :: _ -> last
  | [] -> word

let first_segment (word : string) : string =
  match String.split_on_char '.' word with
  | first :: _ -> first
  | [] -> word

let find_symbol (f : frontend) (syms : symbol list) ~(line : int)
    (word : string) : symbol option =
  let candidates =
    List.filter
      (fun (s : symbol) ->
        name_eq f s.name word || name_eq f (symbol_base_name s) word
        || name_eq f s.name (first_segment word))
      syms
  in
  match candidates with
  | [] -> None
  | [ one ] -> Some one
  | many ->
      (* Prefer the declaration enclosing the position, else the
         nearest preceding definition, else the first. *)
      let enclosing =
        List.find_opt
          (fun (s : symbol) ->
            s.range.start.line <= line && line <= s.range.end_.line)
          many
      in
      (match enclosing with
      | Some _ as hit -> hit
      | None ->
          let preceding =
            List.filter
              (fun (s : symbol) -> s.selection_range.start.line <= line)
              many
          in
          (match preceding with
          | [] -> Some (List.hd many)
          | list ->
              Some
                (List.fold_left
                   (fun best (s : symbol) ->
                     if
                       s.selection_range.start.line
                       > best.selection_range.start.line
                     then s
                     else best)
                   (List.hd list) list)))

let hover_at (f : frontend) ~filename ~content ~line ~character :
    string option =
  match word_at f ~content ~line ~character with
  | None -> None
  | Some word ->
      let syms = extract_symbols f ~filename content in
      (match find_symbol f syms ~line word with
      | Some s ->
          Some
            (Printf.sprintf "**%s** (%s)\n\n%s\n\nDefined at line %d"
               word s.kind_text s.detail
               (s.selection_range.start.line + 1))
      | None ->
          let builtin =
            match lookup_exact_or_ci f (builtins f) word with
            | Some _ as hit -> hit
            | None -> lookup_exact_or_ci f (builtins f) (last_segment word)
          in
          (match builtin with
          | Some (name, doc) ->
              Some
                (Printf.sprintf "**%s** (Plutus V3 builtin)\n\n%s" name doc)
          | None -> (
              match lookup_exact_or_ci f (keywords f) word with
              | Some (name, doc) ->
                  Some (Printf.sprintf "**%s** (keyword)\n\n%s" name doc)
              | None -> None)))

let definition_at (f : frontend) ~filename ~content ~line ~character :
    Location.t option =
  let uri = DocumentUri.of_path filename in
  match word_at f ~content ~line ~character with
  | None -> None
  | Some word ->
      let syms = extract_symbols f ~filename content in
      (match find_symbol f syms ~line word with
      | Some s ->
          Some (Location.create ~uri ~range:s.selection_range)
      | None ->
          if f = Cardalog then
            (* Clause-local variable: first occurrence in the clause
               containing the position. *)
            match Cabol_cardalog.Cardalog_parse.parse ~filename content with
            | Error _ -> None
            | Ok prog ->
                let line1 = line + 1 in
                let clause =
                  List.find_opt
                    (function
                      | CA.Clause cl ->
                          cl.CA.cloc.D.line_start <= line1
                          && line1 <= cl.CA.cloc.D.line_end
                      | CA.Directive _ -> false)
                    prog.CA.statements
                in
                (match clause with
                | Some (CA.Clause cl) ->
                    let occs =
                      List.map (utf16_range_of_byte_range content)
                        (occurrences f ~content word)
                    in
                    let in_clause =
                      List.filter
                        (fun (r : Range.t) ->
                          cl.CA.cloc.D.line_start - 1 <= r.start.line
                          && r.start.line <= cl.CA.cloc.D.line_end - 1)
                        occs
                    in
                    (match in_clause with
                    | r :: _ -> Some (Location.create ~uri ~range:r)
                    | [] -> None)
                | _ -> None)
          else None)

let references_at (f : frontend) ~filename ~content ~line ~character :
    Location.t list =
  match word_at f ~content ~line ~character with
  | None -> []
  | Some word ->
      let uri = DocumentUri.of_path filename in
      let name =
        match find_symbol f (extract_symbols f ~filename content) ~line word with
        | Some s -> symbol_base_name s
        | None -> first_segment word
      in
      occurrences f ~content name
      |> List.map (utf16_range_of_byte_range content)
      |> List.map (fun range -> Location.create ~uri ~range)

let completion_kind_of (k : SymbolKind.t) : CompletionItemKind.t =
  match k with
  | SymbolKind.Function -> CompletionItemKind.Function
  | SymbolKind.Module -> CompletionItemKind.Module
  | SymbolKind.Constant -> CompletionItemKind.Value
  | SymbolKind.EnumMember -> CompletionItemKind.Enum
  | SymbolKind.Variable -> CompletionItemKind.Variable
  | _ -> CompletionItemKind.Text

let completions (f : frontend) ~filename content : CompletionItem.t list =
  let lang = language_id f in
  let kw_items =
    List.map
      (fun (w, doc) ->
        CompletionItem.create () ~label:w ~kind:CompletionItemKind.Keyword
          ~detail:(lang ^ " keyword") ~documentation:(`String doc))
      (keywords f)
  in
  let builtin_items =
    List.map
      (fun (w, doc) ->
        CompletionItem.create () ~label:w ~kind:CompletionItemKind.Function
          ~detail:"Plutus V3 builtin" ~documentation:(`String doc))
      (builtins f)
  in
  let seen : (string, unit) Hashtbl.t = Hashtbl.create 32 in
  let sym_items =
    List.filter_map
      (fun (s : symbol) ->
        let base = symbol_base_name s in
        if Hashtbl.mem seen base then None
        else begin
          Hashtbl.replace seen base ();
          Some
            (CompletionItem.create () ~label:base
               ~kind:(completion_kind_of s.kind)
               ~detail:s.kind_text ~documentation:(`String s.detail))
        end)
      (extract_symbols f ~filename content)
  in
  sym_items @ builtin_items @ kw_items

(* ── Semantic tokens ─────────────────────────────────────────────── *)
(* Indices into [Lsp_semantic_tokens.legend]: the original five
   (variable/parameter/function/enumMember/property) plus the
   appended tail keyword(5)/string(6)/number(7)/comment(8).       *)

let tok_variable = 0
let tok_parameter = 1
let tok_function = 2
let tok_enum_member = 3
let tok_property = 4
let tok_keyword = 5
let tok_string = 6
let tok_number = 7
let tok_comment = 8

(** Lexical spans for strings/comments/numbers plus multi-line block
    comment ranges [(start_line0, end_line0)]. One pass over the
    whole text so block comments/strings spanning lines work. *)
let lex_spans (f : frontend) (content : string) :
    (int * int * int * int) list * (int * int) list =
  let n = String.length content in
  let tokens = ref [] in
  let blocks = ref [] in
  let emit line col len ty =
    if len > 0 then tokens := (line, col, len, ty) :: !tokens
  in
  let line_starts = ref [ 0 ] in
  for i = 0 to n - 1 do
    (* R2: lone-CR is a line terminator too (CRLF counts once, at the
       LF). *)
    if content.[i] = '\n' then line_starts := (i + 1) :: !line_starts
    else if
      content.[i] = '\r' && (i + 1 >= n || content.[i + 1] <> '\n')
    then line_starts := (i + 1) :: !line_starts
  done;
  let line_starts = Array.of_list (List.rev !line_starts) in
  let line_col_of off =
    let lo = ref 0 in
    let hi = ref (Array.length line_starts - 1) in
    while !lo < !hi do
      let mid = (!lo + !hi + 1) / 2 in
      if line_starts.(mid) <= off then lo := mid else hi := mid - 1
    done;
    (!lo, off - line_starts.(!lo))
  in
  (* Emit [ty] tokens for [start_off, end_off), split per line. *)
  let emit_span start_off end_off ty =
    let rec go off =
      if off >= end_off then ()
      else begin
        let (line, col) = line_col_of off in
        let line_end =
          if line + 1 < Array.length line_starts then line_starts.(line + 1) - 1
          else n
        in
        let seg_end = min end_off line_end in
        (* R2: never include a CRLF's trailing CR in a token's
           length — the CR is part of the line terminator, not the
           token text (comment/string tokens reaching EOL). *)
        let (seg_end, next_off) =
          if
            seg_end = line_end && line_end > off && line_end < n
            && content.[line_end - 1] = '\r'
            && content.[line_end] = '\n'
          then (line_end - 1, line_end + 1)
          else (seg_end, seg_end + 1)
        in
        emit line col (seg_end - off) ty;
        go next_off
      end
    in
    go start_off
  in
  let is_line_comment_at i =
    match f with
    | Pascard -> i + 1 < n && content.[i] = '/' && content.[i + 1] = '/'
    | Adabasic -> content.[i] = '\''
    | Cardalog -> content.[i] = '%'
    | Cardaql | Spada ->
        i + 1 < n && content.[i] = '-' && content.[i + 1] = '-'
    | Forthano ->
        content.[i] = '\\'
        && (i + 1 >= n || content.[i + 1] = ' ' || content.[i + 1] = '\t'
            || content.[i + 1] = '\n')
    | Lamada -> content.[i] = ';'
    | Linada | Obj_uplc ->
        i + 1 < n && content.[i] = '/' && content.[i + 1] = '/'
    | Uplc_c -> i + 1 < n && content.[i] = '/' && content.[i + 1] = '/'
    | Karda ->
        content.[i] = '/'
        && (let (line, _) = line_col_of i in
            let s = line_starts.(line) in
            let only_ws = ref true in
            for j = s to i - 1 do
              if content.[j] <> ' ' && content.[j] <> '\t' then only_ws := false
            done;
            !only_ws
            && (i + 1 >= n || content.[i + 1] = '\n' || content.[i + 1] = ' '
                || content.[i + 1] = '\t'))
    | Adatalk -> false
    | Cabol -> false
  in
  let block_comment_at i : string option =
    match f with
    | Pascard ->
        if content.[i] = '{' then Some "}"
        else if i + 1 < n && content.[i] = '(' && content.[i + 1] = '*'
        then Some "*)"
        else None
    | Cardalog ->
        if i + 1 < n && content.[i] = '/' && content.[i + 1] = '*'
        then Some "*/"
        else None
    | Cardaql | Uplc_c | Linada | Obj_uplc ->
        if i + 1 < n && content.[i] = '/' && content.[i + 1] = '*'
        then Some "*/"
        else None
    | Adatalk ->
        (* Smalltalk double-quoted comments, possibly multi-line. *)
        if content.[i] = '"' then Some "\"" else None
    | _ -> None
  in
  let string_quote_at i : char option =
    match f with
    | Pascard -> if content.[i] = '\'' then Some '\'' else None
    | Adabasic | Karda | Spada | Forthano | Lamada | Linada | Obj_uplc ->
        if content.[i] = '"' then Some '"' else None
    | Cardaql -> if content.[i] = '\'' then Some '\'' else None
    | Uplc_c ->
        if content.[i] = '"' || content.[i] = '\'' then Some content.[i]
        else None
    | Cardalog ->
        if content.[i] = '\'' || content.[i] = '"' then Some content.[i]
        else None
    | Adatalk -> None (* `"..."` is a comment here; `'sym'` is a symbol *)
    | Cabol -> None
  in
  let i = ref 0 in
  while !i < n do
    if is_line_comment_at !i then begin
      let start = !i in
      while !i < n && content.[!i] <> '\n' && content.[!i] <> '\r' do incr i done;
      emit_span start !i tok_comment
    end else if Option.is_some (block_comment_at !i) then begin
      let close = Option.get (block_comment_at !i) in
      let start = !i in
      let closelen = String.length close in
      let j = ref (!i + closelen) in
      let found = ref false in
      while !j < n && not !found do
        if !j + closelen <= n && String.sub content !j closelen = close then begin
          found := true;
          j := !j + closelen
        end else incr j
      done;
      let finish = if !found then !j else n in
      emit_span start finish tok_comment;
      let (l1, _) = line_col_of start in
      let (l2, _) = line_col_of (max start (finish - 1)) in
      if l2 > l1 then blocks := (l1, l2) :: !blocks;
      i := finish
    end else if Option.is_some (string_quote_at !i) then begin
      let q = Option.get (string_quote_at !i) in
      let start = !i in
      incr i;
      let closed = ref false in
      while !i < n && not !closed do
        if content.[!i] = q then begin
          if !i + 1 < n && content.[!i + 1] = q then i := !i + 2 (* doubled quote escape *)
          else begin
            incr i;
            closed := true
          end
        end else incr i
      done;
      emit_span start !i tok_string
    end else begin
      incr i
    end
  done;
  (* Numbers outside the spans above: digit runs (with 0x hex for
     Karda). Spans already emitted occupy [tokens]; a digit run is a
     number when it is not inside any emitted span — checked by
     offset interval reconstruction below. *)
  let covered =
    List.map (fun (line, col, len, _ty) ->
      let off = line_starts.(line) + col in
      (off, off + len)) !tokens
  in
  let is_covered off =
    List.exists (fun (a, b) -> a <= off && off < b) covered
  in
  let j = ref 0 in
  while !j < n do
    let c = content.[!j] in
    if c >= '0' && c <= '9' && not (is_covered !j) then begin
      let start = !j in
      let hex =
        f = Karda && !j + 1 < n && content.[!j] = '0'
        && (content.[!j + 1] = 'x' || content.[!j + 1] = 'X')
      in
      if hex then begin
        j := !j + 2;
        while !j < n
              && ((content.[!j] >= '0' && content.[!j] <= '9')
                  || (content.[!j] >= 'a' && content.[!j] <= 'f')
                  || (content.[!j] >= 'A' && content.[!j] <= 'F')) do
          incr j
        done
      end else begin
        while !j < n && content.[!j] >= '0' && content.[!j] <= '9' do incr j done;
        if !j + 1 < n && content.[!j] = '.'
           && content.[!j + 1] >= '0' && content.[!j + 1] <= '9' then begin
          incr j;
          while !j < n && content.[!j] >= '0' && content.[!j] <= '9' do incr j done
        end
      end;
      let (line, col) = line_col_of start in
      emit line col (!j - start) tok_number
    end else incr j
  done;
  (List.rev !tokens, List.rev !blocks)

let semantic_token_index_of_kind (s : symbol) : int =
  match s.kind_text with
  | "parameter" | "script parameter" -> tok_parameter
  | _ -> (
      match s.kind with
      | SymbolKind.Function -> tok_function
      | SymbolKind.EnumMember -> tok_enum_member
      | SymbolKind.Struct | SymbolKind.Enum | SymbolKind.Property
      | SymbolKind.Module ->
          tok_property
      | SymbolKind.Variable | SymbolKind.Constant -> tok_variable
      | _ -> tok_variable)

let semantic_tokens (f : frontend) ~filename content : SemanticTokens.t =
  if is_cabol f then SemanticTokens.create ~data:[||] ()
  else begin
    let (lex_toks, _) = lex_spans f content in
    let covered_lines : ((int * int * int) list) =
      List.filter_map
        (fun (line, col, len, ty) ->
          if ty = tok_string || ty = tok_comment then Some (line, col, col + len)
          else None)
        lex_toks
    in
    let in_covered line col =
      List.exists
        (fun (l, a, b) -> l = line && a <= col && col < b) covered_lines
    in
    (* Name -> token index table (frontend case rules). *)
    let tbl : (string, int) Hashtbl.t = Hashtbl.create 64 in
    let key_of s = if case_insensitive f then String.lowercase_ascii s else s in
    List.iter
      (fun (s : symbol) ->
        let idx = semantic_token_index_of_kind s in
        Hashtbl.replace tbl (key_of s.name) idx;
        Hashtbl.replace tbl (key_of (symbol_base_name s)) idx)
      (extract_symbols f ~filename content);
    let kw_set : (string, unit) Hashtbl.t = Hashtbl.create 32 in
    List.iter (fun (w, _) -> Hashtbl.replace kw_set (key_of w) ()) (keywords f);
    let bi_set : (string, unit) Hashtbl.t = Hashtbl.create 64 in
    List.iter (fun (w, _) -> Hashtbl.replace bi_set (key_of w) ()) (builtins f);
    let word_toks = ref [] in
    List.iteri
      (fun li line ->
        let n = String.length line in
        let i = ref 0 in
        while !i < n do
          if is_word_char f line.[!i]
             && (!i = 0 || not (is_word_char f line.[!i - 1]))
          then begin
            let start = !i in
            while !i < n && is_word_char f line.[!i] do incr i done;
            let word = String.sub line start (!i - start) in
            let first = word.[0] in
            if not (in_covered li start)
               && not (first >= '0' && first <= '9')
            then
              let idx_opt =
                match Hashtbl.find_opt tbl (key_of word) with
                | Some idx -> Some idx
                | None ->
                    if Hashtbl.mem bi_set (key_of word)
                       || Hashtbl.mem bi_set (key_of (last_segment word))
                    then Some tok_function
                    else if Hashtbl.mem kw_set (key_of word) then Some tok_keyword
                    else if
                      f = Cardalog
                      && ((first >= 'A' && first <= 'Z') || first = '_')
                    then Some tok_variable
                    else (
                      match Hashtbl.find_opt tbl (key_of (first_segment word)) with
                      | Some idx -> Some idx
                      | None -> None)
              in
              (match idx_opt with
              | Some idx -> word_toks := (li, start, String.length word, idx) :: !word_toks
              | None -> ())
          end else incr i
        done)
      (lines_of content);
    (* Token start/length below this point are UTF-16 code units:
       convert the byte-based lex/word tokens per line. The
       [in_covered] test above stays in byte space. *)
    let lines_arr = Array.of_list (lines_of content) in
    let to_u16 (line, col, len, ty) =
      let lt =
        if line >= 0 && line < Array.length lines_arr then lines_arr.(line)
        else ""
      in
      let cs = Lsp_protocol.utf16_col_of_utf8_byte_col lt col in
      let ce = Lsp_protocol.utf16_col_of_utf8_byte_col lt (col + len) in
      (line, cs, ce - cs, ty)
    in
    let all =
      List.map to_u16 (List.rev lex_toks @ List.rev !word_toks)
    in
    let sorted =
      List.sort
        (fun (l1, c1, _, _) (l2, c2, _, _) ->
          let cmp = compare l1 l2 in
          if cmp <> 0 then cmp else compare c1 c2)
        all
    in
    let prev_line = ref 0 in
    let prev_col = ref 0 in
    let buf = ref [] in
    List.iter
      (fun (line, col, len, ty) ->
        let dline = line - !prev_line in
        let dcol = if dline = 0 then col - !prev_col else col in
        buf := 0 :: ty :: len :: dcol :: dline :: !buf;
        prev_line := line;
        prev_col := col)
      sorted;
    SemanticTokens.create ~data:(Array.of_list (List.rev !buf)) ()
  end

(* ── Folding ranges ──────────────────────────────────────────────── *)

let folding_range_lines start_line end_line : FoldingRange.t option =
  if end_line > start_line then
    Some (FoldingRange.create ~startLine:start_line ~endLine:end_line ())
  else None

let pascard_folding ~filename content : FoldingRange.t list =
  let acc = ref [] in
  let add_span (s : PA.span) =
    let r = pascard_range_of_span s in
    (match folding_range_lines r.start.line r.end_.line with
    | Some fr -> acc := fr :: !acc
    | None -> ())
  in
  (match Cabol_pascard.Pascard_parse.parse ~filename content with
  | Error _ -> []
  | Ok (PA.Program prog) ->
      add_span prog.PA.at;
      let rec walk_stmt (st : PA.stmt) : unit =
        match st with
        | PA.S_block (body, span) ->
            add_span span;
            List.iter walk_stmt body
        | PA.S_if (_, then_s, else_s, span) ->
            add_span span;
            walk_stmt then_s;
            Option.iter walk_stmt else_s
        | PA.S_case (_, arms, else_body, span) ->
            add_span span;
            List.iter
              (fun (a : PA.case_arm) ->
                add_span a.PA.arm_at;
                List.iter walk_stmt a.PA.body)
              arms;
            Option.iter (List.iter walk_stmt) else_body
        | PA.S_for (_, _, body, span) | PA.S_for_range (_, _, _, body, span) ->
            add_span span;
            walk_stmt body
        | _ -> ()
      in
      List.iter
        (function
          | PA.D_routine r ->
              add_span r.PA.r_at;
              List.iter walk_stmt r.PA.r_body
          | _ -> ())
        prog.PA.decls;
      List.iter walk_stmt prog.PA.body;
      List.rev !acc
  | Ok (PA.Unit unit_) ->
      List.iter
        (function
          | PA.D_routine r -> add_span r.PA.r_at
          | _ -> ())
        unit_.PA.u_decls;
      List.rev !acc)

let basic_folding ~filename content : FoldingRange.t list =
  match Cabol_adabasic.Adabasic.parse ~filename content with
  | Error _ -> []
  | Ok contract ->
      let acc = ref [] in
      let add_loc (loc : D.loc) =
        let s = max 0 (loc.D.line_start - 1) in
        let e = max 0 (loc.D.line_end - 1) in
        match folding_range_lines s e with
        | Some fr -> acc := fr :: !acc
        | None -> ()
      in
      (* Declaration locs can be just the header line; extend a
         routine/validator fold to its last body statement. *)
      let add_decl_range (loc : D.loc) (body : BA.stmt list) =
        let e =
          match List.rev body with
          | [] -> max 0 (loc.D.line_end - 1)
          | last :: _ -> max 0 (last.BA.sloc.D.line_end - 1)
        in
        let s = max 0 (loc.D.line_start - 1) in
        match folding_range_lines s e with
        | Some fr -> acc := fr :: !acc
        | None -> ()
      in
      add_loc contract.BA.contract_loc;
      let rec walk_stmts stmts =
        List.iter
          (fun (st : BA.stmt) ->
            match st.BA.s with
            | BA.If (branches, else_) ->
                add_loc st.BA.sloc;
                List.iter (fun (_, b) -> walk_stmts b) branches;
                Option.iter walk_stmts else_
            | BA.Select (_, arms) ->
                add_loc st.BA.sloc;
                List.iter
                  (fun (a : BA.case_arm) ->
                    add_loc a.BA.arm_loc;
                    walk_stmts a.BA.body)
                  arms
            | BA.For (_, _, _, _, body) ->
                add_loc st.BA.sloc;
                walk_stmts body
            | BA.ForEach (_, _, _, body) ->
                add_loc st.BA.sloc;
                walk_stmts body
            | BA.MatchList (_, arms) ->
                add_loc st.BA.sloc;
                List.iter
                  (fun (a : BA.list_arm) ->
                    add_loc a.BA.la_loc;
                    walk_stmts a.BA.la_body)
                  arms
            | _ -> ())
          stmts
      in
      List.iter
        (function
          | BA.Function { loc; body; _ } ->
              add_decl_range loc body;
              walk_stmts body
          | BA.Validator { loc; body; _ } ->
              add_decl_range loc body;
              walk_stmts body
          | BA.Type (_, _, _, _, loc) | BA.Enum (_, _, loc)
          | BA.Choice (_, _, loc) | BA.Const (_, _, _, loc) ->
              add_loc loc)
        contract.BA.decls;
      List.rev !acc

let cardalog_folding ~filename content : FoldingRange.t list =
  match Cabol_cardalog.Cardalog_parse.parse ~filename content with
  | Error _ -> []
  | Ok prog ->
      List.filter_map
        (function
          | CA.Clause cl ->
              folding_range_lines (max 0 (cl.CA.cloc.D.line_start - 1))
                (max 0 (cl.CA.cloc.D.line_end - 1))
          | CA.Directive _ -> None)
        prog.CA.statements

let karda_folding ~filename content : FoldingRange.t list =
  try
    let m = Cabol_karda.Karda_parse.parse_module ~path:filename content in
    let acc = ref [] in
    let add_span (span : D.loc) =
      match
        folding_range_lines (max 0 (span.D.line_start - 1))
          (max 0 (span.D.line_end - 1))
      with
      | Some fr -> acc := fr :: !acc
      | None -> ()
    in
    let rec walk (e : KA.expr) : unit =
      match e with
      | KA.Lambda (_params, body, span) ->
          add_span span;
          List.iter walk body
      | KA.Block (xs, _) ->
          (match xs with
          | _ :: _ :: _ -> add_span (KA.span_of e)
          | _ -> ());
          List.iter walk xs
      | KA.Cond (xs, span) ->
          add_span span;
          List.iter walk xs
      | KA.Assign (_, rhs, span) ->
          add_span span;
          walk rhs
      | KA.App (f0, args, _) ->
          walk f0;
          List.iter walk args
      | KA.Monad (_, x, _) | KA.Each (x, _, _) | KA.Derived (_, _, x, _) ->
          walk x
      | KA.Dyad (_, a, b, _) ->
          walk a;
          walk b
      | KA.List (xs, _) -> List.iter walk xs
      | KA.Int _ | KA.Bool _ | KA.Bytes _ | KA.Str _ | KA.Sym _ | KA.Name _
      | KA.Empty _ ->
          ()
    in
    List.iter walk m.KA.stmts;
    List.rev !acc
  with _ -> []

let cardaql_folding ~filename content : FoldingRange.t list =
  try
    let m = Cabol_cardaql.Cardaql_parse.parse_module ~path:filename content in
    let acc = ref [] in
    let add_span (span : D.loc) =
      match
        folding_range_lines (max 0 (span.D.line_start - 1))
          (max 0 (span.D.line_end - 1))
      with
      | Some fr -> acc := fr :: !acc
      | None -> ()
    in
    List.iter (fun (t : QA.type_decl) -> add_span t.QA.type_span) m.QA.types;
    List.iter
      (fun ((_, q) : string * QA.query) -> add_span q.QA.query_span)
      m.QA.validator.QA.ctes;
    List.iter
      (fun (a : QA.assertion) -> add_span a.QA.assertion_span)
      m.QA.validator.QA.assertions;
    add_span m.QA.validator.QA.validator_span;
    List.rev !acc
  with _ -> []

let uplc_folding ~filename:_ content : FoldingRange.t list =
  (* C statement locations are start-token spans, so folding is derived
     from matched braces outside comments and literals instead. *)
  try
    let n = String.length content in
    let acc = ref [] in
    let stack = ref [] in
    let line = ref 0 in
    let i = ref 0 in
    let at j = if j < n then content.[j] else '\000' in
    while !i < n do
      let c = content.[!i] in
      if c = '\n' then (incr line; incr i)
      else if c = '/' && at (!i + 1) = '/' then begin
        while !i < n && content.[!i] <> '\n' do incr i done
      end else if c = '/' && at (!i + 1) = '*' then begin
        i := !i + 2;
        while !i < n && not (content.[!i] = '*' && at (!i + 1) = '/') do
          if content.[!i] = '\n' then incr line;
          incr i
        done;
        i := min n (!i + 2)
      end else if c = '"' || c = '\'' then begin
        let q = c in
        incr i;
        while !i < n && content.[!i] <> q do
          if content.[!i] = '\\' then incr i;
          if !i < n && content.[!i] = '\n' then incr line;
          incr i
        done;
        if !i < n then incr i
      end else if c = '{' then begin
        stack := !line :: !stack;
        incr i
      end else if c = '}' then begin
        (match !stack with
         | open_line :: rest ->
             stack := rest;
             (match folding_range_lines open_line !line with
              | Some fr -> acc := fr :: !acc
              | None -> ())
         | [] -> ());
        incr i
      end else incr i
    done;
    List.rev !acc
  with _ -> []


let spada_folding ~filename:_ content : FoldingRange.t list =
  (* SPADA spans are start-token spans, so folding is derived from
     matched block keywords (package/record/begin/if/case/for) outside
     comments and strings. *)
  let acc = ref [] in
  let stack : (string * int) list ref = ref [] in
  let line_no = ref 0 in
  let words_of_line line =
    let n = String.length line in
    let buf = Buffer.create n in
    let i = ref 0 in
    while !i < n do
      let c = line.[!i] in
      if c = '-' && !i + 1 < n && line.[!i + 1] = '-' then i := n
      else if c = '"' then begin
        while !i < n && line.[!i] <> '"' do incr i done;
        if !i < n then incr i;
        Buffer.add_char buf ' '
      end else begin
        Buffer.add_char buf c;
        incr i
      end
    done;
    String.split_on_char ' '
      (Buffer.contents buf
       |> String.map (fun c ->
              if (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
                 || (c >= '0' && c <= '9') || c = '_' || c = '\''
              then c
              else ' '))
    |> List.filter (fun w -> w <> "")
    |> List.map String.lowercase_ascii
  in
  let pop_to kind =
    let go = function
      | [] -> []
      | (k, open_line) :: rest ->
          let matched =
            (kind = "any" && (k = "package" || k = "begin"))
            || k = kind
            || (kind = "loop" && k = "forloop")
          in
          if matched then begin
            (match folding_range_lines open_line !line_no with
             | Some fr -> acc := fr :: !acc
             | None -> ());
            rest
          end else rest
    in
    stack := go !stack
  in
  List.iter
    (fun line ->
      let words = Array.of_list (words_of_line line) in
      for idx = 0 to Array.length words - 1 do
        let w = words.(idx) in
        let next = if idx + 1 < Array.length words then words.(idx + 1) else "" in
        (match w with
         | "package" -> stack := ("package", !line_no) :: !stack
         | "record" ->
             (* `end record` is a closer, handled under "end" *)
             if idx = 0 || words.(idx - 1) <> "end" then
               stack := ("record", !line_no) :: !stack
         | "begin" -> stack := ("begin", !line_no) :: !stack
         | "case" ->
             if idx = 0 || words.(idx - 1) <> "end" then
               stack := ("case", !line_no) :: !stack
         | "for" ->
             (* Bounded loop only: a `loop` keyword later on the line.
                Quantified expressions (`for all`) have none. *)
             let has_loop = ref false in
             for j = idx + 1 to Array.length words - 1 do
               if words.(j) = "loop" then has_loop := true
             done;
             if !has_loop then stack := ("forloop", !line_no) :: !stack
         | "if" ->
             (* Statement `if` only: expression `(if ... then ...)`
                is not preceded by a statement boundary token. *)
             let prev = if idx = 0 then "begin" else words.(idx - 1) in
             if List.mem prev [ "begin"; "then"; "else"; "elsif"; "loop" ] then
               stack := ("if", !line_no) :: !stack
         | "end" ->
             (match next with
              | "if" -> pop_to "if"
              | "record" -> pop_to "record"
              | "case" -> pop_to "case"
              | "loop" -> pop_to "loop"
              | _ -> pop_to "any")
         | _ -> ())
      done;
      incr line_no)
    (lines_of content);
  List.rev !acc

(** Generic bracket-stack folding for the bracketed sibling
    frontends (LamAda parens, LinAda braces, AdaTalk blocks/brackets),
    skipping each language's line comments and strings. *)
let bracket_folding ~(opens : char list) ~(closes : char list)
    ~(line_comment : string) ~(string_quote : char option) content :
    FoldingRange.t list =
  let acc = ref [] in
  let stack : int list ref = ref [] in
  let line_starts =
    let starts = ref [ 0 ] in
    String.iteri
      (fun i c -> if c = '\n' then starts := (i + 1) :: !starts)
      content;
    Array.of_list (List.rev !starts)
  in
  let line_of off =
    let lo = ref 0 and hi = ref (Array.length line_starts - 1) in
    while !lo < !hi do
      let mid = (!lo + !hi + 1) / 2 in
      if line_starts.(mid) <= off then lo := mid else hi := mid - 1
    done;
    !lo
  in
  let n = String.length content in
  let i = ref 0 in
  let clen = String.length line_comment in
  while !i < n do
    let c = content.[!i] in
    if
      clen > 0 && !i + clen <= n && String.sub content !i clen = line_comment
    then begin
      while !i < n && content.[!i] <> '\n' do incr i done
    end else if Some c = string_quote then begin
      let q = c in
      incr i;
      while !i < n && content.[!i] <> q do
        if content.[!i] = '\\' && !i + 1 < n then i := !i + 2 else incr i
      done;
      if !i < n then incr i
    end else if List.mem c opens then begin
      stack := line_of !i :: !stack;
      incr i
    end else if List.mem c closes then begin
      (match !stack with
      | open_line :: rest ->
          stack := rest;
          (match folding_range_lines open_line (line_of !i) with
          | Some fr -> acc := fr :: !acc
          | None -> ())
      | [] -> ());
      incr i
    end else incr i
  done;
  List.rev !acc

(** Forthano folding: word definitions (`:` ... `;`) and CASE blocks,
    outside backslash comments and strings. *)
let forthano_folding ~filename:_ content : FoldingRange.t list =
  let acc = ref [] in
  let stack : int list ref = ref [] in
  let line_no = ref 0 in
  let words_of_line line =
    let n = String.length line in
    let buf = Buffer.create n in
    let i = ref 0 in
    while !i < n do
      let c = line.[!i] in
      if c = '\\' && (!i + 1 >= n || line.[!i + 1] = ' ') then i := n
      else if c = '"' then begin
        while !i < n && line.[!i] <> '"' do incr i done;
        if !i < n then incr i;
        Buffer.add_char buf ' '
      end else begin
        Buffer.add_char buf c;
        incr i
      end
    done;
    String.split_on_char ' '
      (Buffer.contents buf
       |> String.map (fun c ->
              if
                (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
                || (c >= '0' && c <= '9') || c = '_' || c = ':' || c = ';'
              then c
              else ' '))
    |> List.filter (fun w -> w <> "")
    |> List.map String.lowercase_ascii
  in
  List.iter
    (fun line ->
      let words = words_of_line line in
      let first = match words with w :: _ -> w | [] -> "" in
      (* A `:` opening a definition at line head pushes; a lone `;`
         (word terminator) pops. CASE/ENDCASE nest the same way. *)
      (match words with ":" :: _ -> stack := !line_no :: !stack | _ -> ());
      if first = "case" then stack := !line_no :: !stack;
      if List.mem "endcase" words then
        (match !stack with
        | open_line :: rest ->
            stack := rest;
            (match folding_range_lines open_line !line_no with
            | Some fr -> acc := fr :: !acc
            | None -> ())
        | [] -> ());
      if (match List.rev words with ";" :: _ -> true | _ -> false) then
        (match !stack with
        | open_line :: rest ->
            stack := rest;
            (match folding_range_lines open_line !line_no with
            | Some fr -> acc := fr :: !acc
            | None -> ())
        | [] -> ());
      incr line_no)
    (lines_of content);
  List.rev !acc

let folding_ranges (f : frontend) ~filename content : FoldingRange.t list =
  if is_cabol f then []
  else begin
    let ast_ranges =
      try
        match f with
        | Cabol -> []
        | Pascard -> pascard_folding ~filename content
        | Adabasic -> basic_folding ~filename content
        | Cardalog -> cardalog_folding ~filename content
        | Karda -> karda_folding ~filename content
        | Cardaql -> cardaql_folding ~filename content
        | Uplc_c -> uplc_folding ~filename content
        | Spada -> spada_folding ~filename content
        | Forthano -> forthano_folding ~filename content
        | Lamada ->
            bracket_folding ~opens:[ '(' ] ~closes:[ ')' ]
              ~line_comment:";" ~string_quote:(Some '"') content
        | Linada ->
            bracket_folding ~opens:[ '{' ] ~closes:[ '}' ]
              ~line_comment:"//" ~string_quote:(Some '"') content
        | Adatalk ->
            bracket_folding ~opens:[ '['; '{' ] ~closes:[ ']'; '}' ]
              ~line_comment:"" ~string_quote:None content
        | Obj_uplc ->
            bracket_folding ~opens:[ '['; '{' ] ~closes:[ ']'; '}' ]
              ~line_comment:"//" ~string_quote:(Some '"') content
      with _ -> []
    in
    let (_, blocks) = lex_spans f content in
    let comment_ranges =
      List.filter_map (fun (a, b) -> folding_range_lines a b) blocks
    in
    ast_ranges @ comment_ranges
  end
