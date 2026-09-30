# Muse Gate 3 — theorem-semantics implementation review\n\nYou are an independent reviewer. You did not author this work. **Read-only:\nno edits, no builds, no Lean/Lake/Nix runs** (cheap grep/sed/python3 -c ok).\n\n## Candidate\n\n- This worktree's HEAD. Subject: Wave D theorem semantics — plan\n  `lode/BLASTER_NEXT.md` B3 (OCCURS bounds ± `ASSUME VALID LEDGER CONTEXT`;\n  partial-operation behavior vs CEK; Lean-keyword identifiers) implemented\n  by lanes D1, D2 (census/differentials), D2b (model fix), D3 (keyword\n  gate), plus one controller integration repair (a D3 byte-identity spec\n  pin updated after D2b's prelude change).\n- Read: `lode/critical-review/blaster-completion-2026-09-30/WO-D1.md`,\n  `WO-D2.md`, `WO-D2b.md`, `WO-D3.md`, the new suites\n  `test/blaster_theorem_occurs.ml`, `test/blaster_theorem_partial.ml`,\n  `test/blaster_theorem_keywords.ml`, and the touched generator sources\n  `src/blaster_spec_internal.ml` (~:906-958 prelude), \n  `src/blaster_operand_internal.ml` (emission sites),\n  `src/blaster_theorem_internal.ml` (valid_context_guards +\n  `theorem_partial_op_precondition_guards` + name gate),\n  `src/blaster_model_internal.ml` (validate_theorem_names).\n\n## THEOREM-DOMAIN CHANGE to review explicitly (B3 law: any theorem-domain\nchange requires an explicit reviewed explanation)\n\nctf-08-lending's generated theorem now carries validated-precondition\nhypotheses (`theorem_partial_op_precondition_guards`): for theorems whose\ninteger-FUNCTION hypotheses read datum fields through DATA-CONSTR-TAG over\nDATA-CONSTR-FIELD-DATA chains, the hypothesis asserts the field has the\nexpected Constr-0 shape, making the new none arms unreachable there (the\nCEK reference fails on those contexts). The supervisor ACCEPTed the\nconclusion (hypotheses strengthened minimally; conclusions unchanged; only\nthe census-exercised chain preconditioned). Review this reasoning\nindependently: does the added hypothesis exclude ONLY contexts where the\ncompiled CABOL fails identically (no strengthening beyond CEK behavior)?\nIs the scoping chain-detection sound (no false positives preconditioning\nunrelated theorems)?\n\n## Also decide\n\n1. D1: the pinned denotations (full-ledger under the assumption via\n   length-at-most guards; bounded-prefix without) match\n   `src/cps/transform_v3_helpers.ml`'s compiled walkers; differentials used\n   the frozen compile pipeline + Eval_reference.\n2. D2b: the 9 audited ops Option-totalled with NO silent defaults; wraps\n   preserve failure (`.error _ => none`); 46 theorem-suite pins re-pinned at\n   equal-or-higher strength; census says only ctf-08 exercises them — verify\n   the census methodology (no other row reads through the audited chains).\n3. D3: keyword-colliding theorem names rejected with a source-located error\n   at the shared validation gate (plan-conforming fallback); ordinary names\n   byte-identical (six pins unchanged; the spec pin's reviewed update is the\n   D2b interaction — is its reason sound?).\n4. Any place where the frozen CABOL surface changed (forbidden) or a test\n   was weakened rather than re-pinned?\n5. Claims-vs-evidence across the four lane reports.\n\nAll Wave-D gates (three new suites + the 477-test theorem suite) pass at\nthis HEAD (controller-run, exit 0). End with exactly\n`VERDICT: ACCEPT | REVISE | REJECT`; before it, prioritized findings\n(P1/P2/P3 + exact edit), commands run, frozen-syntax + claims statements.\n",
  "original_output_bytes": 3406,
  "original_output_tokens": 852,
  "truncated": false
}
Read text file `src/blaster_spec_internal.ml`.
(859 line(s) above)
860|def cabolCurrentStakeCredentialPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=
861|  match ctx.scriptContextScriptInfo with
862|  | .RewardingScript cred => cabolDataPathField path (IsData.toData cred)
863|  | _ => none
864|
865|def cabolCurrentStakeCredentialBytesPathField (path : List Nat) (ctx : ScriptContext) : Option PubKeyHash :=
866|  match cabolCurrentStakeCredentialPathField path ctx with
867|  | some (Data.B value) => some value
868|  | _ => none
869|
870|def cabolCurrentStakeCredentialIntegerPathField (path : List Nat) (ctx : ScriptContext) : Option Integer :=
871|  match cabolCurrentStakeCredentialPathField path ctx with
872|  | some (Data.I value) => some value
873|  | _ => none
874|
875|def cabolCurrentStakeCredentialTxOutRefPathField (path : List Nat) (ctx : ScriptContext) : Option TxOutRef :=
876|  match cabolCurrentStakeCredentialPathField path ctx with
877|  | some value => cabolTxOutRefFromData value
878|  | none => none
879|
880|def cabolCurrentVoterPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=
881|  match ctx.scriptContextScriptInfo with
882|  | .VotingScript voter => cabolDataPathField path (IsData.toData voter)
883|  | _ => none
884|
885|def cabolCurrentVoterBytesPathField (path : List Nat) (ctx : ScriptContext) : Option PubKeyHash :=
886|  match cabolCurrentVoterPathField path ctx with
887|  | some (Data.B value) => some value
888|  | _ => none
889|
890|def cabolCurrentVoterIntegerPathField (path : List Nat) (ctx : ScriptContext) : Option Integer :=
891|  match cabolCurrentVoterPathField path ctx with
892|  | some (Data.I value) => some value
893|  | _ => none
894|
895|def cabolCurrentVoterTxOutRefPathField (path : List Nat) (ctx : ScriptContext) : Option TxOutRef :=
896|  match cabolCurrentVoterPathField path ctx with
897|  | some value => cabolTxOutRefFromData value
898|  | none => none
899|
900|def cabolConsumedUtxoCount (ref : TxOutRef) (ctx : ScriptContext) : Integer :=
901|  if utxoConsumed ref ctx.scriptContextTxInfo.txInfoInputs then 1 else 0
902|
903|def cabolReferenceInputUtxoCount (ref : TxOutRef) (ctx : ScriptContext) : Integer :=
904|  if utxoConsumed ref ctx.scriptContextTxInfo.txInfoReferenceInputs then 1 else 0
905|
906|def cabolSerialiseData (d : Data) : CurrencySymbol :=
907|  match PlutusCore.Cbor.encodeData d with
908|  | some bytes => { data := bytes }
909|  | none => ""
910|
911|def cabolDataConstrTag (data : Data) : Option Integer :=
912|  match data with
913|  | Data.Constr tag _ => some tag
914|  | _ => none
915|
916|def cabolDataConstrFieldData (data : Data) (index : Nat) : Option Data :=
917|  match data with
918|  | Data.Constr _ fields =>
919|      match fields[index]? with
920|      | some value => some value
921|      | none => none
922|  | _ => none
923|
924|def cabolDataConstrFieldInteger (data : Data) (index : Nat) : Option Integer :=
925|  match cabolDataConstrFieldData data index with
926|  | some (Data.I value) => some value
927|  | _ => none
928|
929|def cabolDataConstrFieldBytes (data : Data) (index : Nat) : Option CurrencySymbol :=
930|  match cabolDataConstrFieldData data index with
931|  | some (Data.B value) => some value
932|  | _ => none
933|
934|def cabolDataListFields : Data -> Option (List Data)
935|  | Data.List fields => some fields
936|  | _ => none
937|
938|def cabolDataListHead : Data -> Option Data
939|  | Data.List (head :: _) => some head
940|  | _ => none
941|
942|def cabolDataListTail : Data -> Option Data
943|  | Data.List tail => some (Data.List tail)
944|  | _ => none
945|
946|def cabolDataListNull : Data -> Bool
947|  | Data.List [] => true
948|  | Data.List (_ :: _) => false
949|  | _ => true
950|
951|def cabolUnIData : Data -> Option Integer
952|  | Data.I value => some value
953|  | _ => none
954|
955|def cabolUnBData : Data -> Option CurrencySymbol
956|  | Data.B value => some value
957|  | _ => none
958|
959|def cabolScriptCredentialMatches (scriptHash : ScriptHash) : CardanoLedgerApi.V1.Credential.Credential -> Bool
960|  | .ScriptCredential actual => equalsData (Data.B actual) (Data.B scriptHash)
961|  | _ => false
962|
963|def cabolHasScriptAddress (scriptHash : ScriptHash) (output : TxOut) : Bool :=
964|  cabolScriptCredentialMatches scriptHash output.txOutAddress.addressCredential
965|
966|def cabolInputsAtScriptHashCount (scriptHash : ScriptHash) : List TxInInfo -> Integer
967|  | [] => 0
968|  | input :: rest =>
969|      (if cabolHasScriptAddress scriptHash input.txInInfoResolved then 1 else 0)
970|      + cabolInputsAtScriptHashCount scriptHash rest
971|
972|def cabolInputsAtScriptHashCountBounded : Nat -> ScriptHash -> List TxInInfo -> Integer
973|  | 0, _, _ => 0
974|  | Nat.succ _, _, [] => 0
975|  | Nat.succ remaining, scriptHash, input :: rest =>
976|      (if cabolHasScriptAddress scriptHash input.txInInfoResolved then 1 else 0)
977|      + cabolInputsAtScriptHashCountBounded remaining scriptHash rest
978|
979|def cabolDataTxOutScriptHashMatches (scriptHash : ScriptHash) : Data -> Bool
980|  | Data.Constr _ fields =>
981|      match fields[0]? with
982|      | some (Data.Constr _ addressFields) =>
983|          match addressFields[0]? with
984|          | some (Data.Constr tag credentialFields) =>
985|              if tag = 1 then
986|                match credentialFields[0]? with
987|                | some (Data.B actual) => equalsData (Data.B actual) (Data.B scriptHash)
988|                | _ => false
989|              else false
990|          | _ => false
991|      | _ => false
992|  | _ => false
993|
994|def cabolDataTxInResolvedScriptHashMatches (scriptHash : ScriptHash) : Data -> Bool
995|  | Data.Constr _ fields =>
996|      match fields[1]? with
997|      | some output => cabolDataTxOutScriptHashMatches scriptHash output
998|      | none => false
999|  | _ => false
1000|
1001|def cabolDataTxOutInlineDatumFieldEquals (idx : Nat) (expected : Data) : Data -> Bool
1002|  | Data.Constr _ fields =>
1003|      match fields[2]? with
1004|      | some (Data.Constr tag datumFields) =>
1005|          if tag = 2 then
1006|            match datumFields[0]? with
1007|            | some (Data.Constr _ innerFields) =>
1008|                match innerFields[idx]? with
1009|                | some value => equalsData value expected
1010|                | none => false
1011|            | _ => false
1012|          else false
1013|      | _ => false
1014|  | _ => false
1015|
1016|def cabolDataTxInResolvedInlineDatumFieldEquals (idx : Nat) (expected : Data) : Data -> Bool
1017|  | Data.Constr _ fields =>
1018|      match fields[1]? with
1019|      | some output => cabolDataTxOutInlineDatumFieldEquals idx expected output
1020|      | none => false
1021|  | _ => false
1022|
1023|def cabolDataTxOutInlineDatumEquals (expected : Data) : Data -> Bool
1024|  | Data.Constr _ fields =>
1025|      match fields[2]? with
1026|      | some (Data.Constr tag datumFields) =>
1027|          if tag = 2 then
1028|            match datumFields[0]? with
1029|            | some actual => equalsData actual expected
1030|            | none => false
1031|          else false
1032|      | _ => false
1033|  | _ => false
1034|
1035|def cabolDataTxInResolvedInlineDatumEquals (expected : Data) : Data -> Bool
1036|  | Data.Constr _ fields =>
1037|      match fields[1]? with
1038|      | some output => cabolDataTxOutInlineDatumEquals expected output
1039|      | none => false
1040|  | _ => false
1041|
1042|def cabolOutputsAtScriptHashCount (scriptHash : ScriptHash) : List TxOut -> Integer
1043|  | [] => 0
1044|  | output :: rest =>
1045|      (if cabolHasScriptAddress scriptHash output then 1 else 0)
1046|      + cabolOutputsAtScriptHashCount scriptHash rest
1047|
1048|def cabolOutputsAtScriptHashCountBounded : Nat -> ScriptHash -> List TxOut -> Integer
1049|  | 0, _, _ => 0
1050|  | Nat.succ _, _, [] => 0
1051|  | Nat.succ remaining, scriptHash, output :: rest =>
1052|      (if cabolHasScriptAddress scriptHash output then 1 else 0)
1053|      + cabolOutputsAtScriptHashCountBounded remaining scriptHash rest
1054|
1055|def cabolOutputsAtScriptHashLovelaceTotalQuantity
1056|    (scriptHash : ScriptHash) : List TxOut -> Integer
1057|  | [] => 0
1058|  | output :: rest =>
1059|      (if cabolHasScriptAddress scriptHash output then
(more lines below)
{
  "chunk_id": "exec-11-1",
  "command": "grep -n \"theorem_partial_op_precondition_guards\\|valid_context_guards\\|theorem_list_length_at_most_guard\\|lean_decl_name\\|validate_theorem_names\\|lower_lean_name\\|sanitize_lean_name\" src/blaster_theorem_internal.ml src/blaster_model_internal.ml src/blaster_gen.ml | head -n 60",
  "description": "Locate theorem guard and name functions",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "src/blaster_theorem_internal.ml:190:let theorem_list_length_at_most_guard ~tail_prefix list_expr limit =\nsrc/blaster_theorem_internal.ml:209:          (theorem_list_length_at_most_guard ~tail_prefix list_expr\nsrc/blaster_theorem_internal.ml:298:let theorem_partial_op_precondition_guards ~program:_ theorem =\nsrc/blaster_theorem_internal.ml:337:let valid_context_guards ~program theorem =\nsrc/blaster_theorem_internal.ml:349:     @ theorem_partial_op_precondition_guards ~program theorem)\nsrc/blaster_theorem_internal.ml:379:    (guards @ theorem_partial_op_precondition_guards ~program theorem)\nsrc/blaster_theorem_internal.ml:383:  valid_context_guards ~program theorem\nsrc/blaster_theorem_internal.ml:404:    (lower_lean_name theorem_name)\nsrc/blaster_theorem_internal.ml:880:  let valid_context = valid_context_guards ~program theorem in\nsrc/blaster_theorem_internal.ml:983:  let valid_context = valid_context_guards ~program theorem in\nsrc/blaster_theorem_internal.ml:1088:    let valid_context = valid_context_guards ~program theorem in\nsrc/blaster_theorem_internal.ml:2973:  let valid_context = valid_context_guards ~program theorem in\nsrc/blaster_theorem_internal.ml:3061:  (* WO-D3: declaration names go through the lean_decl_name boundary.\nsrc/blaster_theorem_internal.ml:3062:     Keyword collisions are rejected upstream by validate_theorem_names\nsrc/blaster_theorem_internal.ml:3064:     lower_lean_name for every theorem that reaches emission; it stays\nsrc/blaster_theorem_internal.ml:3066:  let theorem_name = lean_decl_name theorem.theorem_name in\nsrc/blaster_model_internal.ml:27:let sanitize_lean_name s =\nsrc/blaster_model_internal.ml:44:let lower_lean_name s = sanitize_lean_name (String.lowercase_ascii s)\nsrc/blaster_model_internal.ml:71:   frozen WO fallback, [validate_theorem_names] below therefore rejects\nsrc/blaster_model_internal.ml:74:   [lean_decl_name] is identical to [lower_lean_name].\nsrc/blaster_model_internal.ml:77:   this into `lower_lean_name`/`sanitize_lean_name`: prefixed names\nsrc/blaster_model_internal.ml:81:let lean_decl_name s =\nsrc/blaster_model_internal.ml:82:  let lowered = lower_lean_name s in\nsrc/blaster_model_internal.ml:1302:let validate_theorem_names program =\nsrc/blaster_model_internal.ml:1307:       let lowered = lower_lean_name source_name in\nsrc/blaster_model_internal.ml:1325:       let lean_name = lean_decl_name source_name in\nsrc/blaster_model_internal.ml:1339:  validate_theorem_names program;\nsrc/blaster_model_internal.ml:1707:  let stem = lower_lean_name name in\nsrc/blaster_model_internal.ml:1803:        (\"cabolUtxoRef_\" ^ lower_lean_name name)\nsrc/blaster_model_internal.ml:1812:  \"cabolInteger_\" ^ lower_lean_name label\nsrc/blaster_model_internal.ml:1815:  \"cabolPubKeyHash_\" ^ lower_lean_name label\nsrc/blaster_model_internal.ml:1818:  \"cabolBytes_\" ^ lower_lean_name label\nsrc/blaster_model_internal.ml:1821:  \"cabolTokenName_\" ^ lower_lean_name label\nsrc/blaster_model_internal.ml:1824:  \"cabolData_\" ^ lower_lean_name label\nsrc/blaster_model_internal.ml:1827:  \"cabolScriptHash_\" ^ lower_lean_name label\nsrc/blaster_model_internal.ml:1830:  \"cabolDatumHash_\" ^ lower_lean_name label\nsrc/blaster_model_internal.ml:1833:  \"cabolUtxoRef_\" ^ lower_lean_name label\n",
  "original_output_bytes": 3240,
  "original_output_tokens": 810,
  "truncated": false
}
Read text file `src/blaster_theorem_internal.ml`.
(179 line(s) above)
180|        match outputs_occurs_bound program with
181|        | Some 1 ->
182|            [
183|              "(match ctx.scriptContextTxInfo.txInfoOutputs with | [] => True | outputData1 :: [] => cabolBoolHolds (CardanoLedgerApi.V2.validTxOutValue outputData1.txOutValue) | _ => False)";
184|            ]
185|        | _ -> []
186|      in
187|      input_guards @ output_guards
188|  | Minting | Certifying | Rewarding | Voting | Proposing -> []
189|
190|let theorem_list_length_at_most_guard ~tail_prefix list_expr limit =
191|  let rec loop remaining expr =
192|    if remaining <= 0 then
193|      Printf.sprintf "(match %s with | [] => True | _ :: _ => False)"
194|        expr
195|    else
196|      let tail = Printf.sprintf "%s%d" tail_prefix remaining in
197|      Printf.sprintf
198|        "(match %s with | [] => True | _ :: %s => %s)"
199|        expr
200|        tail
201|        (loop (remaining - 1) tail)
202|  in
203|  loop limit list_expr
204|
205|let theorem_context_bound_guards program =
206|  let guard tail_prefix list_expr = function
207|    | Some limit ->
208|        Some
209|          (theorem_list_length_at_most_guard ~tail_prefix list_expr
210|             limit)
211|    | None -> None
212|  in
213|  [ guard "inputBoundRest" "ctx.scriptContextTxInfo.txInfoInputs"
214|      (inputs_occurs_bound program);
215|    guard "referenceInputBoundRest"
216|      "ctx.scriptContextTxInfo.txInfoReferenceInputs"
217|      (reference_inputs_occurs_bound program);
218|    guard "outputBoundRest" "ctx.scriptContextTxInfo.txInfoOutputs"
219|      (outputs_occurs_bound program) ]
220|  |> List.filter_map (fun bound -> bound)
221|
222|let theorem_field_guard_expr field =
223|  let accessor =
224|    match field.theorem_field_kind with
225|    | Some kind -> lean_path_accessor field.theorem_field_source kind
226|    | None -> lean_data_path_accessor field.theorem_field_source
227|  in
228|  Printf.sprintf "(match %s %s ctx with | some _ => True | none => False)"
229|    accessor
230|    (lean_nat_list field.theorem_field_path)
231|
232|let proper_prefixes = function
233|  | [] -> [ [] ]
234|  | _ :: _ as path ->
235|      let rec go acc current = function
236|        | [] -> List.rev acc
237|        | [ _ ] -> List.rev (current :: acc)
238|        | x :: rest -> go (current :: acc) (current @ [x]) rest
239|      in
240|      go [] [] path
241|
242|let theorem_constructor_guard_expr source path =
243|  match source, path with
244|  | SourceDatum, [] ->
245|      Some
246|        "(match cabolSpendingDatum ctx with | some (Data.Constr 0 _) => True | _ => False)"
247|  | SourceRedeemer, [] ->
248|      Some
249|        "(match ctx.scriptContextRedeemer with | Data.Constr 0 _ => True | _ => False)"
250|  | (SourceDatum | SourceRedeemer), _ ->
251|      Some
252|        (Printf.sprintf
253|           "(match %s %s ctx with | some (Data.Constr 0 _) => True | _ => False)"
254|           (lean_data_path_accessor source)
255|           (lean_nat_list path))
256|  | (SourceCurrentCertificate
257|    | SourceReferenceInput _
258|    | SourceCurrentProposalAction
259|    | SourceCurrentProposal
260|    | SourceCurrentStakeCredential
261|    | SourceCurrentVoter), _ ->
262|      None
263|
264|let theorem_constructor_guard_exprs field =
265|  proper_prefixes field.theorem_field_path
266|  |> List.filter_map
267|       (theorem_constructor_guard_expr field.theorem_field_source)
268|
269|let theorem_linkage_root_guard_exprs program =
270|  theorem_fields program
271|  |> List.filter_map (fun field ->
272|       match field.theorem_field_source with
273|       | SourceDatum | SourceRedeemer ->
274|           theorem_constructor_guard_expr field.theorem_field_source []
275|       | SourceCurrentCertificate
276|       | SourceReferenceInput _
277|       | SourceCurrentProposalAction
278|       | SourceCurrentProposal
279|       | SourceCurrentStakeCredential
280|       | SourceCurrentVoter ->
281|           None)
282|  |> List.sort_uniq String.compare
283|
284|(* WO-D2b step 2 (validated-precondition hypotheses): the audited partial
285|   ops are Option-totalled, and the typed Integer/CurrencySymbol/Data
286|   operand positions carry an explicit some/none channel whose none arm is
287|   the historical typed guard. For every theorem whose boolean
288|   integer-FUNCTION hypotheses read a datum field through a
289|   DATA-CONSTR-TAG over DATA-CONSTR-FIELD-DATA chain (ctf-08's borrower
290|   and skipped-borrower address reads), add the explicit
291|   validated-precondition hypothesis: the datum field read via the
292|   defaulting op has the expected Constr-0 shape. This makes the typed
293|   guard arms unreachable in that theorem — the CEK fails on those
294|   contexts instead, so the model matches the reference. THEOREM-DOMAIN
295|   CHANGE: flagged in the WO-D2b worker report for supervisor + Muse G3
296|   review. Other audited chains (bare tags, list heads/tails, unI/unB) are
297|   exercised by no product row today and stay un-preconditioned. *)
298|let theorem_partial_op_precondition_guards ~program:_ theorem =
299|  let predicates =
300|    match theorem.conclusion with
301|    | BlasterAcceptsImplies predicates
302|    | BlasterPredicatesImplyAccepts predicates ->
303|        predicates
304|  in
305|  let rec operand_constr_field_chains operand acc =
306|    match operand with
307|    | OpFunctionCall (name, [inner])
308|      when is_data_constr_tag_function_name name ->
309|        (match inner with
310|         | OpFunctionCall (inner_name, [field_arg; OpInteger index])
311|           when is_data_constr_field_data_function_name inner_name
312|                && index >= 0 ->
313|             operand_constr_field_chains field_arg ((field_arg, index) :: acc)
314|         | other -> operand_constr_field_chains other acc)
315|    | OpFunctionCall (_, args) ->
316|        List.fold_left
317|          (fun acc arg -> operand_constr_field_chains arg acc)
318|          acc args
319|    | _ -> acc
320|  in
321|  predicates
322|  |> List.concat_map (fun predicate ->
323|         match predicate with
324|         | BlasterFunctionBoolIs (OpFunctionCall (name, args), _)
325|           when lean_bool_integer_function_name name <> None ->
326|             List.concat_map
327|               (fun arg -> operand_constr_field_chains arg [])
328|               args
329|         | _ -> [])
330|  |> List.map (fun (field_arg, index) ->
331|         Printf.sprintf
332|           "(match cabolDataConstrFieldData (%s) %d with\n   | some (Data.Constr 0 _) => True\n   | _ => False)"
333|           (lean_data_operand field_arg)
334|           index)
335|  |> List.sort_uniq String.compare
336|
337|let valid_context_guards ~program theorem =
338|  let purpose = theorem_purpose program theorem in
339|  let purpose_guards =
340|    purpose_context_expr purpose
341|    :: (purpose_shape_guards purpose
342|       @ transparent_singleton_spending_input_guard ~program purpose
343|       @ transparent_bounded_spending_input_guard ~program theorem purpose
344|       @ transparent_singleton_spending_datum_guard ~program theorem purpose
345|       @ transparent_bounded_spending_datum_guard ~program theorem purpose)
346|  in
347|  if not theorem.assume_valid_context then
348|    (purpose_guards
349|     @ theorem_partial_op_precondition_guards ~program theorem)
350|    |> List.sort_uniq String.compare
351|  else
352|    let guards =
353|      purpose_guards
354|      @ theorem_context_bound_guards program
355|      @ [ "cabolCurrentRedeemerPresent ctx";
356|        "cabolHasTxInputs ctx";
357|        "cabolValidInputs ctx";
358|        "cabolValidReferenceInputs ctx";
359|        "cabolValidOutputs ctx";
360|        "cabolPositiveFee ctx";
361|        "cabolValidMintValue ctx";
362|        "cabolValidWithdrawals ctx";
363|        "cabolValidRedeemerMap ctx";
364|        "cabolValidDatumMap ctx";
365|        "cabolValidVoterMap ctx";
366|        "cabolValidTreasuryAmount ctx";
367|        "cabolValidTreasuryDonation ctx";
368|        "cabolValidScriptInfo ctx";
369|        "cabolValidTxRange ctx";
370|        "cabolValidSignatories ctx" ]
371|      @ theorem_linkage_root_guard_exprs program
372|      @
373|      (referenced_fields_for_theorem ~program theorem
374|       |> List.concat_map (fun field ->
375|            theorem_constructor_guard_exprs field
376|            @ [theorem_field_guard_expr field]))
377|      @ transparent_singleton_txout_value_validity_guards ~program purpose
378|    in
379|    (guards @ theorem_partial_op_precondition_guards ~program theorem)
380|    |> List.sort_uniq String.compare
381|
382|let valid_context_hypothesis_lines ~program theorem =
383|  valid_context_guards ~program theorem
384|    |> List.map (fun guard -> Printf.sprintf "    %s ->\n" guard)
385|    |> String.concat ""
386|
387|let hypothesis_lines ~program predicates =
388|  predicates
389|  |> List.map (fun pred ->
390|       Printf.sprintf "    %s ->\n" (predicate_expr ~program pred))
391|  |> String.concat ""
392|
393|let prop_conjunction exprs =
394|  match exprs with
395|  | [] -> "True"
396|  | [expr] -> expr
397|  | exprs ->
398|      exprs
399|      |> List.map (fun expr -> Printf.sprintf "(%s)" expr)
400|      |> String.concat "\n  /\\ "
401|
402|let diagnostic_theorem_name theorem_name suffix =
403|  Printf.sprintf "cabolBlasterDiagnostic_%s_%s"
404|    (lower_lean_name theorem_name)
405|    suffix
406|
407|let contains_substring haystack needle =
408|  let haystack_len = String.length haystack in
409|  let needle_len = String.length needle in
410|  let rec loop idx =
411|    if idx + needle_len > haystack_len then
412|      false
413|    else if String.sub haystack idx needle_len = needle then
414|      true
415|    else
416|      loop (idx + 1)
417|  in
418|  needle_len = 0 || loop 0
419|
420|let diagnostic_definition_body body =
421|  if not (contains_substring body "ctx") then
422|    Printf.sprintf "let _ := ctx; %s" body
423|  else
424|    body
425|
426|let conjunction_projection base count index =
427|  if count <= 1 then
428|    base
429|  else if index = 0 then
(more lines below)
Read text file `src/blaster_model_internal.ml`.
1|(** Blaster project generation for CABOL theorem annotations. *)
2|
3|open Cabol_common.Ast
4|
5|let rec ensure_dir dir =
6|  if Sys.file_exists dir then begin
7|    if not (Sys.is_directory dir) then
8|      failwith (Printf.sprintf "%s exists but is not a directory" dir)
9|  end else begin
10|    let parent = Filename.dirname dir in
11|    if parent <> dir && parent <> "." then ensure_dir parent;
12|    Sys.mkdir dir 0o755
13|  end
14|
15|let write_text_file path content =
16|  let oc = open_out path in
17|  Fun.protect
18|    ~finally:(fun () -> close_out_noerr oc)
19|    (fun () -> output_string oc content)
20|
21|let write_binary_file path bytes =
22|  let oc = open_out_bin path in
23|  Fun.protect
24|    ~finally:(fun () -> close_out_noerr oc)
25|    (fun () -> output_bytes oc bytes)
26|
27|let sanitize_lean_name s =
28|  let b = Buffer.create (String.length s) in
29|  String.iteri
30|    (fun i c ->
31|      let ok =
32|        (c >= 'A' && c <= 'Z')
33|        || (c >= 'a' && c <= 'z')
34|        || (c >= '0' && c <= '9')
35|        || c = '_'
36|      in
37|      let c = if ok then c else '_' in
38|      if i = 0 && c >= '0' && c <= '9' then Buffer.add_char b '_';
39|      Buffer.add_char b c)
40|    s;
41|  let out = Buffer.contents b in
42|  if out = "" then "cabol_contract" else out
43|
44|let lower_lean_name s = sanitize_lean_name (String.lowercase_ascii s)
45|
46|(* WO-D3: Lean keywords a generated DECLARATION name could collide with.
47|   The list is explicit by frozen design — Lean's parser stays the final
48|   arbiter; escaping known keywords + sanitization is the scope (no
49|   unknown-future-keyword safety). `#eval`/`#check` can never survive
50|   sanitization (`#` → `_` yields `_eval`/`_check`), they are listed for
51|   explicitness. *)
52|let lean_decl_keywords =
53|  [ "theorem"; "def"; "lemma"; "example"; "instance"; "axiom"; "sorry";
54|    "match"; "end"; "private"; "section"; "namespace"; "mutual";
55|    "partial"; "noncomputable"; "unsafe"; "macro"; "syntax"; "set_option";
56|    "open"; "import"; "structure"; "inductively"; "fun"; "let"; "#eval";
57|    "#check" ]
58|
59|let is_lean_decl_keyword s = List.mem s lean_decl_keywords
60|
61|(* WO-D3: the generated Lean DECLARATION identifier for a CABOL-level
62|   name. When the sanitized lowered name coincides with a Lean keyword,
63|   the whole identifier is emitted guillemet-escaped («def») — Lean
64|   reference §5.2.3 allows identifier components to be surrounded by
65|   guillemets — so `theorem «theorem» :` parses.
66|
67|   Escaping is only sound when EVERY consumer of the declaration name
68|   (Theorems.lean decl and references, manifest `leanTheorem.name`)
69|   records the same escaped form. The manifest emission lives outside the
70|   D3 write boundary, so an escaped name cannot round-trip today; per the
71|   frozen WO fallback, [validate_theorem_names] below therefore rejects
72|   keyword-colliding theorem names with a source-located error instead of
73|   emitting them inconsistently. For every name that passes validation,
74|   [lean_decl_name] is identical to [lower_lean_name].
75|
76|   Apply ONLY at the bare declaration-name emission boundary. Never fold
77|   this into `lower_lean_name`/`sanitize_lean_name`: prefixed names
78|   (`cabolInteger_…`, `cabolBlasterDiagnostic_…`, `applied_…`) are
79|   already keyword-safe as full identifiers, and an embedded
80|   `cabolBytes_«end»` would be a token form Lean does not define. *)
81|let lean_decl_name s =
82|  let lowered = lower_lean_name s in
83|  if is_lean_decl_keyword lowered then "«" ^ lowered ^ "»" else lowered
84|
85|(* DEF-G-13: Lean 4 string literals do not accept OCaml %S escaping
86|   (decimal backslash-escapes, and raw non-ASCII bytes pass through
87|   unescaped). Emit only the escapes Lean defines — escaped quote,
88|   escaped backslash, newline, tab, carriage return — printable ASCII
89|   verbatim, and two-digit hex escapes for every other byte, so generated
90|   Spec.lean always parses. *)
91|let lean_string s =
92|  let b = Buffer.create (String.length s + 2) in
93|  Buffer.add_char b '"';
94|  String.iter
95|    (fun c ->
96|      match c with
97|      | '"' -> Buffer.add_string b "\\\""
98|      | '\\' -> Buffer.add_string b "\\\\"
99|      | '\n' -> Buffer.add_string b "\\n"
100|      | '\t' -> Buffer.add_string b "\\t"
101|      | '\r' -> Buffer.add_string b "\\r"
102|      | c when Char.code c >= 32 && Char.code c <= 126 -> Buffer.add_char b c
103|      | c -> Buffer.add_string b (Printf.sprintf "\\x%02X" (Char.code c)))
104|    s;
105|  Buffer.add_char b '"';
106|  Buffer.contents b
107|
108|let json_string s = Yojson.Safe.to_string (`String s)
109|
110|let hex_char_value = function
111|  | '0' .. '9' as c -> Char.code c - Char.code '0'
112|  | 'a' .. 'f' as c -> Char.code c - Char.code 'a' + 10
113|  | 'A' .. 'F' as c -> Char.code c - Char.code 'A' + 10
114|  | c ->
115|      failwith
116|        (Printf.sprintf
117|           "Invalid hexadecimal character in Blaster byte literal: %c" c)
118|
119|let hex_byte_values hex =
120|  let len = String.length hex in
121|  if len mod 2 <> 0 then
122|    failwith
123|      (Printf.sprintf
124|         "Invalid hexadecimal byte literal for Blaster: odd length %d" len);
125|  List.init (len / 2) (fun i ->
126|    let hi = hex_char_value hex.[i * 2] in
127|    let lo = hex_char_value hex.[(i * 2) + 1] in
128|    (hi lsl 4) lor lo)
129|
130|let lean_byte_string_literal bytes =
131|  let b = Buffer.create ((List.length bytes * 4) + 2) in
132|  Buffer.add_char b '"';
133|  List.iter
134|    (fun byte ->
135|      if byte < 0 || byte > 255 then
136|        invalid_arg
137|          (Printf.sprintf "Lean byte literal out of UInt8 range: %d" byte);
138|      Buffer.add_string b (Printf.sprintf "\\x%02X" byte))
139|    bytes;
140|  Buffer.add_char b '"';
141|  Buffer.contents b
142|
143|let lean_bytes_from_hex hex =
144|  Printf.sprintf "{ data := %s }"
145|    (lean_byte_string_literal (hex_byte_values hex))
146|
147|let lean_selected_byte_constant kind value =
148|  match kind with
149|  | SelectAssetName -> lean_string value
150|  | SelectPolicyId | SelectDatumHash -> lean_bytes_from_hex value
151|
152|let show_script_purpose = function
153|  | Spending -> "SPENDING"
154|  | Minting -> "MINTING"
155|  | Certifying -> "CERTIFYING"
156|  | Rewarding -> "REWARDING"
157|  | Voting -> "VOTING"
158|  | Proposing -> "PROPOSING"
159|
160|let theorem_effective_purpose program theorem =
(more lines below)
Read text file `src/blaster_model_internal.ml`.
(1289 line(s) above)
1290|                (show_script_purpose theorem_purpose)))
1291|  in
1292|  let check_conclusion theorem = function
1293|    | BlasterAcceptsImplies predicates ->
1294|        List.iter (check_predicate theorem) predicates
1295|    | BlasterPredicatesImplyAccepts predicates ->
1296|        List.iter (check_predicate theorem) predicates
1297|  in
1298|  List.iter
1299|    (fun theorem -> check_conclusion theorem theorem.node.conclusion)
1300|    program.verification.node.blaster_theorems
1301|
1302|let validate_theorem_names program =
1303|  let seen = Hashtbl.create 16 in
1304|  program.verification.node.blaster_theorems
1305|  |> List.iter (fun theorem ->
1306|       let source_name = theorem.node.theorem_name in
1307|       let lowered = lower_lean_name source_name in
1308|       (* WO-D3 fallback: a theorem whose name lowers onto a Lean keyword
1309|          cannot be emitted consistently — the declaration would have to
1310|          be guillemet-escaped while the project manifest records the
1311|          plain sanitized form. Reject loudly at the shared validation
1312|          gate (runs before every generation entry point) instead of
1313|          emitting an unparseable declaration or a manifest that names no
1314|          real declaration. The CABOL surface is untouched; renaming the
1315|          theorem is the fix. *)
1316|       if is_lean_decl_keyword lowered then
1317|         failwith
1318|           (with_source_location theorem.loc
1319|              (Printf.sprintf
1320|                 "Blaster theorem %s lowers to Lean keyword %s; theorem names that collide with Lean keywords are rejected because the generated declaration and the project manifest could not record the same (escaped) name; rename the theorem"
1321|                 source_name lowered));
1322|       (* Uniqueness operates on the name that will actually be emitted
1323|          (identical to the sanitized form for every name that passes the
1324|          keyword gate above). *)
1325|       let lean_name = lean_decl_name source_name in
1326|       match Hashtbl.find_opt seen lean_name with
1327|       | None -> Hashtbl.add seen lean_name (source_name, theorem.loc)
1328|       | Some (previous, previous_loc) ->
1329|           failwith
1330|             (with_source_location theorem.loc
1331|                (Printf.sprintf
1332|                   "Blaster theorem %s lowers to Lean name %s, already used by theorem %s at %s; theorem names must be unique after Lean sanitization"
1333|                   source_name
1334|                   lean_name
1335|                   previous
1336|                   (show_source_location previous_loc))))
1337|
1338|let validate_theorems program =
1339|  validate_theorem_names program;
1340|  validate_theorem_purposes program;
1341|  validate_theorem_predicate_purposes program
1342|
1343|let split_once c s =
1344|  match String.index_opt s c with
1345|  | None -> None
1346|  | Some i ->
1347|      let left = String.sub s 0 i in
1348|      let right = String.sub s (i + 1) (String.length s - i - 1) in
1349|      Some (left, right)
1350|
1351|let string_has_prefix ~prefix s =
1352|  let prefix_len = String.length prefix in
1353|  String.length s >= prefix_len
1354|  && String.sub s 0 prefix_len = prefix
1355|
1356|let string_has_suffix ~suffix s =
1357|  let suffix_len = String.length suffix in
1358|  let len = String.length s in
1359|  len >= suffix_len
1360|  && String.sub s (len - suffix_len) suffix_len = suffix
1361|
1362|let string_contains ~needle s =
1363|  let needle_len = String.length needle in
1364|  let len = String.length s in
1365|  if needle_len = 0 then true
1366|  else if needle_len > len then false
1367|  else
1368|    let rec loop i =
1369|      i + needle_len <= len
1370|      && (String.sub s i needle_len = needle || loop (i + 1))
1371|    in
1372|    loop 0
1373|
1374|let lean_identifier_char = function
1375|  | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '_' | '\'' -> true
1376|  | _ -> false
1377|
1378|let string_contains_lean_identifier ~needle s =
1379|  let needle_len = String.length needle in
1380|  let len = String.length s in
1381|  if needle_len = 0 then true
1382|  else if needle_len > len then false
1383|  else
1384|    let rec loop i =
1385|      if i + needle_len > len then
1386|        false
1387|      else if String.sub s i needle_len = needle then
1388|        let before_ok =
1389|          i = 0 || not (lean_identifier_char s.[i - 1])
1390|        in
1391|        let after_index = i + needle_len in
1392|        let after_ok =
1393|          after_index = len || not (lean_identifier_char s.[after_index])
1394|        in
1395|        (before_ok && after_ok) || loop (i + 1)
1396|      else
1397|        loop (i + 1)
1398|    in
1399|    loop 0
1400|
1401|let count_substring ~needle s =
1402|  let needle_len = String.length needle in
1403|  let len = String.length s in
1404|  if needle_len = 0 || needle_len > len then 0
1405|  else
1406|    let rec loop i acc =
1407|      if i + needle_len > len then acc
1408|      else if String.sub s i needle_len = needle then
1409|        loop (i + needle_len) (acc + 1)
(more lines below)
Read text file `src/blaster_theorem_internal.ml`.
(3039 line(s) above)
3040|    (diagnostic_theorem_name theorem.theorem_name "valid_context")
3041|    (diagnostic_definition_body (prop_conjunction valid_context))
3042|    theorem.theorem_name
3043|    (diagnostic_theorem_name theorem.theorem_name "source_hypotheses")
3044|    source_hypothesis_params
3045|    (diagnostic_definition_body (prop_conjunction source_hypotheses))
3046|    theorem.theorem_name
3047|    (diagnostic_theorem_name theorem.theorem_name "hypotheses")
3048|    source_hypothesis_params
3049|    (diagnostic_definition_body (prop_conjunction hypotheses))
3050|    theorem.theorem_name
3051|    (diagnostic_theorem_name theorem.theorem_name "goal")
3052|    goal_params
3053|    (diagnostic_definition_body (prop_conjunction [goal]))
3054|    theorem.theorem_name
3055|    (diagnostic_theorem_name theorem.theorem_name "obligation")
3056|    hypotheses_call
3057|    goal_call
3058|    hypothesis_projections
3059|
3060|let theorem_source ?(solver_timeout = 10) ~program applied_name theorem =
3061|  (* WO-D3: declaration names go through the lean_decl_name boundary.
3062|     Keyword collisions are rejected upstream by validate_theorem_names
3063|     (the manifest cannot record the escaped form), so this equals
3064|     lower_lean_name for every theorem that reaches emission; it stays
3065|     the single name-emission boundary should that gate ever be relaxed. *)
3066|  let theorem_name = lean_decl_name theorem.theorem_name in
3067|  let context_hypothesis = valid_context_hypothesis_lines ~program theorem in
3068|  let hypotheses_name =
3069|    diagnostic_theorem_name theorem.theorem_name "hypotheses"
3070|  in
3071|  let valid_context_name =
3072|    diagnostic_theorem_name theorem.theorem_name "valid_context"
3073|  in
3074|  let source_hypotheses_name =
3075|    diagnostic_theorem_name theorem.theorem_name "source_hypotheses"
3076|  in
3077|  let goal_name =
3078|    diagnostic_theorem_name theorem.theorem_name "goal"
3079|  in
3080|  let obligation_name =
3081|    diagnostic_theorem_name theorem.theorem_name "obligation"
3082|  in
3083|  let projection_facts =
3084|    theorem_projection_fact_lines ~program ~applied_name theorem
3085|  in
3086|  (* Unconditional ACCEPT residual: projection clear drops source hyps that
3087|     structural splits still simp. Residual is (lam _ unit) so isSuccessful is
3088|     trivial after dsimp — skip OCCURS list splits entirely (measured 2026-07-31:
3089|     pure ACCEPT + OCCURS splits after clear => Unknown identifier hSourceN).
3090|     Does NOT authorize product-closing defect fixtures by gutting PROCEDURE. *)
3091|  let structural_splits =
3092|    if entry_paragraph_is_unconditional_accept program then
3093|      ""
3094|    else
3095|      theorem_structural_split_lines ~program ~applied_name theorem
3096|  in
3097|  match theorem.conclusion with
3098|  | BlasterAcceptsImplies _ ->
3099|      Printf.sprintf
3100|        {|/--
3101|CABOL theorem `%s`.
3102|
3103|Source-level statement:
3104|  %s
3105|
3106|Expanded lowered obligation:
3107|  forall (ctx : ScriptContext),
3108|%s    isSuccessful (%s.prop ctx) ->
3109|    %s := by
3110|-/
3111|theorem %s :
3112|  forall (ctx : ScriptContext),
3113|    %s (isSuccessful (%s.prop ctx)) ctx := by
3114|  intro ctx
3115|  unfold %s
3116|  intro hHypotheses
3117|%s%s  -- Projection lemmas replace the older fully-expanded proof shape:
3118|  -- unfold %s
3119|  -- unfold %s
(more lines below)
{
  "chunk_id": "exec-12-1",
  "command": "grep -n \"is_data_constr_tag_function_name\\|is_data_constr_field_data_function_name\\|lean_bool_integer_function_name\\|let lean_data_operand\\|let lean_integer_operand\\|let lean_bool_integer\\|BlasterFunctionBoolIs\" src/*.ml | head -n 40",
  "description": "Locate chain-detection helpers",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "src/blaster_model_internal.ml:283:  | BlasterFunctionBoolIs (operand, expected) ->\nsrc/blaster_model_internal.ml:1183:  | BlasterFunctionBoolIs _\nsrc/blaster_operand_internal.ml:325:let lean_bool_integer_function_name name =\nsrc/blaster_operand_internal.ml:454:let is_data_constr_tag_function_name name =\nsrc/blaster_operand_internal.ml:459:let is_data_constr_field_data_function_name name =\nsrc/blaster_operand_internal.ml:543:let lean_integer_operand operand =\nsrc/blaster_operand_internal.ml:586:let lean_data_operand operand =\nsrc/blaster_operand_internal.ml:597:  match is_data_constr_field_data_function_name name, args with\nsrc/blaster_operand_internal.ml:1026:         lean_bool_integer_function_name name,\nsrc/blaster_operand_internal.ml:1457:  match (is_data_constr_tag_function_name name,\nsrc/blaster_operand_internal.ml:1620:  || is_data_constr_tag_function_name name\nsrc/blaster_operand_internal.ml:1669:    when is_data_constr_field_data_function_name name\nsrc/blaster_operand_internal.ml:1749:  else if is_data_constr_field_data_function_name name then\nsrc/blaster_operand_internal.ml:1810:    when is_data_constr_field_data_function_name name ->\nsrc/blaster_predicate_internal.ml:379:  | BlasterFunctionBoolIs (OpFunctionCall (name, args), expected) ->\nsrc/blaster_predicate_internal.ml:381:  | BlasterFunctionBoolIs (operand, _) ->\nsrc/blaster_theorem_internal.ml:308:      when is_data_constr_tag_function_name name ->\nsrc/blaster_theorem_internal.ml:311:           when is_data_constr_field_data_function_name inner_name\nsrc/blaster_theorem_internal.ml:324:         | BlasterFunctionBoolIs (OpFunctionCall (name, args), _)\nsrc/blaster_theorem_internal.ml:325:           when lean_bool_integer_function_name name <> None ->\nsrc/blaster_theorem_model_internal.ml:616:  | BlasterFunctionBoolIs (operand, _) ->\nsrc/blaster_theorem_model_internal.ml:631:         when Option.is_some (lean_bool_integer_function_name name) ->\nsrc/blaster_theorem_model_internal.ml:1336:            when Option.is_some (lean_bool_integer_function_name name) ->\nsrc/blaster_theorem_model_internal.ml:1545:            when is_data_constr_tag_function_name name ->\nsrc/blaster_theorem_model_internal.ml:1554:            when is_data_constr_field_data_function_name name\nsrc/blaster_theorem_model_internal.ml:1876:  | BlasterFunctionBoolIs _\nsrc/blaster_validation_internal.ml:73:    when is_data_constr_field_data_function_name name ->\nsrc/blaster_validation_internal.ml:663:      if is_data_constr_tag_function_name name then begin\nsrc/blaster_validation_internal.ml:1024:    when is_data_constr_field_data_function_name name ->\nsrc/blaster_validation_internal.ml:1241:    when Option.is_some (lean_bool_integer_function_name name) ->\nsrc/blaster_validation_internal.ml:1421:    when is_data_constr_field_data_function_name name ->\nsrc/blaster_validation_internal.ml:1575:    | BlasterFunctionBoolIs (operand, _) ->\n",
  "original_output_bytes": 2909,
  "original_output_tokens": 728,
  "truncated": false
}
Read text file `src/blaster_operand_internal.ml`.
(299 line(s) above)
300|  | "EQ-BYTES" | "EQ_BYTES"
301|  | "EQUALS-BYTES" | "EQUALS_BYTES" ->
302|      Some "equalsByteString"
303|  | "LT-BYTESTRING" | "LT_BYTESTRING"
304|  | "LESS-THAN-BYTESTRING" | "LESS_THAN_BYTESTRING"
305|  | "LT-BYTES" | "LT_BYTES"
306|  | "LESS-THAN-BYTES" | "LESS_THAN_BYTES" ->
307|      Some "lessThanByteString"
308|  | "LE-BYTESTRING" | "LE_BYTESTRING"
309|  | "LESS-THAN-EQUALS-BYTESTRING"
310|  | "LESS_THAN_EQUALS_BYTESTRING"
311|  | "LESS-THAN-OR-EQUAL-BYTESTRING"
312|  | "LESS_THAN_OR_EQUAL_BYTESTRING"
313|  | "LESS-THAN-EQUAL-BYTESTRING"
314|  | "LESS_THAN_EQUAL_BYTESTRING"
315|  | "LE-BYTES" | "LE_BYTES"
316|  | "LESS-THAN-EQUALS-BYTES"
317|  | "LESS_THAN_EQUALS_BYTES"
318|  | "LESS-THAN-OR-EQUAL-BYTES"
319|  | "LESS_THAN_OR_EQUAL_BYTES"
320|  | "LESS-THAN-EQUAL-BYTES"
321|  | "LESS_THAN_EQUAL_BYTES" ->
322|      Some "lessThanEqualsByteString"
323|  | _ -> None
324|
325|let lean_bool_integer_function_name name =
326|  match String.uppercase_ascii name with
327|  | "EQ-INTEGER" | "EQ_INTEGER"
328|  | "EQUALS-INTEGER" | "EQUALS_INTEGER" ->
329|      Some `Equals
330|  | "LT-INTEGER" | "LT_INTEGER"
331|  | "LESS-THAN-INTEGER" | "LESS_THAN_INTEGER" ->
332|      Some `LessThan
333|  | "LE-INTEGER" | "LE_INTEGER"
334|  | "LESS-THAN-EQUALS-INTEGER"
335|  | "LESS_THAN_EQUALS_INTEGER"
336|  | "LESS-THAN-OR-EQUAL-INTEGER"
337|  | "LESS_THAN_OR_EQUAL_INTEGER"
338|  | "LESS-THAN-EQUAL-INTEGER"
339|  | "LESS_THAN_EQUAL_INTEGER" ->
340|      Some `LessThanEquals
341|  | _ -> None
342|
343|let lean_bool_data_function_name name =
344|  match String.uppercase_ascii name with
345|  | "EQ-DATA" | "EQ_DATA"
346|  | "EQUALS-DATA" | "EQUALS_DATA"
347|  | "DATA-EQUALS" | "DATA_EQUALS" ->
348|      Some "equalsData"
349|  | _ -> None
350|
351|let lean_signature_bool_function_name name =
352|  match String.uppercase_ascii name with
353|  | "VERIFY-ED25519" | "VERIFY_ED25519"
354|  | "VERIFY-ED25519-SIGNATURE" | "VERIFY_ED25519_SIGNATURE" ->
355|      Some "PlutusCore.Crypto.Ed25519.verifyEd25519Signature"
356|  | "VERIFY-ECDSA-SECP256K1-SIGNATURE"
357|  | "VERIFY_ECDSA_SECP256K1_SIGNATURE" ->
358|      Some "PlutusCore.Crypto.Secp256k1.verifyEcdsaSecp256k1Signature"
359|  | "VERIFY-SCHNORR-SECP256K1-SIGNATURE"
360|  | "VERIFY_SCHNORR_SECP256K1_SIGNATURE" ->
361|      Some "PlutusCore.Crypto.Secp256k1.verifySchnorrSecp256k1Signature"
362|  | _ -> None
363|
364|let is_bls_g1_uncompress_function_name name =
365|  match String.uppercase_ascii name with
366|  | "BLS12-381-G1-UNCOMPRESS" | "BLS12_381_G1_UNCOMPRESS" -> true
367|  | _ -> false
368|
369|let is_bls_g1_compress_function_name name =
370|  match String.uppercase_ascii name with
371|  | "BLS12-381-G1-COMPRESS" | "BLS12_381_G1_COMPRESS" -> true
372|  | _ -> false
373|
374|let is_bls_g1_hash_to_group_function_name name =
375|  match String.uppercase_ascii name with
376|  | "BLS12-381-G1-HASHTOGROUP" | "BLS12_381_G1_HASHTOGROUP" -> true
377|  | _ -> false
378|
379|let is_bls_g1_add_function_name name =
380|  match String.uppercase_ascii name with
381|  | "BLS12-381-G1-ADD" | "BLS12_381_G1_ADD" -> true
382|  | _ -> false
383|
384|let is_bls_g1_neg_function_name name =
385|  match String.uppercase_ascii name with
386|  | "BLS12-381-G1-NEG" | "BLS12_381_G1_NEG" -> true
387|  | _ -> false
388|
389|let is_bls_g1_scalar_mul_function_name name =
390|  match String.uppercase_ascii name with
391|  | "BLS12-381-G1-SCALARMUL" | "BLS12_381_G1_SCALARMUL" -> true
392|  | _ -> false
393|
394|let is_bls_g1_equal_function_name name =
395|  match String.uppercase_ascii name with
396|  | "BLS12-381-G1-EQUAL" | "BLS12_381_G1_EQUAL" -> true
397|  | _ -> false
398|
399|let is_bls_g2_uncompress_function_name name =
400|  match String.uppercase_ascii name with
401|  | "BLS12-381-G2-UNCOMPRESS" | "BLS12_381_G2_UNCOMPRESS" -> true
402|  | _ -> false
403|
404|let is_bls_g2_compress_function_name name =
405|  match String.uppercase_ascii name with
406|  | "BLS12-381-G2-COMPRESS" | "BLS12_381_G2_COMPRESS" -> true
407|  | _ -> false
408|
409|let is_bls_g2_hash_to_group_function_name name =
410|  match String.uppercase_ascii name with
411|  | "BLS12-381-G2-HASHTOGROUP" | "BLS12_381_G2_HASHTOGROUP" -> true
412|  | _ -> false
413|
414|let is_bls_g2_add_function_name name =
415|  match String.uppercase_ascii name with
416|  | "BLS12-381-G2-ADD" | "BLS12_381_G2_ADD" -> true
417|  | _ -> false
418|
419|let is_bls_g2_neg_function_name name =
420|  match String.uppercase_ascii name with
421|  | "BLS12-381-G2-NEG" | "BLS12_381_G2_NEG" -> true
422|  | _ -> false
423|
424|let is_bls_g2_scalar_mul_function_name name =
425|  match String.uppercase_ascii name with
426|  | "BLS12-381-G2-SCALARMUL" | "BLS12_381_G2_SCALARMUL" -> true
427|  | _ -> false
428|
429|let is_bls_g2_equal_function_name name =
430|  match String.uppercase_ascii name with
431|  | "BLS12-381-G2-EQUAL" | "BLS12_381_G2_EQUAL" -> true
432|  | _ -> false
433|
434|let is_bls_miller_loop_function_name name =
435|  match String.uppercase_ascii name with
436|  | "BLS12-381-MILLERLOOP" | "BLS12_381_MILLERLOOP" -> true
437|  | _ -> false
438|
439|let is_bls_mul_ml_result_function_name name =
440|  match String.uppercase_ascii name with
441|  | "BLS12-381-MULMLRESULT" | "BLS12_381_MULMLRESULT" -> true
442|  | _ -> false
443|
444|let is_bls_final_verify_function_name name =
445|  match String.uppercase_ascii name with
446|  | "BLS12-381-FINALVERIFY" | "BLS12_381_FINALVERIFY" -> true
447|  | _ -> false
448|
449|let is_bls_bool_function_name name =
450|  is_bls_g1_equal_function_name name
451|  || is_bls_g2_equal_function_name name
452|  || is_bls_final_verify_function_name name
453|
454|let is_data_constr_tag_function_name name =
455|  match String.uppercase_ascii name with
456|  | "DATA-CONSTR-TAG" | "DATA_CONSTR_TAG" -> true
457|  | _ -> false
458|
459|let is_data_constr_field_data_function_name name =
460|  match String.uppercase_ascii name with
461|  | "DATA-CONSTR-FIELD-DATA" | "DATA_CONSTR_FIELD_DATA" -> true
462|  | _ -> false
463|
464|let is_data_constr_field_int_function_name name =
465|  match String.uppercase_ascii name with
466|  | "DATA-CONSTR-FIELD-INT" | "DATA_CONSTR_FIELD_INT" -> true
467|  | _ -> false
468|
469|let is_data_constr_field_bytes_function_name name =
470|  match String.uppercase_ascii name with
471|  | "DATA-CONSTR-FIELD-BYTES" | "DATA_CONSTR_FIELD_BYTES" -> true
472|  | _ -> false
473|
474|let show_blaster_parameter_kind = function
475|  | BlasterParameterPubKeyHash -> "PUBKEY-HASH"
476|  | BlasterParameterBytes -> "BYTESTRING"
477|  | BlasterParameterTokenName -> "TOKEN-NAME"
478|  | BlasterParameterInteger -> "INTEGER"
479|  | BlasterParameterData -> "DATA"
480|  | BlasterParameterAddress -> "ADDRESS"
481|  | BlasterParameterScriptHash -> "SCRIPT-HASH"
482|  | BlasterParameterDatumHash -> "DATUM-HASH"
483|  | BlasterParameterTxOutRef -> "UTXO-REFERENCE"
484|
485|let lean_type_of_blaster_parameter_kind = function
486|  | BlasterParameterPubKeyHash -> "PubKeyHash"
487|  | BlasterParameterBytes -> "CurrencySymbol"
488|  | BlasterParameterTokenName -> "TokenName"
489|  | BlasterParameterInteger -> "Integer"
490|  | BlasterParameterData -> "Data"
491|  | BlasterParameterAddress -> "Data"
492|  | BlasterParameterScriptHash -> "ScriptHash"
493|  | BlasterParameterDatumHash -> "DatumHash"
494|  | BlasterParameterTxOutRef -> "TxOutRef"
495|
496|let external_parameter_placeholder_name parameter =
497|  let operand = OpIdentifier parameter.blaster_parameter_name in
498|  match parameter.blaster_parameter_kind with
499|  | BlasterParameterPubKeyHash -> placeholder_pubkey_operand_name operand
500|  | BlasterParameterBytes -> placeholder_bytes_operand_name operand
501|  | BlasterParameterTokenName -> placeholder_token_name_operand_name operand
502|  | BlasterParameterInteger -> placeholder_integer_operand_name operand
503|  | BlasterParameterData -> placeholder_data_operand_name operand
504|  | BlasterParameterAddress -> placeholder_data_operand_name operand
505|  | BlasterParameterScriptHash -> placeholder_script_hash_operand_name operand
506|  | BlasterParameterDatumHash -> placeholder_datum_hash_operand_name operand
507|  | BlasterParameterTxOutRef -> placeholder_utxo_operand_name operand
508|
509|let blaster_theorem_parameters program =
510|  program.verification.node.blaster_theorems
511|  |> List.concat_map (fun theorem -> theorem.node.theorem_parameters)
512|
513|let external_parameter_kind_of_operand program = function
514|  | OpIdentifier id ->
515|      blaster_theorem_parameters program
516|      |> List.find_map (fun parameter ->
517|           if String.uppercase_ascii parameter.blaster_parameter_name =
518|              String.uppercase_ascii id then
519|             Some parameter.blaster_parameter_kind
520|           else
521|             None)
522|  | _ -> None
523|
524|let external_parameter_kind_of_theorem theorem = function
525|  | OpIdentifier id ->
526|      theorem.theorem_parameters
527|      |> List.find_map (fun parameter ->
528|           if String.uppercase_ascii parameter.blaster_parameter_name =
529|              String.uppercase_ascii id then
530|             Some parameter.blaster_parameter_kind
531|           else
532|             None)
533|  | _ -> None
534|
535|let fail_external_parameter_type ~operand ~expected actual =
536|  failwith
537|    (Printf.sprintf
538|       "Blaster theorem parameter %s is declared USAGE %s, but is used as %s"
539|       (show_operand operand)
540|       (show_blaster_parameter_kind actual)
541|       expected)
542|
543|let lean_integer_operand operand =
544|  match operand with
545|  | OpInteger n -> string_of_int n
546|  | _ -> placeholder_integer_operand_name operand ^ " ctx"
547|
548|let lean_bytes_operand operand =
549|  match operand with
550|  | OpLiteral s -> lean_string s
551|  | OpIdentifier _ when current_policy_id_operand operand ->
552|      Printf.sprintf
553|        "(match ownCurrencySymbol ctx with | some cs => cs | none => %s)"
554|        (lean_string "")
555|  | OpInteger _ ->
556|      failwith
557|        (Printf.sprintf
558|           "Blaster theorem operand %s is used as bytes, but integer literals are not bytes"
559|           (show_operand operand))
560|  | _ -> placeholder_bytes_operand_name operand ^ " ctx"
561|
562|let lean_raw_bytes_operand operand =
563|  match operand with
564|  | OpLiteral s -> lean_string s
565|  | OpInteger _ ->
566|      failwith
567|        (Printf.sprintf
568|           "Blaster theorem operand %s is used as bytes, but integer literals are not bytes"
569|           (show_operand operand))
570|  | _ -> Printf.sprintf "(%s ctx).data" (placeholder_bytes_operand_name operand)
571|
572|let lean_token_name_operand operand =
573|  match operand with
574|  | OpLiteral s -> lean_string s
575|  | OpInteger _ ->
576|      failwith
577|        (Printf.sprintf
578|           "Blaster theorem operand %s is used as TokenName, but integer literals are not token names"
579|           (show_operand operand))
580|  | _ -> placeholder_token_name_operand_name operand ^ " ctx"
581|
582|let is_empty_literal_operand = function
583|  | OpLiteral "" -> true
584|  | _ -> false
585|
586|let lean_data_operand operand =
587|  match operand with
588|  | OpLiteral s -> "Data.B " ^ lean_string s
589|  | OpInteger n -> "Data.I " ^ string_of_int n
590|  | _ -> placeholder_data_operand_name operand ^ " ctx"
591|
592|let lean_contextual_function_body expr =
593|  if string_contains ~needle:"ctx" expr then expr
594|  else "let _ctx := ctx\n  " ^ expr
595|
596|let lean_data_constr_field_data_expr name args =
597|  match is_data_constr_field_data_function_name name, args with
598|  | true, [data_arg; OpInteger index] when index >= 0 ->
599|      (* WO-D2b: cabolDataConstrFieldData is Option-totalled (no
(more lines below)
Read text file `src/blaster_operand_internal.ml`.
(598 line(s) above)
599|      (* WO-D2b: cabolDataConstrFieldData is Option-totalled (no
600|         Constr-0/[] default); the typed Data position carries an explicit
601|         some/none channel with the historical typed guard arm. *)
602|      Printf.sprintf
603|        "(match cabolDataConstrFieldData (%s) %d with\n   | some value => value\n   | none => Data.Constr 0 [])"
604|        (lean_data_operand data_arg)
605|        index
606|  | true, [_; OpInteger _] ->
607|      failwith
608|        (Printf.sprintf
609|           "Blaster theorem FUNCTION %s field index must be non-negative when used as a Data theorem operand"
610|           name)
611|  | true, [_; _] ->
612|      failwith
613|        (Printf.sprintf
614|           "Blaster theorem FUNCTION %s field index must be a non-negative integer literal when used as a Data theorem operand"
615|           name)
616|  | true, _ ->
617|      failwith
618|        (Printf.sprintf
619|           "Blaster theorem FUNCTION %s expects 2 arguments when used as a Data theorem operand"
620|           name)
621|  | false, _ ->
622|      failwith
623|        (Printf.sprintf
624|           "Blaster theorem FUNCTION %s is not yet supported by Blaster theorem lowering"
625|           name)
626|
627|let lean_data_constr_field_bytes_expr name args =
628|  match is_data_constr_field_bytes_function_name name, args with
629|  | true, [data_arg; OpInteger index] when index >= 0 ->
630|      (* WO-D2b: cabolDataConstrFieldBytes is Option-totalled (no ""
631|         default); the typed CurrencySymbol position carries an explicit
632|         some/none channel with the historical typed guard arm. *)
633|      Printf.sprintf
634|        "(match cabolDataConstrFieldBytes (%s) %d with\n   | some value => value\n   | none => \"\")"
635|        (lean_data_operand data_arg)
636|        index
637|  | true, [_; OpInteger _] ->
638|      failwith
639|        (Printf.sprintf
640|           "Blaster theorem FUNCTION %s field index must be non-negative when used as a byte-string theorem operand"
641|           name)
642|  | true, [_; _] ->
643|      failwith
644|        (Printf.sprintf
645|           "Blaster theorem FUNCTION %s field index must be a non-negative integer literal when used as a byte-string theorem operand"
646|           name)
647|  | true, _ ->
648|      failwith
649|        (Printf.sprintf
650|           "Blaster theorem FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
651|           name)
652|  | false, _ ->
653|      failwith
654|        (Printf.sprintf
655|           "Blaster theorem FUNCTION %s is not yet supported by Blaster theorem lowering"
656|           name)
657|
658|let lean_bls_bind2 left_expr right_expr result_expr =
659|  Printf.sprintf
660|    "(match %s with\n   | Except.ok left =>\n     match %s with\n     | Except.ok right => Except.ok (%s)\n     | Except.error err => Except.error err\n   | Except.error err => Except.error err)"
661|    left_expr
662|    right_expr
663|    result_expr
664|
665|let rec lean_byte_function_expr name args =
666|  if is_bls_g1_compress_function_name name then begin
667|    match args with
668|    | [arg] ->
669|        Printf.sprintf
670|          "(match %s with\n   | Except.ok value => PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_compress value\n   | Except.error _ => \"\")"
671|          (lean_bls_g1_except_expr arg)
672|    | _ ->
673|        failwith
674|          (Printf.sprintf
675|             "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
676|             name)
677|  end else if is_bls_g2_compress_function_name name then begin
678|    match args with
679|    | [arg] ->
680|        Printf.sprintf
681|          "(match %s with\n   | Except.ok value => PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_compress value\n   | Except.error _ => \"\")"
682|          (lean_bls_g2_except_expr arg)
683|    | _ ->
684|        failwith
685|          (Printf.sprintf
686|             "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
687|             name)
688|  end else
689|    match (lean_hash_function_name name,
690|           is_serialise_data_function_name name,
691|           is_append_bytestring_function_name name,
692|           is_slice_bytestring_function_name name,
693|           is_data_constr_field_bytes_function_name name,
694|           is_integer_to_bytestring_function_name name,
695|           is_cons_bytestring_function_name name,
696|           is_replicate_byte_function_name name,
697|           lean_binary_bitwise_bytestring_function_name name,
698|           is_complement_bytestring_function_name name,
699|           lean_integer_shift_bytestring_function_name name,
700|           is_write_bit_bytestring_function_name name,
701|           is_un_b_data_function_name name,
702|           args) with
703|  | Some lean_name, _, _, _, _, _, _, _, _, _, _, _, _, [arg] ->
704|      Printf.sprintf "%s (%s)" lean_name (lean_bytes_operand arg)
705|  | Some _, _, _, _, _, _, _, _, _, _, _, _, _, _ ->
706|      failwith
707|        (Printf.sprintf
708|           "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
709|           name)
710|  | None, true, _, _, _, _, _, _, _, _, _, _, _, [arg] ->
711|      Printf.sprintf "cabolSerialiseData (%s)" (lean_data_operand arg)
712|  | None, true, _, _, _, _, _, _, _, _, _, _, _, _ ->
713|      failwith
714|        (Printf.sprintf
715|           "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
716|           name)
717|  | None, false, true, _, _, _, _, _, _, _, _, _, _, [left; right] ->
718|      Printf.sprintf "appendByteString (%s) (%s)"
719|        (lean_bytes_operand left)
720|        (lean_bytes_operand right)
721|  | None, false, true, _, _, _, _, _, _, _, _, _, _, _ ->
722|      failwith
723|        (Printf.sprintf
724|           "Blaster theorem FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
725|           name)
726|  | None, false, false, true, _, _, _, _, _, _, _, _,
727|    _, [start; length; bytes_arg] ->
728|      Printf.sprintf "sliceByteString (%s) (%s) (%s)"
729|        (lean_integer_operand start)
730|        (lean_integer_operand length)
731|        (lean_bytes_operand bytes_arg)
732|  | None, false, false, true, _, _, _, _, _, _, _, _, _, _ ->
733|      failwith
734|        (Printf.sprintf
735|           "Blaster theorem FUNCTION %s expects 3 arguments when used as a byte-string theorem operand"
736|           name)
737|  | None, false, false, false, true, _, _, _, _, _, _, _, _, _ ->
738|      lean_data_constr_field_bytes_expr name args
739|  | None, false, false, false, false, true, _, _, _, _, _, _,
740|    _, [OpBool endian; size; value] ->
741|      Printf.sprintf
742|        "(match integerToByteString %s (%s) (%s) with\n   | .ok value => value\n   | .error _ => \"\")"
743|        (if endian then "true" else "false")
744|        (lean_integer_operand size)
745|        (lean_integer_operand value)
746|  | None, false, false, false, false, true, _, _, _, _, _, _, _, [_; _; _] ->
747|      failwith
748|        (Printf.sprintf
749|           "Blaster theorem FUNCTION %s endianness argument must be TRUE or FALSE when used as a byte-string theorem operand"
750|           name)
751|  | None, false, false, false, false, true, _, _, _, _, _, _, _, _ ->
752|      failwith
753|        (Printf.sprintf
754|           "Blaster theorem FUNCTION %s expects 3 arguments when used as a byte-string theorem operand"
755|           name)
756|  | None, false, false, false, false, false, true, _, _, _, _, _,
757|    _, [byte; bytes_arg] ->
758|      Printf.sprintf
759|        "(match consByteStringV2 (%s) (%s) with\n   | .ok value => value\n   | .error _ => \"\")"
760|        (lean_integer_operand byte)
761|        (lean_bytes_operand bytes_arg)
762|  | None, false, false, false, false, false, true, _, _, _, _, _, _, _ ->
763|      failwith
764|        (Printf.sprintf
765|           "Blaster theorem FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
766|           name)
767|  | None, false, false, false, false, false, false, true, _, _, _, _,
768|    _, [length; byte] ->
769|      Printf.sprintf
770|        "(match replicateByte (%s) (%s) with\n   | .ok value => value\n   | .error _ => \"\")"
771|        (lean_integer_operand length)
772|        (lean_integer_operand byte)
773|  | None, false, false, false, false, false, false, true, _, _, _, _, _, _ ->
774|      failwith
775|        (Printf.sprintf
776|           "Blaster theorem FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
777|           name)
778|  | None, false, false, false, false, false, false, false,
779|    Some lean_name, _, _, _, _, [OpBool extend; left; right] ->
780|      Printf.sprintf "%s %s (%s) (%s)"
781|        lean_name
782|        (if extend then "true" else "false")
783|        (lean_raw_bytes_operand left)
784|        (lean_raw_bytes_operand right)
785|  | None, false, false, false, false, false, false, false,
786|    Some _, _, _, _, _, [_; _; _] ->
787|      failwith
788|        (Printf.sprintf
789|           "Blaster theorem FUNCTION %s extension argument must be TRUE or FALSE when used as a byte-string theorem operand"
790|           name)
791|  | None, false, false, false, false, false, false, false,
792|    Some _, _, _, _, _, _ ->
793|      failwith
794|        (Printf.sprintf
795|           "Blaster theorem FUNCTION %s expects 3 arguments when used as a byte-string theorem operand"
796|           name)
797|  | None, false, false, false, false, false, false, false,
798|    None, true, _, _, _, [bytes_arg] ->
799|      Printf.sprintf "complementByteString (%s)"
800|        (lean_raw_bytes_operand bytes_arg)
801|  | None, false, false, false, false, false, false, false,
802|    None, true, _, _, _, _ ->
803|      failwith
804|        (Printf.sprintf
805|           "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
806|           name)
807|  | None, false, false, false, false, false, false, false,
808|    None, false, Some lean_name, _, _, [bytes_arg; amount] ->
809|      Printf.sprintf "%s (%s) (%s)"
810|        lean_name
811|        (lean_raw_bytes_operand bytes_arg)
812|        (lean_integer_operand amount)
813|  | None, false, false, false, false, false, false, false,
814|    None, false, Some _, _, _, _ ->
815|      failwith
816|        (Printf.sprintf
817|           "Blaster theorem FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
818|           name)
(more lines below)
Read text file `src/blaster_operand_internal.ml`.
(1439 line(s) above)
1440|         | Some limit ->
1441|             Printf.sprintf
1442|               "cabolInputsAtAddressLovelaceAtLeastCountBounded %d (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
1443|               limit
1444|               (lean_data_operand address)
1445|               (lean_integer_operand minimum)
1446|         | None ->
1447|             Printf.sprintf
1448|               "cabolInputsAtAddressLovelaceAtLeastCount (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
1449|               (lean_data_operand address)
1450|               (lean_integer_operand minimum))
1451|    | _ ->
1452|        failwith
1453|          (Printf.sprintf
1454|             "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
1455|             name)
1456|  end else
1457|  match (is_data_constr_tag_function_name name,
1458|         is_data_constr_field_int_function_name name,
1459|         is_length_bytestring_function_name name,
1460|         is_bytestring_to_integer_function_name name,
1461|         is_index_bytestring_function_name name,
1462|         is_tx_valid_from_function_name name,
1463|         is_tx_valid_to_function_name name,
1464|         lean_binary_integer_function_name name,
1465|         is_un_i_data_function_name name,
1466|         args) with
1467|  | true, _, _, _, _, _, _, _, _, [arg] ->
1468|      (* WO-D2b: cabolDataConstrTag is Option-totalled (no 0 default); the
1469|         typed Integer position carries an explicit some/none channel with
1470|         the historical typed guard arm. *)
1471|      Printf.sprintf
1472|        "(match cabolDataConstrTag (%s) with\n   | some value => value\n   | none => 0)"
1473|        (lean_data_operand arg)
1474|  | true, _, _, _, _, _, _, _, _, _ ->
1475|      failwith
1476|        (Printf.sprintf
1477|           "Blaster theorem FUNCTION %s expects 1 argument when used as an integer theorem operand"
1478|           name)
1479|  | false, true, _, _, _, _, _, _, _, [data_arg; OpInteger index]
1480|    when index >= 0 ->
1481|      (* WO-D2b: cabolDataConstrFieldInteger is Option-totalled (no 0
1482|         default); the typed Integer position carries an explicit
1483|         some/none channel with the historical typed guard arm. *)
1484|      Printf.sprintf
1485|        "(match cabolDataConstrFieldInteger (%s) %d with\n   | some value => value\n   | none => 0)"
1486|        (lean_data_operand data_arg)
1487|        index
1488|  | false, true, _, _, _, _, _, _, _, [_; OpInteger _] ->
1489|      failwith
1490|        (Printf.sprintf
1491|           "Blaster theorem FUNCTION %s field index must be non-negative when used as an integer theorem operand"
1492|           name)
1493|  | false, true, _, _, _, _, _, _, _, [_; _] ->
1494|      failwith
1495|        (Printf.sprintf
1496|           "Blaster theorem FUNCTION %s field index must be a non-negative integer literal when used as an integer theorem operand"
1497|           name)
1498|  | false, true, _, _, _, _, _, _, _, _ ->
1499|      failwith
1500|        (Printf.sprintf
1501|           "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
1502|           name)
1503|  | false, false, true, _, _, _, _, _, _, [arg] ->
1504|      Printf.sprintf "lengthOfByteString (%s)" (lean_bytes_operand arg)
1505|  | false, false, true, _, _, _, _, _, _, _ ->
1506|      failwith
1507|        (Printf.sprintf
1508|           "Blaster theorem FUNCTION %s expects 1 argument when used as an integer theorem operand"
1509|           name)
1510|  | false, false, false, true, _, _, _, _, _, [OpBool endian; bytes_arg] ->
1511|      Printf.sprintf "byteStringToInteger %s (%s)"
1512|        (if endian then "true" else "false")
1513|        (lean_raw_bytes_operand bytes_arg)
1514|  | false, false, false, true, _, _, _, _, _, [_; _] ->
1515|      failwith
1516|        (Printf.sprintf
1517|           "Blaster theorem FUNCTION %s endianness argument must be TRUE or FALSE when used as an integer theorem operand"
1518|           name)
1519|  | false, false, false, true, _, _, _, _, _, _ ->
1520|      failwith
1521|        (Printf.sprintf
1522|           "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
1523|           name)
1524|  | false, false, false, false, true, _, _, _, _, [bytes_arg; index] ->
1525|      (* WO-D2b: the out-of-range byte-index failure is preserved as
1526|         `none` (no `.error _ => 0` substitution); the typed Integer
1527|         position unwraps through an explicit some/none channel. *)
1528|      Printf.sprintf
1529|        "(match (match indexByteString (%s) (%s) with\n        | .ok value => some value\n        | .error _ => none) with\n   | some value => value\n   | none => 0)"
1530|        (lean_bytes_operand bytes_arg)
1531|        (lean_integer_operand index)
1532|  | false, false, false, false, true, _, _, _, _, _ ->
1533|      failwith
1534|        (Printf.sprintf
1535|           "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
1536|           name)
1537|  | false, false, false, false, false, true, _, _, _, [] ->
1538|      "(match cabolFiniteLowerBoundStartFromData ctx.scriptContextTxInfo.txInfoValidRange with\n   | some start => start\n   | none => 0)"
1539|  | false, false, false, false, false, true, _, _, _, _ ->
1540|      failwith
1541|        (Printf.sprintf
1542|           "Blaster theorem FUNCTION %s expects 0 arguments when used as an integer theorem operand"
1543|           name)
1544|  | false, false, false, false, false, false, true, _, _, [] ->
1545|      "(match cabolFiniteUpperBoundEndFromData ctx.scriptContextTxInfo.txInfoValidRange with\n   | some finish => finish\n   | none => 0)"
1546|  | false, false, false, false, false, false, true, _, _, _ ->
1547|      failwith
1548|        (Printf.sprintf
1549|           "Blaster theorem FUNCTION %s expects 0 arguments when used as an integer theorem operand"
1550|           name)
1551|  | false, false, false, false, false, false, false, Some lean_name,
1552|    _, [left; right] ->
1553|      let expr =
1554|        Printf.sprintf "%s (%s) (%s)"
1555|          lean_name
1556|          (lean_integer_operand left)
1557|          (lean_integer_operand right)
1558|      in
1559|      if binary_integer_function_returns_except name then
1560|        (* WO-D2b: the divide-family failure (e.g. division by zero) is
1561|           preserved as `none` (no `.error _ => 0` substitution); the
1562|           typed Integer position unwraps through an explicit some/none
1563|           channel. *)
1564|        Printf.sprintf
1565|          "(match (match %s with\n        | .ok value => some value\n        | .error _ => none) with\n   | some value => value\n   | none => 0)"
1566|          expr
1567|      else expr
1568|  | false, false, false, false, false, false, false, Some _, _, _ ->
1569|      failwith
1570|        (Printf.sprintf
1571|           "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
1572|           name)
1573|  | false, false, false, false, false, false, false, None, true, [arg] ->
1574|      (* WO-D2b: cabolUnIData is Option-totalled (no 0 default); the typed
1575|         Integer position carries an explicit some/none channel with the
1576|         historical typed guard arm. *)
1577|      Printf.sprintf
1578|        "(match cabolUnIData (%s) with\n   | some value => value\n   | none => 0)"
1579|        (lean_data_operand arg)
1580|  | false, false, false, false, false, false, false, None, true, _ ->
1581|      failwith
1582|        (Printf.sprintf
1583|           "Blaster theorem FUNCTION %s expects 1 argument when used as an integer theorem operand"
1584|           name)
1585|  | false, false, false, false, false, false, false, None, false, _ ->
1586|      failwith
1587|        (Printf.sprintf
1588|           "Blaster theorem FUNCTION %s is not yet supported by Blaster theorem lowering"
1589|           name)
1590|
1591|let is_byte_theorem_operand_function_name name =
1592|  Option.is_some (lean_hash_function_name name)
1593|  || is_serialise_data_function_name name
1594|  || is_append_bytestring_function_name name
1595|  || is_slice_bytestring_function_name name
1596|  || is_data_constr_field_bytes_function_name name
1597|  || is_integer_to_bytestring_function_name name
1598|  || is_cons_bytestring_function_name name
1599|  || is_replicate_byte_function_name name
1600|  || Option.is_some (lean_binary_bitwise_bytestring_function_name name)
1601|  || is_complement_bytestring_function_name name
1602|  || Option.is_some (lean_integer_shift_bytestring_function_name name)
1603|  || is_write_bit_bytestring_function_name name
1604|  || is_bls_g1_compress_function_name name
1605|  || is_bls_g2_compress_function_name name
1606|  || is_un_b_data_function_name name
1607|
1608|let is_integer_theorem_operand_function_name name =
1609|  is_indexed_value_asset_function_name name
1610|  || is_value_of_mint_asset_function_name name
1611|  || is_value_spent_of_asset_function_name name
1612|  || is_value_paid_to_pubkey_function_name name
1613|  || is_count_signatures_in_function_name name
1614|  || is_count_tx_at_script_function_name name
1615|  || is_sum_value_at_script_function_name name
1616|  || is_sum_output_value_at_address_function_name name
1617|  || is_sum_input_value_at_address_function_name name
1618|  || is_count_tx_outputs_at_address_lovelace_at_least_function_name name
1619|  || is_count_tx_inputs_at_address_lovelace_at_least_function_name name
1620|  || is_data_constr_tag_function_name name
1621|  || is_data_constr_field_int_function_name name
1622|  || is_length_bytestring_function_name name
1623|  || is_bytestring_to_integer_function_name name
1624|  || is_index_bytestring_function_name name
1625|  || is_tx_valid_from_function_name name
1626|  || is_tx_valid_to_function_name name
1627|  || Option.is_some (lean_binary_integer_function_name name)
1628|  || is_un_i_data_function_name name
1629|
1630|let is_contextual_integer_function_name name =
1631|  is_indexed_value_asset_function_name name
1632|  || is_value_of_mint_asset_function_name name
1633|  || is_value_spent_of_asset_function_name name
1634|  || is_value_paid_to_pubkey_function_name name
1635|  || is_count_signatures_in_function_name name
1636|  || is_count_tx_at_script_function_name name
1637|  || is_sum_value_at_script_function_name name
1638|  || is_sum_output_value_at_address_function_name name
1639|  || is_sum_input_value_at_address_function_name name
1640|  || is_count_tx_outputs_at_address_lovelace_at_least_function_name name
1641|  || is_count_tx_inputs_at_address_lovelace_at_least_function_name name
1642|
1643|let rec is_late_integer_operand = function
1644|  | OpFunctionCall (name, args) ->
1645|      is_contextual_integer_function_name name
1646|      || List.exists is_late_integer_operand args
1647|  | _ -> false
1648|
1649|let rec is_integer_dependent_byte_operand = function
1650|  | OpFunctionCall (name, args) ->
1651|      is_integer_to_bytestring_function_name name
1652|      || is_slice_bytestring_function_name name
1653|      || is_cons_bytestring_function_name name
1654|      || is_replicate_byte_function_name name
1655|      || Option.is_some (lean_integer_shift_bytestring_function_name name)
1656|      || is_write_bit_bytestring_function_name name
1657|      || is_bls_g1_scalar_mul_function_name name
1658|      || is_bls_g2_scalar_mul_function_name name
1659|      || List.exists is_integer_dependent_operand args
(more lines below)
Read text file `src/blaster_operand_internal.ml`.
(1659 line(s) above)
1660|  | _ -> false
1661|
1662|and is_integer_dependent_operand = function
1663|  | OpFunctionCall (name, _) when is_integer_theorem_operand_function_name name ->
1664|      true
1665|  | OpFunctionCall (name, _) as operand
1666|    when is_byte_theorem_operand_function_name name ->
1667|      is_integer_dependent_byte_operand operand
1668|  | OpFunctionCall (name, args)
1669|    when is_data_constr_field_data_function_name name
1670|      || is_bls_g1_uncompress_function_name name
1671|      || is_bls_g1_hash_to_group_function_name name
1672|      || is_bls_g1_add_function_name name
1673|      || is_bls_g1_neg_function_name name
1674|      || is_bls_g1_scalar_mul_function_name name
1675|      || is_bls_g2_uncompress_function_name name
1676|      || is_bls_g2_hash_to_group_function_name name
1677|      || is_bls_g2_add_function_name name
1678|      || is_bls_g2_neg_function_name name
1679|      || is_bls_g2_scalar_mul_function_name name
1680|      || is_bls_miller_loop_function_name name
1681|      || is_bls_mul_ml_result_function_name name ->
1682|      List.exists is_integer_dependent_operand args
1683|  | _ -> false
1684|
1685|let lean_data_function_expr program name args =
1686|  if is_i_data_function_name name then
1687|    match args with
1688|    | [arg] -> Printf.sprintf "Data.I (%s)" (lean_integer_operand arg)
1689|    | _ ->
1690|        failwith
1691|          (Printf.sprintf
1692|             "Blaster theorem FUNCTION %s expects 1 argument when used as a Data theorem operand"
1693|             name)
1694|  else if is_b_data_function_name name then
1695|    match args with
1696|    | [arg] -> Printf.sprintf "Data.B (%s)" (lean_bytes_operand arg)
1697|    | _ ->
1698|        failwith
1699|          (Printf.sprintf
1700|             "Blaster theorem FUNCTION %s expects 1 argument when used as a Data theorem operand"
1701|             name)
1702|  else if is_list_data_function_name name then
1703|    Printf.sprintf "Data.List [%s]"
1704|      (String.concat ", " (List.map lean_data_operand args))
1705|  else if is_constr_data_function_name name then
1706|    match args with
1707|    | [tag; fields] ->
1708|        (* WO-D2b: cabolDataListFields is Option-totalled (no empty-list
1709|           default); the typed List Data position carries an explicit
1710|           some/none channel with the historical typed guard arm. *)
1711|        Printf.sprintf
1712|          "Data.Constr (%s) (match cabolDataListFields (%s) with\n   | some fields => fields\n   | none => [])"
1713|          (lean_integer_operand tag)
1714|          (lean_data_operand fields)
1715|    | _ ->
1716|        failwith
1717|          (Printf.sprintf
1718|             "Blaster theorem FUNCTION %s expects 2 arguments when used as a Data theorem operand"
1719|             name)
1720|  else if is_head_list_function_name name then
1721|    match args with
1722|    | [arg] ->
1723|        (* WO-D2b: cabolDataListHead is Option-totalled (no Constr-0
1724|           default); the typed Data position carries an explicit some/none
1725|           channel with the historical typed guard arm. *)
1726|        Printf.sprintf
1727|          "(match cabolDataListHead (%s) with\n   | some value => value\n   | none => Data.Constr 0 [])"
1728|          (lean_data_operand arg)
1729|    | _ ->
1730|        failwith
1731|          (Printf.sprintf
1732|             "Blaster theorem FUNCTION %s expects 1 argument when used as a Data theorem operand"
1733|             name)
1734|  else if is_tail_list_function_name name then
1735|    match args with
1736|    | [arg] ->
1737|        (* WO-D2b: cabolDataListTail is Option-totalled on non-List data
1738|           only (tail of an empty list stays valid); the typed Data
1739|           position carries an explicit some/none channel with the
1740|           historical typed guard arm. *)
1741|        Printf.sprintf
1742|          "(match cabolDataListTail (%s) with\n   | some value => value\n   | none => Data.Constr 0 [])"
1743|          (lean_data_operand arg)
1744|    | _ ->
1745|        failwith
1746|          (Printf.sprintf
1747|             "Blaster theorem FUNCTION %s expects 1 argument when used as a Data theorem operand"
1748|             name)
1749|  else if is_data_constr_field_data_function_name name then
1750|    lean_data_constr_field_data_expr name args
1751|  else if is_byte_theorem_operand_function_name name then
1752|    Printf.sprintf "Data.B (%s)" (lean_byte_function_expr name args)
1753|  else if is_integer_theorem_operand_function_name name then
1754|    Printf.sprintf "Data.I (%s)"
1755|      (lean_contextual_function_body
1756|         (lean_integer_function_expr program name args))
1757|  else
1758|    failwith
1759|      (Printf.sprintf
1760|         "Blaster theorem FUNCTION %s is not yet supported by Blaster theorem lowering"
1761|         name)
1762|
1763|let integer_placeholders_of_operand operand =
1764|  match operand with
1765|  | OpInteger _ -> []
1766|  | _ -> [operand]
1767|
1768|let count_expectation_operand = function
1769|  | BlasterCountExactly expected
1770|  | BlasterCountAtLeast expected -> expected
1771|
1772|let integer_placeholders_of_count_expectation expectation =
1773|  integer_placeholders_of_operand (count_expectation_operand expectation)
1774|
1775|let bytes_placeholders_of_operand operand =
1776|  match operand with
1777|  | OpLiteral _ -> []
1778|  | OpIdentifier _ when current_policy_id_operand operand -> [operand]
1779|  | OpInteger _ ->
1780|      failwith
1781|        (Printf.sprintf
1782|           "Blaster theorem operand %s is used as bytes, but integer literals are not bytes"
1783|           (show_operand operand))
1784|  | OpFunctionCall _ -> [operand]
1785|  | _ -> [operand]
1786|let pubkey_placeholders_of_operand operand =
1787|  match operand with
1788|  | OpLiteral _ -> []
1789|  | OpInteger _ ->
1790|      failwith
1791|        (Printf.sprintf
1792|           "Blaster theorem operand %s is used as PubKeyHash, but integer literals are not public key hashes"
1793|           (show_operand operand))
1794|  | _ -> [operand]
1795|
1796|let token_name_placeholders_of_operand operand =
1797|  match operand with
1798|  | OpLiteral _ -> []
1799|  | OpInteger _ ->
1800|      failwith
1801|        (Printf.sprintf
1802|           "Blaster theorem operand %s is used as TokenName, but integer literals are not token names"
1803|           (show_operand operand))
1804|  | _ -> [operand]
1805|
1806|let rec data_placeholders_of_operand operand =
1807|  match operand with
1808|  | OpLiteral _ | OpInteger _ -> []
1809|  | OpFunctionCall (name, [data_arg; OpInteger _])
1810|    when is_data_constr_field_data_function_name name ->
1811|      data_placeholders_of_operand data_arg @ [operand]
1812|  | OpFunctionCall (name, [_])
1813|    when is_i_data_function_name name || is_b_data_function_name name ->
1814|      [operand]
1815|  | _ -> [operand]
1816|
1817|let rec bls_g1_placeholders_of_operand operand =
1818|  match operand with
1819|  | OpFunctionCall (name, [bytes_arg])
1820|    when is_bls_g1_uncompress_function_name name ->
1821|      (bytes_placeholders_of_operand bytes_arg, [])
1822|  | OpFunctionCall (name, [message; dst])
1823|    when is_bls_g1_hash_to_group_function_name name ->
1824|      (bytes_placeholders_of_operand message
1825|       @ bytes_placeholders_of_operand dst,
1826|       [])
1827|  | OpFunctionCall (name, [left; right])
1828|    when is_bls_g1_add_function_name name ->
1829|      let left_bytes, left_ints = bls_g1_placeholders_of_operand left in
1830|      let right_bytes, right_ints = bls_g1_placeholders_of_operand right in
1831|      (left_bytes @ right_bytes, left_ints @ right_ints)
1832|  | OpFunctionCall (name, [arg])
1833|    when is_bls_g1_neg_function_name name ->
1834|      bls_g1_placeholders_of_operand arg
1835|  | OpFunctionCall (name, [scalar; point])
1836|    when is_bls_g1_scalar_mul_function_name name ->
1837|      let bytes, ints = bls_g1_placeholders_of_operand point in
1838|      (bytes, integer_placeholders_of_operand scalar @ ints)
1839|  | _ -> ([], [])
1840|
1841|and bls_g2_placeholders_of_operand operand =
1842|  match operand with
1843|  | OpFunctionCall (name, [bytes_arg])
1844|    when is_bls_g2_uncompress_function_name name ->
1845|      (bytes_placeholders_of_operand bytes_arg, [])
1846|  | OpFunctionCall (name, [message; dst])
1847|    when is_bls_g2_hash_to_group_function_name name ->
1848|      (bytes_placeholders_of_operand message
1849|       @ bytes_placeholders_of_operand dst,
1850|       [])
1851|  | OpFunctionCall (name, [left; right])
1852|    when is_bls_g2_add_function_name name ->
1853|      let left_bytes, left_ints = bls_g2_placeholders_of_operand left in
1854|      let right_bytes, right_ints = bls_g2_placeholders_of_operand right in
1855|      (left_bytes @ right_bytes, left_ints @ right_ints)
1856|  | OpFunctionCall (name, [arg])
1857|    when is_bls_g2_neg_function_name name ->
1858|      bls_g2_placeholders_of_operand arg
1859|  | OpFunctionCall (name, [scalar; point])
(more lines below)
{
  "chunk_id": "exec-13-1",
  "command": "ls test/contracts/ | grep -i \"ctf_08\"; echo ---; grep -n \"THEOREM\\|FUNCTION\\|DATA-CONSTR\\|LE-INTEGER\\|EQ-INTEGER\\|BORROWER\\|ASSUME\" test/contracts/ctf_08_lending_missing_borrower_payment_defect.cabol | head -n 40",
  "description": "Inspect ctf-08 contract theorem text",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "ctf_08_lending_missing_borrower_payment_defect.cabol\n---\n2:       CONTRACT-ID. CTF-08-LENDING-MISSING-BORROWER-PAYMENT-DEFECT.\n38:          10 FIRST-BORROWER-ADDRESS   USAGE DATA.\n40:          10 SKIPPED-BORROWER-ADDRESS USAGE DATA.\n45:          15 BORROWER-ADDRESS      USAGE DATA.\n56:       THEOREM NON-FIRST-LEND-INPUT-CAN-SKIP-BORROWER-PAYMENT.\n58:          ASSUME VALID LEDGER CONTEXT.\n65:             AND OUTPUTS AT ADDRESS FIRST-BORROWER-ADDRESS OF LENDING-REDEEMER\n69:             AND OUTPUTS AT ADDRESS SKIPPED-BORROWER-ADDRESS OF LENDING-REDEEMER\n86:             AND FUNCTION LE-INTEGER(\n87:                    FUNCTION DATA-CONSTR-TAG(\n88:                       FUNCTION DATA-CONSTR-FIELD-DATA(\n89:                          FIRST-BORROWER-ADDRESS OF LENDING-REDEEMER, 0)),\n91:             AND FUNCTION LE-INTEGER(\n93:                    FUNCTION DATA-CONSTR-TAG(\n94:                       FUNCTION DATA-CONSTR-FIELD-DATA(\n95:                          FIRST-BORROWER-ADDRESS OF LENDING-REDEEMER, 0))) IS TRUE\n96:             AND FUNCTION LE-INTEGER(\n97:                    FUNCTION DATA-CONSTR-TAG(\n98:                       FUNCTION DATA-CONSTR-FIELD-DATA(\n99:                          SKIPPED-BORROWER-ADDRESS OF LENDING-REDEEMER, 0)),\n101:             AND FUNCTION LE-INTEGER(\n103:                    FUNCTION DATA-CONSTR-TAG(\n104:                       FUNCTION DATA-CONSTR-FIELD-DATA(\n105:                          SKIPPED-BORROWER-ADDRESS OF LENDING-REDEEMER, 0))) IS TRUE\n109:       END-THEOREM.\n128:                USING FIRST-BORROWER-ADDRESS\n137:       END CONTRACT CTF-08-LENDING-MISSING-BORROWER-PAYMENT-DEFECT.\n",
  "original_output_bytes": 1634,
  "original_output_tokens": 409,
  "truncated": false
}
Read text file `test/contracts/ctf_08_lending_missing_borrower_payment_defect.cabol`.
(49 line(s) above)
50|          15 LOAN-END              PIC S9(18) USAGE TIMESTAMP.
51|          15 COLLATERAL-ASSET      USAGE DATA.
52|          15 REPAID-FLAG           PIC 9(1).
53|          15 UNIQUE-ID             PIC S9(18) USAGE COMP-5.
54|       VERIFICATION DIVISION.
55|       BLASTER SECTION.
56|       THEOREM NON-FIRST-LEND-INPUT-CAN-SKIP-BORROWER-PAYMENT.
57|          FOR SPENDING.
58|          ASSUME VALID LEDGER CONTEXT.
59|          IF INPUTS AT SCRIPT-HASH LENDING-SCRIPT
60|                WITH LOVELACE AT LEAST 1
61|                COUNT 2
62|             AND OUTPUTS AT SCRIPT-HASH LENDING-SCRIPT
63|                WITH LOVELACE AT LEAST 1
64|                COUNT 2
65|             AND OUTPUTS AT ADDRESS FIRST-BORROWER-ADDRESS OF LENDING-REDEEMER
66|                WITH LOVELACE AT LEAST
67|                     FIRST-BORROWED-AMOUNT OF LENDING-REDEEMER
68|                COUNT AT LEAST 1
69|             AND OUTPUTS AT ADDRESS SKIPPED-BORROWER-ADDRESS OF LENDING-REDEEMER
70|                WITH LOVELACE AT LEAST
71|                     SKIPPED-BORROWED-AMOUNT OF LENDING-REDEEMER
72|                COUNT 0
73|      *       Domain-natural: loan amounts must be positive. Negative
74|      *       FIRST-/SKIPPED-BORROWED-AMOUNT made LOVELACE AT LEAST
75|      *       nearly vacuous and produced a residual Falsified model
76|      *       (direct-matrix counterexample with amount = -5853).
77|      *       Positive ADA on script I/O (empty-value Falsified without).
78|      *       OCCURS 3 / indexed payment probes hung Lean Theorems
79|      *       elaborating with 0 Valid (2026-07-31) — keep OCCURS 2.
80|      *       Borrower addresses are Address-shaped (Constr 0) with PubKey
81|      *       payment credential (inner Constr 0). Unsolved residual branch
82|      *       was all-ScriptCredential payment match (~575 Valid / 1 unsolved);
83|      *       PubKey credential is domain-natural for borrower payouts.
84|             AND CURRENT-REDEEMER DATA-FIELD 0 CONSTR-TAG IS 0
85|             AND CURRENT-REDEEMER DATA-FIELD 2 CONSTR-TAG IS 0
86|             AND FUNCTION LE-INTEGER(
87|                    FUNCTION DATA-CONSTR-TAG(
88|                       FUNCTION DATA-CONSTR-FIELD-DATA(
89|                          FIRST-BORROWER-ADDRESS OF LENDING-REDEEMER, 0)),
90|                    0) IS TRUE
91|             AND FUNCTION LE-INTEGER(
92|                    0,
93|                    FUNCTION DATA-CONSTR-TAG(
94|                       FUNCTION DATA-CONSTR-FIELD-DATA(
95|                          FIRST-BORROWER-ADDRESS OF LENDING-REDEEMER, 0))) IS TRUE
96|             AND FUNCTION LE-INTEGER(
97|                    FUNCTION DATA-CONSTR-TAG(
98|                       FUNCTION DATA-CONSTR-FIELD-DATA(
99|                          SKIPPED-BORROWER-ADDRESS OF LENDING-REDEEMER, 0)),
100|                    0) IS TRUE
101|             AND FUNCTION LE-INTEGER(
102|                    0,
103|                    FUNCTION DATA-CONSTR-TAG(
104|                       FUNCTION DATA-CONSTR-FIELD-DATA(
105|                          SKIPPED-BORROWER-ADDRESS OF LENDING-REDEEMER, 0))) IS TRUE
106|             AND CURRENT-REDEEMER DATA-FIELD 1 IS GREATER THAN 0
107|             AND CURRENT-REDEEMER DATA-FIELD 3 IS GREATER THAN 0
108|             THEN SCRIPT ACCEPTS.
109|       END-THEOREM.
110|      *
111|       PROCEDURE DIVISION.
112|       MAIN.
113|           CALL "count-tx-inputs-at-script"
114|                USING LENDING-SCRIPT
115|                RETURNING WS-LENDING-INPUTS.
116|           IF WS-LENDING-INPUTS IS NOT EQUAL TO 2
117|              REJECT BECAUSE "expected two batched lending inputs"
118|           END-IF.
119|
120|           CALL "count-tx-outputs-at-script"
121|                USING LENDING-SCRIPT
122|                RETURNING WS-LENDING-OUTPUTS.
123|           IF WS-LENDING-OUTPUTS IS NOT EQUAL TO 2
124|              REJECT BECAUSE "expected two lending continuations"
125|           END-IF.
126|
127|           CALL "count-tx-outputs-at-address-with-lovelace-at-least"
128|                USING FIRST-BORROWER-ADDRESS
129|                      FIRST-BORROWED-AMOUNT
130|                RETURNING WS-FIRST-PAYMENTS.
131|           IF WS-FIRST-PAYMENTS < 1
132|              REJECT BECAUSE "first borrower not paid"
133|           END-IF.
134|
135|           ACCEPT.
136|
137|       END CONTRACT CTF-08-LENDING-MISSING-BORROWER-PAYMENT-DEFECT.
{
  "chunk_id": "exec-14-1",
  "command": "grep -n \"cabolDataConstrTag\\|cabolDataConstrFieldData\\|cabolDataConstrFieldInteger\\|cabolDataConstrFieldBytes\\|cabolDataListFields\\|cabolDataListHead\\|cabolDataListTail\\|cabolUnIData\\|cabolUnBData\" src/blaster_theorem_model_internal.ml | head -n 30; echo ===; grep -n \"error _ =>\" src/blaster_operand_internal.ml | head -n 30",
  "description": "Check model-side emission and remaining defaults",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "===\n670:          \"(match %s with\\n   | Except.ok value => PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_compress value\\n   | Except.error _ => \\\"\\\")\"\n681:          \"(match %s with\\n   | Except.ok value => PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_compress value\\n   | Except.error _ => \\\"\\\")\"\n742:        \"(match integerToByteString %s (%s) (%s) with\\n   | .ok value => value\\n   | .error _ => \\\"\\\")\"\n759:        \"(match consByteStringV2 (%s) (%s) with\\n   | .ok value => value\\n   | .error _ => \\\"\\\")\"\n770:        \"(match replicateByte (%s) (%s) with\\n   | .ok value => value\\n   | .error _ => \\\"\\\")\"\n822:        \"(match writeBits (%s) [%s] %s with\\n   | .ok value => value\\n   | .error _ => \\\"\\\")\"\n1039:          \"(match %s with\\n   | .ok value => cabolBoolHolds value\\n   | .error _ => False)\"\n1043:          \"(match %s with\\n   | .ok value => if value then False else True\\n   | .error _ => False)\"\n1116:          \"(match %s with\\n   | .ok value => cabolBoolHolds value\\n   | .error _ => False)\"\n1120:          \"(match %s with\\n   | .ok value => if value then False else True\\n   | .error _ => False)\"\n1131:          \"(match %s with\\n   | Except.ok value => cabolBoolHolds value\\n   | Except.error _ => False)\"\n1135:          \"(match %s with\\n   | Except.ok value => if value then False else True\\n   | Except.error _ => False)\"\n1526:         `none` (no `.error _ => 0` substitution); the typed Integer\n1529:        \"(match (match indexByteString (%s) (%s) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\"\n1561:           preserved as `none` (no `.error _ => 0` substitution); the\n1565:          \"(match (match %s with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\"\n",
  "original_output_bytes": 1806,
  "original_output_tokens": 452,
  "truncated": false
}
Read text file `src/blaster_theorem_model_internal.ml`.
(604 line(s) above)
605|
606|let datum_replacement_operands ?(context = "AT SCRIPT-HASH")
607|    program source replacements =
608|  let fields = theorem_leaf_fields_for_source ~context program source in
609|  validate_datum_replacements ~context ~source fields replacements;
610|  List.map (fun r -> r.replace_value) replacements
611|
612|let unique xs =
613|  List.sort_uniq String.compare xs
614|
615|let placeholders_for_predicate ~program = function
616|  | BlasterFunctionBoolIs (operand, _) ->
617|      (match operand with
618|       | OpFunctionCall (name, [arg])
619|         when is_null_list_function_name name ->
620|           ([], [], [], [], [], [], data_placeholders_of_operand arg)
621|       | OpFunctionCall (name, [bytes_arg; index])
622|         when is_test_bit_bytestring_function_name name ->
623|           ([], bytes_placeholders_of_operand bytes_arg, [],
624|            integer_placeholders_of_operand index, [], [], [])
625|       | OpFunctionCall (name, [left; right])
626|         when Option.is_some (lean_bool_bytestring_function_name name) ->
627|           ([], bytes_placeholders_of_operand left
628|                @ bytes_placeholders_of_operand right,
629|            [], [], [], [], [])
630|       | OpFunctionCall (name, [left; right])
631|         when Option.is_some (lean_bool_integer_function_name name) ->
632|           ([], [], [],
633|            integer_placeholders_of_operand left
634|            @ integer_placeholders_of_operand right,
635|            [], [], [])
636|       | OpFunctionCall (name, [left; right])
637|         when Option.is_some (lean_bool_data_function_name name) ->
638|           ([], [], [], [], [], [],
639|            data_placeholders_of_operand left
640|            @ data_placeholders_of_operand right)
641|       | OpFunctionCall (name, [public_key; message; signature])
642|         when Option.is_some (lean_signature_bool_function_name name) ->
643|           ([], bytes_placeholders_of_operand public_key
644|                @ bytes_placeholders_of_operand message
645|                @ bytes_placeholders_of_operand signature,
646|            [], [], [], [], [])
647|       | OpFunctionCall (name, args)
648|         when is_bls_bool_function_name name ->
649|           let bytes, ints = bls_bool_placeholders_of_function name args in
650|           ([], bytes, [], ints, [], [], [])
651|       | OpFunctionCall _ -> ([], [], [], [], [], [], [])
652|       | _ -> ([], [], [], [], [], [], []))
653|  | BlasterTransactionSignedBy operand -> ([operand], [], [], [], [], [], [])
654|  | BlasterTransactionSignedByAtLeast (signers, threshold) ->
655|      (signers, [], [],
656|       integer_placeholders_of_operand threshold, [], [], [])
657|  | BlasterTransactionFeeIs expected ->
658|      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
659|  | BlasterTransactionFeeCompare (_, expected) ->
660|      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
661|  | BlasterValidityRangeStartAfter operand ->
662|      ([], [], [], integer_placeholders_of_operand operand, [], [], [])
663|  | BlasterValidityRangeStartBefore operand ->
664|      ([], [], [], integer_placeholders_of_operand operand, [], [], [])
(more lines below)
Read text file `src/blaster_theorem_model_internal.ml`.
(1534 line(s) above)
1535|               | [arg] ->
1536|                   (nested_bytes @ bytes,
1537|                    nested_ints @ ints,
1538|                    data_placeholders_of_operand arg
1539|                    @ nested_datas @ datas)
1540|               | _ ->
1541|                   (nested_bytes @ bytes,
1542|                    nested_ints @ ints,
1543|                    nested_datas @ datas))
1544|          | OpFunctionCall (name, args)
1545|            when is_data_constr_tag_function_name name ->
1546|              let nested_bytes, nested_ints, nested_datas =
1547|                function_argument_placeholders args
1548|              in
1549|              (nested_bytes @ bytes,
1550|               nested_ints @ ints,
1551|               List.concat_map data_placeholders_of_operand args
1552|               @ nested_datas @ datas)
1553|          | OpFunctionCall (name, args)
1554|            when is_data_constr_field_data_function_name name
1555|              || is_data_constr_field_int_function_name name
1556|              || is_data_constr_field_bytes_function_name name ->
1557|              let nested_bytes, nested_ints, nested_datas =
1558|                function_argument_placeholders args
1559|              in
1560|              (nested_bytes @ bytes,
1561|               nested_ints @ ints,
1562|               List.concat_map data_placeholders_of_operand args
1563|               @ nested_datas @ datas)
1564|          | _ -> (bytes, ints, datas))
1565|       ([], [], [])
1566|
1567|let rec function_argument_token_name_placeholders operands =
1568|  operands
1569|  |> List.fold_left
1570|       (fun token_names -> function
1571|          | OpFunctionCall (name, args) ->
1572|              let nested_token_names =
1573|                function_argument_token_name_placeholders args
1574|              in
1575|              if is_value_asset_function_name name then
1576|                match is_indexed_value_asset_function_name name, args with
1577|                | false, [_policy_id; asset_name] ->
1578|                    (match asset_name with
1579|                     | OpLiteral _ | OpInteger _ -> []
1580|                     | operand -> [operand])
1581|                    @ nested_token_names @ token_names
1582|                | true, [_index; _policy_id; asset_name] ->
1583|                    (match asset_name with
1584|                     | OpLiteral _ | OpInteger _ -> []
1585|                     | operand -> [operand])
1586|                    @ nested_token_names @ token_names
1587|                | _ -> nested_token_names @ token_names
1588|              else if is_value_paid_to_pubkey_function_name name then
1589|                match args with
1590|                | [_pubkey_hash; _policy_id; asset_name] ->
1591|                    (match asset_name with
1592|                     | OpLiteral _ | OpInteger _ -> []
1593|                     | operand -> [operand])
1594|                    @ nested_token_names @ token_names
(more lines below)
Read text file `src/blaster_theorem_model_internal.ml`.
(1469 line(s) above)
1470|               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
1471|                       nested_datas @ datas))
1472|          | OpFunctionCall (name, args)
1473|            when is_serialise_data_function_name name ->
1474|              let nested_bytes, nested_ints, nested_datas =
1475|                function_argument_placeholders args
1476|              in
1477|              (nested_bytes @ bytes,
1478|               nested_ints @ ints,
1479|               List.concat_map data_placeholders_of_operand args
1480|               @ nested_datas @ datas)
1481|          | OpFunctionCall (name, args)
1482|            when is_i_data_function_name name ->
1483|              let nested_bytes, nested_ints, nested_datas =
1484|                function_argument_placeholders args
1485|              in
1486|              (nested_bytes @ bytes,
1487|               List.concat_map integer_placeholders_of_operand args
1488|               @ nested_ints @ ints,
1489|               nested_datas @ datas)
1490|          | OpFunctionCall (name, args)
1491|            when is_b_data_function_name name ->
1492|              let nested_bytes, nested_ints, nested_datas =
1493|                function_argument_placeholders args
1494|              in
1495|              (List.filter_map
1496|                 (function
1497|                   | OpLiteral _ | OpInteger _ -> None
1498|                   | operand -> Some operand)
1499|                 args
1500|               @ nested_bytes @ bytes,
1501|               nested_ints @ ints,
1502|               nested_datas @ datas)
1503|          | OpFunctionCall (name, args)
1504|            when is_list_data_function_name name ->
1505|              let nested_bytes, nested_ints, nested_datas =
1506|                function_argument_placeholders args
1507|              in
1508|              (nested_bytes @ bytes,
1509|               nested_ints @ ints,
1510|               List.concat_map data_placeholders_of_operand args
1511|               @ nested_datas @ datas)
1512|          | OpFunctionCall (name, args)
1513|            when is_constr_data_function_name name ->
1514|              let nested_bytes, nested_ints, nested_datas =
1515|                function_argument_placeholders args
1516|              in
1517|              (match args with
1518|               | [tag; fields] ->
1519|                   (nested_bytes @ bytes,
1520|                    integer_placeholders_of_operand tag
1521|                    @ nested_ints @ ints,
1522|                    data_placeholders_of_operand fields
1523|                    @ nested_datas @ datas)
1524|               | _ ->
1525|                   (nested_bytes @ bytes,
1526|                    nested_ints @ ints,
1527|                    nested_datas @ datas))
1528|          | OpFunctionCall (name, args)
1529|            when is_head_list_function_name name
1530|              || is_tail_list_function_name name ->
1531|              let nested_bytes, nested_ints, nested_datas =
1532|                function_argument_placeholders args
1533|              in
1534|              (match args with
1535|               | [arg] ->
1536|                   (nested_bytes @ bytes,
1537|                    nested_ints @ ints,
1538|                    data_placeholders_of_operand arg
1539|                    @ nested_datas @ datas)
(more lines below)
{
  "chunk_id": "exec-15-1",
  "command": "grep -n \"function_argument_placeholders\\|let data_placeholders_of_predicate\\|nested_data_placeholders\\|integer_operand.*data_placeholder\\|spec.*placeholder\" src/blaster_theorem_model_internal.ml | head -n 30; echo ===; grep -n \"DUMP2\" -r src test scripts | head",
  "description": "Trace placeholder collection and DUMP2 removal",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "1114:let rec function_argument_placeholders operands =\n1121:                function_argument_placeholders args\n1130:                function_argument_placeholders args\n1139:                function_argument_placeholders args\n1154:                function_argument_placeholders args\n1168:                function_argument_placeholders args\n1177:                function_argument_placeholders args\n1191:                function_argument_placeholders args\n1209:                function_argument_placeholders args\n1222:                function_argument_placeholders args\n1239:                function_argument_placeholders args\n1252:                function_argument_placeholders args\n1266:                function_argument_placeholders args\n1280:                function_argument_placeholders args\n1294:                function_argument_placeholders args\n1308:                function_argument_placeholders args\n1320:                function_argument_placeholders args\n1329:                function_argument_placeholders args\n1338:                function_argument_placeholders args\n1347:                function_argument_placeholders args\n1360:                function_argument_placeholders args\n1370:                function_argument_placeholders args\n1384:                function_argument_placeholders args\n1394:                function_argument_placeholders args\n1408:                function_argument_placeholders args\n1422:                function_argument_placeholders args\n1431:                function_argument_placeholders args\n1446:                function_argument_placeholders args\n1461:                function_argument_placeholders args\n1475:                function_argument_placeholders args\n===\n",
  "original_output_bytes": 1712,
  "original_output_tokens": 428,
  "truncated": false
}
Read text file `src/blaster_predicate_internal.ml`.
1|include Blaster_spec_internal
2|open Cabol_common.Ast
3|
4|let lean_integer_equals actual expected =
5|  Printf.sprintf "cabolIntegerEquals (%s) (%s)" actual expected
6|
7|let lean_bounded_data_count_expr ~head_prefix ~tail_prefix ~list_expr limit
8|    ~predicate =
9|  let rec loop n list_expr =
10|    if n <= 0 then "0"
11|    else
12|      let head = Printf.sprintf "%s%d" head_prefix n in
13|      let tail =
14|        if n = 1 then "_" else Printf.sprintf "%s%d" tail_prefix n
15|      in
16|      Printf.sprintf
17|        "(match %s with | [] => 0 | %s :: %s => (if %s then 1 else 0) + %s)"
18|        list_expr
19|        head
20|        tail
21|        (predicate head)
22|        (loop (n - 1) tail)
23|  in
24|  loop limit list_expr
25|
26|let lean_bounded_data_sum_expr ~head_prefix ~tail_prefix ~list_expr limit
27|    ~amount =
28|  let rec loop n list_expr =
29|    if n <= 0 then "0"
30|    else
31|      let head = Printf.sprintf "%s%d" head_prefix n in
32|      let tail =
33|        if n = 1 then "_" else Printf.sprintf "%s%d" tail_prefix n
34|      in
35|      let tail_expr = if n = 1 then "[]" else tail in
36|      Printf.sprintf
37|        "(match %s with | [] => 0 | %s :: %s => (%s) + %s)"
38|        list_expr head tail (amount head) (loop (n - 1) tail_expr)
39|  in
40|  loop limit list_expr
41|
42|let lean_bounded_data_value_asset_quantity_expr
43|    ~policy_limit ~token_limit ~policy_expr ~token_expr ~value_expr =
44|  let integer_zero = "(0 : PlutusCore.Integer.Integer)" in
45|  let rec scan_tokens n tokens_expr =
46|    if n <= 0 then integer_zero
47|    else
48|      let token_key = Printf.sprintf "tokenKey%d" n in
49|      let amount = Printf.sprintf "tokenAmount%d" n in
50|      let rest =
51|        if n = 1 then "_" else Printf.sprintf "tokenRest%d" n
52|      in
53|      let rest_expr = if n = 1 then "[]" else rest in
54|      Printf.sprintf
55|        "(match %s with | [] => %s | (Data.B %s, Data.I %s) :: %s => if (%s) == %s then %s else %s | _ :: %s => %s)"
56|        tokens_expr
57|        integer_zero
58|        token_key
59|        amount
60|        rest
61|        token_expr
62|        token_key
63|        amount
64|        (scan_tokens (n - 1) rest_expr)
65|        rest
66|        (scan_tokens (n - 1) rest_expr)
67|  in
68|  let rec scan_policies n value_expr =
69|    if n <= 0 then integer_zero
70|    else
71|      let policy_key = Printf.sprintf "policyKey%d" n in
72|      let token_map = Printf.sprintf "tokenMap%d" n in
73|      let rest =
74|        if n = 1 then "_" else Printf.sprintf "policyRest%d" n
75|      in
76|      let rest_expr = if n = 1 then "[]" else rest in
77|      Printf.sprintf
78|        "(match %s with | [] => %s | (Data.B %s, Data.Map %s) :: %s => if (%s) == %s then %s else %s | _ :: %s => %s)"
79|        value_expr
80|        integer_zero
81|        policy_key
82|        token_map
83|        rest
84|        policy_expr
85|        policy_key
86|        (scan_tokens token_limit token_map)
87|        (scan_policies (n - 1) rest_expr)
88|        rest
89|        (scan_policies (n - 1) rest_expr)
90|  in
91|  Printf.sprintf "(%s : PlutusCore.Integer.Integer)"
92|    (scan_policies policy_limit value_expr)
93|
94|let lean_bounded_data_txout_address_asset_quantity_expr
95|    ~policy_limit ~token_limit ~address_expr ~policy_expr ~token_expr
96|    output_expr =
97|  let value_name = "outputValue" in
98|  Printf.sprintf
99|    "(if cabolDataTxOutAddressMatches (%s) %s then (match %s with | Data.Constr _ fields => (match fields[1]? with | some (Data.Map %s) => %s | _ => 0) | _ => 0) else 0)"
100|    address_expr
(more lines below)
{
  "chunk_id": "exec-16-1",
  "command": "grep -n \"bounded\\|limit\\|OCCURS\\|occurs\" src/cps/transform_v3_helpers.ml | head -n 40",
  "description": "Locate compiled bounded walkers",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "335:let txinfo_occurs_bound linkage_records idx =\n343:               match desc.field_index, desc.occurs with\n360:let linkage_occurs_bound_by_name linkage_records names =\n379:                 match desc.occurs with\n399:    ( linkage_occurs_bound_by_name linkage_records\n401:      linkage_occurs_bound_by_name linkage_records\n404:  | Some policy_limit, Some token_limit ->\n405:      Some (policy_limit, token_limit)\n410:    ( linkage_occurs_bound_by_name linkage_records\n412:      linkage_occurs_bound_by_name linkage_records\n415:  | Some policy_limit, Some token_limit ->\n416:      Some (policy_limit, token_limit)\n421:    ( linkage_occurs_bound_by_name linkage_records\n428:      linkage_occurs_bound_by_name linkage_records\n436:  | Some policy_limit, Some token_limit ->\n437:      Some (policy_limit, token_limit)\n456:               match desc.field_index, desc.occurs with\n612:let bounded_value_of_asset_lookup\n613:    ~policy_data_term ~name_data_term ~policy_limit ~token_limit\n677:            (scan_tokens inner_pairs token_limit))\n704:    scan_policies outer_pairs policy_limit)\n706:let bounded_asset_lookup_key ~policy_data_term ~name_data_term\n707:    ~policy_limit ~token_limit =\n710:      Some (policy_var, name_var, policy_limit, token_limit)\n713:let cached_bounded_asset_lookup_fn ctx\n714:    ~policy_data_term ~name_data_term ~policy_limit ~token_limit =\n716:    bounded_asset_lookup_key\n717:      ~policy_data_term ~name_data_term ~policy_limit ~token_limit\n720:  | Some (policy_var, name_var, policy_limit, token_limit) ->\n723:           cache.bounded_asset_policy_var = policy_var\n724:           && cache.bounded_asset_name_var = name_var\n725:           && cache.bounded_asset_policy_limit = policy_limit\n726:           && cache.bounded_asset_token_limit = token_limit)\n727:        ctx.bounded_asset_lookup_fn_caches\n729:let bounded_value_of_asset_lookup_lambda\n730:    ~policy_data_term ~name_data_term ~policy_limit ~token_limit =\n735:      bounded_value_of_asset_lookup\n738:        ~policy_limit\n739:        ~token_limit\n743:let bounded_or_cached_value_of_asset_lookup ctx\n",
  "original_output_bytes": 2092,
  "original_output_tokens": 523,
  "truncated": false
}
Read text file `src/cps/transform_v3_helpers.ml`.
(611 line(s) above)
612|let bounded_value_of_asset_lookup
613|    ~policy_data_term ~name_data_term ~policy_limit ~token_limit
614|    outer_pairs_term =
615|  let outer_pairs = fresh_var "voab_outer_p" in
616|  let zero_term = TValue (Cps_ast.VInt 0) in
617|
618|  let rec scan_tokens current_list remaining =
619|    if remaining <= 0 then zero_term
620|    else
621|      let is_empty = fresh_var "voab_tok_empty" in
622|      let head_p = fresh_var "voab_tok_head" in
623|      let token_key = fresh_var "voab_tok_key" in
624|      let matched = fresh_var "voab_tok_match" in
625|      let amount_data = fresh_var "voab_tok_amount_d" in
626|      let amount = fresh_var "voab_tok_amount" in
627|      let tail_p = fresh_var "voab_tok_tail" in
628|      let k_null = fresh_cont "voab_tok_null" in
629|      let k_head = fresh_cont "voab_tok_head" in
630|      let k_fst = fresh_cont "voab_tok_fst" in
631|      let k_eq = fresh_cont "voab_tok_eq" in
632|      let read_amount =
633|        bind_primop PSndPair [TVar head_p] amount_data
634|          (bind_primop PUnIData [TVar amount_data] amount (TVar amount))
635|      in
636|      let continue_tail =
637|        if remaining = 1 then
638|          zero_term
639|        else
640|          let k_tail = fresh_cont "voab_tok_tail" in
641|          TLetCont (k_tail, [tail_p],
642|            scan_tokens tail_p (remaining - 1),
643|            TPrimApp (PTailList, [TVar current_list], k_tail))
644|      in
645|      let inspect_head =
646|        TLetCont (k_head, [head_p],
647|          TLetCont (k_fst, [token_key],
648|            TLetCont (k_eq, [matched],
649|              TIf (TVar matched, read_amount, continue_tail),
650|              TPrimApp (PEqualsData,
651|                [TVar token_key; name_data_term], k_eq)),
652|            TPrimApp (PFstPair, [TVar head_p], k_fst)),
653|          TPrimApp (PHeadList, [TVar current_list], k_head))
654|      in
655|      TLetCont (k_null, [is_empty],
656|        TIf (TVar is_empty, zero_term, inspect_head),
657|        TPrimApp (PNullList, [TVar current_list], k_null))
658|  in
659|
660|  let rec scan_policies current_list remaining =
661|    if remaining <= 0 then zero_term
662|    else
663|      let is_empty = fresh_var "voab_pol_empty" in
664|      let head_p = fresh_var "voab_pol_head" in
665|      let policy_key = fresh_var "voab_pol_key" in
666|      let matched = fresh_var "voab_pol_match" in
667|      let inner_map_d = fresh_var "voab_inner_m" in
668|      let inner_pairs = fresh_var "voab_inner_p" in
669|      let tail_p = fresh_var "voab_pol_tail" in
670|      let k_null = fresh_cont "voab_pol_null" in
671|      let k_head = fresh_cont "voab_pol_head" in
672|      let k_fst = fresh_cont "voab_pol_fst" in
673|      let k_eq = fresh_cont "voab_pol_eq" in
674|      let read_tokens =
675|        bind_primop PSndPair [TVar head_p] inner_map_d
676|          (bind_primop PUnMapData [TVar inner_map_d] inner_pairs
677|            (scan_tokens inner_pairs token_limit))
678|      in
679|      let continue_tail =
680|        if remaining = 1 then
681|          zero_term
682|        else
683|          let k_tail = fresh_cont "voab_pol_tail" in
684|          TLetCont (k_tail, [tail_p],
685|            scan_policies tail_p (remaining - 1),
686|            TPrimApp (PTailList, [TVar current_list], k_tail))
687|      in
688|      let inspect_head =
689|        TLetCont (k_head, [head_p],
690|          TLetCont (k_fst, [policy_key],
691|            TLetCont (k_eq, [matched],
692|              TIf (TVar matched, read_tokens, continue_tail),
693|              TPrimApp (PEqualsData,
694|                [TVar policy_key; policy_data_term], k_eq)),
695|            TPrimApp (PFstPair, [TVar head_p], k_fst)),
696|          TPrimApp (PHeadList, [TVar current_list], k_head))
697|      in
698|      TLetCont (k_null, [is_empty],
699|        TIf (TVar is_empty, zero_term, inspect_head),
700|        TPrimApp (PNullList, [TVar current_list], k_null))
701|  in
702|
703|  TLet (outer_pairs, outer_pairs_term,
704|    scan_policies outer_pairs policy_limit)
705|
706|let bounded_asset_lookup_key ~policy_data_term ~name_data_term
707|    ~policy_limit ~token_limit =
708|  match policy_data_term, name_data_term with
709|  | TVar policy_var, TVar name_var ->
710|      Some (policy_var, name_var, policy_limit, token_limit)
711|  | _ -> None
(more lines below)
{
  "chunk_id": "exec-17-1",
  "command": "grep -n \"count_tx_outputs_at_script\\|count-tx-outputs-at-script\\|bounded.*count\\|count.*bounded\\|txInfoOutputs\\|take \\|drop \\|limit\" src/cps/transform_v3_helpers.ml | head -n 40",
  "description": "Find bounded count walker in compiler",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "404:  | Some policy_limit, Some token_limit ->\n405:      Some (policy_limit, token_limit)\n415:  | Some policy_limit, Some token_limit ->\n416:      Some (policy_limit, token_limit)\n436:  | Some policy_limit, Some token_limit ->\n437:      Some (policy_limit, token_limit)\n613:    ~policy_data_term ~name_data_term ~policy_limit ~token_limit\n677:            (scan_tokens inner_pairs token_limit))\n704:    scan_policies outer_pairs policy_limit)\n707:    ~policy_limit ~token_limit =\n710:      Some (policy_var, name_var, policy_limit, token_limit)\n714:    ~policy_data_term ~name_data_term ~policy_limit ~token_limit =\n717:      ~policy_data_term ~name_data_term ~policy_limit ~token_limit\n720:  | Some (policy_var, name_var, policy_limit, token_limit) ->\n725:           && cache.bounded_asset_policy_limit = policy_limit\n726:           && cache.bounded_asset_token_limit = token_limit)\n730:    ~policy_data_term ~name_data_term ~policy_limit ~token_limit =\n738:        ~policy_limit\n739:        ~token_limit\n744:    ~policy_data_term ~name_data_term ~policy_limit ~token_limit\n748:      ~policy_data_term ~name_data_term ~policy_limit ~token_limit\n756:        ~policy_limit\n757:        ~token_limit\n870:  | Some (policy_limit, token_limit) ->\n874:        ~policy_limit\n875:        ~token_limit\n954:  | Some (policy_limit, token_limit) ->\n958:        ~policy_limit\n959:        ~token_limit\n981:  | Some (policy_limit, token_limit) ->\n985:        ~policy_limit\n986:        ~token_limit\n1125:let bounded_count_inputs_at_script_lookup ctx ~hash_data_term limit =\n1199:            scan inputs_l limit (TVar zero_v))))))\n1201:let bounded_inputs_at_script_count_is_limit_lookup ctx ~hash_data_term limit =\n1256:        (scan inputs_l limit)))\n1294:let bounded_inputs_at_script_count_equals_lookup ctx ~hash_data_term\n1295:    ~expected limit =\n1296:  if expected = limit then\n1297:    bounded_inputs_at_script_count_is_limit_lookup ctx ~hash_data_term limit\n",
  "original_output_bytes": 1948,
  "original_output_tokens": 487,
  "truncated": false
}
Read text file `src/cps/transform_v3_helpers.ml`.
(1124 line(s) above)
1125|let bounded_count_inputs_at_script_lookup ctx ~hash_data_term limit =
1126|  let txinfo_var = find_txinfo_var ctx in
1127|  let inputs_d = fresh_var "cti_bound_ins_d" in
1128|  let inputs_l = fresh_var "cti_bound_ins_l" in
1129|  let zero_v = fresh_var "cti_bound_zero" in
1130|  let one_v = fresh_var "cti_bound_one" in
1131|  let hash_var = fresh_var "cti_bound_hash_b" in
1132|  let script_cred = fresh_var "cti_bound_script_cred" in
1133|
1134|  let rec scan current_list remaining acc_term =
1135|    if remaining <= 0 then acc_term
1136|    else
1137|      let head_in = fresh_var "cti_bound_head" in
1138|      let in_flds = fresh_var "cti_bound_iflds" in
1139|      let txout_d = fresh_var "cti_bound_txout" in
1140|      let to_flds = fresh_var "cti_bound_toflds" in
1141|      let addr_d = fresh_var "cti_bound_addr" in
1142|      let addr_flds = fresh_var "cti_bound_aflds" in
1143|      let cred_d = fresh_var "cti_bound_cred" in
1144|      let new_acc = fresh_var "cti_bound_acc1" in
1145|      let tail_lst = fresh_var "cti_bound_tail" in
1146|      let delta = fresh_var "cti_bound_delta" in
1147|      let is_empty = fresh_var "cti_bound_empty" in
1148|      let cred_eq = fresh_var "cti_bound_credeq" in
1149|
1150|      let k_empty = fresh_cont "cti_bound_empk" in
1151|      let k_add = fresh_cont "cti_bound_addk" in
1152|
1153|      let after_add =
1154|        if remaining = 1 then
1155|          TVar new_acc
1156|        else
1157|          bind_primop PTailList [TVar current_list] tail_lst
1158|            (scan tail_lst (remaining - 1) (TVar new_acc))
1159|      in
1160|      let continue_after_delta =
1161|        TLetCont (k_add, [new_acc],
1162|          after_add,
1163|          TPrimApp (PAdd, [acc_term; TVar delta], k_add))
1164|      in
1165|      let with_delta delta_term =
1166|        TLet (delta, delta_term, continue_after_delta)
1167|      in
1168|      let check_credential_delta =
1169|        script_credential_equals cred_d script_cred cred_eq
1170|          (TIf (TVar cred_eq, TVar one_v, TVar zero_v))
1171|      in
1172|      let inspect_head_delta =
1173|        bind_primop PHeadList [TVar current_list] head_in
1174|          (unpack_constr_fields head_in in_flds
1175|            (access_field_at in_flds 1 txout_d
1176|              (unpack_constr_fields txout_d to_flds
1177|                (access_field_at to_flds 0 addr_d
1178|                  (unpack_constr_fields addr_d addr_flds
1179|                    (access_field_at addr_flds 0 cred_d
1180|                      check_credential_delta))))))
1181|      in
1182|      let inspect_head =
1183|        with_delta inspect_head_delta
1184|      in
1185|      (* Compute this element's 0/1 delta first, then continue the tail
1186|         scan once. The older shape put the recursive tail scan in both
1187|         match and no-match branches, duplicating bounded-scan code at
1188|         every decision point. *)
1189|      TLetCont (k_empty, [is_empty],
1190|        TIf (TVar is_empty, acc_term, inspect_head),
1191|        TPrimApp (PNullList, [TVar current_list], k_empty))
1192|  in
1193|  with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
1194|    (TLet (one_v, mk_value (VInt 1),
1195|      extract_txinfo_field_cached ctx txinfo_var
1196|        Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
1197|        (bind_primop PUnListData [TVar inputs_d] inputs_l
1198|          (TLet (zero_v, mk_value (VInt 0),
1199|            scan inputs_l limit (TVar zero_v))))))
1200|
1201|let bounded_inputs_at_script_count_is_limit_lookup ctx ~hash_data_term limit =
1202|  let txinfo_var = find_txinfo_var ctx in
1203|  let inputs_d = fresh_var "cti_exact_ins_d" in
1204|  let inputs_l = fresh_var "cti_exact_ins_l" in
1205|  let hash_var = fresh_var "cti_exact_hash_b" in
1206|  let script_cred = fresh_var "cti_exact_script_cred" in
1207|
1208|  let rec scan current_list remaining =
1209|    if remaining <= 0 then mk_value (VBool true)
1210|    else
1211|      let head_in = fresh_var "cti_exact_head" in
1212|      let in_flds = fresh_var "cti_exact_iflds" in
1213|      let txout_d = fresh_var "cti_exact_txout" in
1214|      let to_flds = fresh_var "cti_exact_toflds" in
1215|      let addr_d = fresh_var "cti_exact_addr" in
1216|      let addr_flds = fresh_var "cti_exact_aflds" in
1217|      let cred_d = fresh_var "cti_exact_cred" in
1218|      let tail_lst = fresh_var "cti_exact_tail" in
1219|      let matched = fresh_var "cti_exact_match" in
1220|      let is_empty = fresh_var "cti_exact_empty" in
1221|      let cred_eq = fresh_var "cti_exact_credeq" in
1222|
1223|      let k_empty = fresh_cont "cti_exact_empk" in
1224|
1225|      let continue_tail =
1226|        if remaining = 1 then
1227|          mk_value (VBool true)
1228|        else
1229|          bind_primop PTailList [TVar current_list] tail_lst
1230|            (scan tail_lst (remaining - 1))
1231|      in
1232|      let check_credential_match =
1233|        script_credential_equals cred_d script_cred cred_eq (TVar cred_eq)
1234|      in
1235|      let inspect_head_match =
1236|        bind_primop PHeadList [TVar current_list] head_in
1237|          (unpack_constr_fields head_in in_flds
1238|            (access_field_at in_flds 1 txout_d
1239|              (unpack_constr_fields txout_d to_flds
1240|                (access_field_at to_flds 0 addr_d
1241|                  (unpack_constr_fields addr_d addr_flds
1242|                    (access_field_at addr_flds 0 cred_d
1243|                      check_credential_match))))))
1244|      in
1245|      TLetCont (k_empty, [is_empty],
1246|        TIf (TVar is_empty,
1247|          mk_value (VBool false),
1248|          TLet (matched, inspect_head_match,
1249|            TIf (TVar matched, continue_tail, mk_value (VBool false)))),
1250|        TPrimApp (PNullList, [TVar current_list], k_empty))
1251|  in
1252|  with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
1253|    (extract_txinfo_field_cached ctx txinfo_var
1254|      Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
1255|      (bind_primop PUnListData [TVar inputs_d] inputs_l
1256|        (scan inputs_l limit)))
1257|
1258|let input_zero_at_script_exact_one_guard_with_fields ctx ~hash_data_term
1259|    ~fields_var ~success_term ~failure_term =
1260|  let txinfo_var = find_txinfo_var ctx in
1261|  let inputs_d = fresh_var "cti_exact1_ins_d" in
1262|  let inputs_l = fresh_var "cti_exact1_ins_l" in
1263|  let hash_var = fresh_var "cti_exact1_hash_b" in
1264|  let script_cred = fresh_var "cti_exact1_script_cred" in
1265|  let head_in = fresh_var "cti_exact1_head" in
1266|  let in_flds = fresh_var "cti_exact1_iflds" in
1267|  let txout_d = fresh_var "cti_exact1_txout" in
1268|  let addr_d = fresh_var "cti_exact1_addr" in
1269|  let addr_flds = fresh_var "cti_exact1_aflds" in
1270|  let cred_d = fresh_var "cti_exact1_cred" in
1271|  let is_empty = fresh_var "cti_exact1_empty" in
1272|  let cred_eq = fresh_var "cti_exact1_credeq" in
1273|  let k_empty = fresh_cont "cti_exact1_empk" in
1274|
1275|  let check_head =
1276|    bind_primop PHeadList [TVar inputs_l] head_in
1277|      (unpack_constr_fields head_in in_flds
1278|        (access_field_at in_flds 1 txout_d
1279|          (unpack_constr_fields txout_d fields_var
1280|            (access_field_at fields_var
1281|               Cabol_common.Plutus_v3.TxOut.address addr_d
1282|              (unpack_constr_fields addr_d addr_flds
1283|                (access_field_at addr_flds 0 cred_d
1284|                  (script_credential_equals cred_d script_cred cred_eq
1285|                    (TIf (TVar cred_eq, success_term, failure_term)))))))))
1286|  in
1287|  with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
1288|    (with_txinfo_list_field ctx txinfo_var
1289|      Cabol_common.Plutus_v3.TxInfo.inputs inputs_d inputs_l
1290|      (TLetCont (k_empty, [is_empty],
1291|        TIf (TVar is_empty, failure_term, check_head),
1292|        TPrimApp (PNullList, [TVar inputs_l], k_empty))))
1293|
1294|let bounded_inputs_at_script_count_equals_lookup ctx ~hash_data_term
1295|    ~expected limit =
1296|  if expected = limit then
1297|    bounded_inputs_at_script_count_is_limit_lookup ctx ~hash_data_term limit
1298|  else if expected = 0 then
1299|    let txinfo_var = find_txinfo_var ctx in
1300|    let inputs_d = fresh_var "cti_eq_ins_d" in
1301|    let inputs_l = fresh_var "cti_eq_ins_l" in
1302|    let hash_var = fresh_var "cti_eq_hash_b" in
1303|    let script_cred = fresh_var "cti_eq_script_cred" in
1304|
(more lines below)
{
  "chunk_id": "exec-18-1",
  "command": "grep -n \"bounded.*output\\|output.*bounded\\|count.*output\\|COUNT-TX-OUTPUTS\" src/cps/transform_v3_helpers.ml | head -n 20; echo ===; grep -n \"VALUE-OF-OUTPUT-ASSET\\|value_of_output_asset\\|value-of-output\" src/cps/transform_v3_helpers.ml | head -n 10",
  "description": "Find bounded outputs and asset walkers",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "2840:      CALL \"count-tx-outputs-at-script\" USING hash      RETURNING N.\n2851:(** count-tx-outputs-at-script: int count of outputs whose\n2853:let bounded_count_outputs_at_script_lookup ctx ~hash_data_term limit =\n2921:let count_outputs_at_script_lookup ctx ~hash_data_term =\n2925:      bounded_count_outputs_at_script_lookup ctx ~hash_data_term limit\n3014:let bounded_outputs_at_script_count_is_limit_lookup ctx ~hash_data_term limit =\n3099:let bounded_outputs_at_script_count_equals_lookup ctx ~hash_data_term\n3102:    bounded_outputs_at_script_count_is_limit_lookup ctx ~hash_data_term limit\n3218:      bounded_count_outputs_at_script_lookup ctx ~hash_data_term limit,\n3224:(** count-tx-outputs-at-address-with-lovelace-at-least: int count of\n3230:let bounded_count_outputs_at_address_lovelace_at_least_lookup ctx\n3317:let count_outputs_at_address_lovelace_at_least_lookup ctx\n3322:      bounded_count_outputs_at_address_lovelace_at_least_lookup ctx\n3413:let bounded_outputs_at_address_lovelace_at_least_exists_lookup ctx\n3672:let bounded_sum_output_value_at_address_lookup ctx\n3867:let bounded_sum_output_lovelace_at_address_lookup ctx\n4154:let bounded_sum_output_lovelace_at_script_lookup ctx ~hash_data_term limit =\n4237:let bounded_single_output_lovelace_at_script_equals_lookup ctx\n4317:let bounded_sum_output_value_at_script_lookup ctx\n4421:      count-tx-outputs-at-script(hash) == 1\n===\n569:    Integer>>] lookup used by both [value-of-output-asset]\n",
  "original_output_bytes": 1461,
  "original_output_tokens": 366,
  "truncated": false
}
{
  "chunk_id": "exec-19-1",
  "command": "sed -n '2853,2925p' src/cps/transform_v3_helpers.ml | grep -n \"remaining\\|zero_term\\|acc_term\\|scan \\|tail\" | head -n 20; echo ===; grep -n \"value-of-output-asset\\|value_of_output_asset\" src/cps/*.ml src/backend/*.ml 2>/dev/null | head; echo ===; grep -rn \"VALUE-OF-OUTPUT-ASSET\" src/ | head -n 8",
  "description": "Confirm outputs walker boundedness and asset builtin",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "10:  let rec scan current_list remaining acc_term =\n11:    if remaining <= 0 then acc_term\n19:      let tail_lst = fresh_var \"cto_bound_tail\" in\n28:        if remaining = 1 then\n31:          bind_primop PTailList [TVar current_list] tail_lst\n32:            (scan tail_lst (remaining - 1) (TVar new_acc))\n37:          TPrimApp (PAdd, [acc_term; TVar delta], k_add))\n59:        TIf (TVar is_empty, acc_term, inspect_head),\n67:          scan outs_l limit (TVar zero_v)))))\n===\nsrc/cps/transform_v3_helpers.ml:569:    Integer>>] lookup used by both [value-of-output-asset]\nsrc/cps/transform.ml:483:  | \"value-of-output-asset\" | \"value_of_output_asset\" ->\nsrc/cps/transform.ml:2645:(** [value-of-output-asset N policy name] — walks\nsrc/cps/transform.ml:2650:and value_of_output_asset ctx call =\nsrc/cps/transform.ml:2657:              \"value-of-output-asset N must be an integer literal\")\nsrc/cps/transform.ml:2678:        \"value-of-output-asset requires (N : Integer, policy, name) \\\nsrc/cps/transform.ml:2682:    [value-of-output-asset] over [txInfo.inputs[N].resolved.value]. *)\nsrc/cps/transform.ml:3609:    (\"value-of-output-asset\",       value_of_output_asset);\n===\nsrc/blaster_operand_internal.ml:138:  | \"VALUE-OF-OUTPUT-ASSET\" | \"VALUE_OF_OUTPUT_ASSET\" -> true\nsrc/cps/transform_expr.ml:910:         constants. Special handlers below (VALUE-OF-OUTPUT-ASSET,\nsrc/cps/transform_expr.ml:1564:       | \"VALUE-OF-OUTPUT-ASSET\" | \"VALUE_OF_OUTPUT_ASSET\" ->\nsrc/cps/transform_expr.ml:1600:                  \"FUNCTION VALUE-OF-OUTPUT-ASSET expects \\\nsrc/cps/transform.ml:692:      | (\"VALUE-OF-OUTPUT-ASSET\" | \"VALUE_OF_OUTPUT_ASSET\"),\nsrc/cps/transform.ml:1008:  | \"VALUE-OF-OUTPUT-ASSET\" | \"VALUE_OF_OUTPUT_ASSET\"\nsrc/cps/transform.ml:1596:            | (\"VALUE-OF-OUTPUT-ASSET\" | \"VALUE_OF_OUTPUT_ASSET\"),\nsrc/cps/transform.ml:5282:  | (\"VALUE-OF-OUTPUT-ASSET\" | \"VALUE_OF_OUTPUT_ASSET\"),\n",
  "original_output_bytes": 1890,
  "original_output_tokens": 473,
  "truncated": false
}
Read text file `src/cps/transform.ml`.
(2644 line(s) above)
2645|(** [value-of-output-asset N policy name] — walks
2646|    [txInfo.outputs[N].value] and returns the [(policy, name)]
2647|    amount, or 0 when absent. N is a compile-time integer literal.
2648|    The lookup helper lives in [Transform_v3_helpers] so the
2649|    parallel FUNCTION surface in [transform_expr.ml] can share it. *)
2650|and value_of_output_asset ctx call =
2651|  match call.using_params, call.returning with
2652|  | [n_op; policy_op; name_op], Some result ->
2653|      let n = match n_op with
2654|        | Cabol_common.Ast.OpInteger n -> n
2655|        | _ ->
2656|            Error.raise (InvalidCallUsage
2657|              "value-of-output-asset N must be an integer literal")
2658|      in
2659|      let lookup =
2660|        if is_empty_literal_operand policy_op
2661|           && is_empty_literal_operand name_op then
2662|          Transform_v3_helpers.output_lovelace_value_at_index_lookup ctx n
2663|        else
2664|          let policy_data_term =
2665|            Transform_expr.lift_operand_to_data ctx policy_op
2666|          in
2667|          let name_data_term =
2668|            Transform_expr.lift_operand_to_data ctx name_op
2669|          in
2670|          Transform_v3_helpers.output_asset_value_at_index_lookup ctx n
2671|            ~policy_data_term ~name_data_term
2672|      in
2673|      TLet (result,
2674|        lookup,
2675|        mk_value VUnit)
2676|  | _ ->
2677|      Error.raise (InvalidCallUsage
2678|        "value-of-output-asset requires (N : Integer, policy, name) \
2679|         and a RETURNING variable")
2680|
2681|(** [value-of-input-asset N policy name] mirrors
2682|    [value-of-output-asset] over [txInfo.inputs[N].resolved.value]. *)
2683|and value_of_input_asset ctx call =
2684|  match call.using_params, call.returning with
2685|  | [n_op; policy_op; name_op], Some result ->
2686|      let n =
2687|        match n_op with
2688|        | Cabol_common.Ast.OpInteger n -> n
2689|        | _ ->
(more lines below)
{
  "chunk_id": "exec-20-1",
  "command": "grep -n \"output_asset_value_at_index_lookup\" src/cps/transform_v3_helpers.ml | head -n 5",
  "description": "Find output asset lookup boundedness",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "866:let output_asset_value_at_index_lookup ctx n\n",
  "original_output_bytes": 49,
  "original_output_tokens": 13,
  "truncated": false
}
Read text file `src/cps/transform_v3_helpers.ml`.
(839 line(s) above)
840|    source. [body_fn] receives a term that evaluates to the
841|    outer pair list (post-UnMapData). *)
842|let outputs_value_pair_list_uncached ctx n =
843|  let out_fields     = fresh_var "voa_out_fields" in
844|  let out_value_data = fresh_var "voa_out_value" in
845|  let unmap_result   = fresh_var "voa_outer_unmap" in
846|  TLet (out_fields, outputs_txout_fields ctx n,
847|    access_field_at out_fields
848|      Cabol_common.Plutus_v3.TxOut.value out_value_data (
849|        bind_primop PUnMapData [TVar out_value_data]
850|          unmap_result (TVar unmap_result)))
851|
852|let outputs_value_pair_list ctx n =
853|  match cached_indexed_value_pair_list ctx
854|          Cabol_common.Plutus_v3.TxInfo.outputs n
855|  with
856|  | Some cache -> TVar cache.value_pair_list_var
857|  | None -> outputs_value_pair_list_uncached ctx n
858|
859|let output_lovelace_value_at_index_lookup ctx n =
860|  let ada_data = fresh_var "voa_lov_ada_data" in
861|  with_ada_data ctx ada_data
862|    (lovelace_of_value_pairs_lookup
863|      ~ada_data_term:(TVar ada_data)
864|      (outputs_value_pair_list ctx n))
865|
866|let output_asset_value_at_index_lookup ctx n
867|    ~policy_data_term ~name_data_term =
868|  let value_pairs = outputs_value_pair_list ctx n in
869|  match output_value_map_bounds ctx.linkage_records with
870|  | Some (policy_limit, token_limit) ->
871|      bounded_or_cached_value_of_asset_lookup ctx
872|        ~policy_data_term
873|        ~name_data_term
874|        ~policy_limit
875|        ~token_limit
876|        value_pairs
877|  | None ->
878|      value_of_asset_lookup
879|        ~policy_data_term
880|        ~name_data_term
881|        value_pairs
882|
883|(** Open-code [txInfo.inputs[N].resolved] field-list extraction. *)
884|let inputs_txout_fields_uncached ctx n =
885|  let txinfo = find_txinfo_var ctx in
886|  let inputs_data = fresh_var "via_ins_d" in
887|  let inputs_list = fresh_var "via_ins_l" in
888|  let input_data = fresh_var "via_in" in
889|  let input_fields = fresh_var "via_in_fields" in
890|  let resolved_data = fresh_var "via_resolved" in
891|  let out_fields = fresh_var "via_out_fields" in
892|  extract_txinfo_field_cached ctx txinfo
893|    Cabol_common.Plutus_v3.TxInfo.inputs inputs_data (
894|      bind_primop PUnListData [TVar inputs_data] inputs_list (
895|        access_field_at inputs_list n input_data (
896|          unpack_constr_fields input_data input_fields (
897|            access_field_at input_fields 1 resolved_data (
898|              unpack_constr_fields resolved_data out_fields (TVar out_fields))))))
899|
900|let inputs_txout_fields ctx n =
901|  match cached_indexed_txout_fields ctx
902|          Cabol_common.Plutus_v3.TxInfo.inputs n
903|  with
904|  | Some cache -> TVar cache.txout_fields_var
905|  | None -> inputs_txout_fields_uncached ctx n
906|
907|(** Same extraction shape for [txInfo.inputs[N].resolved.value]. *)
908|let inputs_value_pair_list_uncached ctx n =
909|  let out_fields = fresh_var "via_out_fields" in
910|  let value_data = fresh_var "via_value" in
911|  let unmap_result = fresh_var "via_outer_unmap" in
912|  TLet (out_fields, inputs_txout_fields ctx n,
913|    access_field_at out_fields
914|      Cabol_common.Plutus_v3.TxOut.value value_data (
915|        bind_primop PUnMapData [TVar value_data]
916|          unmap_result (TVar unmap_result)))
917|
918|let inputs_value_pair_list ctx n =
919|  match cached_indexed_value_pair_list ctx
920|          Cabol_common.Plutus_v3.TxInfo.inputs n
921|  with
922|  | Some cache -> TVar cache.value_pair_list_var
923|  | None -> inputs_value_pair_list_uncached ctx n
924|
925|let indexed_value_pair_list_uncached ctx txinfo_field_index n =
926|  let open Cabol_common.Plutus_v3.TxInfo in
927|  if txinfo_field_index = outputs then
928|    outputs_value_pair_list_uncached ctx n
929|  else if txinfo_field_index = inputs then
930|    inputs_value_pair_list_uncached ctx n
931|  else
932|    TError "unsupported indexed value-pair cache source"
933|
934|let indexed_txout_fields_uncached ctx txinfo_field_index n =
935|  let open Cabol_common.Plutus_v3.TxInfo in
936|  if txinfo_field_index = outputs then
937|    outputs_txout_fields_uncached ctx n
938|  else if txinfo_field_index = inputs then
939|    inputs_txout_fields_uncached ctx n
940|  else
941|    TError "unsupported indexed TxOut field cache source"
942|
943|let input_lovelace_value_at_index_lookup ctx n =
944|  let ada_data = fresh_var "via_lov_ada_data" in
945|  with_ada_data ctx ada_data
946|    (lovelace_of_value_pairs_lookup
947|      ~ada_data_term:(TVar ada_data)
948|      (inputs_value_pair_list ctx n))
949|
950|let input_asset_value_at_index_lookup ctx n
951|    ~policy_data_term ~name_data_term =
952|  let value_pairs = inputs_value_pair_list ctx n in
953|  match input_value_map_bounds ctx.linkage_records with
954|  | Some (policy_limit, token_limit) ->
955|      bounded_or_cached_value_of_asset_lookup ctx
956|        ~policy_data_term
957|        ~name_data_term
958|        ~policy_limit
959|        ~token_limit
960|        value_pairs
961|  | None ->
962|      value_of_asset_lookup
963|        ~policy_data_term
964|        ~name_data_term
965|        value_pairs
966|
967|(** Same shape for [txInfo.mint], which is already a Map without
968|    the outputs[N].value navigation. *)
969|let mint_value_pair_list ctx =
(more lines below)
{
  "chunk_id": "exec-21-1",
  "command": "grep -n \"lean_bounded_data_value_asset_quantity_expr\\|lean_bounded_data_txout_address_asset_quantity_expr\" src/*.ml | head -n 20",
  "description": "Check bounded asset emitter sharing",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "src/blaster_predicate_internal.ml:42:let lean_bounded_data_value_asset_quantity_expr\nsrc/blaster_predicate_internal.ml:94:let lean_bounded_data_txout_address_asset_quantity_expr\nsrc/blaster_predicate_internal.ml:104:    (lean_bounded_data_value_asset_quantity_expr\nsrc/blaster_predicate_internal.ml:119:    (lean_bounded_data_value_asset_quantity_expr\nsrc/blaster_predicate_internal.ml:136:    (lean_bounded_data_value_asset_quantity_expr\nsrc/blaster_predicate_internal.ml:151:    (lean_bounded_data_value_asset_quantity_expr\nsrc/blaster_predicate_internal.ml:184:    (lean_bounded_data_value_asset_quantity_expr\nsrc/blaster_predicate_internal.ml:205:        lean_bounded_data_value_asset_quantity_expr\nsrc/blaster_predicate_internal.ml:1670:              (lean_bounded_data_value_asset_quantity_expr\nsrc/blaster_predicate_internal.ml:1688:            lean_bounded_data_value_asset_quantity_expr\n",
  "original_output_bytes": 896,
  "original_output_tokens": 224,
  "truncated": false
}
{
  "chunk_id": "exec-22-1",
  "command": "grep -n \"cabolDataConstrTag\\|cabolDataConstrFieldData\\|cabolDataConstrFieldInteger\\|cabolDataConstrFieldBytes\\|cabolDataListFields\\|cabolDataListHead\\|cabolDataListTail\\|cabolUnIData\\|cabolUnBData\" test/test_blaster_theorem.ml | head -n 60; echo; echo COUNT:; grep -c \"cabolDataConstrTag\\|cabolDataConstrFieldData\\|cabolDataConstrFieldInteger\\|cabolDataConstrFieldBytes\\|cabolDataListFields\\|cabolDataListHead\\|cabolDataListTail\\|cabolUnIData\\|cabolUnBData\" test/test_blaster_theorem.ml",
  "description": "Survey re-pinned assertions in theorem suite",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "15777:    \"def cabolData_function_data_constr_tag_spend_redeemer_ (ctx : ScriptContext) : Data :=\\n  Data.I ((match cabolDataConstrTag (cabolData_spend_redeemer ctx) with\\n   | some value => value\\n   | none => 0))\";\n16534:    \"cases redeemer\\n  all_goals\\n    try simp [cabolCurrentRedeemerConstrTagIs, cabolDataConstrTagIs] at hSource1\\n    try simp [cabolDataPathField, cabolData_account_balance_after_of_account_redeemer, cabolData_attacker_address_of_account_redeemer, cabolInteger_bank_lovelace_after_of_account_redeemer, cabolInteger_withdrawn_lovelace_of_account_redeemer, cabolRedeemerBytesPathField, cabolRedeemerIntegerPathField, cabolRedeemerPathField, cabolRedeemerTxOutRefPathField]\";\n16736:    \"def cabolDataConstrTag (data : Data) : Option Integer :=\\n  match data with\\n  | Data.Constr tag _ => some tag\\n  | _ => none\";\n16740:    \"def cabolInteger_function_data_constr_tag_vesting_redeemer_ (ctx : ScriptContext) : Integer :=\\n  (match cabolDataConstrTag (cabolData_vesting_redeemer ctx) with\\n   | some value => value\\n   | none => 0)\";\n16772:    \"def cabolInteger_function_data_constr_tag_vesting_redeemer_ (ctx : ScriptContext) : Integer :=\\n  (match cabolDataConstrTag (cabolData_vesting_redeemer ctx) with\\n   | some value => value\\n   | none => 0)\";\n17272:    \"def cabolBytes_function_data_constr_field_bytes_vesting_redeemer__0_ (ctx : ScriptContext) : CurrencySymbol :=\\n  (match cabolDataConstrFieldBytes (cabolData_vesting_redeemer ctx) 0 with\\n   | some value => value\\n   | none => \\\"\\\")\";\n17301:    \"def cabolBytes_function_data_constr_field_bytes_vesting_redeemer__0_ (ctx : ScriptContext) : CurrencySymbol :=\\n  (match cabolDataConstrFieldBytes (cabolData_vesting_redeemer ctx) 0 with\\n   | some value => value\\n   | none => \\\"\\\")\";\n17303:    \"def cabolInteger_function_data_constr_field_int_vesting_redeemer__1_ (ctx : ScriptContext) : Integer :=\\n  (match cabolDataConstrFieldInteger (cabolData_vesting_redeemer ctx) 1 with\\n   | some value => value\\n   | none => 0)\";\n17332:    \"def cabolBytes_function_data_constr_field_bytes_vesting_redeemer__0_ (ctx : ScriptContext) : CurrencySymbol :=\\n  (match cabolDataConstrFieldBytes (cabolData_vesting_redeemer ctx) 0 with\\n   | some value => value\\n   | none => \\\"\\\")\";\n17356:    \"def cabolInteger_function_data_constr_field_int_vesting_redeemer__0_ (ctx : ScriptContext) : Integer :=\\n  (match cabolDataConstrFieldInteger (cabolData_vesting_redeemer ctx) 0 with\\n   | some value => value\\n   | none => 0)\";\n17406:    \"def cabolInteger_function_data_constr_field_int_vesting_redeemer__0_ (ctx : ScriptContext) : Integer :=\\n  (match cabolDataConstrFieldInteger (cabolData_vesting_redeemer ctx) 0 with\\n   | some value => value\\n   | none => 0)\";\n17434:    \"def cabolInteger_function_data_constr_field_int_vesting_redeemer__0_ (ctx : ScriptContext) : Integer :=\\n  (match cabolDataConstrFieldInteger (cabolData_vesting_redeemer ctx) 0 with\\n   | some value => value\\n   | none => 0)\";\n17442:    \"def cabolInteger_function_data_constr_field_int_vesting_redeemer__1_ (ctx : ScriptContext) : Integer :=\\n  (match cabolDataConstrFieldInteger (cabolData_vesting_redeemer ctx) 1 with\\n   | some value => value\\n   | none => 0)\";\n17444:    \"def cabolBytes_function_data_constr_field_bytes_vesting_redeemer__2_ (ctx : ScriptContext) : CurrencySymbol :=\\n  (match cabolDataConstrFieldBytes (cabolData_vesting_redeemer ctx) 2 with\\n   | some value => value\\n   | none => \\\"\\\")\";\n17524:    \"def cabolBytes_function_data_constr_field_bytes_vesting_redeemer__0_ (ctx : ScriptContext) : CurrencySymbol :=\\n  (match cabolDataConstrFieldBytes (cabolData_vesting_redeemer ctx) 0 with\\n   | some value => value\\n   | none => \\\"\\\")\";\n17554:    \"def cabolBytes_function_data_constr_field_bytes_vesting_redeemer__0_ (ctx : ScriptContext) : CurrencySymbol :=\\n  (match cabolDataConstrFieldBytes (cabolData_vesting_redeemer ctx) 0 with\\n   | some value => value\\n   | none => \\\"\\\")\";\n17665:    \"def cabolData_function_data_constr_field_data_vesting_redeemer__0_ (ctx : ScriptContext) : Data :=\\n  (match cabolDataConstrFieldData (cabolData_vesting_redeemer ctx) 0 with\\n   | some value => value\\n   | none => Data.Constr 0 [])\";\n17669:    \"def cabolData_function_data_constr_tag_vesting_redeemer_ (ctx : ScriptContext) : Data :=\\n  Data.I ((match cabolDataConstrTag (cabolData_vesting_redeemer ctx) with\\n   | some value => value\\n   | none => 0))\";\n17707:    \"def cabolUnIData : Data -> Option Integer\\n  | Data.I value => some value\\n  | _ => none\";\n17709:    \"def cabolUnBData : Data -> Option CurrencySymbol\\n  | Data.B value => some value\\n  | _ => none\";\n17715:    \"def cabolInteger_function_un_i_data_vesting_redeemer_ (ctx : ScriptContext) : Integer :=\\n  (match cabolUnIData (cabolData_vesting_redeemer ctx) with\\n   | some value => value\\n   | none => 0)\";\n17717:    \"def cabolPubKeyHash_function_un_b_data_vesting_redeemer_ (ctx : ScriptContext) : PubKeyHash :=\\n  (match cabolUnBData (cabolData_vesting_redeemer ctx) with\\n   | some value => value\\n   | none => \\\"\\\")\";\n17769:    \"def cabolDataListFields : Data -> Option (List Data)\\n  | Data.List fields => some fields\\n  | _ => none\";\n17773:    \"def cabolData_function_constr_data_2__function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp___function_b_data_beneficiary_pkh___ (ctx : ScriptContext) : Data :=\\n  Data.Constr (2) (match cabolDataListFields (cabolData_function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp___function_b_data_beneficiary_pkh__ ctx) with\\n   | some fields => fields\\n   | none => [])\";\n17795:    \"def cabolDataListHead : Data -> Option Data\\n  | Data.List (head :: _) => some head\\n  | _ => none\";\n17797:    \"def cabolDataListTail : Data -> Option Data\\n  | Data.List tail => some (Data.List tail)\\n  | _ => none\";\n17801:    \"def cabolData_function_head_list_function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp___ (ctx : ScriptContext) : Data :=\\n  (match cabolDataListHead (cabolData_function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp__ ctx) with\\n   | some value => value\\n   | none => Data.Constr 0 [])\";\n17803:    \"def cabolData_function_tail_list_function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp___ (ctx : ScriptContext) : Data :=\\n  (match cabolDataListTail (cabolData_function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp__ ctx) with\\n   | some value => value\\n   | none => Data.Constr 0 [])\";\n17901:    \"def cabolBytes_function_data_constr_field_bytes_vesting_redeemer__0_ (ctx : ScriptContext) : CurrencySymbol :=\\n  (match cabolDataConstrFieldBytes (cabolData_vesting_redeemer ctx) 0 with\\n   | some value => value\\n   | none => \\\"\\\")\";\n18110:    \"def cabolDataConstrFieldData (data : Data) (index : Nat) : Option Data :=\\n  match data with\\n  | Data.Constr _ fields =>\";\n18112:    \"def cabolDataConstrFieldInteger (data : Data) (index : Nat) : Option Integer :=\\n  match cabolDataConstrFieldData data index with\";\n18114:    \"def cabolData_function_data_constr_field_data_vesting_redeemer__0_ (ctx : ScriptContext) : Data :=\\n  (match cabolDataConstrFieldData (cabolData_vesting_redeemer ctx) 0 with\\n   | some value => value\\n   | none => Data.Constr 0 [])\";\n18116:    \"def cabolInteger_function_data_constr_field_int_vesting_redeemer__1_ (ctx : ScriptContext) : Integer :=\\n  (match cabolDataConstrFieldInteger (cabolData_vesting_redeemer ctx) 1 with\\n   | some value => value\\n   | none => 0)\";\n18118:    \"def cabolData_function_data_constr_field_data_vesting_redeemer__2_ (ctx : ScriptContext) : Data :=\\n  (match cabolDataConstrFieldData (cabolData_vesting_redeemer ctx) 2 with\\n   | some value => value\\n   | none => Data.Constr 0 [])\";\n18120:    \"def cabolInteger_function_data_constr_tag_function_data_constr_field_data_vesting_redeemer__2__ (ctx : ScriptContext) : Integer :=\\n  (match cabolDataConstrTag (cabolData_function_data_constr_field_data_vesting_redeemer__2_ ctx) with\\n   | some value => value\\n   | none => 0)\";\n18142:    \"def cabolDataConstrFieldBytes (data : Data) (index : Nat) : Option CurrencySymbol :=\\n  match cabolDataConstrFieldData data index with\\n  | some (Data.B value) => some value\\n  | _ => none\";\n18144:    \"def cabolScriptHash_function_data_constr_field_bytes_vesting_redeemer__0_ (ctx : ScriptContext) : ScriptHash :=\\n  (match cabolDataConstrFieldBytes (cabolData_vesting_redeemer ctx) 0 with\\n   | some value => value\\n   | none => \\\"\\\")\";\n18146:    \"def cabolBytes_function_data_constr_field_bytes_vesting_redeemer__1_ (ctx : ScriptContext) : CurrencySymbol :=\\n  (match cabolDataConstrFieldBytes (cabolData_vesting_redeemer ctx) 1 with\\n   | some value => value\\n   | none => \\\"\\\")\";\n18150:    \"def cabolTokenName_function_data_constr_field_bytes_vesting_redeemer__2_ (ctx : ScriptContext) : TokenName :=\\n  (match cabolDataConstrFieldBytes (cabolData_vesting_redeemer ctx) 2 with\\n   | some value => value\\n   | none => \\\"\\\")\";\n18154:    \"def cabolPubKeyHash_function_data_constr_field_bytes_vesting_redeemer__4_ (ctx : ScriptContext) : PubKeyHash :=\\n  (match cabolDataConstrFieldBytes (cabolData_vesting_redeemer ctx) 4 with\\n   | some value => value\\n   | none => \\\"\\\")\";\n18181:    \"def cabolBytes_function_data_constr_field_bytes_vesting_redeemer__0_ (ctx : ScriptContext) : CurrencySymbol :=\\n  (match cabolDataConstrFieldBytes (cabolData_vesting_redeemer ctx) 0 with\\n   | some value => value\\n   | none => \\\"\\\")\";\n20279:    \"match cabolTxOutRefFromData (Data.Constr (0) (match cabolDataListFields (cabolData_function_list_data_function_b_data_expected_tx_id___function_i_data_1__ ctx) with\\n   | some fields => fields\\n   | none => [])) with\";\n22428:    \"def cabolDataConstrTagIs (expected : Integer) (data : Data) : Prop :=\";\n22434:    \"| .CertifyingScript _ cert => cabolDataConstrTagIs expected (IsData.toData cert)\";\n22519:    \"| some value => cabolDataConstrTagIs expected value\";\n22756:    \"| .ProposingScript _ proposal => cabolDataConstrTagIs expected (IsData.toData proposal)\";\n22803:    \"| .ProposingScript _ proposal => cabolDataConstrTagIs expected proposal.ppGovernanceAction\";\n22888:    \"| some value => cabolDataConstrTagIs expected value\";\n23066:    \"| .RewardingScript cred => cabolDataConstrTagIs expected (IsData.toData cred)\";\n23418:    \"| .VotingScript voter => cabolDataConstrTagIs expected (IsData.toData voter)\";\n\nCOUNT:\n50\n",
  "original_output_bytes": 10369,
  "original_output_tokens": 2593,
  "truncated": false
}
{
  "chunk_id": "exec-23-1",
  "command": "grep -n 'error _ =>' test/test_blaster_theorem.ml | head -n 20; echo ===; grep -n 'error _ => none' test/test_blaster_theorem.ml | head -n 10; echo ===; grep -n 'divideInteger\\|quotientInteger\\|remainderInteger\\|modInteger\\|indexByteString' test/test_blaster_theorem.ml | head -n 20",
  "description": "Check divide-wrap re-pins",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "16762:    \"def cabolInteger_function_divide_integer_deadline_timestamp__2_ (ctx : ScriptContext) : Integer :=\\n  (match (match divideInteger (cabolInteger_deadline_timestamp ctx) (2) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n16764:    \"def cabolInteger_function_quotient_integer_deadline_timestamp__function_length_bytestring_beneficiary_pkh__ (ctx : ScriptContext) : Integer :=\\n  (match (match quotientInteger (cabolInteger_deadline_timestamp ctx) (cabolInteger_function_length_bytestring_beneficiary_pkh_ ctx) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n16768:    \"def cabolInteger_function_remainder_integer_deadline_timestamp__97_ (ctx : ScriptContext) : Integer :=\\n  (match (match remainderInteger (cabolInteger_deadline_timestamp ctx) (97) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n16774:    \"def cabolInteger_function_mod_integer_function_data_constr_tag_vesting_redeemer___2_ (ctx : ScriptContext) : Integer :=\\n  (match (match modInteger (cabolInteger_function_data_constr_tag_vesting_redeemer_ ctx) (2) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n17299:    \"def cabolInteger_function_index_bytestring_function_append_bytestring__aa___beneficiary_pkh___0_ (ctx : ScriptContext) : Integer :=\\n  (match (match indexByteString (cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ ctx) (0) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n17305:    \"def cabolInteger_function_index_bytestring_function_data_constr_field_bytes_vesting_redeemer__0___function_data_constr_field_int_vesting_redeemer__1__ (ctx : ScriptContext) : Integer :=\\n  (match (match indexByteString (cabolBytes_function_data_constr_field_bytes_vesting_redeemer__0_ ctx) (cabolInteger_function_data_constr_field_int_vesting_redeemer__1_ ctx) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n17360:    \"def cabolScriptHash_function_integer_to_bytestring_true__8__function_data_constr_field_int_vesting_redeemer__0__ (ctx : ScriptContext) : ScriptHash :=\\n  (match integerToByteString true (8) (cabolInteger_function_data_constr_field_int_vesting_redeemer__0_ ctx) with\\n   | .ok value => value\\n   | .error _ => \\\"\\\")\";\n17362:    \"def cabolPubKeyHash_function_integer_to_bytestring_false__function_length_bytestring_beneficiary_pkh___7_ (ctx : ScriptContext) : PubKeyHash :=\\n  (match integerToByteString false (cabolInteger_function_length_bytestring_beneficiary_pkh_ ctx) (7) with\\n   | .ok value => value\\n   | .error _ => \\\"\\\")\";\n17364:    \"def cabolBytes_function_integer_to_bytestring_true__8__function_data_constr_field_int_vesting_redeemer__0__ (ctx : ScriptContext) : CurrencySymbol :=\\n  (match integerToByteString true (8) (cabolInteger_function_data_constr_field_int_vesting_redeemer__0_ ctx) with\\n   | .ok value => value\\n   | .error _ => \\\"\\\")\";\n17410:    \"def cabolScriptHash_function_cons_bytestring_function_data_constr_field_int_vesting_redeemer__0___function_append_bytestring__aa___beneficiary_pkh__ (ctx : ScriptContext) : ScriptHash :=\\n  (match consByteStringV2 (cabolInteger_function_data_constr_field_int_vesting_redeemer__0_ ctx) (cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ ctx) with\\n   | .ok value => value\\n   | .error _ => \\\"\\\")\";\n17412:    \"def cabolPubKeyHash_function_replicate_byte_function_length_bytestring_beneficiary_pkh___7_ (ctx : ScriptContext) : PubKeyHash :=\\n  (match replicateByte (cabolInteger_function_length_bytestring_beneficiary_pkh_ ctx) (7) with\\n   | .ok value => value\\n   | .error _ => \\\"\\\")\";\n17526:    \"(match PlutusCore.Bitwise.readBit ((cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ ctx).data) (cabolInteger_function_length_bytestring_beneficiary_pkh_ ctx) with\\n   | .ok value => cabolBoolHolds value\\n   | .error _ => False)\";\n17528:    \"(match PlutusCore.Bitwise.readBit ((cabolBytes_function_data_constr_field_bytes_vesting_redeemer__0_ ctx).data) (0) with\\n   | .ok value => if value then False else True\\n   | .error _ => False)\";\n17623:    \"def cabolBytes_function_cons_bytes_1__beneficiary_pkh_ (ctx : ScriptContext) : CurrencySymbol :=\\n  (match consByteStringV2 (1) (cabolBytes_beneficiary_pkh ctx) with\\n   | .ok value => value\\n   | .error _ => \\\"\\\")\";\n17905:    \"(match PlutusCore.Crypto.Ed25519.verifyEd25519Signature (cabolBytes_beneficiary_pkh ctx) (cabolBytes_function_append_bytestring__msg___beneficiary_pkh_ ctx) (cabolBytes_function_data_constr_field_bytes_vesting_redeemer__0_ ctx) with\\n   | .ok value => cabolBoolHolds value\\n   | .error _ => False)\";\n17907:    \"(match PlutusCore.Crypto.Secp256k1.verifyEcdsaSecp256k1Signature (cabolBytes_function_data_constr_field_bytes_vesting_redeemer__1_ ctx) (cabolBytes_beneficiary_pkh ctx) (cabolBytes_function_data_constr_field_bytes_vesting_redeemer__2_ ctx) with\\n   | .ok value => if value then False else True\\n   | .error _ => False)\";\n17909:    \"(match PlutusCore.Crypto.Secp256k1.verifySchnorrSecp256k1Signature (cabolBytes_function_data_constr_field_bytes_vesting_redeemer__3_ ctx) (cabolBytes_beneficiary_pkh ctx) (cabolBytes_function_append_bytestring_beneficiary_pkh___sig__ ctx) with\\n   | .ok value => cabolBoolHolds value\\n   | .error _ => False)\";\n===\n16762:    \"def cabolInteger_function_divide_integer_deadline_timestamp__2_ (ctx : ScriptContext) : Integer :=\\n  (match (match divideInteger (cabolInteger_deadline_timestamp ctx) (2) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n16764:    \"def cabolInteger_function_quotient_integer_deadline_timestamp__function_length_bytestring_beneficiary_pkh__ (ctx : ScriptContext) : Integer :=\\n  (match (match quotientInteger (cabolInteger_deadline_timestamp ctx) (cabolInteger_function_length_bytestring_beneficiary_pkh_ ctx) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n16768:    \"def cabolInteger_function_remainder_integer_deadline_timestamp__97_ (ctx : ScriptContext) : Integer :=\\n  (match (match remainderInteger (cabolInteger_deadline_timestamp ctx) (97) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n16774:    \"def cabolInteger_function_mod_integer_function_data_constr_tag_vesting_redeemer___2_ (ctx : ScriptContext) : Integer :=\\n  (match (match modInteger (cabolInteger_function_data_constr_tag_vesting_redeemer_ ctx) (2) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n17299:    \"def cabolInteger_function_index_bytestring_function_append_bytestring__aa___beneficiary_pkh___0_ (ctx : ScriptContext) : Integer :=\\n  (match (match indexByteString (cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ ctx) (0) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n17305:    \"def cabolInteger_function_index_bytestring_function_data_constr_field_bytes_vesting_redeemer__0___function_data_constr_field_int_vesting_redeemer__1__ (ctx : ScriptContext) : Integer :=\\n  (match (match indexByteString (cabolBytes_function_data_constr_field_bytes_vesting_redeemer__0_ ctx) (cabolInteger_function_data_constr_field_int_vesting_redeemer__1_ ctx) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n===\n16758:    \"open PlutusCore.Integer (Integer addInteger subtractInteger multiplyInteger divideInteger quotientInteger remainderInteger modInteger)\";\n16762:    \"def cabolInteger_function_divide_integer_deadline_timestamp__2_ (ctx : ScriptContext) : Integer :=\\n  (match (match divideInteger (cabolInteger_deadline_timestamp ctx) (2) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n16764:    \"def cabolInteger_function_quotient_integer_deadline_timestamp__function_length_bytestring_beneficiary_pkh__ (ctx : ScriptContext) : Integer :=\\n  (match (match quotientInteger (cabolInteger_deadline_timestamp ctx) (cabolInteger_function_length_bytestring_beneficiary_pkh_ ctx) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n16768:    \"def cabolInteger_function_remainder_integer_deadline_timestamp__97_ (ctx : ScriptContext) : Integer :=\\n  (match (match remainderInteger (cabolInteger_deadline_timestamp ctx) (97) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n16774:    \"def cabolInteger_function_mod_integer_function_data_constr_tag_vesting_redeemer___2_ (ctx : ScriptContext) : Integer :=\\n  (match (match modInteger (cabolInteger_function_data_constr_tag_vesting_redeemer_ ctx) (2) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n17264:    \"open PlutusCore.ByteString (appendByteString lengthOfByteString indexByteString sliceByteString consByteStringV2 equalsByteString lessThanByteString lessThanEqualsByteString)\";\n17295:    \"open PlutusCore.ByteString (appendByteString lengthOfByteString indexByteString sliceByteString consByteStringV2 equalsByteString lessThanByteString lessThanEqualsByteString)\";\n17299:    \"def cabolInteger_function_index_bytestring_function_append_bytestring__aa___beneficiary_pkh___0_ (ctx : ScriptContext) : Integer :=\\n  (match (match indexByteString (cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ ctx) (0) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n17305:    \"def cabolInteger_function_index_bytestring_function_data_constr_field_bytes_vesting_redeemer__0___function_data_constr_field_int_vesting_redeemer__1__ (ctx : ScriptContext) : Integer :=\\n  (match (match indexByteString (cabolBytes_function_data_constr_field_bytes_vesting_redeemer__0_ ctx) (cabolInteger_function_data_constr_field_int_vesting_redeemer__1_ ctx) with\\n        | .ok value => some value\\n        | .error _ => none) with\\n   | some value => value\\n   | none => 0)\";\n17400:    \"open PlutusCore.ByteString (appendByteString lengthOfByteString indexByteString sliceByteString consByteStringV2 equalsByteString lessThanByteString lessThanEqualsByteString)\";\n17432:    \"open PlutusCore.ByteString (appendByteString lengthOfByteString indexByteString sliceByteString consByteStringV2 equalsByteString lessThanByteString lessThanEqualsByteString)\";\n17550:    \"open PlutusCore.ByteString (appendByteString lengthOfByteString indexByteString sliceByteString consByteStringV2 equalsByteString lessThanByteString lessThanEqualsByteString)\";\n17584:    \"open PlutusCore.Integer (Integer addInteger subtractInteger multiplyInteger divideInteger quotientInteger remainderInteger modInteger)\";\n17611:    \"open PlutusCore.ByteString (appendByteString lengthOfByteString indexByteString sliceByteString consByteStringV2 equalsByteString lessThanByteString lessThanEqualsByteString)\";\n18177:    \"open PlutusCore.ByteString (appendByteString lengthOfByteString indexByteString sliceByteString consByteStringV2 equalsByteString lessThanByteString lessThanEqualsByteString)\";\n",
  "original_output_bytes": 11611,
  "original_output_tokens": 2903,
  "truncated": false
}
{
  "chunk_id": "exec-24-1",
  "command": "grep -l \"INTEGER-TO-BYTESTRING\\|CONS-BYTESTRING\\|REPLICATE-BYTE\\|WRITE-BIT\\|BLS12\\|SERIALISE\\|HEAD-LIST\\|TAIL-LIST\\|UN-I-DATA\\|UN-B-DATA\\|DATA-CONSTR\\|DIVIDE-INTEGER\\|QUOTIENT\\|REMAINDER\\|MOD-INTEGER\\|INDEX-BYTESTRING\\|LIST-DATA\\|CONSTR-DATA\" test/contracts/ctf_*.cabol test/contracts/bank_*.cabol 2>/dev/null; echo ===; grep -h -o \"FUNCTION [A-Z0-9-]*\" test/contracts/ctf_08_lending_missing_borrower_payment_defect.cabol | sort -u",
  "description": "Census which rows use partial builtins",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "test/contracts/ctf_08_lending_missing_borrower_payment_defect.cabol\ntest/contracts/bank_11_cheques_unbound_key_defect.cabol\ntest/contracts/bank_12_free_pass_replay_defect.cabol\ntest/contracts/bank_13_almost_there_cheque_id_defect.cabol\n===\nFUNCTION DATA-CONSTR-FIELD-DATA\nFUNCTION DATA-CONSTR-TAG\nFUNCTION LE-INTEGER\n",
  "original_output_bytes": 317,
  "original_output_tokens": 80,
  "truncated": false
}
{
  "chunk_id": "exec-25-1",
  "command": "grep -h -o \"INTEGER-TO-BYTESTRING\\|CONS-BYTESTRING\\|REPLICATE-BYTE\\|WRITE-BIT[A-Z-]*\\|BLS12[A-Z0-9-]*\\|SERIALISE[A-Z-]*\\|HEAD-LIST\\|TAIL-LIST\\|UN-I-DATA\\|UN-B-DATA\\|DATA-CONSTR[A-Z-]*\\|DIVIDE-INTEGER\\|QUOTIENT[A-Z-]*\\|REMAINDER[A-Z-]*\\|MOD-INTEGER\\|INDEX-BYTESTRING\\|LIST-DATA\\|CONSTR-DATA\" test/contracts/bank_11_cheques_unbound_key_defect.cabol test/contracts/bank_12_free_pass_replay_defect.cabol test/contracts/bank_13_almost_there_cheque_id_defect.cabol | sort | uniq -c; echo ===; grep -n \"CHEQUE-ID\\|cheque\" test/contracts/bank_13_almost_there_cheque_id_defect.cabol | head -n 15",
  "description": "Identify builtins in bank rows",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "      9 SERIALISE-DATA\n===\n2:       CONTRACT-ID. BANK-13-ALMOST-THERE-CHEQUE-ID-DEFECT.\n9:      * Bank 13 adds a valid_cheque_ids list to the account datum.\n10:      * Spending a cheque requires the selected cheque id to be present\n13:      * cheque id. A signature shared for one cheque id can therefore be\n19:      * models the before/after valid-cheque-id lists as raw Data\n55:          10 REDEEMED-CHEQUE-ID    PIC S9(18) USAGE COMP-5.\n59:          10 VALID-CHEQUE-IDS-BEFORE USAGE DATA.\n60:          10 VALID-CHEQUE-IDS-AFTER  USAGE DATA.\n68:          15 VALID-CHEQUE-IDS      USAGE DATA.\n71:       THEOREM AMOUNT-SIGNATURE-CAN-USE-DIFFERENT-CHEQUE-ID.\n76:                    REDEEMED-CHEQUE-ID OF ACCOUNT-REDEEMER\n92:                     VALID-CHEQUE-IDS-BEFORE OF ACCOUNT-REDEEMER\n101:                     VALID-CHEQUE-IDS-AFTER OF ACCOUNT-REDEEMER\n135:                USING VALID-CHEQUE-IDS VALID-CHEQUE-IDS-BEFORE\n138:              REJECT BECAUSE \"unexpected valid cheque id set\"\n",
  "original_output_bytes": 989,
  "original_output_tokens": 248,
  "truncated": false
}
{
  "chunk_id": "exec-26-1",
  "command": "grep -n \"cabolDataConstrTagIs\\|cabolSerialiseData\" src/blaster_spec_internal.ml | head; echo ===; grep -n \"validate_theorems\\|validate_theorem_names\" src/blaster_gen.ml src/blaster_*.ml | grep -v \"let validate\" | head -n 20",
  "description": "Check ConstrTagIs def and validation gate wiring",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "906:def cabolSerialiseData (d : Data) : CurrencySymbol :=\n1642:def cabolDataConstrTagIs (expected : Integer) (data : Data) : Prop :=\n1657:  cabolDataConstrTagIs expected ctx.scriptContextRedeemer\n1678:  | some value => cabolDataConstrTagIs expected value\n1683:  | some datum => cabolDataConstrTagIs expected datum\n1707:  | some value => cabolDataConstrTagIs expected value\n1712:  | .CertifyingScript _ cert => cabolDataConstrTagIs expected (IsData.toData cert)\n1736:  | some value => cabolDataConstrTagIs expected value\n1755:  | .ProposingScript _ proposal => cabolDataConstrTagIs expected proposal.ppGovernanceAction\n1765:  | .ProposingScript _ proposal => cabolDataConstrTagIs expected (IsData.toData proposal)\n===\nsrc/blaster_model_internal.ml:71:   frozen WO fallback, [validate_theorem_names] below therefore rejects\nsrc/blaster_model_internal.ml:1339:  validate_theorem_names program;\nsrc/blaster_theorem_internal.ml:3062:     Keyword collisions are rejected upstream by validate_theorem_names\nsrc/blaster_validation_internal.ml:1816:  validate_theorems program;\n",
  "original_output_bytes": 1069,
  "original_output_tokens": 268,
  "truncated": false
}
{
  "chunk_id": "exec-27-1",
  "command": "sed -n '1635,1660p' src/blaster_spec_internal.ml; echo ===; sed -n '1800,1830p' src/blaster_validation_internal.ml; echo ===; grep -n \"validate\\b\\|validate_program\\|Blaster_validation\\|Validation_internal\" src/blaster_gen.ml | head -n 20",
  "description": "Check TagIs soundness and entry-point validation",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "  ownCurrencySymbol ctx = some expected\n\ndef cabolCurrentSpendingUtxoIs (expected : TxOutRef) (ctx : ScriptContext) : Prop :=\n  match ctx.scriptContextScriptInfo with\n  | .SpendingScript ref _ => ref = expected\n  | _ => False\n\ndef cabolDataConstrTagIs (expected : Integer) (data : Data) : Prop :=\n  match data with\n  | Data.Constr tag _ => tag = expected\n  | _ => False\n\ndef cabolDataIntegerCompare\n    (cmp : CabolIntegerComparison)\n    (expected : Integer)\n    (data : Data) : Prop :=\n  match data with\n  | Data.I actual =>\n      if cabolCompareInteger cmp actual expected then True else False\n  | _ => False\n\ndef cabolCurrentRedeemerConstrTagIs (expected : Integer) (ctx : ScriptContext) : Prop :=\n  cabolDataConstrTagIs expected ctx.scriptContextRedeemer\n\ndef cabolCurrentRedeemerIs (expected : Data) (ctx : ScriptContext) : Prop :=\n  ctx.scriptContextRedeemer = expected\n===\n       List.iter (validate_integer_operand program theorem) ints;\n       List.iter (validate_utxo_operand program theorem) utxos;\n       List.iter (validate_script_hash_operand program theorem) scripts;\n       List.iter (validate_datum_hash_operand program theorem) datum_hashes;\n       List.iter (validate_address_operand program theorem) address_operands;\n       List.iter (validate_data_operand program theorem) datas;\n       referenced_selected_reference_input_names_for_theorem\n         ~program theorem.node\n       |> List.iter (fun name ->\n            match find_selected_reference_input program name with\n            | Some (_, _, filters) ->\n                validate_selected_reference_input_filter_operands\n                  program theorem name filters\n            | None -> ()))\n\nlet validate_theorem_generation program =\n  validate_theorems program;\n  validate_unique_selected_bindings program;\n  validate_unique_selected_binding_lean_names program;\n  validate_external_parameter_declarations program;\n  program.verification.node.blaster_theorems\n  |> List.iter (validate_datum_from_replacements program);\n  program.verification.node.blaster_theorems\n  |> List.iter (validate_bool_function_predicates program);\n  validate_placeholder_lean_name_collisions program;\n  validate_theorem_generation_operands program\n\nlet unique_blaster_theorem_parameters program =\n  let seen = Hashtbl.create 16 in\n  blaster_theorem_parameters program\n  |> List.filter (fun parameter ->\n===\n",
  "original_output_bytes": 2363,
  "original_output_tokens": 591,
  "truncated": false
}
{
  "chunk_id": "exec-28-1",
  "command": "grep -n \"let .*source\\|let manifest\\|validate\" src/blaster_gen.ml | head -n 30; echo ===; wc -l src/blaster_gen.ml",
  "description": "Survey Blastergen entry points",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "===\n3 src/blaster_gen.ml\n",
  "original_output_bytes": 25,
  "original_output_tokens": 7,
  "truncated": false
}
Read text file `src/blaster_gen.ml`.
1|(** Public compatibility facade for Blaster project generation. *)
2|
3|include Blaster_scaffold_internal
{
  "chunk_id": "exec-29-1",
  "command": "grep -rn \"let lean_source\\|let spec_source\\|let manifest_json\\|let obligations_source\\|let diagnostics_source\\|let prepared_source\\|let readme_source\\|let lean_decl_name\" src/*.ml src/*.mli 2>/dev/null | head -n 20",
  "description": "Find generation entry points",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "src/blaster_model_internal.ml:81:let lean_decl_name s =\nsrc/blaster_scaffold_internal.ml:45:let prepared_source_with_prep_fuel_with_profile\nsrc/blaster_scaffold_internal.ml:106:let prepared_source_with_prep_fuel ~prep_fuel ~program ~artifact_hex =\nsrc/blaster_scaffold_internal.ml:111:let prepared_source ~program ~artifact_hex =\nsrc/blaster_scaffold_internal.ml:290:let obligations_source_with_prep_fuel ~prep_fuel:_ ~program ~artifact_hex:_ =\nsrc/blaster_scaffold_internal.ml:316:let obligations_source ~program ~artifact_hex =\nsrc/blaster_scaffold_internal.ml:320:let lean_source_with_prep_fuel ~prep_fuel:_ ~solver_timeout ~program ~artifact_hex:_ =\nsrc/blaster_scaffold_internal.ml:353:let lean_source ~program ~artifact_hex =\nsrc/blaster_scaffold_internal.ml:409:let diagnostics_source_with_prep_fuel ~prep_fuel:_ ~program ~artifact_hex:_ =\nsrc/blaster_scaffold_internal.ml:449:let diagnostics_source ~program ~artifact_hex =\nsrc/blaster_scaffold_internal.ml:453:let manifest_json_with_prep_fuel_with_profile\nsrc/blaster_scaffold_internal.ml:714:let manifest_json_with_prep_fuel ~prep_fuel ~solver_timeout ~program\nsrc/blaster_scaffold_internal.ml:720:let manifest_json ~program ~uplc_file ~flat_file ~cbor_file =\nsrc/blaster_scaffold_internal.ml:724:let readme_source_with_prep_fuel_with_profile\nsrc/blaster_scaffold_internal.ml:874:let readme_source_with_prep_fuel ~prep_fuel ~solver_timeout ~program\nsrc/blaster_scaffold_internal.ml:880:let readme_source ~program ~uplc_file ~flat_file ~cbor_file =\nsrc/blaster_spec_internal.ml:4:let spec_source ~program =\n",
  "original_output_bytes": 1566,
  "original_output_tokens": 392,
  "truncated": false
}
{
  "chunk_id": "exec-30-1",
  "command": "sed -n '1,60p' src/blaster_spec_internal.ml; echo ===SCAFFOLD-VALIDATE===; grep -n \"validate_theorem_generation\\|validate_theorems\" src/blaster_scaffold_internal.ml src/blaster_spec_internal.ml | head",
  "description": "Check validation at each entry point",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "include Blaster_validation_internal\nopen Cabol_common.Ast\n\nlet spec_source ~program =\n  validate_theorem_generation program;\n  let pkhs, bytes, token_names, ints, utxos, script_hashes, datas =\n    placeholders_for_program program\n  in\n  let datum_hashes = datum_hash_placeholders_for_program program in\n  let _, filter_bytes, filter_token_names, filter_ints, _, _, filter_datas =\n    selected_reference_input_filter_placeholders program\n  in\n  let filter_bytes = unique_operands filter_bytes in\n  let filter_token_names = unique_operands filter_token_names in\n  let filter_ints = unique_operands filter_ints in\n  let filter_datas = dependency_order_operands filter_datas in\n  let is_raw_data_function_operand = function\n    | OpFunctionCall (name, _)\n      when is_byte_theorem_operand_function_name name\n           || is_integer_theorem_operand_function_name name\n           || is_i_data_function_name name\n           || is_b_data_function_name name\n           || is_list_data_function_name name\n           || is_constr_data_function_name name\n           || is_head_list_function_name name\n           || is_tail_list_function_name name ->\n        true\n    | _ -> false\n  in\n  let filter_operand_keys =\n    List.map operand_sort_key\n      (filter_bytes @ filter_token_names @ filter_ints @ filter_datas)\n  in\n  let is_filter_operand operand =\n    List.exists\n      (fun key -> key = operand_sort_key operand)\n      filter_operand_keys\n  in\n  let bytes = List.filter (fun operand -> not (is_filter_operand operand)) bytes in\n  let token_names =\n    List.filter (fun operand -> not (is_filter_operand operand)) token_names\n  in\n  let ints = List.filter (fun operand -> not (is_filter_operand operand)) ints in\n  let datas = List.filter (fun operand -> not (is_filter_operand operand)) datas in\n  let datum_function_bytes, datum_function_ints, datum_function_datas =\n    function_argument_placeholders datum_hashes\n  in\n  let datum_function_token_names =\n    function_argument_token_name_placeholders datum_hashes\n  in\n  let integer_function_bytes, integer_function_ints, integer_function_datas =\n    function_argument_placeholders ints\n  in\n  let integer_function_token_names =\n    function_argument_token_name_placeholders ints\n  in\n  let bytes =\n    unique_operands\n      (bytes @ datum_function_bytes @ integer_function_bytes)\n  in\n===SCAFFOLD-VALIDATE===\nsrc/blaster_scaffold_internal.ml:50:  validate_theorem_generation program;\nsrc/blaster_scaffold_internal.ml:182:  validate_theorem_generation program;\nsrc/blaster_scaffold_internal.ml:291:  validate_theorem_generation program;\nsrc/blaster_scaffold_internal.ml:321:  validate_theorem_generation program;\nsrc/blaster_scaffold_internal.ml:375:  validate_theorem_generation program;\nsrc/blaster_scaffold_internal.ml:410:  validate_theorem_generation program;\nsrc/blaster_scaffold_internal.ml:461:  validate_theorem_generation program;\nsrc/blaster_scaffold_internal.ml:732:  validate_theorem_generation program;\nsrc/blaster_scaffold_internal.ml:907:    validate_theorem_generation program;\nsrc/blaster_spec_internal.ml:5:  validate_theorem_generation program;\n",
  "original_output_bytes": 3112,
  "original_output_tokens": 778,
  "truncated": false
}
{
  "chunk_id": "exec-31-1",
  "command": "grep -rn \"TAIL-LIST\\|TAIL_LIST\\|tail_list\\|TailList\" src/cps/transform_expr.ml src/cps/transform.ml src/blaster_operand_internal.ml 2>/dev/null | head -n 15; echo ===; grep -n \"TAIL\" src/parser/lexer.mll src/parser/*.mly 2>/dev/null | head; ls src/parser/ 2>/dev/null || ls src/ | head -n 40",
  "description": "Find TAIL-LIST compilation and parser layout",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "src/cps/transform_expr.ml:37:      bind_primop PTailList [list_term] tail_var\nsrc/cps/transform_expr.ml:345:                            TPrimApp (PTailList, [TVar lst_param], k_tail))),\nsrc/cps/transform_expr.ml:406:                  TPrimApp (PTailList, [term], k))\nsrc/cps/transform_expr.ml:423:                     bind_primop PTailList [TVar list_v] tl\nsrc/cps/transform_expr.ml:552:                    bind_primop PTailList [TVar lst_param] tail_var\nsrc/cps/transform_expr.ml:637:                      TPrimApp (PTailList, [term], k))\nsrc/cps/transform_expr.ml:690:                  bind_primop PTailList [TVar lst_param] tail_var\nsrc/cps/transform_expr.ml:806:              TPrimApp (PTailList, [term], k))\nsrc/cps/transform_expr.ml:846:          bind_primop PTailList [TVar lst_param] tail_var\nsrc/cps/transform_expr.ml:1292:       | \"TAIL-LIST\" | \"TAIL_LIST\" ->\nsrc/cps/transform_expr.ml:1293:           expect_args \"TAIL-LIST\" 1 (fun () ->\nsrc/cps/transform_expr.ml:1296:                 with_unlisted_data \"tail_list\" data_op (fun list ->\nsrc/cps/transform_expr.ml:1297:                   let k_tail = fresh_cont \"tail_list\" in\nsrc/cps/transform_expr.ml:1298:                   let k_data = fresh_cont \"tail_list_data\" in\nsrc/cps/transform_expr.ml:1299:                   let tail = fresh_var \"tail_list_result\" in\n===\ndune\nerror_report.ml\nerror_report.mli\nhierarchy_builder.ml\nhierarchy_builder.mli\nlexer.mll\nparse.ml\nparse.mli\nparser.automaton\nparser.conflicts\nparser.mly\nsyntax_helper.ml\ntest_lexer.ml\ntest_parse.ml\ntest_parser.ml\n",
  "original_output_bytes": 1544,
  "original_output_tokens": 386,
  "truncated": false
}
Read text file `src/cps/transform_expr.ml`.
(1279 line(s) above)
1280|                       TPrimApp (PUnListData, [TVar fields_data], k_unlist))))
1281|             | _ -> invariant_arg_shape "CONSTR-DATA")
1282|       | "HEAD-LIST" | "HEAD_LIST" ->
1283|           expect_args "HEAD-LIST" 1 (fun () ->
1284|             match args with
1285|             | [data_op] ->
1286|                 with_unlisted_data "head_list" data_op (fun list ->
1287|                   let k = fresh_cont "head_list" in
1288|                   let r = fresh_var "head_list_result" in
1289|                   TLetCont (k, [r], TVar r,
1290|                     TPrimApp (PHeadList, [TVar list], k)))
1291|             | _ -> invariant_arg_shape "HEAD-LIST")
1292|       | "TAIL-LIST" | "TAIL_LIST" ->
1293|           expect_args "TAIL-LIST" 1 (fun () ->
1294|             match args with
1295|             | [data_op] ->
1296|                 with_unlisted_data "tail_list" data_op (fun list ->
1297|                   let k_tail = fresh_cont "tail_list" in
1298|                   let k_data = fresh_cont "tail_list_data" in
1299|                   let tail = fresh_var "tail_list_result" in
1300|                   let data = fresh_var "tail_list_data_result" in
1301|                   TLetCont (k_data, [data], TVar data,
1302|                     TLetCont (k_tail, [tail],
1303|                       TPrimApp (PListData, [TVar tail], k_data),
1304|                       TPrimApp (PTailList, [TVar list], k_tail))))
1305|             | _ -> invariant_arg_shape "TAIL-LIST")
1306|       | "NULL-LIST" | "NULL_LIST" ->
1307|           expect_args "NULL-LIST" 1 (fun () ->
1308|             match args with
1309|             | [data_op] ->
1310|                 with_unlisted_data "null_list" data_op (fun list ->
1311|                   let k = fresh_cont "null_list" in
1312|                   let r = fresh_var "null_list_result" in
1313|                   TLetCont (k, [r], TVar r,
1314|                     TPrimApp (PNullList, [TVar list], k)))
1315|             | _ -> invariant_arg_shape "NULL-LIST")
1316|       | "UN-I-DATA" | "UN_I_DATA" ->
1317|           expect_args "UN-I-DATA" 1 (fun () ->
1318|             match args with
1319|             | [data_op] ->
(more lines below)
{
  "chunk_id": "exec-32-1",
  "command": "grep -h -o \"FUNCTION [A-Z0-9-]*\" test/contracts/ctf_*.cabol test/contracts/bank_*.cabol | sort -u | head -n 60",
  "description": "List all FUNCTIONs used by product rows",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "FUNCTION ADD-INTEGER\nFUNCTION BLAKE2B-224\nFUNCTION DATA-CONSTR-FIELD-DATA\nFUNCTION DATA-CONSTR-TAG\nFUNCTION EQ-BYTES\nFUNCTION EQ-INTEGER\nFUNCTION LE-INTEGER\nFUNCTION LENGTH-BYTESTRING\nFUNCTION LT-INTEGER\nFUNCTION SERIALISE-DATA\nFUNCTION SUBTRACT-INTEGER\nFUNCTION VALUE-OF-MINT-ASSET\nFUNCTION VERIFY-ED25519-SIGNATURE\n",
  "original_output_bytes": 317,
  "original_output_tokens": 80,
  "truncated": false
}
{
  "chunk_id": "exec-33-1",
  "command": "grep -rn 'cabolDataConstrTag (\\|cabolDataConstrFieldData (\\|cabolUnIData (\\|cabolUnBData (\\|cabolDataListHead (\\|cabolDataListTail (\\|cabolDataListFields (\\|cabolDataConstrFieldInteger (\\|cabolDataConstrFieldBytes (' src/*.ml | grep -v \"^src/blaster_spec_internal.ml:9[0-5]\" | head -n 20; echo ===; grep -rn \"encodeData\" src/ lakefile* 2>/dev/null | head; ls | grep -i \"lake\\|lean\" | head",
  "description": "Find all audited-op emission sites",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "src/blaster_operand_internal.ml:603:        \"(match cabolDataConstrFieldData (%s) %d with\\n   | some value => value\\n   | none => Data.Constr 0 [])\"\nsrc/blaster_operand_internal.ml:634:        \"(match cabolDataConstrFieldBytes (%s) %d with\\n   | some value => value\\n   | none => \\\"\\\")\"\nsrc/blaster_operand_internal.ml:844:        \"(match cabolUnBData (%s) with\\n   | some value => value\\n   | none => \\\"\\\")\"\nsrc/blaster_operand_internal.ml:1472:        \"(match cabolDataConstrTag (%s) with\\n   | some value => value\\n   | none => 0)\"\nsrc/blaster_operand_internal.ml:1485:        \"(match cabolDataConstrFieldInteger (%s) %d with\\n   | some value => value\\n   | none => 0)\"\nsrc/blaster_operand_internal.ml:1578:        \"(match cabolUnIData (%s) with\\n   | some value => value\\n   | none => 0)\"\nsrc/blaster_operand_internal.ml:1712:          \"Data.Constr (%s) (match cabolDataListFields (%s) with\\n   | some fields => fields\\n   | none => [])\"\nsrc/blaster_operand_internal.ml:1727:          \"(match cabolDataListHead (%s) with\\n   | some value => value\\n   | none => Data.Constr 0 [])\"\nsrc/blaster_operand_internal.ml:1742:          \"(match cabolDataListTail (%s) with\\n   | some value => value\\n   | none => Data.Constr 0 [])\"\nsrc/blaster_theorem_internal.ml:332:           \"(match cabolDataConstrFieldData (%s) %d with\\n   | some (Data.Constr 0 _) => True\\n   | _ => False)\"\n===\nsrc/blaster_spec_internal.ml:907:  match PlutusCore.Cbor.encodeData d with\nflake.lock\nflake.nix\n",
  "original_output_bytes": 1475,
  "original_output_tokens": 369,
  "truncated": false
}
{
  "chunk_id": "exec-34-1",
  "command": "grep -n \"D1\\|D2\\|D3\\|Wave D\\|wave-d\\|G3\\|supervisor\" lode/SESSION-2026-09-30.md 2>/dev/null | head -n 30; echo ===; grep -n \"blaster_theorem_occurs\\|blaster_theorem_partial\\|blaster_theorem_keywords\" test/dune",
  "description": "Find session notes and dune stanzas",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "===\n176: (name blaster_theorem_occurs)\n187: (modules blaster_theorem_occurs))\n469: (name blaster_theorem_keywords)\n471: (modules blaster_theorem_keywords))\n475: (name blaster_theorem_partial)\n485: (modules blaster_theorem_partial)\n",
  "original_output_bytes": 231,
  "original_output_tokens": 58,
  "truncated": false
}
{
  "chunk_id": "exec-35-1",
  "command": "sed -n '170,190p;465,490p' test/dune; echo ===; head -n 50 lode/SESSION-2026-09-30.md 2>/dev/null; echo ===; grep -rn \"THEOREM\\|END\" src/parser/lexer.mll | head -n 10",
  "description": "Check stanzas, session doc, lexer keywords",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "\n; WO-D1 (2026-09-30): OCCURS tails ± ASSUME VALID LEDGER CONTEXT — bounded\n; collection-view semantics pinned against the compiled runtime walkers\n; (model side: emitted Lean text; runtime side: compile_to_uplc pipeline +\n; Eval_reference differential).\n(test\n (name blaster_theorem_occurs)\n (libraries\n  cabol_parser\n  cabol_common\n  cabol_cps\n  cabol_uplc\n  cabol.backend\n  cabol.kernel\n  cabol.blaster\n  ounit2\n  zarith)\n (modules blaster_theorem_occurs))\n\n; M49: official-tool invocations are bounded (timeout kill + exit 124).\n(test\n; WO-D3: Lean-keyword collisions in generated theorem declaration names —\n; guillemet-escaped emission + manifest round-trip; ordinary names pinned\n; byte-identical.\n(test\n (name blaster_theorem_keywords)\n (libraries cabol_parser cabol.blaster ounit2 yojson)\n (modules blaster_theorem_keywords))\n; WO-D2: partial Blaster-theorem operations vs CEK — 24-row census plus\n; red differential tests (malformed Data / failed conversions / indices).\n(test\n (name blaster_theorem_partial)\n (libraries\n  cabol_parser\n  cabol_common\n  cabol.backend\n  cabol.kernel\n  cabol.uplc\n  cabol.blaster\n  ounit2\n  zarith)\n (modules blaster_theorem_partial)\n (deps\n  contracts/bank_00_core_invariant_overdraw_defect.cabol\n  contracts/bank_01_deposit_owner_takeover_defect.cabol\n  contracts/bank_02_mutual_exclusion_increase_branch_defect.cabol\n  contracts/bank_03_increase_balance_without_deposit_defect.cabol\n===\n# SESSION 2026-09-30 — Midnight/ZKIR R12+R13: real-tool audit completion, inventory all-Green\n\n## What shipped (integration/corpus-idiomatic-translation-20260917)\n\n**R12 — real official-tool audit (4 items, mus implementor, controller review):**\n- `db218f8d0`+`3f2df1f56` — zkir 2.1.0 rebuilt from pinned ledger-8 rev\n  `b3551952…` (binary sha256 `ad0ab522…`); official audit re-run clean at HEAD,\n  artifacts byte-identical to 2026-08-26. Dossier\n  `lode/critical-review/zkir-real-tool-audit-2026-09-29/`.\n- `849d7e95b` — per-row `publicExecutionEvidenceStatus`; serializer +\n  proof-tool rows → `executed-with-digests-2026-09-29`.\n- `e6d7e3be6` — compactc 0.31.1 pinned (0.30.0 impossible by CABOL's own\n  `language_version >= 0.23` gate); 12-file managed-reference fixture family;\n  comparison wired advisory, honest `byte-mismatch-present`.\n  Dossier `zkir-compact-toolchain-2026-09-29/`.\n- `d2bd26f86` + `a021b55c5` — Route A in-process proof-runner adapter 0.7.0\n  (`src/midnight_audit/proof_adapter/`, Cargo.lock committed); full audit\n  exit 0, **`officialZkir:true` promotion-decided (first honest true)**;\n  runner evidence row flipped with real digests; `g-tool-suites` Green.\n  Dossier `zkir-proof-runner-adapter-2026-09-29/` (Route B container analysis\n  recorded, superseded — larger TCB, zero transparency gain; container pulled\n  + digest-verified as provenance).\n\n**R13 — regression repair + closeout:**\n- Controller bisect refuted R12 REPORT's \"pre-existing/unrelated\" claim for\n  the 3 MZK-P map-leg failures: `cfabc0eae` PASS → `849d7e95b` FAIL.\n  Root cause: `backend.ml` `propertyReplay.stableFields` binds the exact\n  contract-evidence fields Items 2+4 flipped; map goldens pinned old values\n  (digest-chain coupling, no literal strings).\n- `1eda51d4e` — 3 coupled goldens repinned (narrow: only\n  `officialDirectMapLookupEvidence` byteLength/contentDigest per file).\n- `0f5984cd1` — static-readiness mirror aligned to MZK-J-01 4-field set\n  (emitted list captured first; conditional sign-off honored).\n- Property exit-code bug (R12 finding 4): REFUTED — independently reproduced\n  by controller: green→0, tampered→1, empty→1 at HEAD.\n- `71cc3858e` — controller S7 STATE.md transcription.\n- `71c8dc497` — `g-state-transcription` Controller→Green. **Inventory:\n  12/12 Green.**\n- `bc051a6de` — DEFECT packet WO-E closure (DEF-E-31 resolved by R12 Item 1).\n\n## Gate (final, verified from logs by controller)\n\n- Full suite: 709/709 OK, exit 0, 1497s — lifecycle leg completed in-run\n  (`/tmp/r13-closeout-suite.log`); earlier in-suite 600s timeout was the\n  conventional INCONCLUSIVE, decided by solo rerun SOLO_EXIT=0 in 1183s\n  (`/tmp/r13-lifecycle-solo.log`).\n- `midnight_cli_machine_tokens.sh` 6/6 PASS; `midnight_unlowered_guard.sh`\n  PASS (39 sources).\n\n## What remains (all external-gated or deliberate — nothing codable at HEAD)\n===\nsrc/parser/lexer.mll:59:    (between a [THEOREM] token and its matching [END-THEOREM]). A handful\nsrc/parser/lexer.mll:69:    Toggled in [next_token] (below) on the THEOREM / END-THEOREM tokens,\nsrc/parser/lexer.mll:245:      | \"SPENDING\" -> SPENDING\nsrc/parser/lexer.mll:309:      | \"THEOREM\" -> THEOREM\nsrc/parser/lexer.mll:310:      | \"END-THEOREM\" -> END_THEOREM\nsrc/parser/lexer.mll:324:      | \"END-IF\" -> END_IF\nsrc/parser/lexer.mll:328:      | \"END-EVALUATE\" -> END_EVALUATE\nsrc/parser/lexer.mll:333:      | \"END-PERFORM\" -> END_PERFORM\nsrc/parser/lexer.mll:341:      | \"END-FOR\" -> END_FOR\nsrc/parser/lexer.mll:353:      | \"END-STRING\" -> END_STRING\n",
  "original_output_bytes": 5006,
  "original_output_tokens": 1252,
  "truncated": false
}
{
  "chunk_id": "exec-36-1",
  "command": "grep -n '\"END\"' src/parser/lexer.mll | head -n 3; echo ===; ls ~/Projects/zw3rk/ 2>/dev/null | head -n 20; echo ===; grep -rn \"ASSUME VALID\" src/parser/parser.mly | head -n 5; grep -c \"ASSUME\" test/contracts/*.cabol 2>/dev/null | grep -v \":0\" | head",
  "description": "Verify END reserved, worktrees, ASSUME currency",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "394:      | \"END\" -> END\n770:  | Parser.END -> \"END\"\n===\nattic\naudio-learn\naudio-whisper-timestamped\nbend-lang\nbendano\nbendano-worktrees\nbinutils-gdb\nbirc\nbirc-m16-split\nbirc-m16-typing-clean\nbirc-m7-hardening\ncabal\ncabol\ncabol-adabasic\ncabol-adabasic-ab07-20260908\ncabol-adabasic-approved\ncabol-adabasic-astra-ab07-20260908\ncabol-adabasic-astra-completion-20260908\ncabol-adabasic-cps-spans-r1\ncabol-adabasic-d123-r1\n===\ntest/contracts/bank_00_core_invariant_overdraw_defect.cabol:1\ntest/contracts/bank_01_deposit_owner_takeover_defect.cabol:1\ntest/contracts/bank_02_mutual_exclusion_increase_branch_defect.cabol:1\ntest/contracts/bank_03_increase_balance_without_deposit_defect.cabol:1\ntest/contracts/bank_04_lifecycle_forged_account_defect.cabol:1\ntest/contracts/bank_05_misconfiguration_fake_config_defect.cabol:1\ntest/contracts/bank_06_free_mint_extra_account_token_defect.cabol:1\ntest/contracts/bank_07_no_mint_no_problem_token_escape_defect.cabol:1\ntest/contracts/bank_08_self_collision_token_escape_defect.cabol:1\ntest/contracts/bank_09_twin_bank_double_satisfaction_defect.cabol:1\n",
  "original_output_bytes": 1088,
  "original_output_tokens": 272,
  "truncated": false
}
{
  "chunk_id": "exec-37-1",
  "command": "ls ~/Projects/zw3rk/ 2>/dev/null | grep -i \"blaster-d\"; echo ===; grep -n \"ASSUME\" src/parser/parser.mly | head -n 5",
  "description": "Check lane worktrees and ASSUME grammar",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "cabol-blaster-d1-20260930\ncabol-blaster-d2-20260930\ncabol-blaster-d2b-20260930\ncabol-blaster-d3-20260930\n===\n81:%token VERIFICATION BLASTER THEOREM END_THEOREM ASSUME PARAMETER SCRIPT ACCEPTS THEN TRANSACTION\n651:  | ASSUME valid_kw ledger_kw context_kw DOT { true }\n",
  "original_output_bytes": 267,
  "original_output_tokens": 67,
  "truncated": false
}
{
  "chunk_id": "exec-38-1",
  "command": "for d in d1 d2 d2b d3; do echo \"== $d ==\"; ls ~/Projects/zw3rk/cabol-blaster-$d-20260930/*.md ~/Projects/zw3rk/cabol-blaster-$d-20260930/REPORT* 2>/dev/null; ls ~/Projects/zw3rk/cabol-blaster-$d-20260930/ | head -n 25; done",
  "description": "List lane worktree tops for reports",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "== d1 ==\n/Users/angerman/Projects/zw3rk/cabol-blaster-d1-20260930/AGENTS.md\n/Users/angerman/Projects/zw3rk/cabol-blaster-d1-20260930/CLAUDE.md\n/Users/angerman/Projects/zw3rk/cabol-blaster-d1-20260930/README.md\n/Users/angerman/Projects/zw3rk/cabol-blaster-d1-20260930/USAGE.md\n_build\nAGENTS.md\nbench\ncabol\ncabol.opam\nCLAUDE.md\ncomparison\ncopybooks\ncorpus-idiomatic\ndocs\ndune\ndune-project\neditors\nexamples\nflake.lock\nflake.nix\nlode\nMakefile\nREADME.md\nscripts\nsrc\ntest\nUSAGE.md\n== d2 ==\n/Users/angerman/Projects/zw3rk/cabol-blaster-d2-20260930/AGENTS.md\n/Users/angerman/Projects/zw3rk/cabol-blaster-d2-20260930/CLAUDE.md\n/Users/angerman/Projects/zw3rk/cabol-blaster-d2-20260930/README.md\n/Users/angerman/Projects/zw3rk/cabol-blaster-d2-20260930/USAGE.md\n_build\nAGENTS.md\nbench\ncabol\ncabol.opam\nCLAUDE.md\ncomparison\ncopybooks\ncorpus-idiomatic\ndocs\ndune\ndune-project\neditors\nexamples\nflake.lock\nflake.nix\nlode\nMakefile\nREADME.md\nscripts\nsrc\ntest\nUSAGE.md\n== d2b ==\n/Users/angerman/Projects/zw3rk/cabol-blaster-d2b-20260930/AGENTS.md\n/Users/angerman/Projects/zw3rk/cabol-blaster-d2b-20260930/CLAUDE.md\n/Users/angerman/Projects/zw3rk/cabol-blaster-d2b-20260930/README.md\n/Users/angerman/Projects/zw3rk/cabol-blaster-d2b-20260930/USAGE.md\n_build\nAGENTS.md\nbench\ncabol\ncabol.opam\nCLAUDE.md\ncomparison\ncopybooks\ncorpus-idiomatic\ndocs\ndune\ndune-project\neditors\nexamples\nflake.lock\nflake.nix\nlode\nMakefile\nREADME.md\nscripts\nsrc\ntest\nUSAGE.md\n== d3 ==\n/Users/angerman/Projects/zw3rk/cabol-blaster-d3-20260930/AGENTS.md\n/Users/angerman/Projects/zw3rk/cabol-blaster-d3-20260930/CLAUDE.md\n/Users/angerman/Projects/zw3rk/cabol-blaster-d3-20260930/README.md\n/Users/angerman/Projects/zw3rk/cabol-blaster-d3-20260930/USAGE.md\n_build\nAGENTS.md\nbench\ncabol\ncabol.opam\nCLAUDE.md\ncomparison\ncopybooks\ncorpus-idiomatic\ndocs\ndune\ndune-project\neditors\nexamples\nflake.lock\nflake.nix\nlode\nMakefile\nREADME.md\nscripts\nsrc\ntest\nUSAGE.md\n",
  "original_output_bytes": 1905,
  "original_output_tokens": 477,
  "truncated": false
}
{
  "chunk_id": "exec-39-1",
  "command": "grep -rln \"validated-precondition\\|THEOREM-DOMAIN CHANGE\" lode/ test/ src/ 2>/dev/null | head; echo ===; grep -rn \"46\\|re-pinned\\|repinned\" lode/critical-review/blaster-completion-2026-09-30/ 2>/dev/null | grep -i \"pin\\|46\" | head",
  "description": "Search for lane report narratives",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "lode/critical-review/blaster-completion-2026-09-30/muse/g3/prompt.md\nlode/critical-review/blaster-completion-2026-09-30/WO-D2b.md\nlode/critical-review/blaster-completion-2026-09-30/WO-D2.md\ntest/blaster_theorem_partial.ml\nsrc/blaster_theorem_internal.ml\n===\nlode/critical-review/blaster-completion-2026-09-30/muse/g1/muse.review.jsonl:1:{\"schema_version\":1,\"id\":\"018f0000-0000-7000-8000-00000000c350\",\"stream\":{\"kind\":\"session\",\"id\":\"01a0f01a-55aa-7d03-b360-f5eaf06517c9\"},\"sequence\":1,\"recorded_at\":1780531400000000,\"record_type\":\"reconciliation\",\"durability\":\"durable\",\"causation_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"payload_type\":\"runtime.command.accepted\",\"payload_schema_version\":1,\"payload\":{\"kind\":\"command_accepted\",\"command_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"client_id\":null,\"command_kind\":\"turn.submit\"}}\nlode/critical-review/blaster-completion-2026-09-30/muse/g1/muse.review.jsonl:2:{\"schema_version\":1,\"id\":\"018f0000-0000-7000-8000-00000000c351\",\"stream\":{\"kind\":\"session\",\"id\":\"01a0f01a-55aa-7d03-b360-f5eaf06517c9\"},\"sequence\":2,\"recorded_at\":1780531400000001,\"record_type\":\"event\",\"durability\":\"durable\",\"causation_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"payload_type\":\"session.run.linked\",\"payload_schema_version\":1,\"payload\":{\"kind\":\"session_run_linked\",\"command_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"run_stream\":{\"kind\":\"run\",\"id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\"}}}\nlode/critical-review/blaster-completion-2026-09-30/muse/g1/muse.review.jsonl:3:{\"schema_version\":1,\"id\":\"018f0000-0000-7000-8000-00000000c352\",\"stream\":{\"kind\":\"session\",\"id\":\"01a0f01a-55aa-7d03-b360-f5eaf06517c9\"},\"sequence\":3,\"recorded_at\":1780531400000002,\"record_type\":\"event\",\"durability\":\"durable\",\"causation_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"payload_type\":\"run.model.configured\",\"payload_schema_version\":1,\"payload\":{\"kind\":\"run_model_configured\",\"command_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"run_stream\":{\"kind\":\"run\",\"id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\"},\"provider_id\":\"meta\",\"profile_id\":null,\"model_id\":\"muse-spark-1.3-contributor\",\"display_label\":\"muse-spark-1.3-contributor\",\"source\":\"startup\"}}\nlode/critical-review/blaster-completion-2026-09-30/muse/g1/muse.review.jsonl:4:{\"schema_version\":1,\"id\":\"018f0000-0000-7000-8000-00000000c354\",\"stream\":{\"kind\":\"session\",\"id\":\"01a0f01a-55aa-7d03-b360-f5eaf06517c9\"},\"sequence\":4,\"recorded_at\":1780531400000004,\"record_type\":\"event\",\"durability\":\"durable\",\"causation_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"payload_type\":\"session.workspace_branch.observed\",\"payload_schema_version\":1,\"payload\":{\"kind\":\"workspace_branch_observed\",\"command_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"record\":{\"command_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"workspace_root\":\"/private/tmp/cabol-blaster-g1-ws/review\",\"reference\":{\"kind\":\"detached\",\"short_commit\":\"81e95a325702\"},\"vcs\":\"git\",\"commit\":\"81e95a325702\"}}}\nlode/critical-review/blaster-completion-2026-09-30/muse/g1/muse.review.jsonl:5:{\"schema_version\":1,\"id\":\"018f0000-0000-7000-8000-00000000c355\",\"stream\":{\"kind\":\"session\",\"id\":\"01a0f01a-55aa-7d03-b360-f5eaf06517c9\"},\"sequence\":5,\"recorded_at\":1780531400000005,\"record_type\":\"status\",\"durability\":\"ephemeral\",\"causation_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"payload_type\":\"turn.input.user\",\"payload_schema_version\":1,\"payload\":{\"kind\":\"turn_input_user\",\"command_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"run_stream\":{\"kind\":\"run\",\"id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\"},\"prompt\":\"# Muse Gate 1 — workflow DAG and frozen-interface design review\\n\\nYou are an independent reviewer. You did not author this work. Review the\\ncampaign design below and return a verdict. **Read-only: make no edits, run no\\nbuilds, run no Lean or Lake commands, run no Nix realizations.** You may run\\ncheap read-only shell commands (grep, sed -n, git log/show/diff, python3 -c\\nfor hashing) if needed to verify claims against the tree.\\n\\n## Candidate under review\\n\\n- Candidate commit: `81e95a325` (this worktree's HEAD).\\n- Authority chain: goal `lode/GOAL-BLASTER-COMPLETION-GLM-WORKFLOW-2026-09-30.goal`\\n  → plan `lode/BLASTER_NEXT.md` (accepted by\\n  `lode/critical-review/blaster-plan-2026-09-29/r3-astra-review.md`) → campaign\\n  dossier `lode/critical-review/blaster-completion-2026-09-30/`.\\n- Files to review completely:\\n  - `lode/critical-review/blaster-completion-2026-09-30/CAMPAIGN.md` (DAG,\\n    lane/worktree/ACL table, gate + resource schedule)\\n  - `lode/critical-review/blaster-completion-2026-09-30/interfaces-freeze.md`\\n    (the frozen shared interfaces — the core of this gate)\\n  - `lode/critical-review/blaster-completion-2026-09-30/baseline-b0.md`\\n  - `lode/critical-review/blaster-completion-2026-09-30/WORK-ORDER-COMMON.md`\\n  - `lode/critical-review/blaster-completion-2026-09-30/WO-B-SEL.md`,\\n    `WO-B-ENV.md`, `WO-B-HB.md`, `WO-B-CAP.md`\\n  - `lode/critical-review/blaster-completion-2026-09-30/ledger.json`\\n- Cross-check the design against the plan's B1–B5 requirements and against the\\n  real code where the design makes factual claims:\\n  - `scripts/blaster_status.py` (receipt classification, self-test),\\n  - `scripts/blaster_provenance.py` (stamp/completion formats),\\n  - `scripts/run_blaster_manifest.sh` (runner, tool resolution),\\n  - `scripts/write_blaster_evidence_receipt.py` (receipt writer),\\n  - `scripts/test_blaster_direct_matrix.sh`, `test/blaster_prep_cek/run_ctf_matrix.sh`,\\n  - `scripts/test_blaster_ctf_strict.sh`,\\n  - `scripts/test_blaster_product_integrity_structural.sh`, `flake.nix`,\\n  - `scripts/check_blaster_axiom_allowlist.py`,\\n  - `scripts/test_blaster_generator_identity.py`, `Makefile` (blaster targets),\\n  - `test/blaster_evidence/README.md`.\\n\\n## What this gate must decide\\n\\n1. Is the dependency DAG correct and acyclic, with every plan requirement\\n   B0–B7 mapped to a wave, and ordering that respects the plan's hard\\n   constraints (driver before proof-revision freeze; identity repin after\\n   theorem-semantics fixes; status self-tests accepting an open registry;\\n   axiom checks live at proof time)?\\n2. Are the frozen interfaces sound and complete for their consumers: the\\n   `toolIdentity` provenance block, product receipt v3 (proof-run-v3) field\\n   set, UniversalLift receipt v2 (universallift-rebuild-v2), axiom-policy v2\\n   role table, campaign ledger + immutable attempt layout, ctf-matrix.tsv as\\n   sole cap authority, and the fast-aggregate split (hermetic vs\\n   Nix-realization integration)? Do they close the trust gaps the plan names\\n   (runner/provenance/generator identity binding; no legacy or digest-only\\n   UniversalLift receipt closing a row; fail-closed mutation coverage;\\n   retention of every referenced artifact)?\\n3. Is Wave B correctly scoped — do the four first-wave lanes (B-SEL, B-ENV,\\n   B-HB, B-CAP) have disjoint write ACLs, no shared hotspots, and work orders\\n   that force red→green tests without Lake/Nix? Is anything in Wave B missing\\n   that the plan's B2 requires before later waves?\\n4. Are there hidden dependency cycles or hotspot conflicts (Makefile,\\n   flake.nix, CI, `test_blaster_theorem.ml`, the five trust-critical scripts)\\n   in the lane ownership table?\\n5. Does any part of the design quietly require changing frozen CABOL syntax,\\n   weakening a theorem, weakening mutation/anti-fake-close controls, or\\n   treating structural checks as live proofs?\\n\\n## Required output format\\n\\nEnd your review with exactly one verdict line:\\n\\nVERDICT: ACCEPT | REVISE | REJECT\\n\\nBefore it, give:\\n\\n1. Prioritized, source-located findings (file:line, severity P1/P2/P3, exact\\n   suggested edit for each P1/P2).\\n2. Exact commands you ran and their outcomes (or \\\"none beyond reading\\\").\\n3. An explicit statement whether any element of the design would require\\n   frozen CABOL syntax to change.\\n4. An explicit statement whether any claim in the dossier exceeds its\\n   evidence (check baseline-b0.md claims against the tree).\\n5. An explicit statement whether the design preserves formal honesty: no path\\n   from legacy/digest-only receipts to product closure, no silent repinning.\\n\\nA P1 finding is anything that would make the campaign unsound, blocked, or\\ndishonest if executed as written. REVISE if P1/P2 findings require edits\\nbefore dispatch; REJECT only if the design is fundamentally wrong.\\n\"}}\nlode/critical-review/blaster-completion-2026-09-30/muse/g1/muse.review.jsonl:6:{\"schema_version\":1,\"id\":\"018f0000-0000-7000-8000-00000000c357\",\"stream\":{\"kind\":\"session\",\"id\":\"01a0f01a-55aa-7d03-b360-f5eaf06517c9\"},\"sequence\":6,\"recorded_at\":1780531400000007,\"record_type\":\"event\",\"durability\":\"durable\",\"causation_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"payload_type\":\"run.lifecycle.started\",\"payload_schema_version\":1,\"payload\":{\"kind\":\"run_started\",\"command_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"run_stream\":{\"kind\":\"run\",\"id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\"},\"prompt\":\"# Muse Gate 1 — workflow DAG and frozen-interface design review\\n\\nYou are an independent reviewer. You did not author this work. Review the\\ncampaign design below and return a verdict. **Read-only: make no edits, run no\\nbuilds, run no Lean or Lake commands, run no Nix realizations.** You may run\\ncheap read-only shell commands (grep, sed -n, git log/show/diff, python3 -c\\nfor hashing) if needed to verify claims against the tree.\\n\\n## Candidate under review\\n\\n- Candidate commit: `81e95a325` (this worktree's HEAD).\\n- Authority chain: goal `lode/GOAL-BLASTER-COMPLETION-GLM-WORKFLOW-2026-09-30.goal`\\n  → plan `lode/BLASTER_NEXT.md` (accepted by\\n  `lode/critical-review/blaster-plan-2026-09-29/r3-astra-review.md`) → campaign\\n  dossier `lode/critical-review/blaster-completion-2026-09-30/`.\\n- Files to review completely:\\n  - `lode/critical-review/blaster-completion-2026-09-30/CAMPAIGN.md` (DAG,\\n    lane/worktree/ACL table, gate + resource schedule)\\n  - `lode/critical-review/blaster-completion-2026-09-30/interfaces-freeze.md`\\n    (the frozen shared interfaces — the core of this gate)\\n  - `lode/critical-review/blaster-completion-2026-09-30/baseline-b0.md`\\n  - `lode/critical-review/blaster-completion-2026-09-30/WORK-ORDER-COMMON.md`\\n  - `lode/critical-review/blaster-completion-2026-09-30/WO-B-SEL.md`,\\n    `WO-B-ENV.md`, `WO-B-HB.md`, `WO-B-CAP.md`\\n  - `lode/critical-review/blaster-completion-2026-09-30/ledger.json`\\n- Cross-check the design against the plan's B1–B5 requirements and against the\\n  real code where the design makes factual claims:\\n  - `scripts/blaster_status.py` (receipt classification, self-test),\\n  - `scripts/blaster_provenance.py` (stamp/completion formats),\\n  - `scripts/run_blaster_manifest.sh` (runner, tool resolution),\\n  - `scripts/write_blaster_evidence_receipt.py` (receipt writer),\\n  - `scripts/test_blaster_direct_matrix.sh`, `test/blaster_prep_cek/run_ctf_matrix.sh`,\\n  - `scripts/test_blaster_ctf_strict.sh`,\\n  - `scripts/test_blaster_product_integrity_structural.sh`, `flake.nix`,\\n  - `scripts/check_blaster_axiom_allowlist.py`,\\n  - `scripts/test_blaster_generator_identity.py`, `Makefile` (blaster targets),\\n  - `test/blaster_evidence/README.md`.\\n\\n## What this gate must decide\\n\\n1. Is the dependency DAG correct and acyclic, with every plan requirement\\n   B0–B7 mapped to a wave, and ordering that respects the plan's hard\\n   constraints (driver before proof-revision freeze; identity repin after\\n   theorem-semantics fixes; status self-tests accepting an open registry;\\n   axiom checks live at proof time)?\\n2. Are the frozen interfaces sound and complete for their consumers: the\\n   `toolIdentity` provenance block, product receipt v3 (proof-run-v3) field\\n   set, UniversalLift receipt v2 (universallift-rebuild-v2), axiom-policy v2\\n   role table, campaign ledger + immutable attempt layout, ctf-matrix.tsv as\\n   sole cap authority, and the fast-aggregate split (hermetic vs\\n   Nix-realization integration)? Do they close the trust gaps the plan names\\n   (runner/provenance/generator identity binding; no legacy or digest-only\\n   UniversalLift receipt closing a row; fail-closed mutation coverage;\\n   retention of every referenced artifact)?\\n3. Is Wave B correctly scoped — do the four first-wave lanes (B-SEL, B-ENV,\\n   B-HB, B-CAP) have disjoint write ACLs, no shared hotspots, and work orders\\n   that force red→green tests without Lake/Nix? Is anything in Wave B missing\\n   that the plan's B2 requires before later waves?\\n4. Are there hidden dependency cycles or hotspot conflicts (Makefile,\\n   flake.nix, CI, `test_blaster_theorem.ml`, the five trust-critical scripts)\\n   in the lane ownership table?\\n5. Does any part of the design quietly require changing frozen CABOL syntax,\\n   weakening a theorem, weakening mutation/anti-fake-close controls, or\\n   treating structural checks as live proofs?\\n\\n## Required output format\\n\\nEnd your review with exactly one verdict line:\\n\\nVERDICT: ACCEPT | REVISE | REJECT\\n\\nBefore it, give:\\n\\n1. Prioritized, source-located findings (file:line, severity P1/P2/P3, exact\\n   suggested edit for each P1/P2).\\n2. Exact commands you ran and their outcomes (or \\\"none beyond reading\\\").\\n3. An explicit statement whether any element of the design would require\\n   frozen CABOL syntax to change.\\n4. An explicit statement whether any claim in the dossier exceeds its\\n   evidence (check baseline-b0.md claims against the tree).\\n5. An explicit statement whether the design preserves formal honesty: no path\\n   from legacy/digest-only receipts to product closure, no silent repinning.\\n\\nA P1 finding is anything that would make the campaign unsound, blocked, or\\ndishonest if executed as written. REVISE if P1/P2 findings require edits\\nbefore dispatch; REJECT only if the design is fundamentally wrong.\\n\"}}\nlode/critical-review/blaster-completion-2026-09-30/muse/g1/muse.review.jsonl:7:{\"schema_version\":1,\"id\":\"018f0000-0000-7000-8000-00000000c359\",\"stream\":{\"kind\":\"session\",\"id\":\"01a0f01a-55aa-7d03-b360-f5eaf06517c9\"},\"sequence\":7,\"recorded_at\":1780531400000009,\"record_type\":\"event\",\"durability\":\"durable\",\"causation_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"payload_type\":\"task.stream.linked\",\"payload_schema_version\":1,\"payload\":{\"kind\":\"task_stream_linked\",\"command_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"run_stream\":{\"kind\":\"run\",\"id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\"},\"task_id\":\"01a0f01a-5a3d-7922-a1b0-832969e011aa\",\"task_stream\":{\"kind\":\"task\",\"id\":\"01a0f01a-5a3d-7922-a1b0-832969e011aa\"}}}\nlode/critical-review/blaster-completion-2026-09-30/muse/g1/muse.review.jsonl:8:{\"schema_version\":1,\"id\":\"018f0000-0000-7000-8000-00000000c35b\",\"stream\":{\"kind\":\"session\",\"id\":\"01a0f01a-55aa-7d03-b360-f5eaf06517c9\"},\"sequence\":8,\"recorded_at\":1780531400000011,\"record_type\":\"event\",\"durability\":\"durable\",\"causation_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"payload_type\":\"task.lifecycle.proposed\",\"payload_schema_version\":1,\"payload\":{\"kind\":\"task_lifecycle\",\"command_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"run_stream\":{\"kind\":\"run\",\"id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\"},\"task_stream\":{\"kind\":\"task\",\"id\":\"01a0f01a-5a3d-7922-a1b0-832969e011aa\"},\"task_id\":\"01a0f01a-5a3d-7922-a1b0-832969e011aa\",\"event\":{\"kind\":\"proposed\",\"task_id\":\"01a0f01a-5a3d-7922-a1b0-832969e011aa\",\"task_kind\":\"reminder.agent.skill-reminder\"}}}\nlode/critical-review/blaster-completion-2026-09-30/muse/g1/muse.review.jsonl:9:{\"schema_version\":1,\"id\":\"018f0000-0000-7000-8000-00000000c35d\",\"stream\":{\"kind\":\"session\",\"id\":\"01a0f01a-55aa-7d03-b360-f5eaf06517c9\"},\"sequence\":9,\"recorded_at\":1780531400000013,\"record_type\":\"event\",\"durability\":\"durable\",\"causation_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"payload_type\":\"task.lifecycle.accepted\",\"payload_schema_version\":1,\"payload\":{\"kind\":\"task_lifecycle\",\"command_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"run_stream\":{\"kind\":\"run\",\"id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\"},\"task_stream\":{\"kind\":\"task\",\"id\":\"01a0f01a-5a3d-7922-a1b0-832969e011aa\"},\"task_id\":\"01a0f01a-5a3d-7922-a1b0-832969e011aa\",\"event\":{\"kind\":\"accepted\",\"task_id\":\"01a0f01a-5a3d-7922-a1b0-832969e011aa\"}}}\nlode/critical-review/blaster-completion-2026-09-30/muse/g1/muse.review.jsonl:10:{\"schema_version\":1,\"id\":\"018f0000-0000-7000-8000-00000000c35f\",\"stream\":{\"kind\":\"session\",\"id\":\"01a0f01a-55aa-7d03-b360-f5eaf06517c9\"},\"sequence\":10,\"recorded_at\":1780531400000015,\"record_type\":\"event\",\"durability\":\"durable\",\"causation_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"payload_type\":\"task.lifecycle.scheduled\",\"payload_schema_version\":1,\"payload\":{\"kind\":\"task_lifecycle\",\"command_id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\",\"run_stream\":{\"kind\":\"run\",\"id\":\"d57eec51-faca-4695-a6e4-4c774f2728f4\"},\"task_stream\":{\"kind\":\"task\",\"id\":\"01a0f01a-5a3d-7922-a1b0-832969e011aa\"},\"task_id\":\"01a0f01a-5a3d-7922-a1b0-832969e011aa\",\"event\":{\"kind\":\"scheduled\",\"task_id\":\"01a0f01a-5a3d-7922-a1b0-832969e011aa\",\"idempotency_key\":\"reminder_child:skill-reminder:1\"}}}\n",
  "original_output_bytes": 16993,
  "original_output_tokens": 4249,
  "truncated": false
}
{
  "chunk_id": "exec-40-1",
  "command": "sed -n '14200,14225p' test/test_blaster_theorem.ml",
  "description": "Read frozen compile pipeline reference",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "      assert_contains msg needle\n  | exn ->\n      assert_failure\n        (Printf.sprintf \"expected Failure containing %s, got %s\"\n           needle\n           (Printexc.to_string exn))\n\nlet compile_to_uplc program =\n  Cabol_cps.Transform_utils.reset_var_counter ();\n  Cabol_uplc.Span_tree_enhanced.reset_span_counter ();\n  Cabol_uplc.Uplc_ast.reset_names ();\n  let cps = Cabol_cps.Transform.transform_program program in\n  let cps = Cabol_cps.Optimize.optimize_at_level\n    Cabol_common.Optimization_level.O1 cps in\n  let field_info = Cabol_cps.Field_analysis.analyze_program program cps in\n  let uplc =\n    Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info\n      field_info cps.params cps.body\n  in\n  Cabol_uplc.Uplc_pp.string_of_program uplc\n\nlet test_parse_spending_theorem _ =\n  let program = parse (base_contract spending_theorem) in\n  match program.Cabol_common.Ast.verification.node.blaster_theorems with\n  | [ theorem ] ->\n      assert_equal \"VESTING-SUCCESS-IMPLIES-UNLOCK-CONDITIONS\"\n",
  "original_output_bytes": 1013,
  "original_output_tokens": 254,
  "truncated": false
}
{
  "chunk_id": "exec-41-1",
  "command": "python3 scripts/blaster_status.py --check-drift 2>&1 | tail -n 5; echo \"exit=$?\"",
  "description": "Check corpus registry drift",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "ok: status registry matches regeneration (no drift)\nexit=0\n",
  "original_output_bytes": 59,
  "original_output_tokens": 15,
  "truncated": false
}
{
  "chunk_id": "exec-42-1",
  "command": "grep -n \"let inputs_occurs_bound\\|let outputs_occurs_bound\\|let reference_inputs_occurs_bound\" src/blaster_theorem_internal.ml; echo ===; grep -n \"theorem %s\\|leanName\\|leanTheorem\" src/blaster_scaffold_internal.ml src/blaster_theorem_internal.ml src/blaster_model_internal.ml | head -n 20",
  "description": "Check occurs bounds and name emission sites",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "===\nsrc/blaster_scaffold_internal.ml:247:theorem %s_prop_eq_product_at_pin %s :\nsrc/blaster_scaffold_internal.ml:254:theorem %s_exec_eq_product_at_pin %s :\nsrc/blaster_scaffold_internal.ml:478:      \"leanName\": %s\nsrc/blaster_scaffold_internal.ml:491:        \"leanName\": %s,\nsrc/blaster_scaffold_internal.ml:534:      \"leanName\": %s,\nsrc/blaster_scaffold_internal.ml:535:      \"leanTheorem\": {\nsrc/blaster_theorem_internal.ml:744:    {|theorem %s %s :\nsrc/blaster_theorem_internal.ml:3111:theorem %s :\nsrc/blaster_theorem_internal.ml:3154:theorem %s :\nsrc/blaster_model_internal.ml:68:   (Theorems.lean decl and references, manifest `leanTheorem.name`)\nsrc/blaster_model_internal.ml:213:                   \"Blaster theorem %s targets %s, but contract purpose is %s\"\nsrc/blaster_model_internal.ml:1286:                \"Blaster theorem %s uses %s, but that predicate requires %s and theorem targets %s\"\nsrc/blaster_model_internal.ml:1320:                 \"Blaster theorem %s lowers to Lean keyword %s; theorem names that collide with Lean keywords are rejected because the generated declaration and the project manifest could not record the same (escaped) name; rename the theorem\"\nsrc/blaster_model_internal.ml:1332:                   \"Blaster theorem %s lowers to Lean name %s, already used by theorem %s at %s; theorem names must be unique after Lean sanitization\"\nsrc/blaster_model_internal.ml:1798:                 \"Invalid UTXO reference index for Blaster theorem %s: %s\"\nsrc/blaster_model_internal.ml:1809:           \"Invalid UTXO reference for Blaster theorem %s: %s\" name ref_id)\n",
  "original_output_bytes": 1587,
  "original_output_tokens": 397,
  "truncated": false
}
{
  "chunk_id": "exec-43-1",
  "command": "grep -rn \"inputs_occurs_bound\\|outputs_occurs_bound\" src/*.ml | grep \"let \\|=\" | head -n 8; echo ===; sed -n '735,760p' src/blaster_theorem_internal.ml; echo ===; sed -n '525,545p' src/blaster_scaffold_internal.ml",
  "description": "Check bounds defs and other decl sites",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "src/blaster_model_internal.ml:1461:let inputs_occurs_bound program =\nsrc/blaster_model_internal.ml:1464:let reference_inputs_occurs_bound program =\nsrc/blaster_model_internal.ml:1467:let outputs_occurs_bound program =\n===\n      if projection_lines = [] then\n        (\"\", \"\")\n      else\n        ( \"  all_goals\\n\" ^ String.concat \"\" projection_lines,\n          \"  all_goals\\n\" ^ String.concat \"\" clear_lines )\n\nlet indexed_projection_lemma ~name ~params ~source ~unfold_name ~target\n    ~projection =\n  Printf.sprintf\n    {|theorem %s %s :\n  %s -> %s := by\n  intro h\n  unfold %s at h\n  exact %s\n|}\n    name\n    params\n    source\n    target\n    unfold_name\n    projection\n\nlet diagnostic_hypothesis_projection_defs ~program theorem valid_context =\n  let valid_context_name =\n    diagnostic_theorem_name theorem.theorem_name \"valid_context\"\n  in\n===\n         in\n         let purpose_source =\n           match theorem.theorem_purpose with\n           | Some _ -> \"explicit\"\n           | None -> \"contract-default\"\n         in\n         Printf.sprintf\n           {|{\n      \"theorem\": %s,\n      \"leanName\": %s,\n      \"leanTheorem\": {\n        \"module\": \"CabolBlaster.Theorems\",\n        \"name\": %s\n      },\n      \"diagnostics\": {\n        \"module\": \"CabolBlaster.Obligations\",\n        \"validContext\": %s,\n        \"sourceHypotheses\": %s,\n        \"hypotheses\": %s,\n        \"goal\": %s,\n        \"obligation\": %s\n",
  "original_output_bytes": 1396,
  "original_output_tokens": 349,
  "truncated": false
}
{
  "chunk_id": "exec-44-1",
  "command": "sed -n '1440,1475p' src/blaster_model_internal.ml; echo ===; grep -n \"leanName.*lower_lean_name\\|lower_lean_name theorem\\|lower_lean_name .*theorem_name\" src/blaster_scaffold_internal.ml src/blaster_theorem_internal.ml | head",
  "description": "Verify bounds source and manifest name lowering",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "         | DataDescription desc ->\n             let here =\n               match desc.field_index, desc.occurs with\n               | Some idx, Some (count, _) when idx = target -> Some count\n               | _ -> search_entries desc.subordinates\n             in\n             (match here with Some _ -> here | None -> search_entries rest)\n         | ConditionName _ -> search_entries rest)\n  in\n  let rec search_records = function\n    | [] -> None\n    | (_, _, entries) :: rest ->\n        (match search_entries entries with\n         | Some _ as found -> found\n         | None -> search_records rest)\n  in\n  search_records program.data.node.linkage_records\n\nlet signatories_occurs_bound program =\n  txinfo_occurs_bound program Cabol_common.Plutus_v3.TxInfo.signatories\n\nlet inputs_occurs_bound program =\n  txinfo_occurs_bound program Cabol_common.Plutus_v3.TxInfo.inputs\n\nlet reference_inputs_occurs_bound program =\n  txinfo_occurs_bound program Cabol_common.Plutus_v3.TxInfo.reference_inputs\n\nlet outputs_occurs_bound program =\n  txinfo_occurs_bound program Cabol_common.Plutus_v3.TxInfo.outputs\n\nlet linkage_occurs_bound_by_name linkage_records names =\n  let normalized = List.map String.uppercase_ascii names in\n  let same name =\n    let upper = String.uppercase_ascii name in\n    List.exists\n      (fun expected ->\n===\nsrc/blaster_scaffold_internal.ml:471:         let lean_name = lower_lean_name theorem_name in\nsrc/blaster_scaffold_internal.ml:558:           (json_string (lower_lean_name theorem.theorem_name))\nsrc/blaster_scaffold_internal.ml:559:           (json_string (lower_lean_name theorem.theorem_name))\nsrc/blaster_scaffold_internal.ml:753:           (lower_lean_name source.theorem_name)\nsrc/blaster_theorem_internal.ml:404:    (lower_lean_name theorem_name)\n",
  "original_output_bytes": 1773,
  "original_output_tokens": 444,
  "truncated": false
}
{
  "chunk_id": "exec-45-1",
  "command": "grep -n \"exact_count\\|outputData1\" src/blaster_predicate_internal.ml | head -n 10",
  "description": "Verify exact-count emitter shape",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "252:let lean_bounded_data_exact_count_prop ~head_prefix ~tail_prefix\n333:let lean_bounded_data_exact_count ~head_prefix ~tail_prefix ~list_expr\n337:      lean_bounded_data_exact_count_prop ~head_prefix ~tail_prefix\n358:      lean_bounded_data_exact_count ~head_prefix ~tail_prefix\n",
  "original_output_bytes": 281,
  "original_output_tokens": 71,
  "truncated": false
}
Read text file `src/blaster_predicate_internal.ml`.
(251 line(s) above)
252|let lean_bounded_data_exact_count_prop ~head_prefix ~tail_prefix
253|    ~list_expr limit expected ~predicate =
254|  let rec exact remaining expected list_expr =
255|    if expected < 0 || expected > remaining then "False"
256|    else if remaining <= 0 then
257|      if expected = 0 then "True" else "False"
258|    else
259|      let head = Printf.sprintf "%s%d" head_prefix remaining in
260|      let tail =
261|        if remaining = 1 then "_"
262|        else Printf.sprintf "%s%d" tail_prefix remaining
263|      in
264|      let bool_expr = predicate head in
265|      let tail_expr =
266|        if remaining = 1 then "[]" else tail
267|      in
268|      let body =
269|        if expected = 0 then
270|          lean_prop_and
271|            (lean_not_bool_prop bool_expr)
272|            (exact (remaining - 1) 0 tail_expr)
273|        else if expected = remaining then
274|          lean_prop_and
275|            (lean_bool_prop bool_expr)
276|            (exact (remaining - 1) (expected - 1) tail_expr)
277|        else
278|          lean_prop_or
279|            (lean_prop_and
280|               (lean_bool_prop bool_expr)
281|               (exact (remaining - 1) (expected - 1) tail_expr))
282|            (lean_prop_and
283|               (lean_not_bool_prop bool_expr)
284|               (exact (remaining - 1) expected tail_expr))
285|      in
286|      Printf.sprintf
287|        "(match %s with | [] => %s | %s :: %s => %s)"
288|        list_expr
289|        (if expected = 0 then "True" else "False")
290|        head
291|        tail
292|        body
293|  in
294|  exact limit expected list_expr
295|
296|let lean_bounded_data_at_least_count_prop ~head_prefix ~tail_prefix
297|    ~list_expr limit minimum ~predicate =
298|  let rec at_least remaining minimum list_expr =
299|    if minimum <= 0 then "True"
300|    else if minimum > remaining then "False"
301|    else if remaining <= 0 then "False"
302|    else
303|      let head = Printf.sprintf "%s%d" head_prefix remaining in
304|      let tail =
305|        if remaining = 1 then "_"
306|        else Printf.sprintf "%s%d" tail_prefix remaining
307|      in
308|      let bool_expr = predicate head in
309|      let tail_expr = if remaining = 1 then "[]" else tail in
310|      let body =
311|        if minimum = remaining then
312|          lean_prop_and
313|            (lean_bool_prop bool_expr)
314|            (at_least (remaining - 1) (minimum - 1) tail_expr)
315|        else
316|          lean_prop_or
317|            (lean_prop_and
318|               (lean_bool_prop bool_expr)
319|               (at_least (remaining - 1) (minimum - 1) tail_expr))
320|            (lean_prop_and
321|               (lean_not_bool_prop bool_expr)
322|               (at_least (remaining - 1) minimum tail_expr))
323|      in
324|      Printf.sprintf
325|        "(match %s with | [] => False | %s :: %s => %s)"
326|        list_expr
327|        head
328|        tail
329|        body
330|  in
331|  at_least limit minimum list_expr
332|
333|let lean_bounded_data_exact_count ~head_prefix ~tail_prefix ~list_expr
334|    ~limit ~expected ~predicate =
335|  match expected with
336|  | OpInteger count ->
(more lines below)
{
  "chunk_id": "exec-46-1",
  "command": "git -C ~/Projects/zw3rk/cabol log --oneline -5 2>&1 | head -n 8; echo ===; git -C ~/Projects/zw3rk/cabol-blaster-d2b-20260930 log --oneline -5 2>&1 | head -n 8",
  "description": "Probe host repos for history",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "fatal: cannot change to '/Users/angerman/Projects/zw3rk/cabol': Operation not permitted\n===\nfatal: not a git repository: (null)\n",
  "original_output_bytes": 128,
  "original_output_tokens": 32,
  "truncated": false
}
{
  "chunk_id": "exec-47-1",
  "command": "grep -n \"let lean_bool_prop\\|let lean_prop_and\\|let lean_not_bool_prop\" src/blaster_predicate_internal.ml; echo ===; sed -n '485,515p' test/dune | grep -c \"contracts/\"; echo ===; grep -n \"ASSUME VALID LEDGER CONTEXT\" test/contracts/*.cabol | wc -l",
  "description": "Confirm prop rendering and census deps",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "218:let lean_bool_prop bool_expr =\n231:let lean_not_bool_prop bool_expr =\n240:let lean_prop_and left right =\n===\n24\n===\n279\n",
  "original_output_bytes": 124,
  "original_output_tokens": 31,
  "truncated": false
}
{
  "chunk_id": "exec-48-1",
  "command": "sed -n '214,250p' src/blaster_predicate_internal.ml",
  "description": "Read prop combinator rendering",
  "exit_code": 0,
  "terminal_status": "completed",
  "output": "          policy_expr\n          token_expr\n          value_expr\n\nlet lean_bool_prop bool_expr =\n  (* Compound Bool predicates use `&&` / `||` (higher precedence than\n     `=`). Parenthesize those RHS forms so negation/affirmation always\n     wraps the whole predicate; leave simple atoms unparenthesized to\n     match existing generator golden substrings. *)\n  let rhs =\n    if String.contains bool_expr '&' || String.contains bool_expr '|' then\n      Printf.sprintf \"(%s)\" bool_expr\n    else\n      bool_expr\n  in\n  Printf.sprintf \"(true = %s)\" rhs\n\nlet lean_not_bool_prop bool_expr =\n  let rhs =\n    if String.contains bool_expr '&' || String.contains bool_expr '|' then\n      Printf.sprintf \"(%s)\" bool_expr\n    else\n      bool_expr\n  in\n  Printf.sprintf \"(false = %s)\" rhs\n\nlet lean_prop_and left right =\n  match left, right with\n  | \"False\", _ | _, \"False\" -> \"False\"\n  | \"True\", other | other, \"True\" -> other\n  | _ -> Printf.sprintf \"%s /\\\\ %s\" left right\n\nlet lean_prop_or left right =\n  match left, right with\n  | \"True\", _ | _, \"True\" -> \"True\"\n  | \"False\", other | other, \"False\" -> other\n  | _ -> Printf.sprintf \"(%s) \\\\/ (%s)\" left right\n",
  "original_output_bytes": 1150,
  "original_output_tokens": 288,
  "truncated": false
}
#
 Muse Gate 3 — Wave D
 theorem-semantics review

**Scope reviewed
:** WO-D1/D
2/D2b/D3, `
test/blaster_theorem_occurs
.ml`, `test/blaster_theorem
_partial.ml`, `test/blaster_the
orem_keywords.ml`, `src
/blaster_spec_internal.ml` pre
lude, `src/blaster_operand
_internal.ml` emission sites, `src
/blaster_theorem_internal.ml` guards
,
 `src/blaster_model_internal.ml`
 name gate, plus cross-check
s against `src/cps/transform
_v3_helpers.ml`, `src/c
ps/transform*.
ml`, `src/bl
aster_predicate_internal.ml`, `src
/blaster_s
caffold_internal.ml`, `src
/blaster_validation_internal.ml
`, the c
tf-08 contract
, and all
 24 product
-row
 contracts.

**Limitation (
disclosed):** no VCS baseline
 is available in this worktree (
`.git` points at
 a dangling `work
trees/review2`; host repos
 unread
able from
 the sandbox),
 so exact
 rep
in counts ("
46 pins") and byte
-d
ig
ests could
 not be recom
puted,
 and file
 diffs against base
 were
 impossible
. Verification below
 is by
 source
 inspection,
 emission-site enumeration
, and read
-only checks.
 No builds,
 no Lean/L
ake/Nix runs were performed
.

## Theorem
-domain change (
ctf-08 preconditions) —
 independently
 verified sound
 *for c
tf-08*

ctf-08
's theorem is `IF <
preds> THEN SCRIPT ACCEPTS`
 (predicates-as
-hypotheses), and
 its four integer
-FUNCTION hypotheses pin `TAG(F
IELD-DATA(addr,0)) =
 0` from both sides (`LE
(tag
,0)` ∧
 `LE(0,tag)
`, for both
 borrower addresses). I traced
 the rem
ediated model (`FIELD
 none
 → Constr 0 []`, then
 `TAG none → 0`) case
 by
 case:

-
 Field is
 `Con
str k`: model tag
 = k; new hyp
 true 
⟺
 k=0 
⟺ existing hyps true
. No domain change.
- Field is
 non-Constr,
 or field missing:
 model yields 0 via
 defaults so
 old
 hyps hold
 vacuously,
 but CEK `
unConstrData`/
field-access **
fails** —
 new hyp is
 false
, excluding
 exactly these
 contexts.
 This
 is the fix.

- Field is `Constr k≠
0`: old
 hyps already false; new hyp
 false. No change
.

So
 the added hypotheses
 exclude **only** CEK-failure
 contexts relative
 to the default
ing model
, coincide
 with the
 faithful-model
 domain,
 and
 conclusions are untouched
 (guards land
 only in `valid_context_hypothesis
_lines`).
 Detector
 sc
oping is sound
 in-corpus: it fires only on
 `DATA-CONSTR-TAG` over
 `DATA-CONSTR-FIELD-DATA
` chains inside
 integer
-bool hypotheses;
 I enumerated every
 emission site of all
 9 audited names (all
 in `blaster_operand_internal.ml
` Spec
 placeholders +
 the one guard in `
blaster_theorem_internal.ml:
332`,
 both census
-scanned),
 and an
 independent source grep
 shows no
 other
 product row even
 mentions an
 audited `FUNCTION`. Only ctf
-08 triggers it. The supervisor's
 ACCEPT reasoning
 holds for this
 instance — with
 the generality
 caveat in P2-2.


## Findings

**P2-1
 — `cabolDataListTail []
`
 returns `some []` where CEK
 fails;
 pinned as "
valid".**

[spec
 pre
lude](/private
/tmp/cabol-blaster-g3-w
s/review/src/blaster_spec_internal.ml
:942)
 defines `Data
.List tail => some (Data.List tail
)`, so empty-list
 tail succeeds. But
 compiled `
TAIL-LIST` is `unList
Data` + `tailList` ([
transform_expr
.ml
](/
private/tmp/cabol-blaster-g3
-ws/review/src/cps/transform
_expr.ml:1292)), and CE
K `tailList []` fails
 — proved by the suite
's *own* `
test_cek_head_tail_empty_fails
`.
 B3.
2 ("where
 UPLC fails, preserve failure") is
 violated for
 this
 arm
; `HEAD` is correctly
 `none` on empty, so
 the pair is inconsistent. No product
 row exercises it (census +
 source grep agree
), hence
 P
2 not P1. Exact edit:
 in
 `
src/blaster_spec_internal.ml:942
-
944` replace
 `| Data.List tail => some (
Data.List tail)` with `| Data
.List (_ :: tail) => some (
Data.List tail)`; update the pinned
 def
 text
 in `test/blaster_theorem_partial
.ml`
 (`test_model_head_tail_preserves
_failure`) and [
test_bl
aster_theorem.ml](/private/tmp/c
abol-blaster-g3-ws/review
/test/test_blaster_theorem.ml:
17797); correct
 the "
empty-list tail stays valid (some)"
 comments
 in both test
 files and the stale
 note at [operand_internal
.ml](/private/tmp/cabol-blaster
-g
3-ws
/review/src/blaster_operand_internal.ml
:1737).

**P2-
2 — Precondition guard hardcodes `
Constr 0`; minimal only
 because ctf-08 pins
 tag 0.**
[theorem_internal
.ml](/private/tmp/cabol-blaster
-g3-w
s/review
/src/blaster_theorem_internal.ml:
330) emits `some (Data.Con
str 0 _)` for *any
* future
 TAG-over-FIELD chain in
 any integer-bool hypothesis
. For
 a future `TAG ==
 1`-
style theorem, CE
K-success contexts
 with nonzero tags would be silently
 excluded —
 sound (
hyp
othesis strengthening)
 but weaker
 coverage
 with
 no review trip
wire
. Exact edit: emit
 `some (Data.Constr _ _
)` instead (ex
cludes exactly the
 CEK-failure cases for
 every
 comparison; ctf-08's domain
 is prov
ably unchanged since its own hy
ps still pin tag 0),
 update the two
 pinned strings in `test_ctf08
_validated_precondition_hypothesis
_present`, and adjust the comment at `:
284-297` to state the guard
 asserts Constr-shape while
 the tag value
 comes from the theorem
's own predicates.

**P3-
1 — Residual unaudited defaults (
out of WO-D2 grounding scope,
 track as follow-up).** `
cabolSerialiseData …
 |
 none => ""` **
is**
 exercised by bank
-11/12/13 (`S
ERIALISE-DATA`,
 the only non
-
ctf-
08 partial-op
 use in the corpus
); `cabol
DataListNull … |
 _ => true` diverges from CEK
 `nullList`-
on-non-list failure; byte-typed
 `.error _ => ""` wraps (`
integerToByteString`, `consByte
StringV2`, `replicateByte
`, `writeBits`, BLS compress
) remain.
 None
 was
 in the lane
's audited set; per
 B3.4 park
 under
 broader-coverage tracking. (`
encodeData`-
failure may be unreachable in practice — unver
ifiable
 here
, Lean
 lib outside tree
.)

**P3-2 — Typed
-channel
 defaults stay
 reachable for future un
-pre
conditioned uses.** Every `|
 none => 0/""/[]
/Constr 0 []` arm
 persists
 at
 typed
 positions; only
 the one c
tf-08 chain shape is preconditioned
. Correct
 today (no other
 corpus
 use);
 a
 future bare
 `UN-I
-DATA`/`DIVIDE`/
etc. in
 any
 predicate silently
 defaults. Consider an
 eligibility error or general precondition when
 such a
 use first
 appears (
B4 identity review is
 the current
 backstop).

**P3-3
 — No
 standalone lane-report files in the candidate tree
;
 ledger D2b entry stale
 (`status: running`).**
 Claims were
 checked against test-header narratives + ledger verdict
s + code. Recommend
 committing worker
 reports verbatim under
 `lode/` so the B3
-law
 "explicit reviewed explanation" is
 durable beyond
 workflow
 runs.

**P3-4 —
 D1 case-3 model/runtime side
 asymmetry (ben
ign).** Model pins the
 `inputs[0]` walk,
 runtime twin
 the
 `outputs[0]` walk; both
 go through the shared emitter (`lean
_bounded_data_value_asset_quantity_expr`)
 and shared `
bounded_value_of_asset_lookup` (link
age-b
ounded,
 verified at `transform
_v3_helpers.ml
:866-
881`), so the
 differential is
 genuine but
 a same-side twin would be tighter.


## Point
-by
-point decisions

1. **D1
 — verified
.** Length-at-most guards constrain
 the full
 ledger lists; prefix em
itters use `_` tails contributing
 0 (
scalar
, nested policy
/token);
 compiled walkers stop after `limit`
 (`bounded_count
_inputs
/output
s_at_script_lookup`, `bounded_value
_of_asset_lookup`
); `compile_to_uplc` mirrors
 `
test_blaster_theorem.ml:142
07` exactly (
minus
 pretty-print, correctly
);
 differentials run
 real
 fixtures through
 `Eval_reference`. DUMP2 fully
 removed (zero hits
 in `src`
/`test`/`scripts`).
2
. **D2b — verified except
 P2-1.** Op
 defs Option-totalled, wraps `.
error _ => none`, zero
 `.error _ =>
 0` remains; sampled re-p
ins assert exact new def
+channel text
 (equal-or-higher strength,
 no weakening seen); census methodology sound (
all emission sites
 enumerated
 and
 scanned; prelude-internal curried calls
 correctly excluded; both
 wrap shapes counted; corrobor
ated by source-level
 FUNCTION census and
 drift check).
3. **D
3 — verified.** Keyword names
 rejected with source-located error
 at the shared gate (`validate_theorem
_names` ←
 `validate_theorems` ← `
validate_theorem_generation`, called by all
 entry points
 incl
. all
 7 tested); plan-conforming fallback
 exactly
 as WO authorized; decl/m
anifest consistent
 *
via rejection*;
 prefixed names untouched with documented rationale; neighbors
 eligible;
 spec-pin
 update reason sound
 (shared
 prelude bytes changed,
 fixture uses no audited ops, other
 six artifacts don't embed the prelude —
 digests themselves
 not recomputed per
 gate rules).
4. **Frozen surface
 / weakening
 — no violations
 found**
 (see
 statements below).

5. **Claims-vs-evidence —
 holds
 except** the "NO silent
 defaults" absolute (P2-1
;
 P3-1 out
-of-scope residuals
), the "tail stays valid" comment
 (false), and precondition
-minimality claimed
 gener
ically but
 true only for the
 ctf-08 instance (P2
-2).

## Commands run

-
 `grep`
/`sed`/`
python3`
 reads only
,
 plus:
 `python3 scripts/blaster_status.py
 --check-drift` → `ok
: status
 registry matches regeneration (no drift)
`, exit
 0 (
read-only corpus/
registry coherence check,
 not a build).
- `git log
` /
 host
-repo probes →
 unavailable
 (dangling gitdir;
 `
Operation not permitted`),
 disclosed above
.

## Frozen
-syntax statement

No element of this
 work requires frozen CABOL syntax to change
: all
 new
 suites use existing syntax only;
 `ASSUME VALID LEDGER CONTEXT
` predates Wave
 D ([
parser.mly](/private/tmp/cabol
-blaster-g3-ws/review/src
/parser/parser.mly:651));
 `THEOREM`/`END`
 are reserved as the
 D3 narrative
 claims ([lexer.mll](/private/tmp
/cabol-blaster-g3-ws
/review/src/parser/lexer.mll
:309),
 `:
394`); corpus
/
registry coherence confirmed
 by the drift check. (
Diff
-against-base
 confirmation
 was
 impossible without VCS access
.)

## Claims statement

Every
 check
able technical claim in
 the work
 orders, test
 narratives
, and ledger verdicts held
 against the code
 except three
: the
 List
Tail-empty "
st
ays valid" pin
 (contradicted
 by the suite
's own CEK test —
 P2-1), the un
qualified "NO silent defaults" (
P2-1 +
 out
-of-scope P3-1 residuals),
 and generic
 precondition-minimality (instance
-
true,
 mechanism-over-specific —
 P2-2). The "46
 re-pinned" count
 and the
 seven byte-d
igests could not be independently
 recomputed under
 gate rules
; the
 re-pin
 *shape* (
exact new-text assertions,
 strictly
 more
 text
 pinned)
 was verified by
 sampling and shows
 no weakening.

VERDICT: RE
VISE
