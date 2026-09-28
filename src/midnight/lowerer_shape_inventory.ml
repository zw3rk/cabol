(* MZK-O (S6 §2): inventory of every remaining lowerer/emitter shape that
   can still reach a fallback or silent generic path in official emission
   (S1-S5 reference shapes + SITE-1..5 fallback sites).

   Scope note: shapes already handled (lowered with clean semantics, or
   rejected with a named MIDNIGHT-*/MIDNIGHT-DIRECT-*/direct-wire-*/official-
   irsource-* code) are NOT listed here — "remaining" means unhandled. The
   handled families (maps, static PERFORM, EVALUATE, STRING/SEARCH/UNSTRING/
   INSPECT static paths, private control flow, nested exits, table
   subscripts, host calls, display) are summarized in the R3 report instead.

   Each entry carries exactly one closed action (no "unknown" exists in
   this module by construction):

   - Implement_now: small, closed semantics — implement in R3.
   - V1_reject: reject with a named stable code, fail-closed.
   - Defer_named: named diagnostic already exists + explicit record here;
     no silent path.
   - Replace_named: generic fallback string replaced by a fixed named
     token + structured fields (Item 2 site closures).
   - Prove_unreachable: structurally unreachable; pinned by the
     grep-guard test, no code change.
   - Implemented: wired end-to-end in R7; the entry is kept as the
     record with probe/artifact evidence (behavior describes the R3
     shape as observed then). *)

type behavior =
  | Silent_fallback of string
  (** Lowers without any diagnostic and reaches the named generic string. *)
  | Defensive_branch of string
  (** Dead defensive branch; the string names what it would emit. *)

type action =
  | Implement_now
  | V1_reject
  | Defer_named
  | Replace_named
  | Prove_unreachable
  | Implemented

type entry = {
  id : string;
  family : string;
  construct : string;
  arises_in : string;
  behavior : behavior;
  action : action;
  code_or_token : string;
  evidence : string;
}

let entries =
  [
    {
      id = "S1-unknown-reference";
      family = "references";
      construct =
        "identifier/qualified/array operand with no declaration, in any \
         value position (sources, targets, indices, call args, evaluate \
         subjects, COMPUTE/SET/PERFORM names, CALL ... RETURNING)";
      arises_in =
        "compact_of_operand None-fallbacks (OpIdentifier, OpQualified, \
         OpQualifiedMulti, OpArrayAccess, OpQualifiedArray) and bare \
         identifier targets that become OpIdentifier assignments; \
         lower_assignment catch-all is silent";
      behavior =
        Silent_fallback "draft.expr.unsupported.compact-expression";
      action = V1_reject;
      code_or_token = "MIDNIGHT-UNDECLARED-001";
      evidence =
        "probe p01 (GOBACK RETURNING NO-SUCH-THING): exit 0, no error, \
         generic strings in 8 artifacts; probe p17 (CALL RETURNING \
         undeclared): same; plan blocks with \
         MIDNIGHT-DIRECT-UNSUPPORTED-COMPACT-EXPRESSION-SHAPE";
    };
    {
      id = "S4-undeclared-condition";
      family = "references";
      construct =
        "condition-name reference in neither namespace (not a level-88, \
         not declared data; boolean-data truthiness stays legal)";
      arises_in =
        "compact_of_condition CondIdentifier/CondQualified None-fallbacks; \
         lower_set_condition None-fallback (silent assignment)";
      behavior =
        Silent_fallback "draft.expr.unsupported.compact-expression";
      action = V1_reject;
      code_or_token = "MIDNIGHT-UNDECLARED-001";
      evidence =
        "probe p18 (IF NO-SUCH-CONDITION): exit 0, no error, generic \
         strings in 8 artifacts";
    };
    {
      id = "S5-undeclared-length-of";
      family = "references";
      construct = "LENGTH OF identifier with no declaration";
      arises_in =
        "compact_of_arithmetic_expr AELengthOf (pure guess, no lookup)";
      behavior =
        Silent_fallback "draft.expr.unsupported.compact-expression";
      action = V1_reject;
      code_or_token = "MIDNIGHT-UNDECLARED-001";
      evidence =
        "probe p19 (COMPUTE x = LENGTH OF NO-SUCH-THING): exit 0, no \
         error, generic strings in 8 artifacts";
    };
    {
      id = "S2-perform-temps";
      family = "bounded dynamic loops";
      construct =
        "fresh temporaries __perform_active/_index/_from/_step_N";
      arises_in =
        "lower_dynamic_perform_* via fresh_loop_temp / \
         dynamic_loop_temp_assign (midnight_ir.ml)";
      behavior =
        Silent_fallback "draft.expr.unsupported.compact-expression";
      action = Implemented;
      code_or_token = "loop-temp";
      evidence =
        "R7: registered as LoopTemp synthetic values with exact types \
         and declared in plan circuit values (syntheticKind loop-temp). \
         Probe r7_dyn_until (R3 p14 verbatim): exit 0, \
         emitterBlockedCircuits=[], 512 Boolean temps, zero unlowered \
         downstream, Compact byte-identical to R3. Probe \
         r7_dyn_varying (dynamic FROM/BY): exit 0, blocked=[], 1026 \
         temps (514 Uint<64> + 512 Boolean). Required per-IR plan \
         tables + per-circuit emit indexes (unindexed walks never \
         finished). Pinned by R7 projection goldens.";
    };
    {
      id = "S2-dynamic-loop-temps";
      family = "bounded dynamic loops";
      construct =
        "fresh temporaries __dynamic_if_condition_N, \
         __dynamic_evaluate_condition_N, __dynamic_matching_condition_N \
         (IF/EVALUATE/MATCHING inside dynamic loop bodies; the \
         __perform_* subset is now S2-perform-temps)";
      arises_in =
        "lower_dynamic_loop_body via dynamic_loop_temp_assign \
         (midnight_ir.ml); operands wrapped as (__temp) by \
         dynamic_loop_and";
      behavior =
        Silent_fallback "draft.expr.unsupported.compact-expression";
      action = Defer_named;
      code_or_token = "MIDNIGHT-DIRECT-UNSUPPORTED-COMPACT-EXPRESSION-SHAPE";
      evidence =
        "R7 split (controller-authorized): probe r7_dyn_if_defer exits \
         0 in 89s with emitterBlockedCircuits=[run] + named codes \
         (BINARY-BOOLEAN-OPERAND-TYPE + COMPACT-EXPRESSION-SHAPE); \
         1536 temps ARE declared and all assign ops are supported, but \
         parenthesized-atom operands (__temp) do not classify, and \
         full wiring additionally needs IrSource retry-loop \
         convergence work (measured ~6 instrs/pass over 8600). \
         Follow-up, not silent: pinned by the R7 deferral projection \
         golden + named-code test.";
    };
    {
      id = "S3-inspect-temps";
      family = "dynamic string/table/search";
      construct =
        "runtime INSPECT temporaries __inspect_count_* / __inspect_repl_*";
      arises_in =
        "lower_inspect_* dynamic-needle paths via fresh_loop_temp";
      behavior =
        Silent_fallback "draft.expr.unsupported.compact-expression";
      action = Implemented;
      code_or_token = "loop-temp";
      evidence =
        "R7: trigger found — scan positions (target_width - \
         needle_width + 1) > max_inline_inspect_positions (8); R3 p16 \
         stayed inline at 4. Same LoopTemp registration as S2 + \
         per-position name memoization (refs previously dangled). \
         Probe r7_inspect_tally: 12 Uint<64> temps, blocked=[]. Probe \
         r7_inspect_replacing: 12 temps Bytes<12..1>, blocked=[]. \
         Dynamic-loop twins wire at plan level (R7 in-process tests); \
         their full emit pipeline shares the S2 dyn-if retry-loop \
         follow-up. Pinned by R7 projection goldens.";
    };
    {
      id = "SITE-1-draft-op";
      family = "fallback-site";
      construct = "plan operationTable op string";
      arises_in = "direct_zkir_draft.ml opcode_for_operation fallthrough";
      behavior = Defensive_branch "draft.unsupported.<op>";
      action = Prove_unreachable;
      code_or_token = "(none: plan emits exactly 8 static ops, always present)";
      evidence =
        "exhaustive enumeration of plan op writers \
         (direct_zkir_plan.ml:3079-3246, no dynamic construction) + \
         grep-guard test over example suite + golden families + \
         regression sources";
    };
    {
      id = "SITE-2-draft-expr-kind";
      family = "fallback-site";
      construct = "plan expression node kind";
      arises_in =
        "direct_zkir_draft.ml opcode_for_expression_kind fallthrough \
         (kind=compact-expression from unparseable compact; <missing> \
         when node+emitterKind absent)";
      behavior = Silent_fallback "draft.expr.unsupported.<kind>";
      action = Replace_named;
      code_or_token = "draft.expr.unlowered";
      evidence =
        "probes p01/p14 reach it; kind preserved in the pre-existing \
         expressionKind field (forwarded end-to-end), plan reasons/codes \
         in emitterSupport";
    };
    {
      id = "SITE-3-wire-opcode";
      family = "fallback-site";
      construct = "draft opcode string";
      arises_in =
        "direct_zkir_wire_program.ml wire_opcode_of_draft_opcode \
         fallthrough (incl. <missing> default)";
      behavior = Silent_fallback "wire.unsupported:<opcode>";
      action = Replace_named;
      code_or_token = "wire.unlowered";
      evidence =
        "reached via SITE-2; existing named failure \
         direct-wire-unsupported-draft-opcode + readyForEncoder:false \
         kept; detector switches to exact token match";
    };
    {
      id = "SITE-4-encoder-opcode";
      family = "fallback-site";
      construct = "preview opcode string (incl. absent previewOpcode)";
      arises_in =
        "direct_zkir_raw_encoder.ml encoder_opcode fallthrough + \
         unsupported rows None branch";
      behavior = Defensive_branch "encode.unsupported.<preview>";
      action = Replace_named;
      code_or_token = "encode.unlowered";
      evidence =
        "reached via SITE-3 passthrough preview rows; existing \
         supported-list detector kept; preview preserved in the \
         pre-existing previewOpcode field";
    };
    {
      id = "SITE-5-emit-payload-kind";
      family = "fallback-site";
      construct = "wire opcode reaching the emitter";
      arises_in =
        "direct_zkir_emit.ml payload_kind Unsupported_opcode branch";
      behavior = Silent_fallback "unsupported:<value>";
      action = Replace_named;
      code_or_token = "unlowered";
      evidence =
        "reached via SITE-3; value preserved in existing named blocker \
         official-wire-opcode-unknown:<value>";
    };
  ]

let actions = List.map (fun entry -> (entry.id, entry.action)) entries

let find id = List.find_opt (fun entry -> String.equal entry.id id) entries
