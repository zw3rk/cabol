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
        location and the bare diagnostic body (the ["error: [CBL-77]"]
        wrapper is added by [to_string]). Raised by the CPS transform
        at the shared name-resolution seam — so the check and the
        lowering cannot disagree — and by the reference pre-pass that
        runs before the CBL-61 declaration check, so an ambiguous
        reference reports CBL-77, never CBL-61. Same CLI/LSP treatment
        as [LinkageWrite] (bare print; one ranged CBL-77
        diagnostic). *)
  | StringRule of Cabol_common.Ast.loc * string * string
    (** Lane 31 (user decision 2026-10-26): a STRING/UNSTRING static
        shape rule on the Cardano target — CBL-63 (target/receiver
        must be an elementary alphanumeric item), CBL-64 (WITH POINTER
        must be an integer item large enough to hold size + 1), CBL-65
        (TALLYING IN must be an integer item). Carries (the written
        operand's location, the rule code, the bare diagnostic body);
        [to_string] renders [file:line:col: error: [CODE] body]. Same
        CLI/LSP bare-print treatment as [LinkageWrite]/[DuplicateWsLinkage]:
        the CLI prints it without the generic "CPS transformation
        error:" prefix, the LSP maps it to a ranged diagnostic carrying
        the rule code. *)
  | Located of Cabol_common.Ast.loc option * string
    (** Free-form message tagged with the source location of the
        statement being transformed (when known), so errors raised deep
        in lowering helpers carry a CABOL line/column. *)
  | Internal_invariant of string
    (** M59: internal-invariant refutation in the transformer (a branch
        the preceding guard has already excluded). Not reachable from
        user input; raised so a transformer bug is diagnosable at the
        CLI boundary instead of an opaque [assert false] abort. *)

exception Error of t

val to_string : t -> string

(** Extract the refusal code from a [Located] message of the form
    ["error: [CBL-62] ..."] ([Some "CBL-62"]), or [None] when the
    message carries no such code. Shared by the matrix harnesses
    that pin CBL-62 (lane 29) alongside lane-37 STRING-rule
    refusals. *)
val located_refusal_code : string -> string option

val raise : t -> 'a

(** [raise_located loc msg] raises a [Located] error. Pass
    [!Transform_utils.current_stmt_loc] for the active statement. *)
val raise_located : Cabol_common.Ast.loc option -> string -> 'a