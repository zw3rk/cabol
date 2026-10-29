(** CPS transformation errors *)

type t =
  | EmptyQualifierList
  | InvalidGobackStatement of string
  | InvalidEvaluateTrueValue
  | UnsupportedPattern of string
  | UnsupportedInspectTarget of string
  | FieldNotFound of string
  | UndefinedCondition of string * string
  | InvalidCallUsage of string
  | LinkageWrite of Cabol_common.Ast.loc * string
    (** CBL-57 (user decision 2026-10-24): a procedure write to a
        LINKAGE item on the Cardano target. Carries the written
        operand's location and the bare diagnostic body (the ["error:
        [CBL-57]"] wrapper is added by [to_string]). Raised by the CPS
        transform at the point where a write target resolves to LINKAGE
        storage — the same resolution the lowering uses — so the check
        and the lowering cannot disagree. The CLI prints it without the
        generic "CPS transformation error:" prefix (it carries its own
        registered code); the LSP maps it to a ranged CBL-57
        diagnostic. *)
  | DuplicateWsLinkage of (Cabol_common.Ast.loc * string) list
    (** CBL-61 (user decision 2026-10-25): a data name declared in both
        WORKING-STORAGE and LINKAGE on the Cardano target. Carries one
        (first LINKAGE declaration's location, bare diagnostic body
        naming every declaration of that name in both sections) pair
        per clashing name, ordered by each name's first
        WORKING-STORAGE declaration (the ["error: [CBL-61]"] wrapper is
        added by [to_string], one line per pair). Raised once per
        program, before lowering, before any CBL-57 refusal of those
        names. Same CLI/LSP treatment as [LinkageWrite] (bare print;
        one ranged CBL-61 diagnostic per pair). The transform can only
        raise one error, so the full list rides in the one error. *)
  | AmbiguousName of Cabol_common.Ast.loc * string
    (** CBL-77 (user decision 2026-10-30): a bare data-name reference
        with more than one DATA DIVISION declaration it could denote,
        or a qualified reference still matching more than one
        declaration, on the Cardano target. Carries the reference's
        location and the bare diagnostic body. *)
  | StringRule of Cabol_common.Ast.loc * string * string
    (** Lane 31 (user decision 2026-10-26): a STRING/UNSTRING static
        shape rule on the Cardano target (CBL-63/64/65). Carries (the
        written operand's location, the rule code, the bare diagnostic
        body); [to_string] renders [file:line:col: error: [CODE] body]. *)
  | Located of Cabol_common.Ast.loc option * string
    (** A free-form message tagged with the source location of the
        statement being transformed (when known). Used for errors that
        arise deep in lowering helpers — invalid SELECT hex / UTXO
        references, unsupported selected-reference comparisons — so the
        diagnostic points at the offending CABOL line/column instead of
        surfacing as a bare [Failure] with no location. *)
  | Internal_invariant of string
    (** M59: an internal-invariant refutation in the transformer (a
        branch the preceding guard/arity check has already excluded).
        Raised as a typed error carrying the site description instead
        of an opaque [assert false] abort, so a transformer bug is
        diagnosable at the CLI boundary like any other transform
        error. Not reachable from user input. *)

exception Error of t

let to_string = function
  | EmptyQualifierList ->
      "Empty qualifier list in multi-level qualified reference"
  | InvalidGobackStatement msg ->
      Printf.sprintf "Invalid GOBACK statement: %s" msg
  | InvalidEvaluateTrueValue ->
      "Cannot use literal values with EVALUATE TRUE"
  | UnsupportedPattern pattern ->
      Printf.sprintf "Unsupported pattern: %s" pattern
  | UnsupportedInspectTarget target ->
      Printf.sprintf "Unsupported target in INSPECT: %s" target
  | FieldNotFound field ->
      Printf.sprintf "Field not found in linkage records: %s" field
  | UndefinedCondition (var, cond) ->
      Printf.sprintf "Undefined condition name '%s' for variable '%s'" cond var
  | InvalidCallUsage msg ->
      Printf.sprintf "Invalid CALL usage: %s" msg
  | LinkageWrite (loc, msg) ->
      (* D4 (user decision 2026-10-27): printed columns are 1-based
         everywhere; the stored loc stays 0-based (LSP ranges read the
         loc, not this text). *)
      Printf.sprintf "%s:%d:%d: error: [CBL-57] %s"
        loc.Cabol_common.Ast.filename loc.Cabol_common.Ast.line_start
        (loc.Cabol_common.Ast.col_start + 1) msg
  | AmbiguousName (loc, msg) ->
      (* Same D4 column rule as CBL-57 above. *)
      Printf.sprintf "%s:%d:%d: error: [CBL-77] %s"
        loc.Cabol_common.Ast.filename loc.Cabol_common.Ast.line_start
        (loc.Cabol_common.Ast.col_start + 1) msg
  | DuplicateWsLinkage pairs ->
      (* One located line per clashing name, in the order the transform
         collected them (WORKING-STORAGE source order). *)
      String.concat "\n"
        (List.map
           (fun (loc, msg) ->
             Printf.sprintf "%s:%d:%d: error: [CBL-61] %s"
               loc.Cabol_common.Ast.filename loc.Cabol_common.Ast.line_start
               (loc.Cabol_common.Ast.col_start + 1) msg)
           pairs)
  | StringRule (loc, code, msg) ->
      Printf.sprintf "%s:%d:%d: error: [%s] %s"
        loc.Cabol_common.Ast.filename loc.Cabol_common.Ast.line_start
        (loc.Cabol_common.Ast.col_start + 1) code msg
  | Located (Some loc, msg) ->
      Printf.sprintf "%s:%d:%d: %s"
        loc.Cabol_common.Ast.filename loc.Cabol_common.Ast.line_start
        (loc.Cabol_common.Ast.col_start + 1) msg
  | Located (None, msg) -> msg
  | Internal_invariant msg ->
      Printf.sprintf "Internal invariant violated (compiler bug): %s" msg

let located_refusal_code msg =
  let prefix = "error: [" in
  let n = String.length msg and p = String.length prefix in
  if n > p + 1 && String.sub msg 0 p = prefix then
    match String.index_from_opt msg p ']' with
    | Some close when close > p ->
        Some (String.sub msg p (close - p))
    | _ -> None
  else None

let raise err = raise (Error err)

let raise_located loc msg = raise (Located (loc, msg))