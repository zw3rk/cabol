%{
(** Parser for CABOL language using Menhir *)
open Cabol_common.Ast

(** Helper to create a located node *)
let mk_node node startpos endpos =
  let loc = {
    filename = startpos.Lexing.pos_fname;
    line_start = startpos.Lexing.pos_lnum;
    line_end = endpos.Lexing.pos_lnum;
    col_start = startpos.Lexing.pos_cnum - startpos.Lexing.pos_bol;
    col_end = endpos.Lexing.pos_cnum - endpos.Lexing.pos_bol;
  } in
  { node; loc }

(** Helper for optional values *)
let opt_value = function
  | Some v -> v
  | None -> []

(** Source span of a clause that is kept inside a larger node. *)
let mk_loc startpos endpos =
  { filename = startpos.Lexing.pos_fname;
    line_start = startpos.Lexing.pos_lnum;
    line_end = endpos.Lexing.pos_lnum;
    col_start = startpos.Lexing.pos_cnum - startpos.Lexing.pos_bol;
    col_end = endpos.Lexing.pos_cnum - endpos.Lexing.pos_bol;
  }

(** M8: grammar-action failures are located typed errors. Actions used to
    call [failwith]; [Parse] could then only surface the raw message at
    the raw lookahead position with no diagnostic code. [Semantic_error]
    carries a stable code plus the [Lexing] span of the offending
    production, and the [Parse] entry points map it to a located
    [parse_error] carrying that code.

    Code registry (stable; do not renumber; one code per failwith site):
    - PARSE-001  expected-keyword mismatch ([expect_keyword])
    - PARSE-002  bad SELECT ... ASSIGN TO literal kind
    - PARSE-003  non-01 level number on an 01 record entry
    - PARSE-004  OCTET-ECTOR storage shorthand
    - PARSE-005  unknown USAGE (blockchain) type
    - PARSE-006  unknown FIELD-INDEX name
    - PARSE-007  unknown Blaster theorem parameter usage
    - PARSE-008 .. PARSE-029  unknown IO/container keyword in a Blaster
      at-script-hash / at-address predicate (grammar order)
    - PARSE-030  integer comparison desugar met an equality operator
    - PARSE-031 .. PARSE-035  unknown CURRENT-* context in a Blaster
      current-state predicate (grammar order)
    - PARSE-036 / PARSE-037  unknown CURRENT-VOTER role
    - PARSE-038  OCCURS table on the ZK-storage shorthand
      (OCTET-VECTOR LENGTH N / ZK-FIELD-ELEMENT): ledger-storage tables
      have no backend lowering, so the construct is rejected by design
    - PARSE-039  COBOL word-form MOD with a compound (non-operand) side:
      the desugar target [FUNCTION MOD-INTEGER] carries [operand]
      arguments, so the diagnostic names the temp-variable rewrite
    - PARSE-040  COBOL word-form MOD by a literal zero divisor: every
      [x MOD 0] fails the script at runtime (modInteger divisor 0),
      so the program is refused at parse time — the word-form sibling
      of the validator's STMT002 literal-zero lint for [/]
    - PARSE-041  QR route landing 2026-10-03: integer-spelled data
      levels (02..06) desugar to the nearest deeper token level; where
      that desugar would change the COBOL nesting the source integers
      express (e.g. a level-04 group with a level-05 child — mapped
      15 can no longer parent the token Level05=5), the entry is
      refused rather than accepted with a silently mis-nested tree
    - PARSE-042  QR route landing 2026-10-03: a data-entry level
      number outside the locked-surface supported set {02..06}; the
      [level_number] ADT has no faithful carrier for deeper integer
      spellings, so they stay rejected, now with a located code
    - PARSE-043  CONFIGURATION SECTION CHECKING clause: unknown class,
      or a state other than ON or OFF. The message lists
      LEDGER-CONTEXT, FAULT-GUARDS, PURPOSE
    - PARSE-044  LD-C1 (user decision 2026-11-13, r2 revision): a `*`
      comment line inside an unfinished statement. Raised from the
      lexer (not a grammar action): the previous significant token is
      an operator or `=`/`(` requiring an operand, or ends an operand
      in a COMPUTE right-hand side or an arithmetic/relational
      expression (`COMPUTE N = I` / `* B.`, `COMPUTE N = 3 +` / `* 7.`).
      Whatever the `*` line's text is, it refuses; anything that cannot
      continue with `*` (MOVE destinations, completed verbs, periods,
      bare WHEN/IF operands) stays a comment, as does `*>` anywhere.
    - PARSE-047  Invalid OCCURS bounds
    Diagnostics that already carried an established CABOL-* code keep it:
    CABOL-TARGET-MISSING, CABOL-TARGET-UNSUPPORTED, CABOL-TARGET-UNKNOWN,
    CABOL-DISCLOSURE-DIRECTION.

    The exception itself lives in [Syntax_helper] (menhir generates an
    abstract [parser.mli], so a header exception would be invisible to
    [Parse]). *)

let raise_semantic code startpos endpos message =
  raise (Syntax_helper.Semantic_error (code, message, startpos, endpos))

let expect_keyword ~startpos ~endpos expected actual =
  if String.uppercase_ascii actual <> expected then
    raise_semantic "PARSE-001" startpos endpos
      (Printf.sprintf "Expected %s, got %s" expected actual)

(* Lane 86 r25 (ADDENDUM 14(1)): ROUNDED is a reserved word in
   receiver position — it spells the per-receiver ROUNDED phrase,
   never a field name. *)
let is_rounded_word s = String.uppercase_ascii s = "ROUNDED"

(* Lane 86 r32 (review r30 B7): GIVING is not CABOL (the lexer has no
   GIVING keyword; it arrives here as an identifier). *)
let is_giving_word s = String.uppercase_ascii s = "GIVING"

(* Lane 86 r32 (review r30 B7): check the optional trailing word after
   an ADD/SUBTRACT receiver, raised in the marker's own action so the
   diagnostic points at the word even when further trailing junk
   follows (e.g. the GIVING receiver). ROUNDED is the phrase (true);
   GIVING is a located PARSE-001 naming GIVING as unsupported with
   the COMPUTE rewrite; any other word keeps the ROUNDED-expectation
   wording (ROUNDED is optional, so the old message misled only for
   GIVING). The receiver cannot reach this action (Menhir rule
   parameters take symbols, not values), so the rewrite names the
   receiver as a slot, exactly as the order sketches it. *)
let check_trailing_word = function
  | None -> false
  | Some (id, sp, ep) ->
      if is_rounded_word id then true
      else if is_giving_word id then
        raise_semantic "PARSE-001" sp ep
          "GIVING is not supported; write COMPUTE <receiver> = ... instead"
      else
        raise_semantic "PARSE-001" sp ep
          (Printf.sprintf "Expected ROUNDED after the receiving field, got %s"
             id)

let refuse_rounded_receiver startpos endpos what =
  raise_semantic "CBL-86" startpos endpos
    (Printf.sprintf
       "ROUNDED is a reserved word (the ADDENDUM 14 ROUNDED phrase) and cannot be used as %s; to round a receiver, write ROUNDED after its name (COMPUTE N ROUNDED = 7 / 2)."
       what)

(* Lane 86 r25 (ADDENDUM 14(1)): refuse ROUNDED as an ADD/SUBTRACT
   destination — it spells the phrase, never a field name. *)
let check_addsub_dest dest startpos endpos statement =
  match dest with
  | OpIdentifier id when is_rounded_word id ->
      refuse_rounded_receiver startpos endpos
        (statement ^ " receiving field")
  | _ -> ()

(* Lane 86 r25 (ADDENDUM 14(1)): claim ROUNDED words as the preceding
   receiver's phrase. Returns the (name, rounded, startpos, endpos)
   receivers in order. A ROUNDED word with no preceding receiver (or
   a second one after a claimed phrase) is a located refusal —
   ROUNDED never names a receiver. *)
let split_rounded_receivers named =
  let rec go acc = function
    | [] -> List.rev acc
    | (id, sp, ep) :: rest when is_rounded_word id -> (
        match acc with
        | [] ->
            refuse_rounded_receiver sp ep
              "a receiving field (ROUNDED needs a receiver before it)"
        | (_, true, _, _) :: _ ->
            raise_semantic "CBL-86" sp ep
              "Duplicate ROUNDED phrase after the same receiving field."
        | (d, false, dsp, dep) :: prev ->
            go ((d, true, dsp, dep) :: prev) rest)
    | (id, sp, ep) :: rest -> go ((id, false, sp, ep) :: acc) rest
  in
  go [] named

(* M-C: COBOL word-form integer modulo, `COMPUTE X = A MOD B` (and the
   same expression inside IF conditions). The rule desugars to the
   canonical [FUNCTION MOD-INTEGER(A, B)] operand tree, so the word
   spelling and the FUNCTION spelling share one lowering — CPS [PMod]
   to UPLC [modInteger], Haskell-mod semantics (sign follows the
   divisor) — and stay byte-identical in compiled output.

   Two guards run at parse time, both located at the MOD operator:
   - PARSE-040: a literal-zero divisor is refused outright. Every
     [x MOD 0] fails the script at runtime, and the failure is
     detectable at parse time, so the program never compiles. This is
     the word-form sibling of the validator's STMT002 literal-zero
     lint for the [/] glyph operator.
   - PARSE-039: a compound (non-operand) side is refused with the
     temp-variable rewrite. [OpFunctionCall] carries [operand]
     arguments, so [A + B] cannot be passed inline; computing it into
     a WORKING-STORAGE item first is always expressible, and the
     FUNCTION spelling has the same restriction. *)
let mc_mod_operand side side_desc mod_startpos mod_endpos =
  match side.node with
  | AEOperand op -> op
  | _ ->
      raise_semantic "PARSE-039" mod_startpos mod_endpos
        (Printf.sprintf
           "MOD requires a simple operand (identifier or literal) as its %s \
            operand; COMPUTE the sub-expression into a WORKING-STORAGE item \
            first, then write WS-ITEM MOD n. The FUNCTION spelling \
            MOD-INTEGER has the same operand restriction."
           side_desc)

let mc_desugar_mod left right mod_startpos mod_endpos startpos endpos =
  let l = mc_mod_operand left "left" mod_startpos mod_endpos in
  let r = mc_mod_operand right "right" mod_startpos mod_endpos in
  (match right.node with
   | AEOperand (OpInteger 0) ->
       raise_semantic "PARSE-040" mod_startpos mod_endpos
         "MOD by literal zero always fails: the compiled script rejects at \
          runtime (modInteger divisor 0). Use a nonzero literal divisor, or \
          guard the divisor with IF before the MOD."
   | _ -> ());
  mk_node (AEOperand (OpFunctionCall ("MOD-INTEGER", [l; r]))) startpos endpos

(** FIX2 Track B: OCCURS on the ZK-storage shorthand parses only to be
    rejected with a named diagnostic. The general PIC/USAGE spelling
    accepts OCCURS, but the shorthand never did — it died with a generic
    CABOL-SYNTAX-ERROR. Ledger-storage tables have no backend lowering,
    so the construct stays rejected; this just makes the rejection
    deliberate, located (at the OCCURS clause), and actionable. *)
let reject_zk_occurs name storage_kind count startpos endpos =
  raise_semantic "PARSE-038" startpos endpos
    (Printf.sprintf
       "Item %s: OCCURS %d TIMES on %s storage is not yet supported: \
        ledger-storage tables have no backend lowering. Remove the OCCURS \
        clause or expand the table into scalar items."
       name count storage_kind)

let check_occurs_range lo hi startpos endpos =
  if lo < 0 || hi <= lo then
    raise_semantic "PARSE-047" startpos endpos
      (Printf.sprintf
         "OCCURS %d TO %d TIMES DEPENDING ON requires 0 <= minimum < maximum."
         lo hi)

(* QR gap-closure 2026-10-03 (route landing, WO-QR-cabol): the locked
   surface spells data-entry levels as bare integers (02/03/04 in the
   locked fixture, up to 06 in deeper corpus artifacts). The shared
   [level_number] ADT (src/common, outside this lane's ACL) has no
   Level02..Level06 constructors, so integer-spelled levels desugar to
   the nearest token level that preserves their parent relation where
   possible (2→Level05, 3→Level10, 4→Level15; 5→Level05 and 6→Level10
   for the few artifacts that indent them past col 19), and the
   desugar is GUARDED: within each record/section the COBOL nesting
   computed from the source integers must equal the nesting the
   hierarchy builder will compute from the mapped ADT levels. Where
   the two disagree (e.g. a level-04 group with a level-05 child:
   mapped 15 can no longer parent the token Level05=5), the entry is
   refused with a located PARSE-041 instead of being accepted with a
   silently mis-nested parse tree.

   The source integers ride a parse-global table
   ([Syntax_helper.qr_source_levels]). Grammar actions run under
   [Parse.parse_mutex] (the same M7 discipline as the lexer globals),
   so no extra locking is needed; [Lexer.reset_state] clears the
   table at the start of every parse, so entries never outlive one
   parse. *)
let qr_source_levels = Syntax_helper.qr_source_levels

(* R4-P1/cabol (CBL-41): the SCRIPT-PARAMETERS SECTION entries of the
   data division being parsed, keyed by the [data_division] node. The
   section has no carrier in the shared [data_division] ADT, so the
   entries ride this side table and the [program] rule consumes them
   into [program.script_parameters].

   Lifetime (fix round, R4-P1 review finding 1): the table is
   PER-PARSE STATE — [r4p1c_reset_params] (below) clears it at the
   [identification_division] reduction, the earliest grammar-reachable
   per-parse hook. The original "the key dies with the failed AST"
   argument was unsound: a bare [DATA DIVISION.] lowers to an
   all-empty-fields record that the OCaml compilers statically allocate
   once per process, so every such division — in this parse or the
   next — shares one physical key, and a consumed-but-never-cleared
   entry leaked its parameters into a later same-process program
   (observed as a phantom leading binder through `cabol batch`, and as
   a cross-file PARSE-045 against a Midnight program). Grammar actions
   run under [Parse.parse_mutex], so no other locking is needed. *)
let r4p1c_params_by_division :
  (data_division, (string * data_entry node) list) Hashtbl.t =
  Hashtbl.create 8

(* Per-parse reset (fix round, R4-P1 review finding 1). Called from the
   [identification_division] rule: [program] has a single production and
   it begins with [identification_division], so its reduction is the
   earliest grammar-reachable per-parse hook and ALWAYS runs before the
   same parse's [data_division] stores and before the [program] rule
   consumes — including after a previous parse died mid-parse with a
   stored section. Without this reset one program's declarations leaked
   into a later same-process parse: a bare [DATA DIVISION.] lowers to an
   all-empty-fields record that the OCaml compilers statically allocate
   once per process, so every such division — this parse or the next —
   shares one physical Hashtbl key (observed as a phantom leading binder
   through `cabol batch`, and as a cross-file PARSE-045 against a
   Midnight program). Grammar actions run under [Parse.parse_mutex], so
   no other locking is needed. *)
let r4p1c_reset_params () = Hashtbl.reset r4p1c_params_by_division

(* CBL-57: written-operand locations, recorded additively (no AST type
   changes). Each statement production with a write target calls
   [cbl57_record_write_span] with its own location and the written
   operands' locations in the per-form order documented at the
   production; the [program] rule consumes the list into
   [program.write_spans], where the CPS transform (the Cardano
   lowering, which decides CBL-57) looks it up by statement location.

   Lifetime: same per-parse discipline as [r4p1c_params_by_division]
   above — [cbl57_reset_write_spans] runs at the
   [identification_division] reduction, which always precedes any
   statement reduction of the same parse, so a previous same-process
   parse can never leak entries. Only refusal-consumed positions are
   recorded: VARYING MAP binders install flow-local bindings in the
   transform and are never refused, so they contribute no entry.
   SEARCH VARYING records its operand (lane 65 r3: a LINKAGE item
   there is a CBL-57 refusal, an undeclared name on an INDEXED BY
   table a CBL-83 refusal). *)
let cbl57_write_spans : (loc * loc list) list ref = ref []

(* CBL-57 finding 5: the same entries keyed by the statement node the
   production built. The CPS transform looks them up by physical
   identity ([==]) so two COPY-expansions sharing one source location
   cannot collide; the location table above stays the fallback. Same
   lifetime discipline as the carrier above: reset at the
   [identification_division] reduction, consumed into
   [program.write_span_stmts] by the [program] rule. *)
let cbl57_stmt_spans : (statement node * loc list) list ref = ref []

let cbl57_reset_write_spans () =
  cbl57_write_spans := [];
  cbl57_stmt_spans := []

let cbl57_record_write_span stmt targets =
  cbl57_write_spans := (stmt.loc, targets) :: !cbl57_write_spans;
  cbl57_stmt_spans := (stmt, targets) :: !cbl57_stmt_spans

(* CBL-58 round 2 (review finding 5): source spans of FUNCTION-call
   operands. The [operand] rule reduces nested calls (call arguments,
   array indices) to bare operands with no [node], so the span would
   otherwise be lost and nested-call diagnostics could only reuse the
   enclosing statement span. The FUNCTION-operand action records each
   reduced call here; the [program] rule consumes the list into
   [program.function_call_spans]. Same lifetime discipline as the
   carrier above: [cbl58_reset_call_spans] runs at the
   [identification_division] reduction (earliest per-parse hook, always
   before this parse's FUNCTION reductions and the [program] consume),
   and the [program] rule clears the table after consuming, so a failed
   parse can never leak spans into a later same-process parse. Grammar
   actions run under [Parse.parse_mutex], so no other locking is
   needed. *)
let cbl58_call_spans : (operand * loc) list ref = ref []

let cbl58_reset_call_spans () = cbl58_call_spans := []

let cbl58_note_call_span op startpos endpos =
  cbl58_call_spans := (op, mk_loc startpos endpos) :: !cbl58_call_spans

let cbl58_take_call_spans () =
  let spans = List.rev !cbl58_call_spans in
  cbl58_call_spans := [];
  spans

(* Lane 69 r10 (controller design ruling 2026-11-12): occurrence
   identity is a parser fact. Every identifier occurrence the grammar
   reduces — each read, write, binder, call argument and qualifier
   token — is assigned a unique per-parse id ([cbl84_occ_next]) at the
   reducing action, recorded here keyed by physical identity of the
   token string object ([==]). Each IDENTIFIER token carries a fresh
   string, so two COPY expansions of one copybook line (same spelling,
   same span) still receive different ids, while two references to the
   same token object (desugars reusing the AST string) share its id.
   The [program] rule consumes the list into
   [program.occ_identities]; the lowering keys its CBL-84 records by
   these ids and carries them into CPS tags, never by spelling, span,
   containment or anchor location. Same lifetime discipline as the
   carriers below: [cbl84_reset_occs] runs at the
   [identification_division] reduction and the [program] rule clears
   the table after consuming. Grammar actions run under
   [Parse.parse_mutex], so no other locking is needed. *)
let cbl84_occ_next = ref 0

let cbl84_occ_names : (string * int * loc) list ref = ref []

let cbl84_reset_occs () =
  cbl84_occ_next := 0;
  cbl84_occ_names := []

let cbl84_note_occ name startpos endpos =
  match List.find_opt (fun (s, _, _) -> s == name) !cbl84_occ_names with
  | Some (_, q, _) -> q
  | None ->
      let q = !cbl84_occ_next in
      incr cbl84_occ_next;
      cbl84_occ_names :=
        (name, q, mk_loc startpos endpos) :: !cbl84_occ_names;
      q

let cbl84_take_occs () =
  let occs = List.rev !cbl84_occ_names in
  cbl84_reset_occs ();
  occs

(* Register one qualified reference's every component token (the field
   plus each qualifier) with its own span, returning the plain
   qualifier strings for the AST. Lane 69 r10. *)
let cbl84_note_qual_chain field field_start field_end rest =
  ignore (cbl84_note_occ field field_start field_end);
  List.iter
    (fun (q, qs, qe) -> ignore (cbl84_note_occ q qs qe))
    rest;
  List.map (fun (q, _, _) -> q) rest

(* CBL-62 round 3 (review finding 7): source spans of read operands.
   The [operand] rule reduces identifier operands to bare operands with
   no [node], so the span would otherwise be lost and element-position
   refusals could only reuse the enclosing statement span. Every
   identifier-carrying [operand] action records its reduced operand
   here, and every production binding a bare-identifier read position
   (VALIDATE/ASSERT identifiers, the CALL target, 88 condition names,
   the EVALUATE MATCHING scrutinee, MOVE CORRESPONDING group names,
   PERFORM paragraph targets, INDEXED BY index names, the PROCEDURE
   DIVISION USING record name, and the MAP-OF key/value binder names
   (PERFORM VARYING ... IN ... and FOR EACH ... IN ...))
   records an [OpIdentifier]-wrapped entry for the token; the [program]
   rule consumes the list into [program.read_operand_spans]. Lookup is
   by physical identity ([==]): each reduction builds a fresh operand
   value and each IDENTIFIER token carries a fresh string, so repeated
   spellings never collide; desugared or synthesized operands miss and
   fall back to the enclosing span. Same lifetime discipline as the
   carriers above: [cbl62_reset_read_spans] runs at the
   [identification_division] reduction, and the [program] rule clears
   the table after consuming. Grammar actions run under
   [Parse.parse_mutex], so no other locking is needed. *)
let cbl62_read_spans : (operand * loc) list ref = ref []

let cbl62_reset_read_spans () = cbl62_read_spans := []

let cbl62_note_operand_span op startpos endpos =
  cbl62_read_spans := (op, mk_loc startpos endpos) :: !cbl62_read_spans

let cbl62_note_id_span id startpos endpos =
  cbl62_read_spans :=
    (OpIdentifier id, mk_loc startpos endpos) :: !cbl62_read_spans;
  (* Lane 69 r10: the same token occurrence carries the lowering's
     occurrence identity (see [cbl84_note_occ]). *)
  ignore (cbl84_note_occ id startpos endpos)

(* Qualifier lists of the qualifier-dropping read productions
   (VALIDATE SIGNATURE base, VALIDATE TIME-RANGE IS AFTER/BEFORE
   field, EVALUATE MATCHING scrutinee), keyed by physical identity of
   the field token object, which the AST preserves into the lowering.
   Same lifecycle as [cbl62_read_spans]. *)
let cbl62_qual_chains : (string * string list) list ref = ref []

let cbl62_note_qual_chain field quals =
  cbl62_qual_chains := (field, quals) :: !cbl62_qual_chains

let cbl62_take_qual_chains () =
  let chains = List.rev !cbl62_qual_chains in
  cbl62_qual_chains := [];
  chains

let cbl62_take_read_spans () =
  let spans = List.rev !cbl62_read_spans in
  cbl62_read_spans := [];
  spans

(* Record an entry's source integer level (the entry productions call
   this right after building the description; token-spelled levels
   pass None and stay absent — their ADT value is the source value). *)
let qr_note_source_level src desc =
  match src with Some n -> Hashtbl.replace qr_source_levels desc n | None -> ()

(* Integer-spelled entry levels (QR route landing): 02..06 only — the
   locked fixture spells 01..04 and corpus artifacts reach 06; deeper
   integers have no faithful carrier and stay rejected with PARSE-042.
   Mapping: 2→Level05, 3→Level10, 4→Level15 (the locked 01-04 family);
   5→Level05 and 6→Level10 (identity for the two integers that appear
   past col 19, where the lexer emits them as INTEGER_LITERAL rather
   than the level tokens). *)
let qr_int_level_non_01 n startpos endpos =
  match n with
  | 2 -> (Level05, Some 2)
  | 3 -> (Level10, Some 3)
  | 4 -> (Level15, Some 4)
  | 5 -> (Level05, Some 5)
  | 6 -> (Level10, Some 6)
  | _ ->
      raise_semantic "PARSE-042" startpos endpos
        (Printf.sprintf
           "Data entry level %02d is outside the supported set 02..06: \
            the level ADT has no faithful carrier for deeper integer \
            spellings. Use the locked-surface family 01/02/03/04 or the \
            canonical family 01/05/10/15." n)

let qr_level_to_int = function
  | Level01 -> 1
  | Level05 -> 5
  | Level10 -> 10
  | Level15 -> 15
  | Level20 -> 20
  | Level25 -> 25
  | Level77 -> 77
  | Level88 -> 88

(* Synthesize a Lexing position from an AST location so a grammar-rule
   failure can point at the exact offending entry (Semantic_error
   carries raw Lexing positions; the reporter derives line from
   pos_lnum and column from pos_cnum - pos_bol). *)
let qr_pos_of_loc loc ~at_start =
  let lnum = if at_start then loc.line_start else loc.line_end in
  let col = if at_start then loc.col_start else loc.col_end in
  Lexing.{ pos_fname = loc.filename; pos_lnum = lnum; pos_bol = 0;
           pos_cnum = col }

(* The locked omission condition binds a record or field name; reject
   anything richer (arithmetic, calls, subscripts) at its own span. *)
let qr_operand_name (left : arithmetic_expr node) startpos endpos =
  match left.node with
  | AEOperand (OpIdentifier id) -> id
  | _ ->
      raise_semantic "PARSE-001" startpos endpos
        "IS [NOT] OMITTED requires a record or field name on its left \
         (the datum whose omission is being tested)"

(* QR route landing: the locked qualified time-range subject names
   the one implicit script context; both spellings are checked —
   `OF TX-INFO OF SCRIPT-CONTEXT` verbatim, and the shorter corpus
   spelling `OF TX-INFO` (the context record is implied). *)
let qr_expect_subject (t, c) startpos endpos =
  expect_keyword ~startpos ~endpos "TX-INFO" t;
  expect_keyword ~startpos ~endpos "SCRIPT-CONTEXT" c

(* QR route landing: the strict upper fence `IS BEFORE <operand>`
   lowers as [ValidateTimeBefore <name>] — same base-name resolution
   as the strict lower fence (the effective inclusive upper endpoint
   must be < the bound; ValidateTimeBefore's existing lowering). *)
let qr_validate_time_before_desugar (bound : operand) startpos endpos =
  let name =
    match bound with
    | OpIdentifier id -> id
    | OpQualified (field, _) -> field
    | OpQualifiedMulti (field, _) -> field
    | _ ->
        raise_semantic "PARSE-001" startpos endpos
          "VALIDATE TIME-RANGE ... IS BEFORE requires a datum field,            record field path, or variable name as its bound operand"
  in
  ValidateStmt (ValidateTimeBefore name)

(* QR route landing: the strict lower fence `IS AFTER <operand>`
   lowers as [ValidateTimeAfter <name>] — the operand's base name,
   resolved hierarchically by the existing lowering (the locked
   qualified bound `DEADLINE OF VESTING-DATUM` and the canonical bare
   `DEADLINE` are the same field). Non-name bounds have no carrier in
   [ValidateTimeAfter of identifier] and are refused located, matching
   the pre-landing rejection of `IS AFTER <literal>` with a clearer
   message. *)
let qr_validate_time_after_desugar (bound : operand) startpos endpos =
  let name =
    match bound with
    | OpIdentifier id -> id
    | OpQualified (field, _) -> field
    | OpQualifiedMulti (field, _) -> field
    | _ ->
        raise_semantic "PARSE-001" startpos endpos
          "VALIDATE TIME-RANGE ... IS AFTER requires a datum field, \
           record field path, or variable name as its deadline operand"
  in
  ValidateStmt (ValidateTimeAfter name)

(* PARSE-041: the mapped ADT levels must reproduce the nesting the
   source integers express. For every flat data description, its
   COBOL parent is the nearest preceding entry with a strictly
   smaller level; require the source-parent and the mapped-parent to
   be the same entry (or both record-root). *)
let qr_check_level_shape what (entries : data_entry node list) =
  let flat =
    List.filter_map
      (fun (e : data_entry node) ->
        match e.node with
        | DataDescription d -> Some (e, d)
        | ConditionName _ -> None)
      entries
  in
  let level_of which d =
    match which with
    | `Source ->
        (match Hashtbl.find_opt qr_source_levels d with
         | Some n -> n
         | None -> qr_level_to_int d.level (* token-spelled level: identity *))
    | `Mapped -> qr_level_to_int d.level
  in
  let parent_of which i =
    let level_here = level_of which (snd (List.nth flat i)) in
    let rec go j =
      if j < 0 then None
      else if level_of which (snd (List.nth flat j)) < level_here then Some j
      else go (j - 1)
    in
    go (i - 1)
  in
  List.iteri
    (fun i (e, _) ->
      if parent_of `Source i <> parent_of `Mapped i then
        let loc = e.loc in
        raise_semantic "PARSE-041" (qr_pos_of_loc loc ~at_start:true)
          (qr_pos_of_loc loc ~at_start:false)
          (Printf.sprintf
             "Item nesting not representable: the integer level numbers \
              in %s desugar to the nearest token level, which would \
              re-nest this entry differently than its source levels \
              express (e.g. a 04 group's 05 child maps past its \
              parent). Re-number the record with one consistent level \
              family (01/02/03/04 or 01/05/10/15) so the nesting is \
              representable." what))
    flat

(* ── SCRIPT-PARAMETERS SECTION (CBL-41, residual-closure R4-P1) ──────

   The sanctioned cabol parameter spelling (design dossier §2a(iv)):
   the first DATA DIVISION section declares LEADING binders;

     SCRIPT-PARAMETERS SECTION.
     05 POOL-NFT-CS USAGE DATA.

   SUB-PARAM-1 law: a script parameter is a LEADING binder whose value
   is supplied at compile time from the deployment sidecar, NEVER from
   source text — the source declares the NAME only. The grammar
   therefore admits exactly `LEVEL NAME USAGE DATA.` per entry and
   refuses every clause that would smuggle a value or a shape into the
   declaration (VALUE / PIC / OCCURS / REDEFINES / FIELD-INDEX /
   MAP-OF / TAG-OPTIONAL / subordinates / condition names).

   Code registry additions (stable; the header registry above lists
   codes through PARSE-042):
   - PARSE-043  SCRIPT-PARAMETERS entry shape violation (a clause or
     subordinate a parameter declaration cannot carry; includes
     VALUE — values come only from the sidecar — and condition-name
     entries)
   - PARSE-044  SCRIPT-PARAMETERS name is a duplicate, collides with
     an existing declared name (WORKING-STORAGE / LINKAGE / ledger /
     witness entries and condition names), or is reserved (CTX,
     FILLER, the CURRENT-* context-role prefix)
   - PARSE-045  SCRIPT-PARAMETERS under COMPILER-TARGET.
     MIDNIGHT-ZKIR-V1 (the parameter seam is the Cardano UPLC
     compile model; Midnight has no script_params channel)
   - PARSE-046  SCRIPT-PARAMETERS SECTION with no entries *)

let r4p1c_same_name a b =
  String.uppercase_ascii a = String.uppercase_ascii b

(* Every declared name in a data-entry list, recursing into group
   subordinates and condition names — the collision surface a
   parameter name must be disjoint from. *)
let r4p1c_entry_names (entries : data_entry node list) =
  let rec walk acc = function
    | [] -> acc
    | (e : data_entry node) :: rest ->
        (match e.node with
         | DataDescription d -> walk (d.name :: walk acc d.subordinates) rest
         | ConditionName { cn_name; _ } -> walk (cn_name :: acc) rest)
  in
  walk [] entries

let r4p1c_pos_of_entry (e : data_entry node) ~at_start =
  qr_pos_of_loc e.loc ~at_start

let r4p1c_shape_error name e clause =
  raise_semantic "PARSE-043"
    (r4p1c_pos_of_entry e ~at_start:true)
    (r4p1c_pos_of_entry e ~at_start:false)
    (Printf.sprintf
       "Script parameter %s: a SCRIPT-PARAMETERS entry is spelled \
        `LEVEL NAME USAGE DATA.` and nothing else — %s. The declared \
        binder's raw Data value is consumed through the existing \
        data-constr family."
       name clause)

(* Validate the SCRIPT-PARAMETERS entries against the rest of the
   program. [params] carries (name, entry) in declaration order;
   the section's span anchors the target and empty-section refusals. *)
let r4p1c_validate_script_parameters env data_div params section_startpos
    section_endpos =
  match params with
  | [] -> ()
  | _ ->
      (match env.compiler_target with
       | MidnightZkirV1 ->
           raise_semantic "PARSE-045" section_startpos section_endpos
             "SCRIPT-PARAMETERS requires COMPILER-TARGET. \
              CARDANO-UPLC-V3: script parameters are a Cardano UPLC \
              compile-model concept (compile-time application from a \
              deployment sidecar); the Midnight target has no \
              parameter channel."
       | CardanoUplcV3 -> ());
      let declared =
        List.map (fun (name, _e) -> name) params
      in
      let existing =
        r4p1c_entry_names data_div.working_storage
        @ r4p1c_entry_names data_div.ledger_storage
        @ r4p1c_entry_names data_div.witness_storage
        @ List.concat_map
            (fun (_n, _loc, entries) -> r4p1c_entry_names entries)
            data_div.linkage_records
      in
      List.iter
        (fun (name, e) ->
           match e.node with
           | ConditionName _ ->
               r4p1c_shape_error name e
                 "a condition-name (88-level) entry has no parameter \
                  spelling"
           | DataDescription d ->
               let clause_error =
               if d.usage <> Some Data then
                 Some "USAGE DATA is required and is the only \
                       sanctioned parameter usage (the sidecar \
                       supplies raw Plutus Data)"
               else if d.value <> None then
                 Some "VALUE has no parameter spelling — parameter \
                       values come only from the deployment sidecar \
                       at compile time, never from source text"
               else if d.picture <> None then
                 Some "PICTURE/PIC has no parameter spelling (the \
                       sidecar value is raw Plutus Data)"
               else if d.occurs <> None then
                 Some "OCCURS has no parameter spelling (declare one \
                       parameter per binder; the sidecar value may \
                       itself be a Data list)"
               else if d.redefines <> None then
                 Some "REDEFINES has no parameter spelling"
               else if d.field_index <> None then
                 Some "FIELD-INDEX has no parameter spelling (it \
                       positions LINKAGE record fields, not \
                       compile-time binders)"
               else if d.map_of <> None then
                 Some "MAP-OF has no parameter spelling (the sidecar \
                       value may itself be a Plutus map as raw Data)"
               else if d.subordinates <> [] then
                 Some "a parameter is a single leaf Data binder — \
                       subordinate entries have no parameter spelling"
               else None
             in
             (match clause_error with
              | Some clause -> r4p1c_shape_error name e clause
              | None -> ());
           (* Name laws: unique, disjoint from declared names, not a
              reserved role name. *)
           let duplicates =
             List.filter (fun n -> r4p1c_same_name n name) declared
           in
           if List.length duplicates > 1 then
             raise_semantic "PARSE-044"
               (r4p1c_pos_of_entry e ~at_start:true)
               (r4p1c_pos_of_entry e ~at_start:false)
               (Printf.sprintf
                  "Script parameter %s is declared more than once: \
                   parameter names are unique and position pins the \
                   sidecar entry."
                  name);
           if List.exists (fun n -> r4p1c_same_name n name) existing then
             raise_semantic "PARSE-044"
               (r4p1c_pos_of_entry e ~at_start:true)
               (r4p1c_pos_of_entry e ~at_start:false)
               (Printf.sprintf
                  "Script parameter %s collides with an already-declared \
                   data name (WORKING-STORAGE, LINKAGE, ledger or witness \
                   entry, or condition name). A parameter binder must be \
                   a fresh name — ambiguity would make resolution \
                   dependent on lookup order."
                  name);
           if r4p1c_same_name name "CTX" || r4p1c_same_name name "FILLER"
              || (let up = String.uppercase_ascii name in
                  String.length up >= 8
                  && String.sub up 0 8 = "CURRENT-")
           then
             raise_semantic "PARSE-044"
               (r4p1c_pos_of_entry e ~at_start:true)
               (r4p1c_pos_of_entry e ~at_start:false)
               (Printf.sprintf
                  "Script parameter %s uses a reserved name (CTX, FILLER, \
                   or the CURRENT- context-role prefix): the entry binder \
                   is the script context and CURRENT-* names the \
                   purpose-bound context roles."
                  name))
        params;
      (* Leaf law: an entry one level DEEPER than its predecessor is a
         COBOL subordinate of it (the section entries are flat here —
         the hierarchy builder only nests the four storage sections), so
         subordination is readable straight off the level numbers.
         Parameters are single leaf Data binders; a group parameter has
         no spelling (the sidecar value may itself be a Constr). *)
      let r4p1c_param_level (_name, e) =
        match e.node with
        | DataDescription d -> qr_level_to_int d.level
        | ConditionName _ -> 88
      in
      (match params with
       | [] | [ _ ] -> ()
       | first :: rest ->
           let rec walk prev_level = function
             | [] -> ()
             | (name, e) :: tl ->
                 let lv = r4p1c_param_level (name, e) in
                 if lv > prev_level then
                   r4p1c_shape_error name e
                     "a parameter is a single leaf Data binder — this \
                      entry's level nests it under the preceding one, and \
                      subordinate entries have no parameter spelling"
                 else walk lv tl
           in
           walk (r4p1c_param_level first) rest)
%}

(* Parser conflicts documentation (audited 2026-06-18; re-audited for
   the QR route-landing lane 2026-10-03, twice — after the locked
   forms and again after the corpus forms):
   Menhir currently reports 10 shift/reduce conflict states and
   8 reduce/reduce conflict states (12 shift/reduce and 220
   reduce/reduce conflicts total). The 2026-06-18 audit's counts were
   5 s/r states / 7 s/r conflicts and 6 r/r states / 180 r/r
   conflicts. The lane's deltas, all exercised by the regression
   battery (FC00-FC07 x8 unchanged, locked fixture exit 0, 24-case
   route test suite, 154-row corpus sample with zero base-clean rows
   regressing):
   - +5 s/r: OMITTED conditions forking from the comparison branch
     after IS / IS NOT, and the qualified VALIDATE SIGNATURE /
     TIME-RANGE tails forking from the bare forms — default shift is
     the intended reading (the longer locked spelling wins its fork;
     bare forms keep their reductions on DOT / statement endings).
   - +2 r/r states / +40 r/r: the IS-prefixed strict comparisons now
     carry their OR-tail (`IS GREATER THAN OR EQUAL TO`) as an option
     production; the option's epsilon forks the automaton against the
     bare-IDENTIFIER condition readings the 2026-06-18 audit already
     documents (~150 benign r/r there), resolved by the same
     first-production preference. The bare-condition surface the
     audit pins still parses (condbool-style tests green).

   - Shift/reduce states on NOT inside nested ON SIZE ERROR clauses.
     Shift is correct: NOT binds to the innermost open NOT ON SIZE
     ERROR handler.
   - Reduce/reduce states around TRUE/FALSE/IDENTIFIER/FUNCTION calls
     as either condition_term atoms or operands, plus SET id TO
     TRUE/FALSE as either the boolean SET form or the operand SET form.
     Menhir's first-production choice preserves the intended COBOL
     condition and boolean SET spelling.
   - Blaster theorem operand ambiguities remain localized to theorem
     parsing and do not affect ordinary CABOL procedure parsing. *)

/* Token declarations */
%token IDENTIFICATION DIVISION CONTRACT_ID AUTHOR VERSION DATE_WRITTEN CONTRACT_HASH MINTING_POLICY_OF SCRIPT_PURPOSE SPENDING MINTING CERTIFYING REWARDING VOTING PROPOSING
%token ENVIRONMENT CONFIGURATION SECTION COMPILER_TARGET SPECIAL_NAMES DECIMAL_POINT IS COMMA
%token ON_CHAIN_IO REFERENCE_SCRIPT_CONTROL REFERENCE_INPUT_CONTROL SELECT ASSIGN TO SCRIPT_HASH KEY_HASH UTXO_REFERENCE REFERENCE_INPUT TX_INPUT
%token DATA WORKING_STORAGE LEDGER_STORAGE WITNESS_STORAGE LINKAGE
%token VERIFICATION BLASTER THEOREM END_THEOREM ASSUME PARAMETER SCRIPT ACCEPTS THEN TRANSACTION
/* Blaster theorem metric keywords. The lexer emits these only inside a
   theorem body (see [blaster_mode] in lexer.mll); elsewhere the same words
   lex as IDENTIFIER. As real tokens they let the parser tell the metric
   apart from a CABOL array-access operand, which admits ( ) grouping in
   theorem integer expressions. */
%token TOTAL_QUANTITY ASSET_COUNT
%token PICTURE PIC USAGE DISPLAY COMP_5 BINARY OCTET_VECTOR OCTET_VECTOR_TYPO COMPUTATIONAL_X ZK_FIELD_ELEMENT OCCURS TIMES INDEXED BY VALUE ZERO ZEROS ZEROES SPACES LOW_VALUES REDEFINES FIELD_INDEX
%token STAKE_CREDENTIAL REWARD_ADDRESS
%token PROCEDURE ENTRY_POINT IF ELSE ELSIF END_IF EVALUATE WHEN OTHER END_EVALUATE PERFORM VARYING FROM UNTIL END_PERFORM EXIT EXIT_CIRCUIT CONTINUE MAP_OF BYTESTRING INTEGER MATCHING CONSTR CONSTR_TAG EACH END_FOR
(* Lane 44 r7 (G1): TEST (WITH TEST), CYCLE (EXIT PERFORM
   CYCLE). B5 (EXIT PARAGRAPH/SECTION, GO TO, STOP RUN) is handled
   in [Syntax_helper.syntax_error_details] instead of the grammar,
   so the Menhir conflict count stays unchanged. *)
%token CYCLE TEST
%token MOVE CORRESPONDING ADD SUBTRACT COMPUTE INSPECT TALLYING REPLACING LEADING FIRST FOR ANY ASSET OF
%token LENGTH LENGTH_OF
%token STRING UNSTRING DELIMITED INTO END_STRING END_UNSTRING SIZE POINTER SET
%token VALIDATE SIGNATURE SIGNATURES TIME_RANGE AFTER BEFORE ASSERT CONTINUING OUTPUT COUNT HAS_VALUE HAS_DATUM MATCHES MINTED_VALUE DATUM_FIELD DATA_FIELD
%token WITH_KW
%token REJECT REJECT_TRANSACTION CODE GOBACK ACCEPT CALL USING RETURNING BECAUSE END CONTRACT NOT CONTAINS CONTAINING IN AND OR TRUE FALSE FUNCTION ALL DISCLOSE DISCLOSURE
%token SEARCH END_SEARCH AT THRU WHERE LEAST
%token ON ERROR END_ADD END_SUBTRACT END_COMPUTE
%token DOT PLUS MINUS MULTIPLY DIVIDE MOD EQUAL LESS_THAN GREATER_THAN LESS_EQUAL GREATER_EQUAL LESS GREATER THAN LPAREN RPAREN COMMA_DELIM
%token UNDERSCORE
%token LEVEL77 LEVEL01 LEVEL05 LEVEL10 LEVEL15 LEVEL20 LEVEL25 LEVEL88
%token <string> IDENTIFIER
%token <string> STRING_LITERAL
%token <int> INTEGER_LITERAL
%token <int * int> DECIMAL_LITERAL
%token <string> PICTURE_STRING
%token EOF

/* Operator precedence and associativity */
%left OR
%left AND
%left PLUS MINUS
/* COBOL word-form MOD shares the multiplicative tier with * and /
   (CBL/GRAMMAR §5 term level), so A + B MOD 2 parses as
   A + (B MOD 2) and A * B MOD C as (A * B) MOD C. */
%left MULTIPLY DIVIDE MOD

/* Start symbol */
%start <Cabol_common.Ast.program> program

%%

/* Top-level program structure */
program:
  | id_div = identification_division
    env_div = environment_division
    data_div = option(data_division)
    verify_before = option(verification_division)
    proc_div = procedure_division
    verify_after = option(verification_division)
    END CONTRACT end_name = IDENTIFIER DOT
    EOF
    { let empty_verification =
          mk_node { blaster_theorems = [] } Lexing.dummy_pos Lexing.dummy_pos
        in
      let verification =
        match verify_before, verify_after with
        | None, None -> empty_verification
        | Some v, None | None, Some v -> v
        | Some v1, Some v2 ->
            { v1 with node = {
                blaster_theorems =
                  v1.node.blaster_theorems @ v2.node.blaster_theorems
              } }
      in
      let processed_data =
        (match data_div with
         | Some d ->
             { d with node = Hierarchy_builder.process_data_division d.node }
         | None ->
             mk_node { working_storage = [];
                       ledger_storage = [];
                       witness_storage = [];
                       linkage_records = [] }
               Lexing.dummy_pos Lexing.dummy_pos)
      in
      let script_parameters =
        match data_div with
        | Some d ->
            (match Hashtbl.find_opt r4p1c_params_by_division d.node with
             | Some params when params <> [] ->
                 r4p1c_validate_script_parameters env_div.node
                   processed_data.node params
                   (r4p1c_pos_of_entry (snd (List.hd params)) ~at_start:true)
                   (r4p1c_pos_of_entry
                      (snd (List.nth params (List.length params - 1)))
                      ~at_start:false);
                 List.map (fun (name, e) -> (name, e.loc)) params
             | _ -> [])
        | None -> []
      in
      { identification = id_div;
        environment = env_div;
        data = processed_data;
        verification;
        procedure = proc_div;
        end_contract_name = end_name;
        script_parameters;
        write_spans = List.rev !cbl57_write_spans;
        write_span_stmts = List.rev !cbl57_stmt_spans;
        function_call_spans = cbl58_take_call_spans ();
        read_operand_spans = cbl62_take_read_spans ();
        read_qual_chains = cbl62_take_qual_chains ();
        occ_identities = cbl84_take_occs () } }

/* IDENTIFICATION DIVISION */
identification_division:
  | IDENTIFICATION DIVISION DOT
    contract_id = contract_id_paragraph
    author = option(author_paragraph)
    version = option(version_paragraph)
    date_written = option(date_written_paragraph)
    contract_hash = option(contract_hash_paragraph)
    minting_policy = option(minting_policy_paragraph)
    script_purpose = option(script_purpose_paragraph)
    { let purpose = match script_purpose with
        | Some p -> p
        | None -> No_context  (* EP-CABOL: no default; R1 or a PURP001 error *)
      in
      (* Per-parse reset of the SCRIPT-PARAMETERS carrier table (see
         [r4p1c_reset_params]): this reduction always precedes this
         parse's [data_division] store and the [program] rule consume,
         so a previous same-process parse — successful or failed — can
         never leak its section into this one. *)
      r4p1c_reset_params ();
      cbl57_reset_write_spans ();
      cbl58_reset_call_spans ();
      cbl62_reset_read_spans ();
      cbl62_qual_chains := [];
      cbl84_reset_occs ();
      mk_node { contract_id; author; version; date_written;
                contract_hash; minting_policy;
                script_purpose = purpose;
                script_purpose_declared = Option.is_some script_purpose }
              $startpos $endpos }

contract_id_paragraph:
  | CONTRACT_ID DOT id = IDENTIFIER DOT { id }

author_paragraph:
  | AUTHOR DOT auth = author_value DOT { auth }

author_value:
  | id = IDENTIFIER { id }
  | lit = STRING_LITERAL { lit }

version_paragraph:
  | VERSION DOT ver = STRING_LITERAL DOT { ver }

date_written_paragraph:
  | DATE_WRITTEN DOT date = STRING_LITERAL DOT { date }

contract_hash_paragraph:
  | CONTRACT_HASH IS hash = STRING_LITERAL DOT { hash }

minting_policy_paragraph:
  | MINTING_POLICY_OF policy = STRING_LITERAL DOT { policy }

script_purpose_paragraph:
  | SCRIPT_PURPOSE DOT SPENDING DOT   { Named Spending }
  | SCRIPT_PURPOSE DOT MINTING DOT    { Named Minting }
  | SCRIPT_PURPOSE DOT CERTIFYING DOT { Named Certifying }
  | SCRIPT_PURPOSE DOT REWARDING DOT  { Named Rewarding }
  | SCRIPT_PURPOSE DOT VOTING DOT     { Named Voting }
  | SCRIPT_PURPOSE DOT PROPOSING DOT  { Named Proposing }
  | SCRIPT_PURPOSE DOT ANY DOT        { Any_purpose }

/* ENVIRONMENT DIVISION */
environment_division:
  | ENVIRONMENT DIVISION DOT
    config_sec = configuration_section
    onchain_io = option(on_chain_io_section)
    { let (compiler_target, check_directives, decimal_comma) = config_sec in
      let (scripts, inputs) = match onchain_io with
        | Some (s, i) -> (s, i)
        | None -> ([], []) in
      mk_node { compiler_target;
                check_directives;
                decimal_point_is_comma = decimal_comma;
                reference_scripts = scripts;
                reference_inputs = inputs } $startpos $endpos }

checking_state:
  | IDENTIFIER { $1 }
  | ON { "ON" }

(* CHECKING <class> IS OFF. records a source directive. IS ON parses and
   records nothing, so a source line cannot beat --unchecked. An unknown
   class is PARSE-043 and names the three classes. *)
checking_clause:
  | word = IDENTIFIER klass = IDENTIFIER IS state = checking_state DOT
    { expect_keyword ~startpos:$startpos(word) ~endpos:$endpos(word)
        "CHECKING" word;
      let known = "LEDGER-CONTEXT, FAULT-GUARDS, PURPOSE" in
      let parsed =
        match String.uppercase_ascii klass with
        | "LEDGER-CONTEXT" -> Some Cabol_common.Check_policy.Ledger_context
        | "FAULT-GUARDS" -> Some Cabol_common.Check_policy.Fault_guards
        | "PURPOSE" -> Some Cabol_common.Check_policy.Purpose
        | _ -> None
      in
      match parsed with
      | None ->
          raise_semantic "PARSE-043" $startpos(klass) $endpos(klass)
            (Printf.sprintf "unknown check class %S (known: %s)" klass known)
      | Some k ->
          (match String.uppercase_ascii state with
           | "OFF" ->
               let loc = mk_loc $startpos(word) $endpos(word) in
               Some { Cabol_common.Check_policy.klass = k;
                      file = loc.filename;
                      line = loc.line_start;
                      column = loc.col_start }
           | "ON" -> None
           | other ->
               raise_semantic "PARSE-043" $startpos(state) $endpos(state)
                 (Printf.sprintf "CHECKING state must be ON or OFF, got %s"
                    other))
    }

configuration_section:
  | CONFIGURATION SECTION DOT
    target = compiler_target_paragraph
    checks = list(checking_clause)
    special = option(special_names_paragraph)
    { (target,
       List.filter_map (fun clause -> clause) checks,
       match special with Some b -> b | None -> false) }
  | CONFIGURATION SECTION DOT
    _special = option(special_names_paragraph)
    { raise_semantic "CABOL-TARGET-MISSING" $startpos $endpos
        "CONFIGURATION SECTION requires COMPILER-TARGET. Expected COMPILER-TARGET. CARDANO-UPLC-V3. or COMPILER-TARGET. MIDNIGHT-ZKIR-V1."
    }

compiler_target_paragraph:
  | COMPILER_TARGET DOT target = IDENTIFIER DOT
    { match String.uppercase_ascii target with
      | "CARDANO-UPLC-V3" -> CardanoUplcV3
      | "MIDNIGHT-ZKIR-V1" -> MidnightZkirV1
      | "PLUTUS-UPLC-V3" ->
          raise_semantic "CABOL-TARGET-UNSUPPORTED" $startpos $endpos
            "Unknown COMPILER-TARGET PLUTUS-UPLC-V3. PLUTUS-UPLC-V3 is not an alias; use CARDANO-UPLC-V3 for the Cardano UPLC backend or MIDNIGHT-ZKIR-V1 for Midnight."
      | other ->
          raise_semantic "CABOL-TARGET-UNKNOWN" $startpos $endpos (Printf.sprintf
            "Unknown COMPILER-TARGET %s. Expected CARDANO-UPLC-V3 or MIDNIGHT-ZKIR-V1"
            other)
    }

special_names_paragraph:
  | SPECIAL_NAMES DOT
    decimal_comma = option(decimal_point_clause)
    { match decimal_comma with
      | Some () -> true
      | None -> false }

decimal_point_clause:
  | DECIMAL_POINT IS COMMA DOT { () }

on_chain_io_section:
  | ON_CHAIN_IO SECTION DOT
    scripts = option(reference_script_control)
    inputs = option(reference_input_control)
    { (opt_value scripts, opt_value inputs) }

reference_script_control:
  | REFERENCE_SCRIPT_CONTROL DOT
    stmts = list(select_script_statement)
    { stmts }

reference_input_control:
  | REFERENCE_INPUT_CONTROL DOT
    stmts = list(reference_input_statement)
    { stmts }

reference_input_statement:
  | s = select_utxo_statement              { s }
  | s = select_reference_input_statement   { s }

select_script_statement:
  | SELECT id = IDENTIFIER ASSIGN TO SCRIPT_HASH hash = STRING_LITERAL DOT
    { SelectScript (id, hash) }
  | SELECT id = IDENTIFIER ASSIGN TO KEY_HASH hash = STRING_LITERAL DOT
    { SelectKeyHash (id, hash) }
  | SELECT id = IDENTIFIER ASSIGN TO kind = select_literal_kind
      value = STRING_LITERAL DOT
    {
      match kind with
      | `Bytes kind -> SelectBytes (id, kind, value)
      | `Data -> SelectData (id, value)
    }
  | SELECT id = IDENTIFIER ASSIGN TO address = IDENTIFIER AT
      kind = select_address_kind hash = STRING_LITERAL DOT
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address;
      SelectAddress (id, kind, hash)
    }

select_literal_kind:
  | kind = IDENTIFIER
    {
      match String.uppercase_ascii kind with
      | "POLICY-ID" -> `Bytes SelectPolicyId
      | "ASSET-NAME" -> `Bytes SelectAssetName
      | "DATUM-HASH" -> `Bytes SelectDatumHash
      | "DATUM" -> `Data
      | _ ->
          raise_semantic "PARSE-002" $startpos $endpos (Printf.sprintf
            "Expected POLICY-ID, ASSET-NAME, DATUM-HASH, DATUM, or ADDRESS AT ... after SELECT ... ASSIGN TO, got %s"
            kind)
    }

select_address_kind:
  | SCRIPT_HASH { SelectScriptAddress }
  | KEY_HASH { SelectKeyAddress }

select_utxo_statement:
  | SELECT id = IDENTIFIER ASSIGN TO UTXO_REFERENCE ref = STRING_LITERAL DOT
    { SelectUtxo (id, ref) }

select_reference_input_statement:
  | SELECT id = IDENTIFIER ASSIGN TO REFERENCE_INPUT
      AT SCRIPT_HASH hash = script_hash_target filters = list(reference_input_filter) DOT
    { SelectReferenceInput (id, hash, filters) }

script_hash_target:
  | hash = STRING_LITERAL
    { ScriptHashLiteral hash }
  | id = IDENTIFIER
    { ScriptHashBinding id }

reference_input_filter:
  | CONTAINING ASSET policy = operand name = operand
    { ReferenceInputContainingAsset (policy, name) }
  | WITH_KW DATUM_FIELD idx = INTEGER_LITERAL EQUAL TO expected = operand
    { ReferenceInputDatumFieldEquals (idx, expected) }
  | WITH_KW DATUM_FIELD idx = INTEGER_LITERAL
    op = blaster_integer_comparison expected = blaster_int_expr
    { ReferenceInputDatumFieldCompare (idx, op, expected) }
  | WITH_KW DATUM_FIELD idx = INTEGER_LITERAL CONSTR_TAG IS expected = operand
    { ReferenceInputDatumFieldConstrTagIs (idx, expected) }

/* DATA DIVISION */
data_division:
  | DATA DIVISION DOT
    params = option(script_parameters_section)
    ws = option(working_storage_section)
    ledger = option(ledger_storage_section)
    witness = option(witness_storage_section)
    link = option(linkage_section)
    { let node =
        { working_storage = opt_value ws;
          ledger_storage = opt_value ledger;
          witness_storage = opt_value witness;
          linkage_records = opt_value link }
      in
      (* The [data_division] ADT (src/common, outside this lane's ACL)
         has no carrier for the section; the declared entries ride the
         parse-global table keyed by this division node. Lifetime is
         per-parse: [Parse] resets the table under [parse_mutex] at
         every parse entry ([r4p1c_reset_params] — see the table's
         comment above for why keying alone never bounded it), and the
         [program] rule consumes the entry list into
         [program.script_parameters]. *)
      (match params with
       | None -> ()
       | Some entries ->
           Hashtbl.replace r4p1c_params_by_division node entries);
      mk_node node $startpos $endpos }

(* CBL-41 (residual-closure R4-P1): the sanctioned parameter spelling.
   First section of the DATA DIVISION — the declaration order of its
   entries is the LEADING binder order of the compiled entry, above the
   LINKAGE boundary (the ctx binder the LINKAGE SECTION names). Values
   never appear here: they come from the deployment sidecar at compile
   time (SUB-PARAM-1). The header word is matched as an IDENTIFIER and
   keyword-checked so the form is a fresh spelling: before this lane no
   identifier could start a data-division section, so every program this
   accepts is one that was previously a syntax error (additive-only). *)
script_parameters_section:
  | id = IDENTIFIER SECTION DOT
    { expect_keyword ~startpos:$startpos(id) ~endpos:$endpos(id)
        "SCRIPT-PARAMETERS" id;
      raise_semantic "PARSE-046" $startpos $endpos
        "SCRIPT-PARAMETERS SECTION declares no parameters: either remove \
         the empty section or declare one entry per leading binder, e.g. \
         `05 POOL-NFT-CS USAGE DATA.`"
    }
  | id = IDENTIFIER SECTION DOT
    entries = nonempty_list(data_entry_non_01)
    { expect_keyword ~startpos:$startpos(id) ~endpos:$endpos(id)
        "SCRIPT-PARAMETERS" id;
      List.map
        (fun (e : data_entry node) ->
           match e.node with
           | DataDescription d -> (d.name, e)
           | ConditionName { cn_name; _ } -> (cn_name, e))
        entries
    }

working_storage_section:
  | WORKING_STORAGE SECTION DOT
    entries = list(data_entry)
    { qr_check_level_shape "WORKING-STORAGE" entries; entries }

ledger_storage_section:
  | LEDGER_STORAGE SECTION DOT
    entries = list(data_entry)
    { qr_check_level_shape "LEDGER-STORAGE" entries; entries }

witness_storage_section:
  | WITNESS_STORAGE SECTION DOT
    entries = list(data_entry)
    { qr_check_level_shape "WITNESS-STORAGE" entries; entries }

linkage_section:
  | LINKAGE SECTION DOT
    records = list(linkage_record)
    { records }


linkage_record:
  | LEVEL01 name = record_name option(record_tag_clause) DOT
    entries = list(data_entry_non_01)
    { let np = $startpos(name) in
      let loc = {
        filename = np.Lexing.pos_fname;
        line_start = np.Lexing.pos_lnum;
        line_end = $endpos.Lexing.pos_lnum;
        col_start = np.Lexing.pos_cnum - np.Lexing.pos_bol;
        col_end = $endpos.Lexing.pos_cnum - $endpos.Lexing.pos_bol;
      } in
      qr_check_level_shape name entries;
      (name, loc, entries) }
  | n = INTEGER_LITERAL name = record_name option(record_tag_clause) DOT
    entries = list(data_entry_non_01)
    { if n = 1 then
        let np = $startpos(name) in
        let loc = {
          filename = np.Lexing.pos_fname;
          line_start = np.Lexing.pos_lnum;
          line_end = $endpos.Lexing.pos_lnum;
          col_start = np.Lexing.pos_cnum - np.Lexing.pos_bol;
          col_end = $endpos.Lexing.pos_cnum - $endpos.Lexing.pos_bol;
        } in
        qr_check_level_shape name entries;
        (name, loc, entries)
      else raise_semantic "PARSE-003" $startpos $endpos "Expected 01 level" }

(* QR route landing 2026-10-03: the locked fixture declares its
   level-01 record with the locked tagged-Data spelling:
   `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` The tag documents the Script
   Context Constr position (CBL-09); the record-level clause carries no
   additional lowering beyond the entry-level clauses below (the V3
   preamble destructures the fixed purpose shapes), so it is checked
   for its exact spelling and dropped. *)
record_tag_clause:
  | USAGE DATA t = IDENTIFIER _n = INTEGER_LITERAL
    { expect_keyword ~startpos:$startpos(t) ~endpos:$endpos(t) "TAG" t }

record_name:
  | id = IDENTIFIER { id }

(* Data entries that are not 01 level *)
data_entry_non_01:
  | desc = data_description_entry_non_01 { desc }
  | cond = condition_name_entry { cond }

(* QR route landing 2026-10-03: the locked surface names the typed
   validity-range field TIME-RANGE (LOCK:19, CBL-18 — "the verb binds
   it by name"), but TIME-RANGE is a statement keyword token. Accept
   the token in data-entry NAME position only, spelled back to the
   identifier its lowering binds by. *)
data_entry_name:
  | id = IDENTIFIER
    { (* Lane 86 r25 (ADDENDUM 14(1)): a field named ROUNDED is a
         located reserved-word refusal — ROUNDED is never a receiver
         field name. *)
      if is_rounded_word id then
        refuse_rounded_receiver $startpos(id) $endpos(id)
          "a data item name";
      id }
  | TIME_RANGE      { "TIME-RANGE" }
  | TX_INPUT        { "TX-INPUT" }

data_description_entry_non_01:
  | lv = level_number_non_01
    name = data_entry_name
    zk = zk_storage_clause
    occurs = option(occurs_clause)
    value = option(value_clause)
    DOT
    { let (pic, usage, storage_kind) = zk in
      let (level, level_src) = lv in
      (match occurs with
       | Some (_, Some (n, _), _) ->
           reject_zk_occurs name storage_kind n $startpos(occurs) $endpos(occurs)
       | _ -> ());
      let desc =
        { level; name; picture = Some pic; usage = Some usage;
          occurs = None; value; redefines = None;
          field_index = None; map_of = None;
          tag = None; optional_item = false;
          declared_type = None; occurs_dynamic = false;
          occurs_depending = None; subordinates = [] } in
      qr_note_source_level level_src desc;
      mk_node (DataDescription desc) $startpos(name) $endpos }
  | lv = level_number_non_01
    name = data_entry_name
    redefines = option(redefines_clause)
    field_index = option(field_index_clause)
    pic = option(pic_clause)
    usage = option(usage_clause)
    tag_opt = option(tag_and_optional_clause)
    occurs = option(occurs_clause)
    map_of = option(map_of_clause)
    value = option(value_clause)
    DOT
    { let (level, level_src) = lv in
      let occurs_raw = occurs in
      let occurs = (match occurs with
        | Some (_is_dynamic, occ, _) -> occ
        | None -> None) in
      let occurs_depending = (match occurs_raw with
        | Some (_is_dynamic, _, dep) -> dep
        | None -> None) in
      let tag, optional_item = match tag_opt with
        | None -> None, false
        | Some (tag, optional_item) -> tag, optional_item in
      let usage, declared_type = match usage with
        | Some (u, d) -> Some u, d
        | None -> None, None in
      let occurs_dynamic = (match occurs_raw with
        | Some (true, _, _) -> true
        | _ -> false) in
      let desc =
        { level; name; picture = pic; usage; occurs; value; redefines;
          field_index; map_of; tag; optional_item; declared_type;
          occurs_dynamic; occurs_depending; subordinates = [] } in
      qr_note_source_level level_src desc;
      mk_node (DataDescription desc) $startpos(name) $endpos }

level_number_non_01:
  | LEVEL77 { (Level77, None) }
  | LEVEL05 { (Level05, None) }
  | LEVEL10 { (Level10, None) }
  | LEVEL15 { (Level15, None) }
  | LEVEL20 { (Level20, None) }
  | LEVEL25 { (Level25, None) }
  | n = INTEGER_LITERAL { qr_int_level_non_01 n $startpos $endpos }

data_entry:
  | desc = data_description_entry { desc }
  | cond = condition_name_entry { cond }

data_description_entry:
  | lv = level_number
    name = data_entry_name
    zk = zk_storage_clause
    occurs = option(occurs_clause)
    value = option(value_clause)
    DOT
    { let (pic, usage, storage_kind) = zk in
      let (level, level_src) = lv in
      (match occurs with
       | Some (_, Some (n, _), _) ->
           reject_zk_occurs name storage_kind n $startpos(occurs) $endpos(occurs)
       | _ -> ());
      let desc =
        { level; name; picture = Some pic; usage = Some usage;
          occurs = None; value; redefines = None;
          field_index = None; map_of = None;
          tag = None; optional_item = false;
          declared_type = None; occurs_dynamic = false;
          occurs_depending = None; subordinates = [] } in
      qr_note_source_level level_src desc;
      mk_node (DataDescription desc) $startpos(name) $endpos }
  | lv = level_number
    name = data_entry_name
    redefines = option(redefines_clause)
    field_index = option(field_index_clause)
    pic = option(pic_clause)
    usage = option(usage_clause)
    tag_opt = option(tag_and_optional_clause)
    occurs = option(occurs_clause)
    map_of = option(map_of_clause)
    value = option(value_clause)
    DOT
    { let (level, level_src) = lv in
      let occurs_raw = occurs in
      let occurs = (match occurs with
        | Some (_is_dynamic, occ, _) -> occ
        | None -> None) in
      let occurs_depending = (match occurs_raw with
        | Some (_is_dynamic, _, dep) -> dep
        | None -> None) in
      let tag, optional_item = match tag_opt with
        | None -> None, false
        | Some (tag, optional_item) -> tag, optional_item in
      let usage, declared_type = match usage with
        | Some (u, d) -> Some u, d
        | None -> None, None in
      let occurs_dynamic = (match occurs_raw with
        | Some (true, _, _) -> true
        | _ -> false) in
      let desc =
        { level; name; picture = pic; usage; occurs; value; redefines;
          field_index; map_of; tag; optional_item; declared_type;
          occurs_dynamic; occurs_depending; subordinates = [] } in
      qr_note_source_level level_src desc;
      mk_node (DataDescription desc) $startpos(name) $endpos }

map_of_clause:
  | MAP_OF k = map_type TO v = map_type
    { { key_type = k; value_type = v } }

map_type:
  | BYTESTRING { MapBytestring }
  | INTEGER    { MapInteger }
  | DATA       { MapData }

zk_storage_clause:
  | OCTET_VECTOR LENGTH n = INTEGER_LITERAL usage = option(zk_storage_usage_clause)
    { let usage = match usage with Some u -> u | None -> OctetVector in
      ("X(" ^ string_of_int n ^ ")", usage, "OCTET-VECTOR") }
  | OCTET_VECTOR_TYPO bad_octet_vector_tail
    { raise_semantic "PARSE-004" $startpos $endpos
        "Unknown storage shorthand OCTET-ECTOR. Did you mean OCTET-VECTOR LENGTH N? OCTET-ECTOR is not an alias."
    }
  | ZK_FIELD_ELEMENT usage = option(zk_storage_usage_clause)
    { let usage = match usage with Some u -> u | None -> ComputationalX in
      ("9(78)", usage, "ZK-FIELD-ELEMENT") }

bad_octet_vector_tail:
  | /* empty */ { () }
  | LENGTH INTEGER_LITERAL { () }
  | LENGTH INTEGER_LITERAL zk_storage_usage_clause { () }

zk_storage_usage_clause:
  | USAGE usage = zk_storage_usage_type { usage }
  | USAGE IS usage = zk_storage_usage_type { usage }

zk_storage_usage_type:
  | OCTET_VECTOR { OctetVector }
  | COMPUTATIONAL_X { ComputationalX }
  | ZK_FIELD_ELEMENT { ComputationalX }

condition_name_entry:
  | LEVEL88 name = condition_name VALUE IS lit = STRING_LITERAL DOT
    { mk_node (ConditionName { cn_name = name; cn_value = lit }) $startpos $endpos }
  | LEVEL88 name = condition_name VALUE lit = STRING_LITERAL DOT
    { mk_node (ConditionName { cn_name = name; cn_value = lit }) $startpos $endpos }
  | LEVEL88 name = condition_name VALUE IS n = INTEGER_LITERAL DOT
    { mk_node (ConditionName { cn_name = name; cn_value = string_of_int n }) $startpos $endpos }
  | LEVEL88 name = condition_name VALUE n = INTEGER_LITERAL DOT
    { mk_node (ConditionName { cn_name = name; cn_value = string_of_int n }) $startpos $endpos }

(* Condition-name slot: accepts a regular IDENTIFIER or CONTINUE.
   CONTINUE is reserved as a statement keyword but is harmless when
   used as a condition-name (88-level) identifier — common in
   legacy COBOL where CONTINUE describes an enum value rather than
   the no-op statement. *)
condition_name:
  | name = IDENTIFIER { name }
  | CONTINUE { "CONTINUE" }

level_number:
  | LEVEL77 { (Level77, None) }
  | LEVEL01 { (Level01, None) }
  | LEVEL05 { (Level05, None) }
  | LEVEL10 { (Level10, None) }
  | LEVEL15 { (Level15, None) }
  | LEVEL20 { (Level20, None) }
  | LEVEL25 { (Level25, None) }
  | n = INTEGER_LITERAL { qr_int_level_non_01 n $startpos $endpos }

redefines_clause:
  | REDEFINES id = IDENTIFIER
    (* Lane 69 r10 (R9-B4): the REDEFINES target token carries
       occurrence identity, so the case-mismatch refusal locates at
       the target token, not the alias entry. *)
    { ignore (cbl84_note_occ id $startpos(id) $endpos(id)); id }

pic_clause:
  | PICTURE pic = picture_string { pic }
  | PICTURE IS pic = picture_string { pic }
  | PIC pic = picture_string { pic }
  | PIC IS pic = picture_string { pic }

/* Handle picture strings */
picture_string:
  | p = PICTURE_STRING { p }
  | n = INTEGER_LITERAL LPAREN m = INTEGER_LITERAL RPAREN
    { string_of_int n ^ "(" ^ string_of_int m ^ ")" }
  | i = IDENTIFIER LPAREN n = INTEGER_LITERAL RPAREN
    { i ^ "(" ^ string_of_int n ^ ")" }
  | i = IDENTIFIER { i }

usage_clause:
  | USAGE usage = usage_type { usage }
  | USAGE IS usage = usage_type { usage }
  | usage = usage_type { usage }

usage_type:
  | DISPLAY { (Display, None) }
  | COMP_5 { (Comp5, None) }
  | BINARY { (Binary, None) }
  | DATA { (Data, None) }
  | INTEGER { (Comp5, Some DtInteger) }
  | OCTET_VECTOR { (OctetVector, None) }
  | COMPUTATIONAL_X { (ComputationalX, None) }
  | ZK_FIELD_ELEMENT { (ComputationalX, None) }
  | STAKE_CREDENTIAL { (Blockchain StakeCredential, None) }
  | REWARD_ADDRESS { (Blockchain RewardAddress, None) }
  | SCRIPT_HASH { (Blockchain ScriptHash, None) }
  | id = IDENTIFIER {
      let declared = (match String.uppercase_ascii id with
        | "PAYMENT-KEY-HASH" -> Some DtPaymentKeyHash
        | "POSIX-TIME-RANGE" -> Some DtPosixTimeRange
        | "POSIX-TIME" -> Some DtPosixTime
        | "BYTE-STRING" -> Some DtByteString
        | _ -> None) in
      let usage =
      (* Handle blockchain types as identifiers *)
      match String.uppercase_ascii id with
      | "PKH" -> Blockchain PKH
      | "POLICY-ID" -> Blockchain PolicyId
      | "TX-HASH" -> Blockchain TxHash
      | "SCRIPT-HASH" -> Blockchain ScriptHash
      | "ASSET-NAME" -> Blockchain AssetName
      | "DATUM-HASH" -> Blockchain DatumHash
      | "LOVELACE" -> Blockchain Lovelace
      | "TOKEN-AMOUNT" -> Blockchain TokenAmount
      | "TIMESTAMP" -> Blockchain Timestamp
      | "SLOT" -> Blockchain Slot
      | "EPOCH" -> Blockchain Epoch
      | "BPS" -> Blockchain Bps
      | "STAKE-CREDENTIAL" -> Blockchain StakeCredential
      | "REWARD-ADDRESS" -> Blockchain RewardAddress
      (* QR route landing 2026-10-03: locked-surface typed USAGEs
         (CBL-09, LOCK:19-21,36-37,42-43). Each maps to the nearest
         honest carrier the shared [usage] ADT already has — the ADT
         itself is outside this lane's ACL:
           PAYMENT-KEY-HASH -> Blockchain PKH   (same 28-byte key hash)
           POSIX-TIME       -> Blockchain Timestamp (POSIX ms time)
           POSIX-TIME-RANGE -> Data (the validity interval is a Data
                               structure, not a scalar; the VALIDATE
                               TIME-RANGE verb binds the field by
                               name, not by this usage)
           BYTE-STRING      -> OctetVector (raw bytes)
         INTEGER is the INTEGER token (MAP-OF); it maps to Comp5. *)
      | "PAYMENT-KEY-HASH" -> Blockchain PKH
      | "POSIX-TIME-RANGE" -> Data
      | "POSIX-TIME" -> Blockchain Timestamp
      (* EP-CABOL M1: BYTE-STRING is a Cardano on-chain leaf carried as
         raw Plutus Data (e.g. the fixture's TX-ID). It must not map to
         OctetVector: TARGET007 stays reserved for the Midnight carrier. *)
      | "BYTE-STRING" -> Data
      | _ -> raise_semantic "PARSE-005" $startpos $endpos (Printf.sprintf "Unknown usage type: %s" id)
      in
      (usage, declared)
    }

(* A continued clause can start in the level-number columns. In this
   position a level token is unambiguously a numeric bound. *)
occurs_bound:
  | n = INTEGER_LITERAL { n }
  | LEVEL01 { 1 }
  | LEVEL05 { 5 }
  | LEVEL10 { 10 }
  | LEVEL15 { 15 }
  | LEVEL20 { 20 }
  | LEVEL25 { 25 }
  | LEVEL77 { 77 }
  | LEVEL88 { 88 }

occurs_clause:
  | OCCURS n = occurs_bound TIMES idx = option(indexed_clause)
    { if n < 0 then raise_semantic "PARSE-047" $startpos(n) $endpos(n)
        "OCCURS count cannot be negative.";
      (false, Some (n, idx), None) }
  | OCCURS lo = occurs_bound TO hi = occurs_bound TIMES
      dep = IDENTIFIER ON cnt = IDENTIFIER idx = option(indexed_clause)
    { expect_keyword ~startpos:$startpos(dep) ~endpos:$endpos(dep)
        "DEPENDING" dep;
      check_occurs_range lo hi $startpos(lo) $endpos(hi);
      (false, Some (hi, idx), Some (lo, cnt)) }
  (* QR route landing 2026-10-03: the locked dynamic occurrence form
     (LOCK:22, CBL-09) shares this single clause slot with the fixed
     form — two adjacent option slots would both begin with OCCURS and
     Menhir's default shift would commit the fixed reading before
     seeing DYNAMIC. The [occurs] ADT carries a fixed integer bound
     only, so the dynamic form is checked for its exact spelling and
     carried as "no fixed bound" — today's unbounded list walks. *)
  | OCCURS id = IDENTIFIER
    { expect_keyword ~startpos:$startpos(id) ~endpos:$endpos(id) "DYNAMIC" id;
      (true, None, None) }

(* EP-CABOL M1: the TAG and OPTIONAL clauses are kept on the
   [data_description] with the tag's source span. On the script-info
   group the tag is a purpose word ([TAG SPENDING]); everywhere else
   it stays a number. Whether the tag is legal in its position is a
   validation-step check (PURP002/PURP003), not a parse error: `cabol
   parse` must still accept the locked fixture's numeric tag. *)
tag_purpose_word:
  | SPENDING   { Spending }
  | MINTING    { Minting }
  | CERTIFYING { Certifying }
  | REWARDING  { Rewarding }
  | VOTING     { Voting }
  | PROPOSING  { Proposing }

tag_and_optional_clause:
  | t = IDENTIFIER n = INTEGER_LITERAL
    { expect_keyword ~startpos:$startpos(t) ~endpos:$endpos(t) "TAG" t;
      (Some (TagNumber n, mk_loc $startpos(t) $endpos(n)), false) }
  | t = IDENTIFIER n = INTEGER_LITERAL o = IDENTIFIER
    { expect_keyword ~startpos:$startpos(t) ~endpos:$endpos(t) "TAG" t;
      expect_keyword ~startpos:$startpos(o) ~endpos:$endpos(o) "OPTIONAL" o;
      (Some (TagNumber n, mk_loc $startpos(t) $endpos(o)), true) }
  | t = IDENTIFIER p = tag_purpose_word
    { expect_keyword ~startpos:$startpos(t) ~endpos:$endpos(t) "TAG" t;
      (Some (TagPurpose p, mk_loc $startpos(t) $endpos(p)), false) }
  | t = IDENTIFIER p = tag_purpose_word o = IDENTIFIER
    { expect_keyword ~startpos:$startpos(t) ~endpos:$endpos(t) "TAG" t;
      expect_keyword ~startpos:$startpos(o) ~endpos:$endpos(o) "OPTIONAL" o;
      (Some (TagPurpose p, mk_loc $startpos(t) $endpos(o)), true) }
  (* corpus spelling without a tag: `USAGE DATA OPTIONAL.` (31 rows) *)
  | o = IDENTIFIER
    { expect_keyword ~startpos:$startpos(o) ~endpos:$endpos(o) "OPTIONAL" o;
      (None, true) }

indexed_clause:
  | INDEXED BY id = IDENTIFIER
    { cbl62_note_id_span id $startpos(id) $endpos(id);
      id }

value_clause:
  | VALUE v = value_item { v }
  | VALUE IS v = value_item { v }

value_item:
  | lit = STRING_LITERAL { OpLiteral lit }
  | n = INTEGER_LITERAL { OpInteger n }
  | MINUS n = INTEGER_LITERAL { OpInteger (- n) }
  (* Lane 86 r29 (ADDENDUM 17(1)): decimal VALUE literals align on
     the decimal point at init (VALUE 1.5 into 9V99 binds 150). *)
  | d = DECIMAL_LITERAL { let v, s = d in OpDecimal (v, s) }
  | MINUS d = DECIMAL_LITERAL
    { let v, s = d in OpDecimal (-v, s) }
  | ZERO { OpInteger 0 }
  | ZEROS { OpInteger 0 }
  | ZEROES { OpInteger 0 }
  | TRUE { OpBool true }
  | FALSE { OpBool false }
  | SPACES { OpLiteral "" }
  | LOW_VALUES { OpIdentifier "LOW-VALUES" }

field_index_clause:
  | FIELD_INDEX n = INTEGER_LITERAL { n }
  | FIELD_INDEX name = IDENTIFIER {
      match Cabol_common.Plutus_v3.txinfo_field_of_name
              (String.uppercase_ascii name) with
      | Some idx -> idx
      | None -> raise_semantic "PARSE-006" $startpos $endpos (Printf.sprintf
          "Unknown FIELD-INDEX name: %s" name)
    }

/* VERIFICATION DIVISION */
verification_division:
  | VERIFICATION DIVISION DOT
    blaster = option(blaster_section)
    { mk_node { blaster_theorems = opt_value blaster } $startpos $endpos }

blaster_section:
  | BLASTER SECTION DOT
    theorems = list(blaster_theorem)
    { theorems }

blaster_theorem:
  | THEOREM name = IDENTIFIER DOT
    purpose = option(blaster_for_clause)
    assume = option(blaster_assume_clause)
    parameters = list(blaster_parameter_clause)
    conclusion = blaster_conclusion
    END_THEOREM DOT
    { mk_node {
        theorem_name = name;
        theorem_purpose = purpose;
        assume_valid_context = Option.value assume ~default:false;
        theorem_parameters = parameters;
        conclusion;
      } $startpos $endpos }

blaster_for_clause:
  | FOR purpose = blaster_purpose DOT { purpose }

blaster_purpose:
  | SPENDING   { Spending }
  | MINTING    { Minting }
  | CERTIFYING { Certifying }
  | REWARDING  { Rewarding }
  | VOTING     { Voting }
  | PROPOSING  { Proposing }

blaster_assume_clause:
  | ASSUME valid_kw ledger_kw context_kw DOT { true }

blaster_parameter_clause:
  | PARAMETER name = IDENTIFIER USAGE kind = blaster_parameter_kind DOT
    { { blaster_parameter_name = name; blaster_parameter_kind = kind } }

blaster_parameter_kind:
  | INTEGER { BlasterParameterInteger }
  | BYTESTRING { BlasterParameterBytes }
  | DATA { BlasterParameterData }
  | KEY_HASH { BlasterParameterPubKeyHash }
  | SCRIPT_HASH { BlasterParameterScriptHash }
  | UTXO_REFERENCE { BlasterParameterTxOutRef }
  | id = IDENTIFIER {
      match String.uppercase_ascii id with
      | "PKH" | "PUBKEY-HASH" | "PUBLIC-KEY-HASH" ->
          BlasterParameterPubKeyHash
      | "BYTES" | "BYTESTRING" | "POLICY-ID" | "TX-HASH" ->
          BlasterParameterBytes
      | "DATUM-HASH" -> BlasterParameterDatumHash
      | "TOKEN-NAME" | "ASSET-NAME" ->
          BlasterParameterTokenName
      | "INTEGER" -> BlasterParameterInteger
      | "DATA" -> BlasterParameterData
      | "ADDRESS" -> BlasterParameterAddress
      | "SCRIPT-HASH" -> BlasterParameterScriptHash
      | "UTXO-REFERENCE" | "TX-OUT-REF" ->
          BlasterParameterTxOutRef
      | _ ->
          raise_semantic "PARSE-007" $startpos $endpos (Printf.sprintf
            "Unknown Blaster theorem parameter usage: %s" id)
    }

blaster_conclusion:
  | IF script_kw accepts_kw then_kw TRUE DOT
    { BlasterAcceptsImplies [] }
  | IF script_kw accepts_kw then_kw
    preds = separated_nonempty_list(AND, blaster_predicate)
    DOT
    { BlasterAcceptsImplies preds }
  | IF preds = separated_nonempty_list(AND, blaster_predicate)
    then_kw script_kw accepts_kw DOT
    { BlasterPredicatesImplyAccepts preds }

blaster_predicate:
  | fn = blaster_function_operand IS TRUE
    { BlasterFunctionBoolIs (fn, true) }
  | fn = blaster_function_operand IS FALSE
    { BlasterFunctionBoolIs (fn, false) }
  | TRANSACTION signed_kw BY
    signers = separated_nonempty_list(COMMA_DELIM, blaster_field_operand)
    AT LEAST threshold = blaster_int_expr
    { BlasterTransactionSignedByAtLeast (signers, threshold) }
  | TRANSACTION signed_kw BY signer = blaster_field_operand
    { BlasterTransactionSignedBy signer }
  | TRANSACTION fee_kw = IDENTIFIER IS expected = blaster_int_expr
    { expect_keyword ~startpos:$startpos ~endpos:$endpos "FEE" fee_kw;
      BlasterTransactionFeeIs expected }
  | TRANSACTION fee_kw = IDENTIFIER
    op = blaster_integer_comparison expected = blaster_int_expr
    { expect_keyword ~startpos:$startpos ~endpos:$endpos "FEE" fee_kw;
      BlasterTransactionFeeCompare (op, expected) }
  | validity_range = IDENTIFIER start_kw IS AFTER deadline = blaster_int_expr
    { expect_keyword ~startpos:$startpos ~endpos:$endpos "VALIDITY-RANGE" validity_range;
      BlasterValidityRangeStartAfter deadline }
  | validity_range = IDENTIFIER start_kw IS BEFORE deadline = blaster_int_expr
    { expect_keyword ~startpos:$startpos ~endpos:$endpos "VALIDITY-RANGE" validity_range;
      BlasterValidityRangeStartBefore deadline }
  | validity_range = IDENTIFIER end_kw IS AFTER deadline = blaster_int_expr
    { expect_keyword ~startpos:$startpos ~endpos:$endpos "VALIDITY-RANGE" validity_range;
      BlasterValidityRangeEndAfter deadline }
  | validity_range = IDENTIFIER end_kw IS BEFORE deadline = blaster_int_expr
    { expect_keyword ~startpos:$startpos ~endpos:$endpos "VALIDITY-RANGE" validity_range;
      BlasterValidityRangeEndBefore deadline }
  | container = IDENTIFIER contain_kw ASSET policy = operand
    asset_name = operand TOTAL_QUANTITY expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "MINT" container;
      match policy with
      | OpIdentifier id
        when String.uppercase_ascii id = "CURRENT-POLICY-ID" ->
          BlasterMintCurrentPolicyAssetTotalQuantity
            (asset_name, expected)
      | _ ->
          BlasterMintAssetTotalQuantity
            (policy, asset_name, expected)
    }
  | container = IDENTIFIER contain_kw contained = blaster_field_operand
    tail = blaster_contains_tail
    {
      match tail with
      | `Inputs expected ->
          (match String.uppercase_ascii container with
           | "INPUTS" -> BlasterInputsContainCount (contained, expected)
           | "REFERENCE-INPUTS" ->
               BlasterReferenceInputsContainCount (contained, expected)
           | _ ->
               raise_semantic "PARSE-008" $startpos $endpos (Printf.sprintf
                 "Expected INPUTS or REFERENCE-INPUTS before CONTAIN, got %s"
                 container))
      | `MintAssetCount expected ->
          expect_keyword ~startpos:$startpos ~endpos:$endpos "MINT" container;
          (match contained with
           | OpIdentifier id
             when String.uppercase_ascii id = "CURRENT-POLICY-ID" ->
               BlasterMintCurrentPolicyAssetCount expected
           | _ -> BlasterMintPolicyAssetCount (contained, expected))
      | `MintTotalQuantity expected ->
          expect_keyword ~startpos:$startpos ~endpos:$endpos "MINT" container;
          (match contained with
           | OpIdentifier id -> expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-POLICY-ID" id
           | _ ->
               raise_semantic "PARSE-009" $startpos $endpos
                 "Expected CURRENT-POLICY-ID after MINT CONTAINS");
          BlasterMintCurrentPolicyTotalQuantity expected
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    expected = blaster_count_expr
    {
      match String.uppercase_ascii io with
      | "INPUTS" -> BlasterInputsAtScriptHashCount (script_hash, expected)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashCount
            (script_hash, expected)
      | "OUTPUTS" -> BlasterOutputsAtScriptHashCount (script_hash, expected)
      | _ ->
          raise_semantic "PARSE-010" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | input_kw = IDENTIFIER n = INTEGER_LITERAL AT SCRIPT_HASH script_hash = operand
    WITH_KW DATUM_FIELD idx = INTEGER_LITERAL EQUAL TO expected = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "INPUT" input_kw;
      BlasterInputAtScriptHashDatumFieldEquals
        (n, script_hash, idx, expected)
    }
  | input_kw = IDENTIFIER n = INTEGER_LITERAL AT SCRIPT_HASH script_hash = operand
    WITH_KW lovelace_kw = IDENTIFIER TOTAL_QUANTITY expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "INPUT" input_kw;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "LOVELACE" lovelace_kw;
      BlasterInputAtScriptHashLovelaceTotalQuantity
        (n, script_hash, expected)
    }
  | input_kw = IDENTIFIER n = INTEGER_LITERAL AT SCRIPT_HASH script_hash = operand
    contain_kw ASSET policy_id = operand asset_name = operand
    TOTAL_QUANTITY expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "INPUT" input_kw;
      BlasterInputAtScriptHashAssetTotalQuantity
        (n, script_hash, policy_id, asset_name, expected)
    }
  | input_kw = IDENTIFIER n = INTEGER_LITERAL AT SCRIPT_HASH script_hash = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "INPUT" input_kw;
      BlasterInputAtScriptHash (n, script_hash)
    }
  | OUTPUT n = INTEGER_LITERAL AT SCRIPT_HASH script_hash = operand
    WITH_KW DATUM_FIELD idx = INTEGER_LITERAL EQUAL TO expected = operand
    { BlasterOutputAtScriptHashDatumFieldEquals
        (n, script_hash, idx, expected) }
  | OUTPUT n = INTEGER_LITERAL AT SCRIPT_HASH script_hash = operand
    WITH_KW lovelace_kw = IDENTIFIER TOTAL_QUANTITY expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "LOVELACE" lovelace_kw;
      BlasterOutputAtScriptHashLovelaceTotalQuantity
        (n, script_hash, expected)
    }
  | OUTPUT n = INTEGER_LITERAL AT SCRIPT_HASH script_hash = operand
    contain_kw ASSET policy_id = operand asset_name = operand
    TOTAL_QUANTITY expected = blaster_int_expr
    { BlasterOutputAtScriptHashAssetTotalQuantity
        (n, script_hash, policy_id, asset_name, expected) }
  | OUTPUT n = INTEGER_LITERAL AT SCRIPT_HASH script_hash = operand
    { BlasterOutputAtScriptHash (n, script_hash) }
  | OUTPUT n = INTEGER_LITERAL AT address_kw = IDENTIFIER address = operand
    WITH_KW lovelace_kw = IDENTIFIER AT LEAST minimum = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "LOVELACE" lovelace_kw;
      BlasterOutputAtAddressLovelaceAtLeast (n, address, minimum)
    }
  | OUTPUT n = INTEGER_LITERAL AT address_kw = IDENTIFIER address = operand
    contain_kw ASSET policy_id = operand asset_name = operand
    TOTAL_QUANTITY expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      BlasterOutputAtAddressAssetTotalQuantity
        (n, address, policy_id, asset_name, expected)
    }
  | OUTPUT n = INTEGER_LITERAL AT address_kw = IDENTIFIER address = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      BlasterOutputAtAddress (n, address)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    WITH_KW DATUM_FIELD idx = INTEGER_LITERAL EQUAL TO expected = operand
    count = blaster_count_operand
    {
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashDatumFieldEqualsCount
            (script_hash, idx, expected, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashDatumFieldEqualsCount
            (script_hash, idx, expected, count)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashDatumFieldEqualsCount
            (script_hash, idx, expected, count)
      | _ ->
          raise_semantic "PARSE-011" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    WITH_KW DATUM_FIELD idx = INTEGER_LITERAL
    op = blaster_integer_comparison expected = blaster_int_expr
    count = blaster_count_operand
    {
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashDatumFieldCompareCount
            (script_hash, idx, op, expected, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashDatumFieldCompareCount
            (script_hash, idx, op, expected, count)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashDatumFieldCompareCount
            (script_hash, idx, op, expected, count)
      | _ ->
          raise_semantic "PARSE-012" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    WITH_KW DATUM_FIELD idx = INTEGER_LITERAL CONSTR_TAG IS expected = operand
    count = blaster_count_operand
    {
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashDatumFieldConstrTagCount
            (script_hash, idx, expected, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashDatumFieldConstrTagCount
            (script_hash, idx, expected, count)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashDatumFieldConstrTagCount
            (script_hash, idx, expected, count)
      | _ ->
          raise_semantic "PARSE-013" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    WITH_KW datum_kw = IDENTIFIER FROM source = IDENTIFIER
    replacements = option(datum_replacement_clause)
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "DATUM" datum_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashDatumFromCount
            (script_hash, source, opt_value replacements, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashDatumFromCount
            (script_hash, source, opt_value replacements, count)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashDatumFromCount
            (script_hash, source, opt_value replacements, count)
      | _ ->
          raise_semantic "PARSE-014" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    WITH_KW datum_hash_kw = IDENTIFIER expected = operand
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "DATUM-HASH" datum_hash_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashDatumHashCount
            (script_hash, expected, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashDatumHashCount
            (script_hash, expected, count)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashDatumHashCount
            (script_hash, expected, count)
      | _ ->
          raise_semantic "PARSE-015" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH ... WITH DATUM-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    contain_kw ASSET policy_id = operand asset_name = operand
    expected = blaster_count_expr
    {
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashAssetCount
            (script_hash, policy_id, asset_name, expected)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashAssetCount
            (script_hash, policy_id, asset_name, expected)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashAssetCount
            (script_hash, policy_id, asset_name, expected)
      | _ ->
          raise_semantic "PARSE-016" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    contain_kw ASSET policy_id = operand asset_name = operand
    TOTAL_QUANTITY expected = blaster_int_expr
    {
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashAssetTotalQuantity
            (script_hash, policy_id, asset_name, expected)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashAssetTotalQuantity
            (script_hash, policy_id, asset_name, expected)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashAssetTotalQuantity
            (script_hash, policy_id, asset_name, expected)
      | _ ->
          raise_semantic "PARSE-017" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    WITH_KW lovelace_kw = IDENTIFIER AT LEAST minimum = operand
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "LOVELACE" lovelace_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashLovelaceAtLeastCount
            (script_hash, minimum, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashLovelaceAtLeastCount
            (script_hash, minimum, count)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashLovelaceAtLeastCount
            (script_hash, minimum, count)
      | _ ->
          raise_semantic "PARSE-018" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    WITH_KW lovelace_kw = IDENTIFIER TOTAL_QUANTITY expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "LOVELACE" lovelace_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashLovelaceTotalQuantity
            (script_hash, expected)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashLovelaceTotalQuantity
            (script_hash, expected)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashLovelaceTotalQuantity
            (script_hash, expected)
      | _ ->
          raise_semantic "PARSE-019" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    expected = blaster_count_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      match String.uppercase_ascii io with
      | "INPUTS" -> BlasterInputsAtAddressCount (address, expected)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressCount (address, expected)
      | "OUTPUTS" -> BlasterOutputsAtAddressCount (address, expected)
      | _ ->
          raise_semantic "PARSE-020" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    WITH_KW lovelace_kw = IDENTIFIER AT LEAST minimum = operand
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "LOVELACE" lovelace_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressLovelaceAtLeastCount
            (address, minimum, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressLovelaceAtLeastCount
            (address, minimum, count)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressLovelaceAtLeastCount
            (address, minimum, count)
      | _ ->
          raise_semantic "PARSE-021" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    WITH_KW datum_hash_kw = IDENTIFIER expected = operand
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "DATUM-HASH" datum_hash_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressDatumHashCount
            (address, expected, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressDatumHashCount
            (address, expected, count)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressDatumHashCount
            (address, expected, count)
      | _ ->
          raise_semantic "PARSE-022" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS ... WITH DATUM-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    WITH_KW datum_kw = IDENTIFIER FROM source = IDENTIFIER
    replacements = option(datum_replacement_clause)
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "DATUM" datum_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressDatumFromCount
            (address, source, opt_value replacements, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressDatumFromCount
            (address, source, opt_value replacements, count)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressDatumFromCount
            (address, source, opt_value replacements, count)
      | _ ->
          raise_semantic "PARSE-023" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS ... WITH DATUM FROM, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    WITH_KW lovelace_kw = IDENTIFIER TOTAL_QUANTITY expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "LOVELACE" lovelace_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressLovelaceTotalQuantity
            (address, expected)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressLovelaceTotalQuantity
            (address, expected)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressLovelaceTotalQuantity
            (address, expected)
      | _ ->
          raise_semantic "PARSE-024" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    contain_kw ASSET policy_id = operand asset_name = operand
    expected = blaster_count_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressAssetCount
            (address, policy_id, asset_name, expected)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressAssetCount
            (address, policy_id, asset_name, expected)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressAssetCount
            (address, policy_id, asset_name, expected)
      | _ ->
          raise_semantic "PARSE-025" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    contain_kw ASSET policy_id = operand asset_name = operand
    TOTAL_QUANTITY expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressAssetTotalQuantity
            (address, policy_id, asset_name, expected)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressAssetTotalQuantity
            (address, policy_id, asset_name, expected)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressAssetTotalQuantity
            (address, policy_id, asset_name, expected)
      | _ ->
          raise_semantic "PARSE-026" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    WITH_KW DATUM_FIELD idx = INTEGER_LITERAL EQUAL TO expected = operand
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressDatumFieldEqualsCount
            (address, idx, expected, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressDatumFieldEqualsCount
            (address, idx, expected, count)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressDatumFieldEqualsCount
            (address, idx, expected, count)
      | _ ->
          raise_semantic "PARSE-027" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS ... WITH DATUM-FIELD, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    WITH_KW DATUM_FIELD idx = INTEGER_LITERAL
    op = blaster_integer_comparison expected = blaster_int_expr
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressDatumFieldCompareCount
            (address, idx, op, expected, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressDatumFieldCompareCount
            (address, idx, op, expected, count)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressDatumFieldCompareCount
            (address, idx, op, expected, count)
      | _ ->
          raise_semantic "PARSE-028" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS ... WITH DATUM-FIELD, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    WITH_KW DATUM_FIELD idx = INTEGER_LITERAL CONSTR_TAG IS expected = operand
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressDatumFieldConstrTagCount
            (address, idx, expected, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressDatumFieldConstrTagCount
            (address, idx, expected, count)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressDatumFieldConstrTagCount
            (address, idx, expected, count)
      | _ ->
          raise_semantic "PARSE-029" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS ... WITH DATUM-FIELD, got %s"
            io)
    }
  | current = IDENTIFIER op = blaster_integer_comparison expected = blaster_int_expr
    {
      match String.uppercase_ascii current with
      | "CURRENT-CERT-INDEX" ->
          BlasterCurrentCertIndexCompare (op, expected)
      | "CURRENT-PROPOSAL-INDEX" ->
          BlasterCurrentProposalIndexCompare (op, expected)
      | _ ->
          (* General integer comparison of two operands. `a < b` desugars
             to the `FUNCTION LT-INTEGER(a,b) IS TRUE` form so it reuses the
             existing function-bool lowering; >, <=, >= map to LT/LE-INTEGER
             with the operands swapped. blaster_integer_comparison only
             yields the four inequality operators (never Equal/NotEqual),
             so equality stays the explicit FUNCTION EQ-INTEGER form. *)
          let fn, l, r =
            match op with
            | LessThan       -> "LT-INTEGER", OpIdentifier current, expected
            | GreaterThan    -> "LT-INTEGER", expected, OpIdentifier current
            | NotGreaterThan -> "LE-INTEGER", OpIdentifier current, expected
            | NotLessThan    -> "LE-INTEGER", expected, OpIdentifier current
            | Equal | NotEqual ->
                raise_semantic "PARSE-030" $startpos $endpos "integer comparison desugar: unexpected equality op"
          in
          BlasterFunctionBoolIs (OpFunctionCall (fn, [l; r]), true)
    }
  | current = IDENTIFIER IS input_kw = IDENTIFIER n = INTEGER_LITERAL
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-SPENDING-UTXO" current;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "INPUT" input_kw;
      BlasterCurrentSpendingUtxoIsInput n
    }
  | current = IDENTIFIER IS expected = operand
    {
      match String.uppercase_ascii current with
      | "CURRENT-DATUM" -> BlasterCurrentDatumIs expected
      | "CURRENT-REDEEMER" -> BlasterCurrentRedeemerIs expected
      | "CURRENT-POLICY-ID" -> BlasterCurrentPolicyIdIs expected
      | "CURRENT-SPENDING-UTXO" -> BlasterCurrentSpendingUtxoIs expected
      | "CURRENT-CERTIFICATE" -> BlasterCurrentCertificateIs expected
      | "CURRENT-PROPOSAL" -> BlasterCurrentProposalIs expected
      | "CURRENT-PROPOSAL-ACTION" -> BlasterCurrentProposalActionIs expected
      | "CURRENT-STAKE-CRED" -> BlasterCurrentStakeCredentialIs expected
      | "CURRENT-VOTER" -> BlasterCurrentVoterIs expected
      | "CURRENT-CERT-INDEX" -> BlasterCurrentCertIndexIs expected
      | "CURRENT-PROPOSAL-INDEX" -> BlasterCurrentProposalIndexIs expected
      | _ ->
          raise_semantic "PARSE-031" $startpos $endpos (Printf.sprintf
            "Expected CURRENT-DATUM, CURRENT-REDEEMER, CURRENT-POLICY-ID, CURRENT-SPENDING-UTXO, CURRENT-CERTIFICATE, CURRENT-PROPOSAL, CURRENT-PROPOSAL-ACTION, CURRENT-STAKE-CRED, CURRENT-VOTER, CURRENT-CERT-INDEX, or CURRENT-PROPOSAL-INDEX, got %s"
            current)
    }
  | current = IDENTIFIER SCRIPT_HASH IS expected = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-STAKE-CRED" current;
      BlasterCurrentStakeCredentialScriptHashIs expected
    }
  | current = IDENTIFIER KEY_HASH IS expected = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-STAKE-CRED" current;
      BlasterCurrentStakeCredentialKeyHashIs expected
    }
  | current = IDENTIFIER CONSTR_TAG IS expected = operand
    {
      match String.uppercase_ascii current with
      | "CURRENT-DATUM" -> BlasterCurrentDatumConstrTagIs expected
      | "CURRENT-REDEEMER" -> BlasterCurrentRedeemerConstrTagIs expected
      | "CURRENT-CERTIFICATE" -> BlasterCurrentCertificateConstrTagIs expected
      | "CURRENT-PROPOSAL" -> BlasterCurrentProposalConstrTagIs expected
      | "CURRENT-STAKE-CRED" ->
          BlasterCurrentStakeCredentialConstrTagIs expected
      | "CURRENT-VOTER" -> BlasterCurrentVoterConstrTagIs expected
      | _ ->
          raise_semantic "PARSE-032" $startpos $endpos (Printf.sprintf
            "Expected CURRENT-DATUM, CURRENT-REDEEMER, CURRENT-CERTIFICATE, CURRENT-PROPOSAL, CURRENT-STAKE-CRED, or CURRENT-VOTER before CONSTR-TAG, got %s"
            current)
    }
  | current = IDENTIFIER DATA_FIELD idx = INTEGER_LITERAL EQUAL TO expected = operand
    {
      match String.uppercase_ascii current with
      | "CURRENT-DATUM" ->
          BlasterCurrentDatumDataFieldEquals (idx, expected)
      | "CURRENT-REDEEMER" ->
          BlasterCurrentRedeemerDataFieldEquals (idx, expected)
      | "CURRENT-CERTIFICATE" ->
          BlasterCurrentCertificateDataFieldEquals (idx, expected)
      | "CURRENT-PROPOSAL" ->
          BlasterCurrentProposalDataFieldEquals (idx, expected)
      | "CURRENT-STAKE-CRED" ->
          BlasterCurrentStakeCredentialDataFieldEquals (idx, expected)
      | "CURRENT-VOTER" ->
          BlasterCurrentVoterDataFieldEquals (idx, expected)
      | _ ->
          raise_semantic "PARSE-033" $startpos $endpos (Printf.sprintf
            "Expected CURRENT-DATUM, CURRENT-REDEEMER, CURRENT-CERTIFICATE, CURRENT-PROPOSAL, CURRENT-STAKE-CRED, or CURRENT-VOTER before DATA-FIELD, got %s"
            current)
    }
  | current = IDENTIFIER DATA_FIELD idx = INTEGER_LITERAL
    op = blaster_integer_comparison expected = blaster_int_expr
    {
      match String.uppercase_ascii current with
      | "CURRENT-DATUM" ->
          BlasterCurrentDatumDataFieldCompare (idx, op, expected)
      | "CURRENT-REDEEMER" ->
          BlasterCurrentRedeemerDataFieldCompare (idx, op, expected)
      | "CURRENT-CERTIFICATE" ->
          BlasterCurrentCertificateDataFieldCompare (idx, op, expected)
      | "CURRENT-PROPOSAL" ->
          BlasterCurrentProposalDataFieldCompare (idx, op, expected)
      | "CURRENT-STAKE-CRED" ->
          BlasterCurrentStakeCredentialDataFieldCompare (idx, op, expected)
      | "CURRENT-VOTER" ->
          BlasterCurrentVoterDataFieldCompare (idx, op, expected)
      | _ ->
          raise_semantic "PARSE-034" $startpos $endpos (Printf.sprintf
            "Expected CURRENT-DATUM, CURRENT-REDEEMER, CURRENT-CERTIFICATE, CURRENT-PROPOSAL, CURRENT-STAKE-CRED, or CURRENT-VOTER before DATA-FIELD, got %s"
            current)
    }
  | current = IDENTIFIER DATA_FIELD idx = INTEGER_LITERAL CONSTR_TAG IS expected = operand
    {
      match String.uppercase_ascii current with
      | "CURRENT-DATUM" ->
          BlasterCurrentDatumDataFieldConstrTagIs (idx, expected)
      | "CURRENT-REDEEMER" ->
          BlasterCurrentRedeemerDataFieldConstrTagIs (idx, expected)
      | "CURRENT-CERTIFICATE" ->
          BlasterCurrentCertificateDataFieldConstrTagIs (idx, expected)
      | "CURRENT-PROPOSAL" ->
          BlasterCurrentProposalDataFieldConstrTagIs (idx, expected)
      | "CURRENT-STAKE-CRED" ->
          BlasterCurrentStakeCredentialDataFieldConstrTagIs (idx, expected)
      | "CURRENT-VOTER" ->
          BlasterCurrentVoterDataFieldConstrTagIs (idx, expected)
      | _ ->
          raise_semantic "PARSE-035" $startpos $endpos (Printf.sprintf
            "Expected CURRENT-DATUM, CURRENT-REDEEMER, CURRENT-CERTIFICATE, CURRENT-PROPOSAL, CURRENT-STAKE-CRED, or CURRENT-VOTER before DATA-FIELD, got %s"
            current)
    }
  | current = IDENTIFIER action = IDENTIFIER CONSTR_TAG IS expected = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-PROPOSAL" current;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ACTION" action;
      BlasterCurrentProposalActionConstrTagIs expected
    }
  | current = IDENTIFIER action = IDENTIFIER DATA_FIELD idx = INTEGER_LITERAL EQUAL TO expected = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-PROPOSAL" current;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ACTION" action;
      BlasterCurrentProposalActionDataFieldEquals (idx, expected)
    }
  | current = IDENTIFIER action = IDENTIFIER DATA_FIELD idx = INTEGER_LITERAL
    op = blaster_integer_comparison expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-PROPOSAL" current;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ACTION" action;
      BlasterCurrentProposalActionDataFieldCompare (idx, op, expected)
    }
  | current = IDENTIFIER action = IDENTIFIER DATA_FIELD idx = INTEGER_LITERAL CONSTR_TAG IS expected = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-PROPOSAL" current;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ACTION" action;
      BlasterCurrentProposalActionDataFieldConstrTagIs (idx, expected)
    }
  | current = IDENTIFIER role = IDENTIFIER SCRIPT_HASH IS expected = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-VOTER" current;
      match String.uppercase_ascii role with
      | "COMMITTEE" -> BlasterCurrentVoterCommitteeScriptHashIs expected
      | "DREP" -> BlasterCurrentVoterDRepScriptHashIs expected
      | _ ->
          raise_semantic "PARSE-036" $startpos $endpos (Printf.sprintf
            "Expected COMMITTEE or DREP after CURRENT-VOTER, got %s"
            role)
    }
  | current = IDENTIFIER role = IDENTIFIER KEY_HASH IS expected = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-VOTER" current;
      match String.uppercase_ascii role with
      | "COMMITTEE" -> BlasterCurrentVoterCommitteeKeyHashIs expected
      | "DREP" -> BlasterCurrentVoterDRepKeyHashIs expected
      | "STAKE-POOL" -> BlasterCurrentVoterStakePoolKeyHashIs expected
      | _ ->
          raise_semantic "PARSE-037" $startpos $endpos (Printf.sprintf
            "Expected COMMITTEE, DREP, or STAKE-POOL after CURRENT-VOTER, got %s"
            role)
    }

blaster_field_operand:
  | id = IDENTIFIER { OpIdentifier id }
  | field = IDENTIFIER OF rest = qualified_chain {
      let quals =
        cbl84_note_qual_chain field $startpos(field) $endpos(field) rest
      in
      match quals with
      | [record] -> OpQualified (field, record)
      | _ -> OpQualifiedMulti (field, quals)
    }
  | fn = blaster_function_operand { fn }

blaster_function_operand:
  | FUNCTION fname = IDENTIFIER LPAREN args = separated_list(COMMA_DELIM, operand) RPAREN
    { OpFunctionCall (fname, args) }

(* Native integer expressions in theorem operand positions. `a + b` etc.
   desugar to the same OpFunctionCall the explicit FUNCTION ADD-INTEGER(a,b)
   spelling produces, so both syntaxes lower identically in blaster_gen and
   the FUNCTION forms remain valid. Layered expr/mul/atom gives the usual
   left-associative +,-  /  *,/  precedence without %left declarations (which
   are reserved for the runtime arithmetic_expr grammar). The atom base is a
   plain `operand`, so identifiers, literals, and FUNCTION calls all compose. *)
blaster_int_expr:
  | t = blaster_int_mul { t }
  | l = blaster_int_expr PLUS r = blaster_int_mul
    { OpFunctionCall ("ADD-INTEGER", [l; r]) }
  | l = blaster_int_expr MINUS r = blaster_int_mul
    { OpFunctionCall ("SUBTRACT-INTEGER", [l; r]) }

blaster_int_mul:
  | a = blaster_int_atom { a }
  | l = blaster_int_mul MULTIPLY r = blaster_int_atom
    { OpFunctionCall ("MULTIPLY-INTEGER", [l; r]) }
  | l = blaster_int_mul DIVIDE r = blaster_int_atom
    { OpFunctionCall ("DIVIDE-INTEGER", [l; r]) }

blaster_int_atom:
  | op = operand { op }
  (* `( expr )` grouping. This is now unambiguous: the only theorem
     positions that put a `blaster_int_expr` directly after a bare
     IDENTIFIER were the metric positions (TOTAL-QUANTITY / ASSET-COUNT),
     and those metrics are now real tokens (lexed inside theorem bodies,
     see blaster_mode), so `<metric> ( x )` can no longer be mistaken for
     the CABOL array-access operand `IDENTIFIER LPAREN index-list RPAREN`.
     Every other `blaster_int_expr` position is already introduced by a
     keyword/operator token (COUNT, IS, AFTER, BEFORE, a comparison op,
     AT LEAST, …), so the grouping LPAREN never follows a bare IDENTIFIER
     and the earlier reduce/reduce conflict is gone. *)
  | LPAREN e = blaster_int_expr RPAREN { e }

blaster_integer_comparison:
  | IS LESS THAN { LessThan }
  | IS LESS_THAN { LessThan }
  | IS LESS_THAN { LessThan }
  | LESS_THAN { LessThan }
  | IS GREATER THAN { GreaterThan }
  | IS GREATER_THAN { GreaterThan }
  | IS GREATER_THAN { GreaterThan }
  | GREATER_THAN { GreaterThan }
  | IS NOT LESS_THAN { NotLessThan }
  | IS NOT LESS THAN { NotLessThan }
  | GREATER_EQUAL { NotLessThan }

(* QR route landing: the COBOL word form of the glyph >= / <=
   operators (`IS GREATER THAN OR EQUAL TO`, 13+13 corpus rows). One
   production carrying the OR-tail as an option — as two sibling
   productions the short form's LALR item acquires OR in its merged
   lookahead (from condition-join contexts) and reduces before the
   long operator can shift, killing the word form. Same ADT readings
   as GREATER_EQUAL / LESS_EQUAL. *)
  | IS NOT GREATER_THAN { NotGreaterThan }
  | IS NOT GREATER THAN { NotGreaterThan }
  | LESS_EQUAL { NotGreaterThan }

(* QR route landing: the COBOL word form of the glyph >= / <=
   operators (`IS GREATER THAN OR EQUAL TO`, 13+13 corpus rows). One
   production carrying the OR-tail as an option — as two sibling
   productions the short form's LALR item acquires OR in its merged
   lookahead (from condition-join contexts) and reduces before the
   long operator can shift, killing the word form. Same ADT readings
   as GREATER_EQUAL / LESS_EQUAL. *)
or_equal_to:
  | OR EQUAL TO { true }
  | /* empty */ { false }

blaster_count_expr:
  | COUNT expected = blaster_int_expr
    { BlasterCountExactly expected }
  | COUNT AT LEAST expected = blaster_int_expr
    { BlasterCountAtLeast expected }

blaster_count_operand:
  | COUNT expected = operand
    { BlasterCountExactly expected }
  | COUNT AT LEAST expected = operand
    { BlasterCountAtLeast expected }

blaster_contains_tail:
  | expected = blaster_count_expr
    { `Inputs expected }
  | ASSET_COUNT expected = blaster_metric_count_expr
    { `MintAssetCount expected }
  | TOTAL_QUANTITY expected = blaster_int_expr
    { `MintTotalQuantity expected }

blaster_metric_count_expr:
  | expected = blaster_int_expr
    { BlasterCountExactly expected }
  | AT LEAST expected = blaster_int_expr
    { BlasterCountAtLeast expected }

valid_kw:
  | id = IDENTIFIER { expect_keyword ~startpos:$startpos ~endpos:$endpos "VALID" id }

ledger_kw:
  | id = IDENTIFIER { expect_keyword ~startpos:$startpos ~endpos:$endpos "LEDGER" id }

context_kw:
  | id = IDENTIFIER { expect_keyword ~startpos:$startpos ~endpos:$endpos "CONTEXT" id }

script_kw:
  | SCRIPT { () }

accepts_kw:
  | ACCEPTS { () }

then_kw:
  | THEN { () }

signed_kw:
  | id = IDENTIFIER { expect_keyword ~startpos:$startpos ~endpos:$endpos "SIGNED" id }

start_kw:
  | id = IDENTIFIER { expect_keyword ~startpos:$startpos ~endpos:$endpos "START" id }

end_kw:
  | END { () }

contain_kw:
  | CONTAINS { () }
  | CONTAINING { () }
  | id = IDENTIFIER { expect_keyword ~startpos:$startpos ~endpos:$endpos "CONTAIN" id }

/* PROCEDURE DIVISION */
procedure_division:
  (* QR route landing 2026-10-03: the locked USING form
     `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (LOCK:45, CBL-06)
     names the single context record the preamble binds. Additive:
     the bare form keeps its production. EP-CABOL M1: the name is
     kept on the AST; validation checks it is the LINKAGE 01
     record (PURP004). *)
  | PROCEDURE DIVISION USING record = IDENTIFIER DOT
    items = list(procedure_item)
    { cbl62_note_id_span record $startpos(record) $endpos(record);
      let paragraphs, entry_points =
        List.fold_right
          (fun item (ps, es) ->
             match item with
             | `Paragraph p -> (p :: ps, es)
             | `EntryPoint e -> (ps, e :: es))
          items ([], [])
      in
      mk_node { paragraphs; entry_points; procedure_using = Some record }
        $startpos $endpos }
  | PROCEDURE DIVISION DOT
    items = list(procedure_item)
    { let paragraphs, entry_points =
        List.fold_right
          (fun item (ps, es) ->
             match item with
             | `Paragraph p -> (p :: ps, es)
             | `EntryPoint e -> (ps, e :: es))
          items ([], [])
      in
      mk_node { paragraphs; entry_points; procedure_using = None }
        $startpos $endpos }

procedure_item:
  | p = paragraph { `Paragraph p }
  | e = entry_point { `EntryPoint e }

paragraph:
  | name = IDENTIFIER DOT
    sents = list(sentence)
    { mk_node { name; sentences = sents } $startpos $endpos }

entry_point:
  | ENTRY_POINT name = IDENTIFIER using_args = option(entry_point_using) DOT
    sents = list(sentence)
    { mk_node { entry_name = name;
                entry_using = opt_value using_args;
                entry_sentences = sents } $startpos $endpos }

entry_point_using:
  | USING args = nonempty_list(IDENTIFIER)
    { args }

sentence:
  | stmts = nonempty_list(statement) DOT
    { stmts }

statement:
  | s = if_statement { s }
  | s = evaluate_statement { s }
  | s = perform_statement { s }
  | s = for_each_statement { s }
  | s = move_statement { s }
  | s = add_statement { s }
  | s = subtract_statement { s }
  | s = compute_statement { s }
  | s = inspect_statement { s }
  | s = validate_statement { s }
  | s = assert_statement { s }
  | s = reject_statement { s }
  | s = goback_statement { s }
  | s = accept_statement { s }
  | s = display_statement { s }
  | s = string_statement { s }
  | s = unstring_statement { s }
  | s = set_statement { s }
  | s = search_statement { s }
  | s = call_statement { s }
  | s = exit_circuit_statement { s }
  | s = exit_perform_statement { s }
  | s = continue_statement { s }

if_statement:
  | IF cond = condition
    then_stmts = nonempty_list(statement)
    else_part = option(else_clause)
    END_IF
    { mk_node (IfStmt { condition = cond;
                        then_stmts = then_stmts;
                        else_stmts = else_part }) $startpos $endpos }

else_clause:
  | ELSE stmts = nonempty_list(statement)
    { stmts }
  (* #150 — CABOL ELSIF extension: chained ELSE-IF where the
     outer END-IF closes the whole ladder. ELSIF is one token
     so the parser unambiguously knows we're in chain mode
     (vs. the legacy `ELSE IF ... END-IF ... END-IF` nesting).
     `ELSIF cond ... [ELSIF ...] [ELSE ...] END-IF` desugars to
     the natural nested-IfStmt tree. *)
  | ELSIF cond = condition
    then_stmts = nonempty_list(statement)
    else_part = option(else_clause)
    { [ mk_node
          (IfStmt { condition = cond;
                    then_stmts = then_stmts;
                    else_stmts = else_part })
          $startpos $endpos ] }

evaluate_statement:
  | EVALUATE expr = evaluate_expr
    when_clauses = when_clause_list
    END_EVALUATE
    { let (clauses, other) = when_clauses in
      mk_node (EvaluateStmt { expr;
                              when_clauses = clauses;
                              when_other = other }) $startpos $endpos }
  | EVALUATE MATCHING scrutinee = IDENTIFIER
    arms_pair = when_constr_arm_list
    END_EVALUATE
    (* CBL-57 write_spans order: flattened non-"_" arm binds, arm order. *)
    { let ((arms, bloc), other) = arms_pair in
      let stmt = mk_node (EvaluateMatchingStmt { scrutinee; arms;
                                      when_other = other })
              $startpos $endpos in
      cbl57_record_write_span stmt (List.map snd bloc);
      (* CBL-62: the scrutinee is one Data value. *)
      cbl62_note_id_span scrutinee $startpos(scrutinee) $endpos(scrutinee);
      cbl62_note_qual_chain scrutinee [];
      stmt }
  (* QR route landing: the corpus spells a qualified scrutinee
     (`EVALUATE MATCHING HIGHEST-BIDDER OF AUCTION-DATUM`, 6 rows);
     flattens to the base name for the read, and the check classifies
     that bare name — the same binding the read uses. *)
  | EVALUATE MATCHING scrutinee = IDENTIFIER
      quals = nonempty_list(of_identifier)
    arms_pair = when_constr_arm_list
    END_EVALUATE
    (* CBL-57 write_spans order: flattened non-"_" arm binds, arm order. *)
    { let ((arms, bloc), other) = arms_pair in
      let stmt = mk_node (EvaluateMatchingStmt { scrutinee; arms;
                                      when_other = other })
              $startpos $endpos in
      cbl57_record_write_span stmt (List.map snd bloc);
      (* CBL-62: the scrutinee is one Data value. *)
      cbl62_note_id_span scrutinee $startpos(scrutinee) $endpos(scrutinee);
      cbl62_note_qual_chain scrutinee quals;
      stmt }

evaluate_expr:
  | id = IDENTIFIER
    { (* CBL-62: the EVALUATE subject is one value; its synthetic test
         node reuses this token object, so the refusal can point at the
         subject (the emitted term keeps borrowing the WHEN span). *)
      cbl62_note_id_span id $startpos(id) $endpos(id);
      id }
  | TRUE { "TRUE" }
  | FALSE { "FALSE" }

when_constr_arm:
  | WHEN CONSTR tag = INTEGER_LITERAL
    LPAREN binds = separated_list(COMMA_DELIM, constr_bind) RPAREN
    stmts = nonempty_list(statement)
    (* CBL-57: arm binds ride alongside (identifier, span) pairs;
       wildcards ("_") bind nothing and contribute no span. The
       statement production flattens these into write_spans. *)
    { ({ arm_tag = tag;
         arm_binds =
           List.map (function None -> "_" | Some (id, _) -> id) binds;
         arm_stmts = stmts },
       List.filter_map Fun.id binds) }

constr_bind:
  | id = IDENTIFIER
    { (* Lane 69 r10: the arm-binder occurrence carries identity. *)
      ignore (cbl84_note_occ id $startpos(id) $endpos(id));
      Some (id, mk_loc $startpos(id) $endpos(id)) }
  | UNDERSCORE { None }

when_constr_arm_list:
  | a = when_constr_arm rest = when_constr_arm_list
    { let ((arms, locs), other) = rest in
      let (arm, aloc) = a in ((arm :: arms, aloc @ locs), other) }
  | wo = when_other_clause
    { (([], []), Some wo) }
  | a = when_constr_arm
    { let (arm, aloc) = a in (([arm], aloc), None) }

when_clause:
  | WHEN v = value_or_condition stmts = nonempty_list(statement)
    { (v, stmts) }

when_other_clause:
  | WHEN OTHER stmts = nonempty_list(statement)
    { stmts }

when_clause_list:
  | wc = when_clause rest = when_clause_list
    { let (clauses, other) = rest in (wc :: clauses, other) }
  | wo = when_other_clause
    { ([], Some wo) }
  | wc = when_clause
    { ([wc], None) }

value_or_condition:
  | op = operand { mk_node (ValueCond op) $startpos $endpos }
  | low = operand THRU high = operand
    { mk_node (RangeCond (low, high)) $startpos $endpos }
  | cond = condition { mk_node (Condition cond) $startpos $endpos }

(* Lane 44 r7 (G1): WITH TEST BEFORE is the explicit default and
   parses to the unwrapped loop; WITH TEST AFTER wraps it so the
   body runs before the first test. Absent: BEFORE semantics. *)
with_test_opt:
  | (* empty *) { false }
  | WITH_KW TEST AFTER { true }
  | WITH_KW TEST BEFORE { false }

(* Lane 44 r7 (G1): the TIMES count is a literal or a WS numeric
   item only (single-token lookahead: no complex operand, so the
   PERFORM IDENTIFIER prefix stays LALR-decisive against the
   paragraph-PERFORM rule). Lane 44 r9 (review R5 B2): a signed
   literal counts too — after a paragraph name the lexer splits
   `-2` into MINUS plus INTEGER_LITERAL (value context), while the
   inline form sees one folded negative literal; both spell the
   same OpInteger. *)
times_count:
  | id = IDENTIFIER
    { let op = OpIdentifier id in
      cbl62_note_operand_span op $startpos $endpos;
      (* Lane 69 r21 (review r20 B2, c24): the TIMES count is a
         read position — it carries occurrence identity like every
         other identifier use, so the post-splice scope check sees
         it (a case-only count refuses CBL-84 naming the counter
         instead of dying as an unlocated free variable). *)
      ignore (cbl84_note_occ id $startpos(id) $endpos(id));
      mk_node op $startpos $endpos }
  | n = INTEGER_LITERAL { mk_node (OpInteger n) $startpos $endpos }
  | MINUS n = INTEGER_LITERAL { mk_node (OpInteger (- n)) $startpos $endpos }

perform_statement:
  | PERFORM from_para = IDENTIFIER THRU to_para = IDENTIFIER
    { cbl62_note_id_span from_para $startpos(from_para) $endpos(from_para);
      cbl62_note_id_span to_para $startpos(to_para) $endpos(to_para);
      mk_node (PerformStmt (PerformThru { from_para; to_para })) $startpos $endpos }
  | PERFORM para = IDENTIFIER
    { cbl62_note_id_span para $startpos(para) $endpos(para);
      mk_node (PerformStmt (PerformParagraph para)) $startpos $endpos }
  (* Lane 44 r7 (G1): `PERFORM para n TIMES` desugars to an inline
     TIMES loop over a paragraph-PERFORM body, reusing the inline
     lowering, the transitive paragraph write collection, and the
     marker substitution. *)
  | PERFORM para = IDENTIFIER count = times_count TIMES
    { let para_stmt = mk_node (PerformStmt (PerformParagraph para))
          $startpos(para) $endpos(para) in
      mk_node (PerformStmt (PerformTimes { count; body = [ para_stmt ] }))
        $startpos $endpos }
  | PERFORM test = with_test_opt VARYING var = IDENTIFIER
    FROM from_val = operand
    BY by_val = operand
    UNTIL until_cond = condition
    body = nonempty_list(statement)
    END_PERFORM
    (* CBL-57 write_spans order: [varying]. *)
    { let inner = PerformVarying { varying = var;
                                   from = mk_node from_val $startpos(from_val) $endpos(from_val);
                                   by = mk_node by_val $startpos(by_val) $endpos(by_val);
                                   until = until_cond;
                                   body } in
      let stmt = mk_node (PerformStmt (if test then PerformTestAfter inner else inner)) $startpos $endpos in
      cbl57_record_write_span stmt [mk_loc $startpos(var) $endpos(var)];
      (* Lane 69 r10: the counter binder occurrence carries identity. *)
      ignore (cbl84_note_occ var $startpos(var) $endpos(var));
      stmt }
  | PERFORM test = with_test_opt VARYING key_var = IDENTIFIER COMMA_DELIM val_var = IDENTIFIER
    IN map_name = IDENTIFIER
    body = nonempty_list(statement)
    END_PERFORM
    { (* WITH TEST BEFORE on a MAP loop is the default iteration and
         parses to the unwrapped form; WITH TEST AFTER has no UNTIL
         test to defer and is a located lowering refusal. *)
      (* CBL-84 (lane 69 r3): record the binder token spans so a
         case-variant use can name the binding itself. *)
      cbl62_note_id_span key_var $startpos(key_var) $endpos(key_var);
      cbl62_note_id_span val_var $startpos(val_var) $endpos(val_var);
      (* Lane 69 r10 (R9-B4): the MAP container token carries
         occurrence identity, so the case-mismatch refusal locates
         at the container token, not the statement start. *)
      ignore (cbl84_note_occ map_name $startpos(map_name) $endpos(map_name));
      let inner = PerformVaryingMap {
        key_var; value_var = val_var; map_name; body
      } in
      mk_node (PerformStmt (if test then PerformTestAfter inner else inner)) $startpos $endpos }
  | PERFORM test = with_test_opt UNTIL until_cond = condition
    body = nonempty_list(statement)
    END_PERFORM
    { let inner = PerformUntil { until = until_cond; body } in
      mk_node (PerformStmt (if test then PerformTestAfter inner else inner)) $startpos $endpos }
  (* Lane 44 r7 (G1): `PERFORM n TIMES ... END-PERFORM` — inline
     fixed-count loop. The count is evaluated once at loop entry;
     n <= 0 runs zero times. *)
  | PERFORM count = times_count TIMES
    body = nonempty_list(statement)
    END_PERFORM
    { mk_node (PerformStmt (PerformTimes { count; body })) $startpos $endpos }

(* FOR EACH alias for the PERFORM-VARYING-IN-MAP iteration form.
   The PERFORM idiom is documented as the COBOL-native preferred
   surface; this alias gives modern-syntax users an equivalent
   spelling. Both forms parse to the same PerformVaryingMap AST
   and share the transform_perform_varying_map lowering. *)
for_each_statement:
  | FOR EACH key_var = IDENTIFIER COMMA_DELIM val_var = IDENTIFIER
    IN map_name = IDENTIFIER
    body = nonempty_list(statement)
    END_FOR
    { (* CBL-84 (lane 69 r3): record the binder token spans, as above. *)
      cbl62_note_id_span key_var $startpos(key_var) $endpos(key_var);
      cbl62_note_id_span val_var $startpos(val_var) $endpos(val_var);
      (* Lane 69 r10 (R9-B4): the MAP container token carries
         occurrence identity, as above. *)
      ignore (cbl84_note_occ map_name $startpos(map_name) $endpos(map_name));
      mk_node (PerformStmt (PerformVaryingMap {
        key_var; value_var = val_var; map_name; body
      })) $startpos $endpos }

(* EXIT PERFORM: parsed as an early-loop-termination marker.
   Lane 44 lowers it to a transfer to the enclosing loop's exit
   join continuation, carrying the current kernel-state parameters —
   the loop completes at once and no later statement of the
   iteration runs (COBOL semantics). Outside any inline loop it is
   a located lowering refusal. *)
exit_perform_statement:
  | EXIT PERFORM { mk_node ExitPerformStmt $startpos $endpos }
  (* Lane 44 r7 (G1): EXIT PERFORM CYCLE skips the rest of the
     current iteration and continues with the next one (VARYING
     step, then the UNTIL test) via a continue join. *)
  | EXIT PERFORM CYCLE { mk_node ExitPerformCycleStmt $startpos $endpos }

(* CONTINUE: COBOL no-op. Lowers to VUnit. *)
continue_statement:
  | CONTINUE { mk_node ContinueStmt $startpos $endpos }

move_statement:
  | MOVE CORRESPONDING src = IDENTIFIER TO dest = IDENTIFIER disclosure = disclosure_suffix
    (* CBL-57 write_spans order: [dest record]. *)
    { let stmt = mk_node (MoveCorresponding (src, dest, disclosure)) $startpos $endpos in
      cbl57_record_write_span stmt [mk_loc $startpos(dest) $endpos(dest)];
      (* CBL-62: the source group is read as a whole; a table field
         under it refuses at the source group reference. *)
      cbl62_note_id_span src $startpos(src) $endpos(src);
      cbl62_note_id_span dest $startpos(dest) $endpos(dest);
      stmt }
  | MOVE src = operand TO dest = operand WITH_KW DISCLOSURE
    (* CBL-57 write_spans order: [dest]. *)
    { let stmt = mk_node (MoveDisclosureStmt (mk_node src $startpos(src) $endpos(src), dest))
              $startpos $endpos in
      cbl57_record_write_span stmt [mk_loc $startpos(dest) $endpos(dest)];
      stmt }
  | DISCLOSE src = operand TO dest = operand
    (* CBL-57 write_spans order: [dest]. *)
    { let stmt = mk_node (MoveDisclosureStmt (mk_node src $startpos(src) $endpos(src), dest))
              $startpos $endpos in
      cbl57_record_write_span stmt [mk_loc $startpos(dest) $endpos(dest)];
      stmt }
  | DISCLOSE _dest = operand FROM _src = operand
    { raise_semantic "CABOL-DISCLOSURE-DIRECTION" $startpos $endpos
        "DISCLOSE target FROM source is invalid. Use DISCLOSE source TO target or MOVE source TO target WITH DISCLOSURE." }
  | MOVE src = operand TO dest = operand
    (* CBL-57 write_spans order: [dest]. *)
    { let stmt = mk_node (MoveStmt (mk_node src $startpos(src) $endpos(src), dest))
              $startpos $endpos in
      cbl57_record_write_span stmt [mk_loc $startpos(dest) $endpos(dest)];
      stmt }

disclosure_suffix:
  | WITH_KW DISCLOSURE { true }
  | { false }

(* ADD/SUBTRACT/COMPUTE: two forms each.
   - Bare form: no error handlers, no END-xxx terminator.
   - Scoped form: at least one error handler, terminated by END-xxx.
     The size_error_handlers rule requires at least one of ON SIZE ERROR
     or NOT ON SIZE ERROR, eliminating the shift/reduce conflict on NOT:
     if NOT follows the operands, it unambiguously starts
     NOT ON SIZE ERROR. *)

(* Lane 86 r25 (ADDENDUM 14(1)): the optional trailing word after an
   ADD/SUBTRACT receiver, with positions for the located check
   (lane 86 r32: GIVING names itself as unsupported). *)
trailing_word_opt:
  | { false }
  | id = IDENTIFIER
    { check_trailing_word (Some (id, $startpos(id), $endpos(id))) }

add_statement:
  | ADD src = operand TO dest = operand rounded = trailing_word_opt disclosure = disclosure_suffix
    (* CBL-57 write_spans order: [dest]. *)
    { check_addsub_dest dest $startpos(dest) $endpos(dest) "an ADD";
      let stmt = mk_node (AddStmt { source = mk_node src $startpos(src) $endpos(src);
                          dest;
                          disclosure;
                          rounded;
                          on_size_error = None;
                          not_on_size_error = None }) $startpos $endpos in
      cbl57_record_write_span stmt [mk_loc $startpos(dest) $endpos(dest)];
      stmt }
  | ADD src = operand TO dest = operand rounded = trailing_word_opt disclosure = disclosure_suffix
    handlers = size_error_handlers
    END_ADD
    { check_addsub_dest dest $startpos(dest) $endpos(dest) "an ADD";
      let (ose, nose) = handlers in
      let stmt = mk_node (AddStmt { source = mk_node src $startpos(src) $endpos(src);
                          dest;
                          disclosure;
                          rounded;
                          on_size_error = ose;
                          not_on_size_error = nose }) $startpos $endpos in
      cbl57_record_write_span stmt [mk_loc $startpos(dest) $endpos(dest)];
      stmt }

subtract_statement:
  | SUBTRACT src = operand FROM dest = operand rounded = trailing_word_opt disclosure = disclosure_suffix
    (* CBL-57 write_spans order: [dest]. *)
    { check_addsub_dest dest $startpos(dest) $endpos(dest) "a SUBTRACT";
      let stmt = mk_node (SubtractStmt { source = mk_node src $startpos(src) $endpos(src);
                               dest;
                               disclosure;
                               rounded;
                               on_size_error = None;
                               not_on_size_error = None }) $startpos $endpos in
      cbl57_record_write_span stmt [mk_loc $startpos(dest) $endpos(dest)];
      stmt }
  | SUBTRACT src = operand FROM dest = operand rounded = trailing_word_opt disclosure = disclosure_suffix
    handlers = size_error_handlers
    END_SUBTRACT
    { check_addsub_dest dest $startpos(dest) $endpos(dest) "a SUBTRACT";
      let (ose, nose) = handlers in
      let stmt = mk_node (SubtractStmt { source = mk_node src $startpos(src) $endpos(src);
                               dest;
                               disclosure;
                               rounded;
                               on_size_error = ose;
                               not_on_size_error = nose }) $startpos $endpos in
      cbl57_record_write_span stmt [mk_loc $startpos(dest) $endpos(dest)];
      stmt }

(* CBL-57: an identifier paired with its source span, so list-bound
   write targets (COMPUTE extra_dests, UNSTRING targets) keep their
   operand locations for write_spans. *)
located_identifier:
  | id = IDENTIFIER
    { (* Lane 69 r10: the write-destination occurrence carries identity. *)
      ignore (cbl84_note_occ id $startpos(id) $endpos(id));
      (id, mk_loc $startpos(id) $endpos(id)) }

(* Lane 86 r25 (ADDENDUM 14(1)): COMPUTE receivers after the first,
   carrying source positions so a ROUNDED word can be claimed as the
   preceding receiver's phrase with a located diagnostic. Keeps the
   [located_identifier] occurrence note per identifier. *)
compute_extra_dests:
  | { [] }
  | ds = compute_extra_dests id = IDENTIFIER
    { (* The ROUNDED phrase word is not a reference: it carries no
         occurrence identity. *)
      if not (is_rounded_word id) then
        ignore (cbl84_note_occ id $startpos(id) $endpos(id));
      ds @ [ (id, $startpos(id), $endpos(id)) ] }

compute_statement:
  (* #152 — multi-target COMPUTE: `COMPUTE A B C = expr` binds
     the expression result into every target. The first target
     stays in [dest] for back-compat with downstream sites that
     only ever cared about one target; the rest go into
     [extra_dests] and the CPS lowering MOVE-shadows them.
     Lane 86 r25 (ADDENDUM 14(1)): a ROUNDED word after a receiver
     is that receiver's ROUNDED phrase, never a field. *)
  | COMPUTE dest = IDENTIFIER extra_dests = compute_extra_dests
    EQUAL expr = arithmetic_expression
    (* CBL-57 write_spans order: [dest; extra_dests...]. *)
    { let flagged =
        split_rounded_receivers
          ((dest, $startpos(dest), $endpos(dest)) :: extra_dests)
      in
      let dest, dest_rounded, _, _ = List.hd flagged in
      let extras = List.tl flagged in
      let spans =
        List.map (fun (_, _, sp, ep) -> mk_loc sp ep) flagged
      in
      let stmt =
        mk_node
          (ComputeStmt
             { dest;
               dest_rounded;
               extra_dests = List.map (fun (d, _, _, _) -> d) extras;
               extra_rounded = List.map (fun (_, r, _, _) -> r) extras;
               expr;
               on_size_error = None;
               not_on_size_error = None })
          $startpos $endpos
      in
      cbl57_record_write_span stmt spans;
      (* Lane 69 r10: the COMPUTE destination occurrence carries identity. *)
      ignore (cbl84_note_occ dest $startpos(dest) $endpos(dest));
      stmt }
  | COMPUTE dest = IDENTIFIER extra_dests = compute_extra_dests
    EQUAL expr = arithmetic_expression
    handlers = size_error_handlers
    END_COMPUTE
    { let flagged =
        split_rounded_receivers
          ((dest, $startpos(dest), $endpos(dest)) :: extra_dests)
      in
      let dest, dest_rounded, _, _ = List.hd flagged in
      let extras = List.tl flagged in
      let spans =
        List.map (fun (_, _, sp, ep) -> mk_loc sp ep) flagged
      in
      let (ose, nose) = handlers in
      let stmt =
        mk_node
          (ComputeStmt
             { dest;
               dest_rounded;
               extra_dests = List.map (fun (d, _, _, _) -> d) extras;
               extra_rounded = List.map (fun (_, r, _, _) -> r) extras;
               expr;
               on_size_error = ose;
               not_on_size_error = nose })
          $startpos $endpos
      in
      cbl57_record_write_span stmt spans;
      (* Lane 69 r10: the COMPUTE destination occurrence carries identity. *)
      ignore (cbl84_note_occ dest $startpos(dest) $endpos(dest));
      stmt }

(* Size error handlers: at least one of ON SIZE ERROR or NOT ON SIZE ERROR
   must be present. This avoids a shift/reduce conflict between the bare
   statement form and the scoped form when NOT is the lookahead token. *)
size_error_handlers:
  | ose = on_size_error_clause nose = option(not_on_size_error_clause)
    { (Some ose, nose) }
  | nose = not_on_size_error_clause
    { (None, Some nose) }

on_size_error_clause:
  | ON SIZE ERROR stmts = nonempty_list(statement)
    { stmts }

not_on_size_error_clause:
  | NOT ON SIZE ERROR stmts = nonempty_list(statement)
    { stmts }

inspect_statement:
  | INSPECT target = IDENTIFIER
    TALLYING counter = IDENTIFIER
    FOR what = inspect_for
    (* CBL-57 write_spans order: [target; tallying]. *)
    { let stmt = mk_node (InspectStmt { target; tallying = counter; for_what = what })
              $startpos $endpos in
      cbl57_record_write_span stmt
        [mk_loc $startpos(target) $endpos(target);
         mk_loc $startpos(counter) $endpos(counter)];
      (* Lane 69 r10: the INSPECT write occurrences carry identity. *)
      ignore (cbl84_note_occ target $startpos(target) $endpos(target));
      ignore (cbl84_note_occ counter $startpos(counter) $endpos(counter));
      stmt }
  | INSPECT target = IDENTIFIER
    REPLACING mode = inspect_replacing_mode
    search = operand BY replacement = operand
    (* CBL-57 write_spans order: [target]. *)
    { let stmt = mk_node (InspectReplacingStmt { target; replacing = mode;
                                       search; replacement })
              $startpos $endpos in
      cbl57_record_write_span stmt [mk_loc $startpos(target) $endpos(target)];
      (* Lane 69 r10: the INSPECT write occurrence carries identity. *)
      ignore (cbl84_note_occ target $startpos(target) $endpos(target));
      stmt }

inspect_for:
  | id = IDENTIFIER
    { (* CBL-62: the FOR item holds one value. *)
      cbl62_note_id_span id $startpos(id) $endpos(id);
      InspectIdentifier id }
  | ANY ASSET OF id = IDENTIFIER
    { cbl62_note_id_span id $startpos(id) $endpos(id);
      InspectAnyAsset id }
  | ALL id = IDENTIFIER
    { cbl62_note_id_span id $startpos(id) $endpos(id);
      InspectAll id }

inspect_replacing_mode:
  | ALL { ReplacingAll }
  | FIRST { ReplacingFirst }
  | LEADING { ReplacingLeading }

validate_statement:
  | VALIDATE SIGNATURE OF id = IDENTIFIER
    { cbl62_note_id_span id $startpos(id) $endpos(id);
      mk_node (ValidateStmt (ValidateSignature id)) $startpos $endpos }
  | VALIDATE SIGNATURES OF signers = identifier_csv
      flags = option(signature_where_clause)
      AT LEAST threshold = operand
    {
      mk_node (ValidateStmt (ValidateSignatureThreshold {
        threshold_signers = signers;
        threshold_present_flags = flags;
        threshold_at_least = threshold;
      })) $startpos $endpos
    }
  | VALIDATE TIME_RANGE IS AFTER id = IDENTIFIER
    { cbl62_note_id_span id $startpos(id) $endpos(id);
      mk_node (ValidateStmt (ValidateTimeAfter id)) $startpos $endpos }
  | VALIDATE TIME_RANGE IS BEFORE id = IDENTIFIER
    { cbl62_note_id_span id $startpos(id) $endpos(id);
      mk_node (ValidateStmt (ValidateTimeBefore id)) $startpos $endpos }
  | VALIDATE TIME_RANGE IS AT OR BEFORE bound = operand
    {
      (* Desugar to the inclusive [validate-time-at-or-before] fence. The
         validity range's effective inclusive upper endpoint must be
         <= the bound; a non-finite (NegInf / PosInf) upper bound makes
         the fence FALSE — fail-closed, never a wall clock, never a
         sentinel integer. The strict mirror [IS BEFORE] keeps its
         existing ValidateTimeBefore lowering unchanged. *)
      mk_node
        (CallStmt { call_target = CallLiteral "validate-time-at-or-before";
                    using_params = [ bound ];
                    returning = None })
        $startpos $endpos }
  | VALIDATE validity_range = IDENTIFIER end_kw IS AFTER id = IDENTIFIER
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "VALIDITY-RANGE" validity_range;
      cbl62_note_id_span id $startpos(id) $endpos(id);
      mk_node (ValidateStmt (ValidateRangeEndAfter id)) $startpos $endpos
    }
  (* QR route landing 2026-10-03 — the locked qualified forms
     (LOCK:48-51, CBL-12/17/18; 63+7 corpus spellings):
       VALIDATE SIGNATURE OF <signer> [OF <record>]*
           [USING TX-INFO OF SCRIPT-CONTEXT]
       VALIDATE TIME-RANGE [OF TX-INFO [OF SCRIPT-CONTEXT]]
           IS [AT OR] AFTER <operand>
     The USING/OF-subject tails name the one implicit script context —
     the same txinfo the V3 preamble binds — so the locked spellings
     lower exactly as their canonical pre-lock counterparts (the flat
     [ValidateSignature]/[ValidateTimeAfter] whose field lookup is
     hierarchical by name; FC01 is the precedent). The inclusive
     fence `IS AT OR AFTER` (CBL-27's opshin-contains reading,
     endpoint >= bound) has no [validate_type] constructor — the ADT
     is outside this lane's ACL — so it desugars into the
     [validate-time-at-or-after] CALL registry primitive, the exact
     pattern the T-C lane used for its inclusive upper-bound mirror.
     The qualified lower fence `IS AT OR AFTER` never loses its
     inclusivity: the strict desugar target [ValidateTimeAfter] is
     reserved for the `IS AFTER` spellings. *)
  | VALIDATE SIGNATURE OF base = IDENTIFIER
      quals = nonempty_list(signature_qualifier)
      option(signature_using_context_clause)
    { cbl62_note_id_span base $startpos(base) $endpos(base);
      cbl62_note_qual_chain base quals;
      mk_node (ValidateStmt (ValidateSignature base)) $startpos $endpos }
  | VALIDATE SIGNATURE OF base = IDENTIFIER
      signature_using_context_clause
    { cbl62_note_id_span base $startpos(base) $endpos(base);
      cbl62_note_qual_chain base [];
      mk_node (ValidateStmt (ValidateSignature base)) $startpos $endpos }
  | VALIDATE TIME_RANGE subject = time_range_subject_clause
      IS AFTER bound = operand
    { qr_expect_subject subject $startpos(subject) $endpos(subject);
      mk_node (qr_validate_time_after_desugar bound $startpos $endpos)
        $startpos $endpos }
  | VALIDATE TIME_RANGE IS AFTER field = IDENTIFIER
      quals = nonempty_list(of_identifier)
    { cbl62_note_id_span field $startpos(field) $endpos(field);
      cbl62_note_qual_chain field quals;
      mk_node (ValidateStmt (ValidateTimeAfter field)) $startpos $endpos }
  (* the strict upper fence mirrors the strict lower one (CBL-52:
     `IS BEFORE` reads the effective inclusive upper endpoint < bound,
     the vodka valid_before strictness) — same operand/qualifier
     extensions as IS AFTER *)
  | VALIDATE TIME_RANGE subject = time_range_subject_clause
      IS BEFORE bound = operand
    { qr_expect_subject subject $startpos(subject) $endpos(subject);
      mk_node (qr_validate_time_before_desugar bound $startpos $endpos)
        $startpos $endpos }
  | VALIDATE TIME_RANGE IS BEFORE field = IDENTIFIER
      quals = nonempty_list(of_identifier)
    { cbl62_note_id_span field $startpos(field) $endpos(field);
      cbl62_note_qual_chain field quals;
      mk_node (ValidateStmt (ValidateTimeBefore field)) $startpos $endpos }
  | VALIDATE TIME_RANGE subject = time_range_subject_clause
      IS AT OR AFTER bound = operand
    { qr_expect_subject subject $startpos(subject) $endpos(subject);
      mk_node
        (CallStmt { call_target = CallLiteral "validate-time-at-or-after";
                    using_params = [ bound ];
                    returning = None })
        $startpos $endpos }
  | VALIDATE TIME_RANGE IS AT OR AFTER bound = operand
    { mk_node
        (CallStmt { call_target = CallLiteral "validate-time-at-or-after";
                    using_params = [ bound ];
                    returning = None })
        $startpos $endpos }

signature_using_context_clause:
  | USING t = IDENTIFIER OF c = IDENTIFIER
    { expect_keyword ~startpos:$startpos(t) ~endpos:$endpos(t) "TX-INFO" t;
      expect_keyword ~startpos:$startpos(c) ~endpos:$endpos(c) "SCRIPT-CONTEXT" c }

signature_qualifier:
  | OF qual = IDENTIFIER { qual }

of_identifier:
  | OF qual = IDENTIFIER
    { (* Lane 69 r10: the qualifier read occurrence carries identity. *)
      ignore (cbl84_note_occ qual $startpos(qual) $endpos(qual));
      qual }

time_range_subject_clause:
  | OF t = IDENTIFIER OF c = IDENTIFIER
    { (t, c) }
  | OF t = IDENTIFIER
    { expect_keyword ~startpos:$startpos(t) ~endpos:$endpos(t) "TX-INFO" t;
      (t, "SCRIPT-CONTEXT") }

signature_where_clause:
  | WHERE flags = identifier_csv { flags }

identifier_csv:
  | ids = separated_nonempty_list(COMMA_DELIM, csv_identifier) { ids }

(* CBL-62: every comma-separated read identifier records its token
   span (used by the VALIDATE SIGNATURES signers and WHERE
   present-flags, both element reads). *)
csv_identifier:
  | id = IDENTIFIER
    { cbl62_note_id_span id $startpos(id) $endpos(id);
      id }

assert_statement:
  | ASSERT atype = assert_clause reason = option(because_clause)
    {
      let atype = match reason with
        | Some msg -> AssertWithReason (atype, msg)
        | None -> atype
      in
      mk_node (AssertStmt atype) $startpos $endpos
    }

(* CBL-62: every bare-identifier ASSERT read position records its
   token span (all are lifted as one Data value by the lowering). *)
assert_clause:
  | CONTINUING OUTPUT n = INTEGER_LITERAL AT SCRIPT_HASH id = IDENTIFIER
      clauses = list(continuing_assert_clause)
    { cbl62_note_id_span id $startpos(id) $endpos(id);
      AssertContinuingOutput (n, id, clauses) }
  | OUTPUT n = INTEGER_LITERAL HAS_VALUE id = IDENTIFIER
    { cbl62_note_id_span id $startpos(id) $endpos(id);
      AssertOutputHasValue (n, id) }
  | OUTPUT n = INTEGER_LITERAL HAS_DATUM id = IDENTIFIER
    { cbl62_note_id_span id $startpos(id) $endpos(id);
      AssertOutputHasDatum (n, id) }
  | OUTPUT n = INTEGER_LITERAL HAS_DATUM FROM source = IDENTIFIER
      replacements = option(datum_replacement_clause)
    { cbl62_note_id_span source $startpos(source) $endpos(source);
      AssertOutputDatumFrom (n, source, opt_value replacements) }
  | OUTPUT n = INTEGER_LITERAL MATCHES id = IDENTIFIER
    { cbl62_note_id_span id $startpos(id) $endpos(id);
      AssertOutputMatches (n, id) }
  | OUTPUT n = INTEGER_LITERAL AT SCRIPT_HASH id = IDENTIFIER
    { cbl62_note_id_span id $startpos(id) $endpos(id);
      AssertOutputAtScriptHash (n, id) }
  | MINTED_VALUE IS id = IDENTIFIER
    { cbl62_note_id_span id $startpos(id) $endpos(id);
      AssertMintedValue id }
  | TX_INPUT AT SCRIPT_HASH id = IDENTIFIER
    { cbl62_note_id_span id $startpos(id) $endpos(id);
      AssertTxInputAtScriptHash id }

continuing_assert_clause:
  | COUNT expected = blaster_int_expr
    { ContinuingCount expected }
  | HAS_DATUM FROM source = IDENTIFIER
      replacements = option(datum_replacement_clause)
    { ContinuingDatumFrom (source, opt_value replacements) }
  | HAS_VALUE policy = operand name = operand IS expected = operand
    { ContinuingValue (policy, name, expected) }

datum_replacement_clause:
  | REPLACING replacements = nonempty_list(datum_replacement)
    { replacements }

datum_replacement:
  | field = IDENTIFIER BY value = operand
    { { replace_field = field; replace_value = value } }
  | field = IDENTIFIER
    { { replace_field = field; replace_value = OpIdentifier field } }

reject_statement:
  | REJECT reason = option(because_clause)
    { mk_node (RejectStmt reason) $startpos $endpos }
  | REJECT_TRANSACTION reason = option(because_clause) code = reject_code_clause
    { mk_node (RejectTransactionStmt { reject_reason = reason; reject_code = code })
              $startpos $endpos }

reject_code_clause:
  | CODE code = STRING_LITERAL { code }

goback_statement:
  | GOBACK RETURNING value = operand
    { mk_node (GobackStmt (Some value)) $startpos $endpos }
  | GOBACK
    { mk_node (GobackStmt None) $startpos $endpos }

accept_statement:
  | ACCEPT
    { mk_node AcceptStmt $startpos $endpos }

exit_circuit_statement:
  | EXIT_CIRCUIT
    { mk_node ExitCircuitStmt $startpos $endpos }

display_statement:
  | DISPLAY value = operand
    { mk_node (DisplayStmt value) $startpos $endpos }

string_statement:
  | STRING
    sources = nonempty_list(string_source)
    INTO target = IDENTIFIER
    pointer = option(string_pointer_clause)
    END_STRING
    (* CBL-57 write_spans order: [target; pointer?]. *)
    { let stmt = mk_node (StringStmt { sources; target;
        string_pointer = Option.map fst pointer }) $startpos $endpos in
      cbl57_record_write_span stmt
        (mk_loc $startpos(target) $endpos(target)
         :: (match pointer with None -> [] | Some (_, ploc) -> [ploc]));
      (* Lane 69 r10: the STRING destination occurrence carries identity. *)
      ignore (cbl84_note_occ target $startpos(target) $endpos(target));
      stmt }

string_pointer_clause:
  | WITH_KW POINTER pointer = IDENTIFIER
    { (* Lane 69 r10: the pointer write occurrence carries identity. *)
      ignore (cbl84_note_occ pointer $startpos(pointer) $endpos(pointer));
      (pointer, mk_loc $startpos(pointer) $endpos(pointer)) }
  | POINTER pointer = IDENTIFIER
    { (* Lane 69 r10: the pointer write occurrence carries identity. *)
      ignore (cbl84_note_occ pointer $startpos(pointer) $endpos(pointer));
      (pointer, mk_loc $startpos(pointer) $endpos(pointer)) }

string_source:
  | op = operand DELIMITED BY delimiter = operand
    { (op, Some (DelimitedBy delimiter)) }
  | op = operand DELIMITED BY SIZE
    { (op, Some DelimitedSize) }
  | op = operand
    { (op, None) }

unstring_statement:
  | UNSTRING source = operand
    DELIMITED BY delimiters = separated_nonempty_list(OR, operand)
    INTO targets = nonempty_list(located_identifier)
    opts = unstring_options
    END_UNSTRING
    (* CBL-57 write_spans order: [targets...; pointer?; tallying?]. *)
    { let (unstring_pointer, tallying) = opts in
      let stmt = mk_node (UnstringStmt { source; delimiters;
        targets = List.map fst targets;
        unstring_pointer = Option.map fst unstring_pointer;
        tallying = Option.map fst tallying }) $startpos $endpos in
      cbl57_record_write_span stmt
        (List.map snd targets
         @ (match unstring_pointer with None -> [] | Some (_, ploc) -> [ploc])
         @ (match tallying with None -> [] | Some (_, tloc) -> [tloc]));
      stmt }

unstring_options:
  | opts = list(unstring_option)
    { List.fold_left
        (fun (pointer, tallying) opt ->
          match opt with
          | `Pointer p -> (Some p, tallying)
          | `Tallying t -> (pointer, Some t))
        (None, None) opts }

unstring_option:
  | pointer = string_pointer_clause { `Pointer pointer }
  | TALLYING counter = IDENTIFIER
    { (* Lane 69 r10: the tallying write occurrence carries identity. *)
      ignore (cbl84_note_occ counter $startpos(counter) $endpos(counter));
      `Tallying (counter, mk_loc $startpos(counter) $endpos(counter)) }
  | TALLYING IN counter = IDENTIFIER
    { (* Lane 69 r10: the tallying write occurrence carries identity. *)
      ignore (cbl84_note_occ counter $startpos(counter) $endpos(counter));
      `Tallying (counter, mk_loc $startpos(counter) $endpos(counter)) }

set_statement:
  | SET id = IDENTIFIER TO value = operand
    (* CBL-57 write_spans order: [id]. *)
    { let stmt = mk_node (SetStmt (SetIndex (id, value))) $startpos $endpos in
      cbl57_record_write_span stmt [mk_loc $startpos(id) $endpos(id)];
      (* Lane 69 r10: the SET write occurrence carries identity. *)
      ignore (cbl84_note_occ id $startpos(id) $endpos(id));
      stmt }
  | SET id = IDENTIFIER TO TRUE
    (* CBL-57 write_spans order: [id]. *)
    { let stmt = mk_node (SetStmt (SetCondition (id, true))) $startpos $endpos in
      cbl57_record_write_span stmt [mk_loc $startpos(id) $endpos(id)];
      (* Lane 69 r10: the SET write occurrence carries identity. *)
      ignore (cbl84_note_occ id $startpos(id) $endpos(id));
      stmt }
  | SET id = IDENTIFIER TO FALSE
    (* CBL-57 write_spans order: [id]. *)
    { let stmt = mk_node (SetStmt (SetCondition (id, false))) $startpos $endpos in
      cbl57_record_write_span stmt [mk_loc $startpos(id) $endpos(id)];
      (* Lane 69 r10: the SET write occurrence carries identity. *)
      ignore (cbl84_note_occ id $startpos(id) $endpos(id));
      stmt }

search_statement:
  | SEARCH table = IDENTIFIER
    varying = search_varying_opt
    at_end = search_at_end
    when_clauses = nonempty_list(search_when)
    END_SEARCH
    { (* Lane 69 r10 (R9-B4): the SEARCH table token carries
         occurrence identity, so the case-mismatch refusal locates
         at the table token, not the statement start. *)
      ignore (cbl84_note_occ table $startpos(table) $endpos(table));
      let stmt = mk_node (SearchStmt (SearchBasic {
        table_name = table;
        varying = Option.map fst varying;
        at_end = at_end;
        when_clauses = when_clauses
      })) $startpos $endpos in
      (* CBL-57 write_spans order: [varying]. *)
      (match varying with
       | Some (_, lloc) -> cbl57_record_write_span stmt [lloc]
       | None -> ());
      stmt }
  | SEARCH ALL table = IDENTIFIER
    at_end = search_at_end
    when_clause = search_when
    END_SEARCH
    { (* Lane 69 r10 (R9-B4): the SEARCH ALL table token carries
         occurrence identity, as above. *)
      ignore (cbl84_note_occ table $startpos(table) $endpos(table));
      mk_node (SearchStmt (SearchAll {
        table_name = table;
        at_end = at_end;
        when_clause = when_clause
      })) $startpos $endpos }

search_varying_opt:
  | (* empty *) { None }
  | VARYING id = IDENTIFIER
    { (* Lane 69 r10: the stepped-name binder occurrence carries identity. *)
      ignore (cbl84_note_occ id $startpos(id) $endpos(id));
      Some (id, mk_loc $startpos(id) $endpos(id)) }

search_at_end:
  | { [] } (* AT END is optional *)
  | AT END stmts = nonempty_list(statement) { stmts }

search_when:
  | WHEN cond = condition stmts = nonempty_list(statement)
    { (cond, stmts) }

call_statement:
  | CALL target = call_target
    params = option(call_using_clause)
    ret = option(call_returning_clause)
    (* CBL-57 write_spans order: [returning?]. *)
    { let using_params = Option.value params ~default:[] in
      let returning = Option.map fst ret in
      let stmt = mk_node (CallStmt { call_target = target; using_params; returning }) $startpos $endpos in
      cbl57_record_write_span stmt
        (match ret with None -> [] | Some (_, rloc) -> [rloc]);
      stmt }

call_target:
  | lit = STRING_LITERAL { CallLiteral lit }
  | id = IDENTIFIER
    { (* CBL-62: a dynamic CALL target is one bytestring value. *)
      cbl62_note_id_span id $startpos(id) $endpos(id);
      CallIdentifier id }

call_using_clause:
  | USING params = nonempty_list(operand) { params }

call_returning_clause:
  | RETURNING id = IDENTIFIER
    { (* Lane 69 r10: the RETURNING write occurrence carries identity. *)
      ignore (cbl84_note_occ id $startpos(id) $endpos(id));
      (id, mk_loc $startpos(id) $endpos(id)) }

because_clause:
  | BECAUSE lit = STRING_LITERAL { lit }

/* Conditions */
condition:
  | c = condition_term { c }
  | c1 = condition AND c2 = condition
    { mk_node (CondAnd (c1, c2)) $startpos $endpos }
  | c1 = condition OR c2 = condition
    { mk_node (CondOr (c1, c2)) $startpos $endpos }

condition_term:
  | left = arithmetic_expression op = comparison_op right = arithmetic_expression
    { mk_node (CondCompare (left, op, right)) $startpos $endpos }
  | id1 = IDENTIFIER CONTAINS op = operand
    { mk_node (CondContainsOp (id1, op)) $startpos $endpos }
  | op = operand IN arr = IDENTIFIER
    { mk_node (CondIn (op, arr)) $startpos $endpos }
  | NOT c = condition_term
    { mk_node (CondNot c) $startpos $endpos }
  | TRUE
    { mk_node CondTrue $startpos $endpos }
  | FALSE
    { mk_node CondFalse $startpos $endpos }
  | LPAREN c = condition RPAREN
    { c }
  | id = IDENTIFIER
    { (* Level 88 condition name used as a boolean condition.
         Note: this and the FUNCTION-call branch below together
         create ~150 benign reduce/reduce conflicts with
         operand -> IDENTIFIER / operand -> FUNCTION ... . Menhir's
         default resolution (prefer EARLIER production in this file)
         correctly picks condition_term whenever the lookahead is a
         statement-terminator (REJECT, ACCEPT, END_IF, AND, OR,
         RPAREN of an outer condition, …) and picks operand /
         arithmetic_expression whenever the lookahead is a
         comparison_op (IS, EQUAL, LESS_THAN, …) — keeping both
         the bare-condition form and the legacy
         "IS EQUAL TO TRUE/FALSE" form parsing correctly. The
         choice IS load-bearing: if a future grammar change moves
         operand / arithmetic_expression rules ABOVE these
         condition_term branches in the file, bare conditions
         like `IF FOO REJECT` or `IF FUNCTION VERIFY-…(...) REJECT`
         silently start failing to parse. The condbool_surface_test
         regression contract guards against that drift. *)
      (* CBL-62: an 88-level condition read is one element value. *)
      cbl62_note_id_span id $startpos(id) $endpos(id);
      mk_node (CondIdentifier (id, "")) $startpos $endpos }
  | FUNCTION fname = IDENTIFIER LPAREN args = separated_list(COMMA_DELIM, operand) RPAREN
    { (* #123 — bare FUNCTION-call as condition. Syntactic sugar
         for `FUNCTION fname(args) IS EQUAL TO TRUE`, lowered as
         CondCompare(fn, Equal, OpBool true). The transform_condition
         short-circuit then strips the wrapper and uses [fn]'s Bool
         result directly. Lets sig-verify-style builtins be written
         as `IF FUNCTION VERIFY-…(...) REJECT END-IF` instead of the
         older `IS EQUAL TO TRUE/FALSE` wart. NOT FUNCTION ... is
         picked up by the existing `NOT condition_term` branch. *)
      let fn_op = OpFunctionCall (fname, args) in
      let fn_ae = mk_node (AEOperand fn_op) $startpos $endpos in
      let true_ae = mk_node (AEOperand (OpBool true)) $startpos $endpos in
      mk_node (CondCompare (fn_ae, Equal, true_ae)) $startpos $endpos }
  (* QR route landing 2026-10-03: the locked omission condition
     `IF VESTING-DATUM IS NOT OMITTED` / `IS OMITTED` (LOCK:47,
     CBL-09's OPTIONAL pairing; ~140 corpus spellings). The left side
     deliberately parses as [arithmetic_expression] — the same prefix
     the comparison branch shifts — so this branch only forks the
     automaton at the OMITTED identifier (shift/shift with the
     comparison productions, never the shift-vs-reduce-on-IS conflict
     a bare-IDENTIFIER left side would create and default resolution
     would settle the wrong way, breaking `X IS EQUAL TO Y`).
     The condition ADT has no omission constructor (src/common is
     outside this lane's ACL), so the spelling desugars into the
     88-level condition-name shape CondIdentifier ("OMITTED",
     <record>) — the exact shape that fails closed at compile time
     with UndefinedCondition when the condition-name is not declared.
     That is the honest posture while the locked-surface lowering
     lane is pending: the program parses (this lane's route landing),
     and compiling it refuses at the IF rather than silently
     evaluating the omission test. *)
  | left = arithmetic_expression IS o = IDENTIFIER
    { expect_keyword ~startpos:$startpos(o) ~endpos:$endpos(o) "OMITTED" o;
      let id = qr_operand_name left $startpos(left) $endpos(left) in
      mk_node (CondIdentifier ("OMITTED", id)) $startpos $endpos }
  | left = arithmetic_expression IS NOT o = IDENTIFIER
    { expect_keyword ~startpos:$startpos(o) ~endpos:$endpos(o) "OMITTED" o;
      let id = qr_operand_name left $startpos(left) $endpos(left) in
      let inner =
        mk_node (CondIdentifier ("OMITTED", id)) $startpos $endpos in
      mk_node (CondNot inner) $startpos $endpos }

comparison_op:
  | IS EQUAL TO { Equal }
  | IS NOT EQUAL TO { NotEqual }
  | IS NOT EQUAL { NotEqual }
  | NOT EQUAL TO { NotEqual }
  | NOT EQUAL { NotEqual }
  | EQUAL { Equal }
  (* QR route landing: the IS-prefixed strict comparisons carry the
     word form of the glyph operator as an OR-tail option
     (`IS GREATER THAN OR EQUAL TO`, 13+13 corpus rows). ONE production
     with the tail as an option — as sibling productions the short
     form's LALR item acquires OR in its merged lookahead (from
     condition-join contexts) and reduces before the long operator can
     shift. Same ADT readings as GREATER_EQUAL / LESS_EQUAL. *)
  | IS LESS THAN oet = or_equal_to
    { if oet then NotGreaterThan else LessThan }
  | IS LESS_THAN { LessThan }
  | IS NOT LESS_THAN { NotLessThan }
  | IS NOT LESS THAN { NotLessThan }
  | LESS_THAN { LessThan }
  | LESS_EQUAL { NotGreaterThan }  /* <= is equivalent to NOT GREATER THAN */
  | IS GREATER THAN oet = or_equal_to
    { if oet then NotLessThan else GreaterThan }
  | IS GREATER_THAN { GreaterThan }
  | IS NOT GREATER_THAN { NotGreaterThan }
  | IS NOT GREATER THAN { NotGreaterThan }
  | GREATER_THAN { GreaterThan }
  | GREATER_EQUAL { NotLessThan }  /* >= is equivalent to NOT LESS THAN */

/* Arithmetic expressions */
arithmetic_expression:
  | op = operand
    { mk_node (AEOperand op) $startpos $endpos }
  | LENGTH OF id = IDENTIFIER
    { cbl62_note_id_span id $startpos(id) $endpos(id);
      mk_node (AELengthOf id) $startpos $endpos }
  | LENGTH_OF id = IDENTIFIER
    { cbl62_note_id_span id $startpos(id) $endpos(id);
      mk_node (AELengthOf id) $startpos $endpos }
  | left = arithmetic_expression PLUS right = arithmetic_expression
    { mk_node (AEBinary (left, Add, right)) $startpos $endpos }
  | left = arithmetic_expression MINUS right = arithmetic_expression
    { mk_node (AEBinary (left, Subtract, right)) $startpos $endpos }
  | left = arithmetic_expression MULTIPLY right = arithmetic_expression
    { mk_node (AEBinary (left, Multiply, right)) $startpos $endpos }
  | left = arithmetic_expression DIVIDE right = arithmetic_expression
    { mk_node (AEBinary (left, Divide, right)) $startpos $endpos }
  (* M-C: COBOL word-form integer modulo. Same multiplicative tier as
     * and /; desugars to the canonical FUNCTION MOD-INTEGER tree via
     [mc_desugar_mod], which also rejects literal-zero divisors
     (PARSE-040) and compound operands (PARSE-039) at parse time. *)
  | left = arithmetic_expression _m = MOD right = arithmetic_expression
    { mc_desugar_mod left right $startpos(_m) $endpos(_m) $startpos $endpos }
  | LPAREN expr = arithmetic_expression RPAREN
    { expr }

/* Operands */
operand:
  | id = IDENTIFIER
    { let op = OpIdentifier id in
      cbl62_note_operand_span op $startpos $endpos;
      ignore (cbl84_note_occ id $startpos $endpos);
      op }
  | field = IDENTIFIER OF rest = qualified_chain {
      let quals =
        cbl84_note_qual_chain field $startpos(field) $endpos(field) rest
      in
      let op =
        match quals with
        | [record] -> OpQualified (field, record)
        | _ -> OpQualifiedMulti (field, quals)
      in
      cbl62_note_operand_span op $startpos $endpos;
      op
    }
  | arr = IDENTIFIER LPAREN indices = separated_nonempty_list(COMMA_DELIM, operand) RPAREN
    { let op = OpArrayAccess (arr, indices) in
      cbl62_note_operand_span op $startpos $endpos;
      ignore (cbl84_note_occ arr $startpos(arr) $endpos(arr));
      op }
  | field = IDENTIFIER OF record = IDENTIFIER LPAREN indices = separated_nonempty_list(COMMA_DELIM, operand) RPAREN
    { let op = OpQualifiedArray (field, record, indices) in
      cbl62_note_operand_span op $startpos $endpos;
      ignore (cbl84_note_occ field $startpos(field) $endpos(field));
      ignore (cbl84_note_occ record $startpos(record) $endpos(record));
      op }
  | FUNCTION fname = IDENTIFIER LPAREN args = separated_list(COMMA_DELIM, operand) RPAREN
    { let op = OpFunctionCall (fname, args) in
      cbl58_note_call_span op $startpos $endpos;
      cbl62_note_operand_span op $startpos $endpos;
      ignore (cbl84_note_occ fname $startpos(fname) $endpos(fname));
      op }
  | lit = STRING_LITERAL { OpLiteral lit }
  | n = INTEGER_LITERAL { OpInteger n }
  (* Lane 86 r29 (ADDENDUM 17(1)): decimal literals align on the
     decimal point; the (scaled value, scale) pair travels in the
     operand. A leading MINUS is already folded by the lexer (or
     arrives as a separate MINUS, negated below). *)
  | d = DECIMAL_LITERAL { let v, s = d in OpDecimal (v, s) }
  | MINUS d = DECIMAL_LITERAL
    { let v, s = d in OpDecimal (-v, s) }
  (* TRUE / FALSE in operand position — needed so CALL can pass Bool
     flags to UPLC builtins (integer-to-bytestring's endianness etc.). *)
  | TRUE  { OpBool true }
  | FALSE { OpBool false }
  (* Level tokens that the lexer may emit for integers in the first 20 columns.
     In PROCEDURE DIVISION, these are just integer literals. *)
  | LEVEL01 { OpInteger 1 }
  | LEVEL05 { OpInteger 5 }
  | LEVEL10 { OpInteger 10 }
  | LEVEL15 { OpInteger 15 }
  | LEVEL20 { OpInteger 20 }
  | LEVEL25 { OpInteger 25 }
  | LEVEL77 { OpInteger 77 }
  | LEVEL88 { OpInteger 88 }
  | ZERO { OpInteger 0 }
  | ZEROS { OpInteger 0 }
  | ZEROES { OpInteger 0 }
  | SPACES { OpLiteral "" }
  | LOW_VALUES { OpIdentifier "LOW-VALUES" }

(* Helper for nested OF chains: each qualifier keeps its own token
   span (lane 69 r10: the lowering reports the specific mismatching
   qualifier at its own span and keys each by occurrence identity, so
   the plain-string chain is no longer enough). *)
qualified_chain:
  | id = IDENTIFIER { [(id, $startpos(id), $endpos(id))] }
  | id = IDENTIFIER OF rest = qualified_chain
    { (id, $startpos(id), $endpos(id)) :: rest }

%%
